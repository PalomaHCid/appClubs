
class PostulacionModel {
  const PostulacionModel({
    required this.id,
    required this.clubId,
    required this.clubName,
    required this.status,
    required this.createdAt,
    this.observation,
    this.submittedAt,
    this.resolvedAt,
    this.documents = const [],
    this.history = const [],
  });

  final String id;
  final String clubId;
  final String clubName;
  final String status;

  final DateTime? createdAt;
  final DateTime? submittedAt;
  final DateTime? resolvedAt;

  final String? observation;

  final List<Map<String, dynamic>> documents;
  final List<Map<String, dynamic>> history;

  factory PostulacionModel.fromApi(
    Map<String, dynamic> json,
  ) {
    final club = json['club'];

    return PostulacionModel(
      id: json['id'] as String,
      clubId: json['clubId'] as String,
      clubName: club is Map<String, dynamic>
          ? club['nombre'] as String? ?? 'Club'
          : 'Club',
      status: json['estado'] as String,
      createdAt: DateTime.tryParse(
        json['createdAt']?.toString() ?? '',
      ),
      submittedAt: DateTime.tryParse(
        json['fechaEnvio']?.toString() ?? '',
      ),
      resolvedAt: DateTime.tryParse(
        json['fechaResolucion']?.toString() ?? '',
      ),
      observation: (
        json['observacionGeneral'] ?? json['observacion']
      ) as String?,
      documents: _readList(json['documentos']),
      history: _readList(json['historial']),
    );
  }

  static List<Map<String, dynamic>> _readList(
    Object? value,
  ) {
    if (value is! List) return const [];

    return value
        .whereType<Map<String, dynamic>>()
        .toList(growable: false);
  }

  // Estados del flujo documental.

  bool get isDraft => status == 'BORRADOR';

  bool get isCorrection => status == 'CORRECCION';

  bool get isUnderReview =>
      status == 'ENVIADA' || status == 'PENDIENTE';

  bool get isApproved => status == 'APROBADA';

  bool get isRejected => status == 'RECHAZADA';

  bool get isActive =>
      isDraft || isCorrection || isUnderReview;

  bool get canEditDocuments =>
      isDraft || isCorrection;

  bool get canSubmit =>
      isDraft || isCorrection;

  bool get isResolved =>
      isApproved || isRejected;

  // Obtener la última versión de cada documento.

  List<Map<String, dynamic>> get latestDocuments {
    final latest = <String, Map<String, dynamic>>{};

    for (final document in documents) {
      final key = (
        document['requisitoId'] ?? document['id']
      ).toString();

      final previous = latest[key];

      final version =
          (document['version'] as num?)?.toInt() ?? 1;

      final previousVersion =
          (previous?['version'] as num?)?.toInt() ?? 0;

      if (previous == null ||
          version > previousVersion) {
        latest[key] = document;
      }
    }

    return latest.values.toList(growable: false);
  }

  String get label => switch (status) {
    'BORRADOR' => 'Borrador',
    'ENVIADA' => 'Enviada',
    'PENDIENTE' => 'En revisión',
    'CORRECCION' => 'Requiere correcciones',
    'APROBADA' => 'Aprobada',
    'RECHAZADA' => 'Rechazada',
    _ => status,
  };

  String get description => switch (status) {
    'BORRADOR' =>
      'Completa los documentos requeridos para enviar tu solicitud.',
    'ENVIADA' =>
      'Esperando la revisión del responsable.',
    'PENDIENTE' =>
      'El responsable está revisando tus documentos.',
    'CORRECCION' =>
      'Consulta las observaciones y sustituye los documentos rechazados.',
    'APROBADA' =>
      'Tu solicitud fue aprobada. Consulta Mis clubes para verificar tu inscripción actual.',
    'RECHAZADA' =>
      'Tu solicitud no fue aceptada. Consulta las observaciones del responsable.',
    _ => 'Consulta el estado de tu solicitud.',
  };
}
