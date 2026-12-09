import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

enum ClubSort {
  original('Orden original'),
  az('Nombre: A–Z'),
  za('Nombre: Z–A'),
  category('Por categoría');

  const ClubSort(this.label);
  final String label;
}

enum ClubView {
  grid('Cuadrícula'),
  list('Lista');

  const ClubView(this.label);
  final String label;
}

class CatalogPreferences {
  const CatalogPreferences({
    this.sort = ClubSort.original,
    this.view = ClubView.grid,
  });
  final ClubSort sort;
  final ClubView view;
}

class PreferencesStorage {
  final _prefs = SharedPreferencesAsync();
  String _key(String uid) => 'clubhub.catalog.v1.$uid';
  Future<CatalogPreferences> read(String uid) async {
    final raw = await _prefs.getString(_key(uid));
    if (raw == null) return const CatalogPreferences();
    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      return CatalogPreferences(
        sort: ClubSort.values.firstWhere(
          (v) => v.name == data['sort'],
          orElse: () => ClubSort.original,
        ),
        view: ClubView.values.firstWhere(
          (v) => v.name == data['view'],
          orElse: () => ClubView.grid,
        ),
      );
    } catch (_) {
      return const CatalogPreferences();
    }
  }

  Future<void> save(String uid, CatalogPreferences value) => _prefs.setString(
    _key(uid),
    jsonEncode({'sort': value.sort.name, 'view': value.view.name}),
  );
}
