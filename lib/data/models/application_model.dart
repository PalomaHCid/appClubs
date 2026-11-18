/// Estados posibles de una postulación.
///
/// [value] es el texto que se guarda en la base de datos.
enum ApplicationStatus {
  pendiente('pendiente', 'Pendiente'),
  aceptada('aceptada', 'Aceptada'),
  rechazada('rechazada', 'Rechazada'),
  desconocido('', 'Estado por confirmar');

  const ApplicationStatus(this.value, this.label);

  final String value;
  final String label;

  static ApplicationStatus fromValue(String? value) {
    return ApplicationStatus.values.firstWhere(
      (status) => status.value == value,
      orElse: () => ApplicationStatus.desconocido,
    );
  }
}

class ApplicationModel {
  final String id;
  final String studentUid;
  final String clubId;
  final String fullName;
  final String boleta;
  final String storagePath;
  final String documentName;
  final ApplicationStatus status;
  final DateTime? createdAt;

  const ApplicationModel({
    required this.id,
    required this.studentUid,
    required this.clubId,
    required this.fullName,
    required this.boleta,
    this.storagePath = '',
    this.documentName = '',
    this.status = ApplicationStatus.pendiente,
    this.createdAt,
  });

  factory ApplicationModel.fromMap(String id, Map<String, dynamic> map) {
    final createdAt = map['createdAt'];

    return ApplicationModel(
      id: id,
      studentUid: map['studentUid'] as String? ?? '',
      clubId: map['clubId'] as String? ?? '',
      fullName: map['fullName'] as String? ?? '',
      boleta: map['boleta'] as String? ?? '',
      storagePath: map['storagePath'] as String? ?? '',
      documentName: map['documentName'] as String? ?? '',
      status: ApplicationStatus.fromValue(map['status'] as String?),
      createdAt: switch (createdAt) {
        DateTime date => date,
        String text => DateTime.tryParse(text),
        _ => null,
      },
    );
  }

  /// Datos para guardar la postulación.
  Map<String, dynamic> toMap() {
    return {
      'studentUid': studentUid,
      'clubId': clubId,
      'fullName': fullName,
      'boleta': boleta,
      'storagePath': storagePath,
      'documentName': documentName,
      'status': status.value,
      'createdAt': createdAt?.toIso8601String(),
    };
  }
}
