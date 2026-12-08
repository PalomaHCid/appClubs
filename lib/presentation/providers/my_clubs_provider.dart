
import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/network/api_exception.dart';
import '../../data/models/my_club_model.dart';
import '../../data/repositories/club_repository.dart';

// ============================================================
// CLUBHUB — CAMPUS EDITION
// Gestión de inscripciones del estudiante.
// ============================================================

class MyClubsProvider extends ChangeNotifier {
  MyClubsProvider(this._repository);

  final ClubRepository _repository;

  // ==========================================================
  // ESTADO INTERNO
  // ==========================================================

  String? _userId;

  bool _isStudent = false;
  bool _isLoading = false;
  bool _hasLoaded = false;
  bool _disposed = false;

  int _sessionVersion = 0;
  int _requestVersion = 0;

  List<MyClubModel> _clubs = [];

  ApiException? _error;

  final Set<String> _processingClubIds = {};

  // ==========================================================
  // GETTERS
  // ==========================================================

  List<MyClubModel> get clubs =>
      List.unmodifiable(_clubs);

  bool get isLoading => _isLoading;

  bool get hasLoaded => _hasLoaded;

  bool get isStudent => _isStudent;

  bool get hasError => _error != null;

  ApiException? get error => _error;

  int get totalClubs => _clubs.length;

  bool get isEmpty => _clubs.isEmpty;

  bool get isProcessing =>
      _processingClubIds.isNotEmpty;

  bool get canManageMembership =>
      _isStudent && _userId != null;

  int get totalActiveAnnouncements {
    return _clubs.fold<int>(
      0,
      (total, club) =>
          total + club.activeAnnouncements,
    );
  }

  // ==========================================================
  // CONTROL DE SESIÓN
  // ==========================================================

  void updateUser(
    String? userId, {
    required bool isStudent,
  }) {
    if (_userId == userId &&
        _isStudent == isStudent) {
      return;
    }

    _sessionVersion++;
    _requestVersion++;

    _userId = userId;
    _isStudent = isStudent;

    _clubs = [];
    _error = null;

    _isLoading = false;
    _hasLoaded = false;

    _processingClubIds.clear();

    final session = _sessionVersion;

    // Evita notificar durante la construcción
    // del ChangeNotifierProxyProvider.
    scheduleMicrotask(() {
      if (!_isCurrentSession(session)) return;

      _notify();

      if (canManageMembership) {
        unawaited(fetchMyClubs());
      }
    });
  }

  bool _isCurrentSession(int session) {
    return !_disposed &&
        session == _sessionVersion;
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  // ==========================================================
  // CONSULTAR MIS CLUBES
  // ==========================================================

  Future<void> fetchMyClubs() async {
    if (!canManageMembership || _disposed) {
      return;
    }

    final session = _sessionVersion;
    final request = ++_requestVersion;

    _isLoading = true;
    _error = null;

    _notify();

    try {
      final result =
          await _repository.fetchMyClubs();

      if (!_isCurrentSession(session) ||
          request != _requestVersion) {
        return;
      }

      _clubs = result;
      _hasLoaded = true;

    } catch (e) {
      if (!_isCurrentSession(session) ||
          request != _requestVersion) {
        return;
      }

      _error = ApiException.from(e);

    } finally {
      if (_isCurrentSession(session) &&
          request == _requestVersion) {
        _isLoading = false;

        _notify();
      }
    }
  }

  // ==========================================================
  // ACTUALIZAR INFORMACIÓN
  // ==========================================================

  Future<void> refresh() {
    return fetchMyClubs();
  }

  // ==========================================================
  // CONSULTAR ESTADO DE INSCRIPCIÓN
  // ==========================================================

  bool isEnrolled(String clubId) {
    return _clubs.any(
      (club) => club.id == clubId,
    );
  }

  bool isProcessingClub(String clubId) {
    return _processingClubIds.contains(clubId);
  }

  MyClubModel? membershipByClubId(String clubId) {
    for (final club in _clubs) {
      if (club.id == clubId) {
        return club;
      }
    }

    return null;
  }

  // ==========================================================
  // INSCRIBIRSE A UN CLUB
  // ==========================================================

  Future<ApiException?> enroll(String clubId) {
    return _changeMembership(
      clubId,
      enroll: true,
    );
  }

  // ==========================================================
  // DARSE DE BAJA
  // ==========================================================

  Future<ApiException?> leave(String clubId) {
    return _changeMembership(
      clubId,
      enroll: false,
    );
  }

  // ==========================================================
  // PROCESAR OPERACIÓN
  // ==========================================================

  Future<ApiException?> _changeMembership(
    String clubId, {
    required bool enroll,
  }) async {
    if (!canManageMembership ||
        _disposed ||
        isProcessing) {
      throw StateError(
        'La operación no está disponible.',
      );
    }

    final session = _sessionVersion;

    _processingClubIds.add(clubId);

    _notify();

    try {
      if (enroll) {
        await _repository.enrollInClub(clubId);
      } else {
        await _repository.leaveClub(clubId);
      }

      if (!_isCurrentSession(session)) {
        return null;
      }

      // Consultar nuevamente al servidor para
      // obtener el estado real de la inscripción.
      await fetchMyClubs();

      return null;

    } catch (e) {
      final error = ApiException.from(e);

      if (_isCurrentSession(session)) {
        // Reconcilia el estado local con el servidor,
        // incluso si la operación devolvió un error.
        await fetchMyClubs();
      }

      return error;

    } finally {
      if (_isCurrentSession(session)) {
        _processingClubIds.remove(clubId);

        _notify();
      }
    }
  }

  // ==========================================================
  // LIBERAR RECURSOS
  // ==========================================================

  @override
  void dispose() {
    _disposed = true;

    _sessionVersion++;
    _requestVersion++;

    _processingClubIds.clear();

    super.dispose();
  }
}
