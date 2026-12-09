import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

/// Recordatorios locales. Los horarios de la API representan instantes UTC.
class RemindersProvider extends ChangeNotifier {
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

  void updateUser(String? uid, {required bool ready}) {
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
          _minutes = [15, 30, 60].contains(minutes) ? minutes : 30;
          await _refreshPending(uid);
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
  });

  Future<bool> setMinutes(int value) => _run((uid) async {
    if (![15, 30, 60].contains(value)) {
      throw StateError('Anticipación no válida.');
    }
    await _prefs.setInt(_key(uid, 'minutes'), value);
    if (_uid == uid) _minutes = value;
  });

  Future<bool> cancel(String eventId) => _run((uid) async {
    await _refreshPending(uid);
    final id = _pending[eventId];
    if (id != null) await _plugin.cancel(id: id);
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
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: jsonEncode({'uid': uid, 'event': eventId}),
    );
  });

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

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
