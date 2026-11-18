import '../models/application_model.dart';

/// Contrato de acceso a las postulaciones.
abstract class ApplicationRepository {
  /// Postulaciones del estudiante, de la más reciente a la más antigua.
  Stream<List<ApplicationModel>> watchStudentApplications(String studentUid);

  /// Registra una postulación sin documento adjunto.
  Future<void> submitApplication({
    required String studentUid,
    required String clubId,
    required String fullName,
    required String boleta,
  });
}
