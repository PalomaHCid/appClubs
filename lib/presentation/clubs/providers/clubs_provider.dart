import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/models/club_model.dart';
import '../../../data/repositories/club_repository.dart';

/// Catálogo de clubes con búsqueda y filtro por categoría.
///
/// Se suscribe a Firestore una sola vez por sesión, no en cada `build`.
class ClubsProvider extends ChangeNotifier {
  ClubsProvider(this._repository);

  final ClubRepository _repository;
  StreamSubscription<List<ClubModel>>? _subscription;
  String? _uid;

  static const String allCategories = 'Todos';
  static const List<String> categories = [
    allCategories,
    'Académico',
    'Tecnológico',
  ];

  List<ClubModel> _clubs = [];
  bool _isLoading = true;
  String? _error;
  String _searchQuery = '';
  String _selectedCategory = allCategories;

  List<ClubModel> get clubs => _clubs;
  bool get isLoading => _isLoading;
  String? get error => _error;
  String get searchQuery => _searchQuery;
  String get selectedCategory => _selectedCategory;

  List<ClubModel> get visibleClubs {
    final query = _searchQuery.toLowerCase().trim();

    return _clubs.where((club) {
      final matchesCategory = _selectedCategory == allCategories ||
          club.category == _selectedCategory;

      final matchesSearch = club.name.toLowerCase().contains(query) ||
          club.description.toLowerCase().contains(query) ||
          club.coordinator.toLowerCase().contains(query);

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

    _subscription?.cancel();
    _subscription = null;
    _clubs = [];
    _error = null;
    _searchQuery = '';
    _selectedCategory = allCategories;
    _isLoading = uid != null;

    if (uid == null) return;

    _subscription = _repository.watchClubs().listen(
      (clubs) {
        _clubs = clubs;
        _isLoading = false;
        _error = null;
        notifyListeners();
      },
      onError: (Object _) {
        _isLoading = false;
        _error = 'No se pudieron cargar los clubes.';
        notifyListeners();
      },
    );
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void selectCategory(String category) {
    _selectedCategory = category;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
