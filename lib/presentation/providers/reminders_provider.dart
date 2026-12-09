import 'dart:convert';

import '../../core/network/api_client.dart';
import '../../data/repositories/club_repository.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

/// Recordatorios locales. Los horarios de la API representan instantes UTC.
class RemindersProvider extends ChangeNotifier {
  RemindersProvider(this._api, this._clubs);

  final ApiClient _api;
  final ClubRepository _clubs;
  bool _isStudent = false;
  bool _syncQueued = false;

  final _plugin = FlutterLocalNotificationsPlugin();
  final _prefs = SharedPreferencesAsync();
  Future<void> _queue = Future.value();
  bool _initialized = false;
  bool _known = false;
  bool _disposed = false;
  String? _uid;
  int _generation = 0;
  bool _busy = true;
  bool _enabled = true;
  int _minutes = 30;
  String? _error;
  Map<String, int> _pending = {};

  bool get busy => _busy || _uid == null;
  bool get enabled => _enabled;
  int get minutes => _minutes;
  String? get error => _error;
  bool hasReminder(String eventId) => _pending.containsKey(eventId);

  String _key(String uid, String field) => 'clubhub.reminders.v1.$uid.$field';
  static const _ownerKey = 'clubhub.reminders.v1.owner';

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> _init() async {
    if (_initialized) return;
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      throw StateError(
        'Los recordatorios de esta versión están disponibles en Android.',
      );
    }
    final result = await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    if (result != true) {
      throw StateError('No se pudieron iniciar las notificaciones.');
    }
    _initialized = true;
  }

  Future<void> _refreshPending(String uid) async {
    final result = <String, int>{};
    for (final item in await _plugin.pendingNotificationRequests()) {
      try {
        final data = jsonDecode(item.payload ?? '') as Map<String, dynamic>;
        if (data['uid'] == uid && data['event'] is String) {
          result[data['event'] as String] = item.id;
        }
      } catch (_) {
        /* No es un recordatorio de ClubHub. */
      }
    }
    if (_uid == uid) _pending = result;
  }

  void updateUser(String? uid, {required bool ready, required bool isStudent}) {
    if (!ready) return;
    _isStudent = isStudent;
    if (!ready || (_known && uid == _uid)) return;
    _known = true;
    _uid = uid;
    final generation = ++_generation;
    _busy = true;
    _error = null;
    _enabled = true;
    _minutes = 30;
    _pending = {};
    // Serializar el cambio de cuenta con cualquier programación en curso.
    _queue = _queue.then((_) async {
      try {
        await _init();
        final owner = await _prefs.getString(_ownerKey);
        if (owner != uid) {
          await _plugin.cancelAll();
          if (uid == null) {
            await _prefs.remove(_ownerKey);
          } else {
            await _prefs.setString(_ownerKey, uid);
          }
        }
        if (uid != null && generation == _generation) {
          final enabled = await _prefs.getBool(_key(uid, 'enabled')) ?? true;
          final minutes = await _prefs.getInt(_key(uid, 'minutes')) ?? 30;
          if (generation != _generation) return;
          _enabled = enabled;
          _minutes = [5, 15, 30, 60].contains(minutes) ? minutes : 30;
          await _refreshPending(uid);
          if (_isStudent && _enabled) await _sync(uid, generation);
        }
      } catch (_) {
        if (generation == _generation) {
          _error = 'No se pudieron cargar los recordatorios.';
        }
      } finally {
        if (generation == _generation) {
          _busy = false;
          _notify();
        }
      }
    });
  }

  Future<bool> _run(Future<void> Function(String uid) action) async {
    final uid = _uid;
    if (uid == null || busy) return false;
    final generation = _generation;
    _busy = true;
    _error = null;
    _notify();
    var success = false;
    _queue = _queue.then((_) async {
      try {
        await _init();
        if (generation != _generation) return;
        // Reintentar la limpieza si falló durante el cambio de cuenta.
        if (await _prefs.getString(_ownerKey) != uid) {
          await _plugin.cancelAll();
          await _prefs.setString(_ownerKey, uid);
        }
        if (generation != _generation) return;
        await action(uid);
        if (generation == _generation) {
          await _refreshPending(uid);
          success = true;
        }
      } catch (e) {
        if (generation == _generation) {
          _error = e is StateError
              ? e.message.toString()
              : 'No se pudo completar la operación de notificaciones.';
        }
      } finally {
        if (generation == _generation) {
          _busy = false;
          _notify();
        }
      }
    });
    await _queue;
    return success && generation == _generation;
  }

  Future<void> _permission() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) throw StateError('Notificaciones no disponibles.');
    final granted = await android.requestNotificationsPermission();
    if (granted != true) {
      throw StateError(
        'Permite las notificaciones de ClubHub en los ajustes de Android.',
      );
    }
  }

  Future<bool> setEnabled(bool value) => _run((uid) async {
    if (value) {
      await _permission();
    } else {
      await _plugin.cancelAll();
    }
    await _prefs.setBool(_key(uid, 'enabled'), value);
    if (_uid == uid) _enabled = value;
    if (value && _isStudent) await _sync(uid, _generation);
  });

  Future<bool> setMinutes(int value) => _run((uid) async {
    if (![5, 15, 30, 60].contains(value)) {
      throw StateError('Anticipación no válida.');
    }
    await _prefs.setInt(_key(uid, 'minutes'), value);
    if (_uid == uid) _minutes = value;
    if (_enabled && _isStudent) await _sync(uid, _generation);
  });

  Future<bool> cancel(String eventId) => _run((uid) async {
    await _refreshPending(uid);
    final id = _pending[eventId];
    if (id != null) await _plugin.cancel(id: id);
    final excluded = await _excluded(uid);
    excluded.add(eventId);
    await _prefs.setStringList(_key(uid, 'excluded'), excluded.toList());
  });

  Future<bool> schedule({
    required String eventId,
    required String title,
    required DateTime eventTime,
  }) => _run((uid) async {
    if (!_enabled) {
      throw StateError('Activa los recordatorios en Preferencias.');
    }
    final when = eventTime.subtract(Duration(minutes: _minutes));
    if (!when.isAfter(DateTime.now())) {
      throw StateError(
        'La hora del aviso ya pasó. Elige una anticipación menor o un evento posterior.',
      );
    }
    await _permission();
    await _refreshPending(uid);
    // Usar un identificador libre, sin depender del hash de Dart.
    final existing = _pending[eventId];
    final used = (await _plugin.pendingNotificationRequests())
        .map((r) => r.id)
        .toSet();
    var id = existing ?? 1000;
    if (existing == null) {
      while (used.contains(id)) {
        id++;
      }
    }
    if (!when.isAfter(DateTime.now())) {
      throw StateError('La hora del aviso ya pasó.');
    }
    await _plugin.zonedSchedule(
      id: id,
      title: 'ClubHub · Próximo evento',
      body: '$title comienza pronto.',
      scheduledDate: tz.TZDateTime.from(when.toUtc(), tz.UTC),
      notificationDetails: _details,
      androidScheduleMode: await _scheduleMode(),
      payload: jsonEncode({
        'uid': uid,
        'event': eventId,
        'when': when.toUtc().toIso8601String(),
        'title': title,
      }),
    );
    final excluded = await _excluded(uid);
    excluded.remove(eventId);
    await _prefs.setStringList(_key(uid, 'excluded'), excluded.toList());
  });

  Future<Set<String>> _excluded(String uid) async =>
      (await _prefs.getStringList(_key(uid, 'excluded')) ?? <String>[]).toSet();

  // Encola sincronizaciones sin competir con los cambios de preferencias.
  void synchronize() {
    final uid = _uid;
    if (uid == null || !_isStudent || _disposed || _syncQueued) return;
    final generation = _generation;
    _syncQueued = true;
    _queue = _queue.then((_) async {
      _syncQueued = false;
      if (_disposed || generation != _generation || !_enabled) return;
      try {
        await _init();
        if (await _prefs.getString(_ownerKey) != uid) return;
        await _sync(uid, generation);
        if (generation == _generation) {
          _error = null;
        }
      } catch (_) {
        if (generation == _generation) {
          _error = 'No se pudieron sincronizar los recordatorios.';
        }
      } finally {
        if (generation == _generation) {
          _notify();
        }
      }
    });
  }

  Future<void> _sync(String uid, int generation) async {
    bool current() =>
        !_disposed && generation == _generation && _uid == uid && _enabled;
    if (!current()) return;
    // Si alguna consulta falla, no cancelar avisos por una lista incompleta.
    final memberships = await _clubs.fetchMyClubs();
    if (!current()) return;
    final desired = <String, ({String title, DateTime when})>{};
    final excluded = await _excluded(uid);
    for (final club in memberships) {
      if (!current()) return;
      final rows = await _api.get<List<dynamic>>(
        '/clubs/${club.id}/anuncios',
        query: {'vigentes': true},
      );
      for (final row in rows.cast<Map<String, dynamic>>()) {
        final id = row['id'] as String?;
        final date = DateTime.tryParse(row['fechaEvento']?.toString() ?? '');
        final expiry = DateTime.tryParse(row['expiraEn']?.toString() ?? '');
        if (id == null || id.isEmpty || date == null || excluded.contains(id)) {
          continue;
        }
        final when = date.subtract(Duration(minutes: _minutes));
        if (!date.isAfter(DateTime.now()) ||
            (expiry != null && !expiry.isAfter(when))) {
          continue;
        }
        desired[id] = (
          title: row['titulo']?.toString() ?? 'Evento',
          when: when,
        );
      }
    }
    if (!current()) return;
    final pending = await _plugin.pendingNotificationRequests();
    final used = pending.map((r) => r.id).toSet();
    for (final item in pending) {
      if (!current()) return;
      Map<String, dynamic> data;
      try {
        data = jsonDecode(item.payload ?? '') as Map<String, dynamic>;
      } catch (_) {
        continue;
      }
      if (data['uid'] != uid || data['event'] is! String) continue;
      final event = data['event'] as String;
      final target = desired[event];
      if (target != null &&
          data['when'] == target.when.toUtc().toIso8601String() &&
          data['title'] == target.title) {
        desired.remove(event);
      } else {
        await _plugin.cancel(id: item.id);
        used.remove(item.id);
      }
    }
    if (!current()) return;
    if (desired.isNotEmpty) {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (await android?.areNotificationsEnabled() != true) {
        throw StateError('Permite las notificaciones de ClubHub en Android.');
      }
    }
    for (final entry in desired.entries) {
      if (!current()) return;
      final target = entry.value;
      if (!target.when.isAfter(DateTime.now())) continue;
      var id = 1000;
      while (used.contains(id)) {
        id++;
      }
      await _plugin.zonedSchedule(
        id: id,
        title: 'ClubHub · Próximo evento',
        body: '${target.title} comienza pronto.',
        scheduledDate: tz.TZDateTime.from(target.when.toUtc(), tz.UTC),
        notificationDetails: _details,
        androidScheduleMode: await _scheduleMode(),
        payload: jsonEncode({
          'uid': uid,
          'event': entry.key,
          'when': target.when.toUtc().toIso8601String(),
          'title': target.title,
        }),
      );
      used.add(id);
    }
    if (current()) await _refreshPending(uid);
  }

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'clubhub_events',
      'Recordatorios de eventos',
      channelDescription: 'Avisos locales de próximos eventos de clubes',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

  Future<bool> testNotification() => _run((uid) async {
    await _permission();
    await _plugin.show(
      id: 1,
      title: 'ClubHub',
      body: 'Las notificaciones están funcionando.',
      notificationDetails: _details,
    );
  });

  Future<bool> testScheduledNotification() => _run((uid) async {
    await _permission();

    final mode = await _scheduleMode();

    if (mode != AndroidScheduleMode.exactAllowWhileIdle) {
      throw StateError('Autoriza primero las alarmas exactas.');
    }

    await _plugin.cancel(id: 2);

    final when = DateTime.now().add(const Duration(seconds: 10));

    await _plugin.zonedSchedule(
      id: 2,
      title: 'ClubHub - Prueba programada',
      body: 'Las alarmas programadas funcionan correctamente.',
      scheduledDate: tz.TZDateTime.from(when.toUtc(), tz.UTC),
      notificationDetails: _details,
      androidScheduleMode: mode,
      payload: jsonEncode({'uid': uid, 'type': 'scheduled_test'}),
    );
  });

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<bool> canScheduleExactReminders() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    return await android?.canScheduleExactNotifications() ?? false;
  }

  Future<bool> requestExactRemindersPermission() => _run((uid) async {
    await _permission();

    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    if (android == null) {
      throw StateError('Notificaciones no disponibles.');
    }

    if (await android.canScheduleExactNotifications() != true) {
      await android.requestExactAlarmsPermission();
    }

    if (await android.canScheduleExactNotifications() != true) {
      throw StateError(
        'Permite las alarmas exactas en los ajustes de Android.',
      );
    }

    if (_enabled && _isStudent) {
      await _sync(uid, _generation);
    }
  });
  Future<AndroidScheduleMode> _scheduleMode() async {
    final allowed = await canScheduleExactReminders();

    return allowed
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
  }
}
