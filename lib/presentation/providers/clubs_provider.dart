import 'package:flutter/foundation.dart';

import '../../core/network/api_exception.dart';
import '../../data/models/club_model.dart';
import '../../data/repositories/club_repository.dart';

/// Catálogo de clubes con búsqueda y filtro por categoría.
///
/// Se carga una vez por sesión desde la API; [refresh] vuelve a pedirlo.
class ClubsProvider extends ChangeNotifier {
  ClubsProvider(this._repository);

  final ClubRepository _repository;
  String? _uid;

  /// Evita que una respuesta vieja pise la de otra sesión.
  int _requestId = 0;

  static const String allCategories = 'Todos';

  List<ClubModel> _clubs = [];
  bool _isLoading = true;
  ApiException? _error;
  String _searchQuery = '';
  String _selectedCategory = allCategories;

  List<ClubModel> get clubs => _clubs;
  bool get isLoading => _isLoading;
  ApiException? get error => _error;
  String get searchQuery => _searchQuery;
  String get selectedCategory => _selectedCategory;

  /// "Todos" seguido de las categorías de los clubes cargados.
  List<String> get categories {
    final names = {
      for (final club in _clubs)
        if (club.category.isNotEmpty) club.category,
    }.toList()
      ..sort();
    return [allCategories, ...names];
  }

  List<ClubModel> get visibleClubs {
    final query = _searchQuery.toLowerCase().trim();

    return _clubs.where((club) {
      final matchesCategory = _selectedCategory == allCategories ||
          club.category == _selectedCategory;

      final matchesSearch = club.name.toLowerCase().contains(query) ||
          club.code.toLowerCase().contains(query) ||
          club.description.toLowerCase().contains(query) ||
          (club.manager?.toLowerCase().contains(query) ?? false);

      return matchesCategory && matchesSearch;
    }).toList();
  }

  ClubModel? clubById(String id) {
    for (final club in _clubs) {
      if (club.id == id) return club;
    }
    return null;
  }

  /// Lo llama el `ChangeNotifierProxyProvider` cuando cambia la sesión.
  /// No notifica aquí porque se ejecuta durante la construcción del árbol.
  void updateUser(String? uid) {
    if (uid == _uid) return;
    _uid = uid;

    _requestId++;
    _clubs = [];
    _error = null;
    _searchQuery = '';
    _selectedCategory = allCategories;
    _isLoading = uid != null;

    if (uid != null) _load();
  }

  /// Vuelve a pedir los clubes a la API.
  Future<void> refresh() async {
    if (_uid == null) return;
    _isLoading = _clubs.isEmpty;
    _error = null;
    notifyListeners();
    await _load();
  }

  Future<void> _load() async {
    final requestId = ++_requestId;

    try {
      final clubs = await _repository.fetchClubs();
      if (requestId != _requestId) return;
      _clubs = clubs;
      _error = null;
      if (!categories.contains(_selectedCategory)) {
        _selectedCategory = allCategories;
      }
    } catch (e) {
      if (requestId != _requestId) return;
      _error = ApiException.from(e);
    }

    _isLoading = false;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void selectCategory(String category) {
    _selectedCategory = category;
    notifyListeners();
  }
}
