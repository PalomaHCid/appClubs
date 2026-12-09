import 'package:flutter/foundation.dart';

import '../../core/network/api_exception.dart';
import '../../data/models/club_model.dart';
import '../../data/repositories/club_repository.dart';

/// Catálogo de clubes con búsqueda, filtros
/// y almacenamiento persistente mediante SQLite.
class ClubsProvider extends ChangeNotifier {
  ClubsProvider(this._repository);

  final ClubRepository _repository;

  String? _uid;

  int _requestId = 0;

  bool _disposed = false;

  static const String allCategories = 'Todos';

  List<ClubModel> _clubs = [];

  bool _isLoading = true;
  bool _isOffline = false;

  DateTime? _lastSync;

  ApiException? _error;

  String _searchQuery = '';
  String _selectedCategory = allCategories;

  // ==========================================================
  // ESTADO DEL CATÁLOGO
  // ==========================================================

  List<ClubModel> get clubs => _clubs;

  bool get isLoading => _isLoading;

  bool get isOffline => _isOffline;

  DateTime? get lastSync => _lastSync;

  ApiException? get error => _error;

  String get searchQuery => _searchQuery;

  String get selectedCategory => _selectedCategory;

  // ==========================================================
  // CATEGORÍAS Y BÚSQUEDA
  // ==========================================================

  List<String> get categories {
    final names = {
      for (final club in _clubs)
        if (club.category.isNotEmpty) club.category,
    }.toList()..sort();

    return [allCategories, ...names];
  }

  List<ClubModel> get visibleClubs {
    final query = _searchQuery.toLowerCase().trim();

    return _clubs.where((club) {
      final matchesCategory =
          _selectedCategory == allCategories ||
          club.category == _selectedCategory;

      final matchesSearch =
          club.name.toLowerCase().contains(query) ||
          club.code.toLowerCase().contains(query) ||
          club.description.toLowerCase().contains(query) ||
          (club.manager?.toLowerCase().contains(query) ?? false);

      return matchesCategory && matchesSearch;
    }).toList();
  }

  ClubModel? clubById(String id) {
    for (final club in _clubs) {
      if (club.id == id) {
        return club;
      }
    }

    return null;
  }

  // ==========================================================
  // CONTROL DE SESIÓN
  // ==========================================================

  bool _isCurrent(int requestId, String uid) {
    return !_disposed && requestId == _requestId && uid == _uid;
  }

  void updateUser(String? uid) {
    if (_disposed || uid == _uid) return;

    _uid = uid;

    // Invalida peticiones de la sesión anterior.
    _requestId++;

    _clubs = [];
    _error = null;

    _searchQuery = '';
    _selectedCategory = allCategories;

    _isOffline = false;
    _lastSync = null;
    _isLoading = uid != null;

    if (uid != null) {
      _load();
    }
  }

  // ==========================================================
  // SINCRONIZACIÓN
  // ==========================================================

  Future<void> refresh() async {
    if (_disposed || _uid == null) return;

    _isLoading = _clubs.isEmpty;

    _error = null;

    notifyListeners();

    await _load();
  }

  void _validateCategory() {
    if (!categories.contains(_selectedCategory)) {
      _selectedCategory = allCategories;
    }
  }

  Future<void> _load() async {
    final uid = _uid;

    if (_disposed || uid == null) return;

    final requestId = ++_requestId;

    try {
      // 1. Intentar obtener información actualizada.
      final remoteClubs = await _repository.fetchClubs();

      if (!_isCurrent(requestId, uid)) return;

      _clubs = remoteClubs;
      _error = null;
      _isOffline = false;

      _validateCategory();

      // 2. Actualizar SQLite.
      // Una falla local no impide utilizar
      // la información obtenida de la API.
      try {
        await _repository.saveCatalog(uid, remoteClubs);

        if (!_isCurrent(requestId, uid)) return;

        final syncDate = await _repository.lastCatalogSync(uid);

        if (!_isCurrent(requestId, uid)) return;

        _lastSync = syncDate;

        debugPrint(
          'ClubHub SQLite: '
          '${remoteClubs.length} clubes guardados.',
        );
      } catch (error) {
        if (!_isCurrent(requestId, uid)) return;

        debugPrint(
          'ClubHub SQLite: '
          'no se pudo actualizar el catálogo local.',
        );
      }
    } catch (error) {
      if (!_isCurrent(requestId, uid)) return;

      final apiError = ApiException.from(error);

      // No utilizar caché para ignorar errores
      // de autenticación o autorización.
      if (!apiError.isConnectionError) {
        _clubs = [];
        _isOffline = false;
        _lastSync = null;
        _error = apiError;

        return;
      }

      // 3. Recuperar el catálogo persistente
      // únicamente ante problemas de conexión.
      try {
        final hasCache = await _repository.hasCachedCatalog(uid);

        if (!_isCurrent(requestId, uid)) return;

        if (!hasCache) {
          _error = apiError;
          _isOffline = true;

          return;
        }

        final cachedClubs = await _repository.fetchCachedClubs(uid);

        if (!_isCurrent(requestId, uid)) return;

        final syncDate = await _repository.lastCatalogSync(uid);

        if (!_isCurrent(requestId, uid)) return;

        _clubs = cachedClubs;
        _lastSync = syncDate;

        _isOffline = true;
        _error = null;

        _validateCategory();

        debugPrint(
          'ClubHub SQLite: '
          '${cachedClubs.length} clubes recuperados '
          'sin conexión.',
        );
      } catch (_) {
        if (!_isCurrent(requestId, uid)) return;

        _isOffline = true;
        _error = apiError;

        debugPrint(
          'ClubHub SQLite: '
          'no se pudo recuperar el catálogo local.',
        );
      }
    } finally {
      if (_isCurrent(requestId, uid)) {
        _isLoading = false;

        notifyListeners();
      }
    }
  }

  // ==========================================================
  // FILTROS DE LA INTERFAZ
  // ==========================================================

  void setSearchQuery(String query) {
    if (_disposed) return;

    _searchQuery = query;

    notifyListeners();
  }

  void selectCategory(String category) {
    if (_disposed) return;

    _selectedCategory = category;

    notifyListeners();
  }

  // ==========================================================
  // LIBERACIÓN DE RECURSOS
  // ==========================================================

  @override
  void dispose() {
    _disposed = true;

    _requestId++;

    super.dispose();
  }
}
