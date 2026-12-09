import 'package:flutter/foundation.dart';

import '../../core/storage/preferences_storage.dart';

class PreferencesProvider extends ChangeNotifier {
  PreferencesProvider(this._storage);
  final PreferencesStorage _storage;
  String? _uid;
  int _generation = 0;
  bool _disposed = false;
  bool _loading = false;
  bool _saving = false;
  String? _error;
  CatalogPreferences _value = const CatalogPreferences();
  CatalogPreferences get value => _value;
  bool get busy => _loading || _saving || _uid == null;
  String? get error => _error;

  void updateUser(String? uid) {
    if (_uid == uid) return;
    _uid = uid;
    _generation++;
    _value = const CatalogPreferences();
    _error = null;
    _saving = false;
    _loading = uid != null;
    if (uid != null) _load(uid, _generation);
  }

  bool _current(int generation) => !_disposed && generation == _generation;
  Future<void> _load(String uid, int generation) async {
    try {
      final loaded = await _storage.read(uid);
      if (_current(generation)) _value = loaded;
    } catch (_) {
      if (_current(generation)) {
        _error = 'No se pudieron leer las preferencias.';
      }
    } finally {
      if (_current(generation)) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  Future<bool> setSort(ClubSort sort) =>
      _save(CatalogPreferences(sort: sort, view: _value.view));
  Future<bool> setView(ClubView view) =>
      _save(CatalogPreferences(sort: _value.sort, view: view));
  Future<bool> reset() => _save(const CatalogPreferences());
  Future<bool> _save(CatalogPreferences next) async {
    final uid = _uid;
    if (uid == null || busy) return false;
    final generation = _generation;
    _saving = true;
    _error = null;
    notifyListeners();
    try {
      await _storage.save(uid, next);
      if (!_current(generation)) return false;
      _value = next;
      return true;
    } catch (_) {
      if (_current(generation)) {
        _error = 'No se pudieron guardar las preferencias.';
      }
      return false;
    } finally {
      if (_current(generation)) {
        _saving = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
