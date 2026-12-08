class PostulacionModel {
  const PostulacionModel({
    required this.id, required this.clubId, required this.clubName,
    required this.status, required this.createdAt, this.observation,
  });

  final String id;
  final String clubId;
  final String clubName;
  final String status;
  final DateTime? createdAt;
  final String? observation;

  factory PostulacionModel.fromApi(Map<String, dynamic> json) {
    final club = json['club'];
    return PostulacionModel(
      id: json['id'] as String,
      clubId: json['clubId'] as String,
      clubName: club is Map<String, dynamic>
          ? club['nombre'] as String? ?? 'Club' : 'Club',
      status: json['estado'] as String,
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
      observation: json['observacion'] as String?,
    );
  }

  String get label => switch (status) {
    'ENVIADA' => 'Enviada',
    'PENDIENTE' => 'En revisión',
    'APROBADA' => 'Aprobada',
    'RECHAZADA' => 'Rechazada',
    _ => status,
  };

  String get description => switch (status) {
    'ENVIADA' => 'Esperando la revisión del responsable.',
    'PENDIENTE' => 'El responsable está revisando tu solicitud.',
    'APROBADA' => 'Tu solicitud fue aprobada. Consulta Mis clubes para verificar tu inscripción actual.',
    'RECHAZADA' => 'Tu solicitud no fue aceptada.',
    _ => 'Consulta el estado de tu solicitud.',
  };
}
