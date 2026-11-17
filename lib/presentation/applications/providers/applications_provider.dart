import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/models/application_model.dart';
import '../../../data/repositories/application_repository.dart';

/// Postulaciones del estudiante autenticado.
class ApplicationsProvider extends ChangeNotifier {
  ApplicationsProvider(this._repository);

  final ApplicationRepository _repository;
  StreamSubscription<List<ApplicationModel>>? _subscription;
  String? _uid;

  List<ApplicationModel> _applications = [];
  bool _isLoading = true;
  String? _error;

  List<ApplicationModel> get applications => _applications;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Lo llama el `ChangeNotifierProxyProvider` cuando cambia la sesión.
  /// No notifica aquí porque se ejecuta durante la construcción del árbol.
  void updateUser(String? uid) {
    if (uid == _uid) return;
    _uid = uid;

    _subscription?.cancel();
    _subscription = null;
    _applications = [];
    _error = null;
    _isLoading = uid != null;

    if (uid == null) return;

    _subscription = _repository.watchStudentApplications(uid).listen(
      (applications) {
        _applications = applications;
        _isLoading = false;
        _error = null;
        notifyListeners();
      },
      onError: (Object _) {
        _isLoading = false;
        _error = 'No se pudieron cargar tus postulaciones.';
        notifyListeners();
      },
    );
  }

  /// Devuelve `null` si se envió correctamente o el mensaje de error.
  Future<String?> submitApplication({
    required String clubId,
    required String fullName,
    required String boleta,
  }) async {
    final uid = _uid;

    if (uid == null) {
      return 'Debes iniciar sesión para postularte.';
    }

    try {
      await _repository.submitApplication(
        studentUid: uid,
        clubId: clubId,
        fullName: fullName,
        boleta: boleta,
      );
      return null;
    } catch (e) {
      return 'No se pudo enviar la postulación. $e';
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
