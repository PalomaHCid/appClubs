
import 'club_model.dart';

/// Representa un club al que pertenece
/// el estudiante autenticado.
///
/// API: GET /usuarios/me/clubs
class MyClubModel {
  final ClubModel club;

  /// Fecha real de inscripción.
  final DateTime? enrollmentDate;

  /// Número de anuncios vigentes.
  final int activeAnnouncements;

  /// Rol de quien realizó la inscripción.
  final String enrolledBy;

  const MyClubModel({
    required this.club,
    required this.enrollmentDate,
    required this.activeAnnouncements,
    required this.enrolledBy,
  });

  // ==========================================================
  // CONVERSIÓN DE LA RESPUESTA DE LA API
  // ==========================================================

  factory MyClubModel.fromApi(
    Map<String, dynamic> json,
  ) {
    final rawDate = json['fechaInscripcion'];

    return MyClubModel(
      club: ClubModel.fromApi(json),

      enrollmentDate: rawDate is String
          ? DateTime.tryParse(rawDate)
          : null,

      activeAnnouncements:
          (json['anunciosVigentes'] as num?)?.toInt() ?? 0,

      enrolledBy: json['agregadoPor'] as String? ?? '',
    );
  }

  // ==========================================================
  // ACCESOS DIRECTOS A LOS DATOS DEL CLUB
  // ==========================================================

  String get id => club.id;

  String get name => club.name;

  String get code => club.code;

  String get category => club.category;

  String get description => club.description;

  int get totalStudents => club.totalStudents;

  String? get manager => club.manager;

  // ==========================================================
  // INFORMACIÓN DE LA INSCRIPCIÓN
  // ==========================================================

  String get enrolledByLabel {
    switch (enrolledBy) {
      case 'ESTUDIANTE':
        return 'Inscripción personal';

      case 'RESPONSABLE':
        return 'Inscrito por el responsable';

      case 'ADMIN':
        return 'Inscrito por un administrador';

      default:
        return 'Origen no disponible';
    }
  }

  String get formattedEnrollmentDate {
    final date = enrollmentDate?.toLocal();

    if (date == null) {
      return 'Fecha no disponible';
    }

    final day = date.day.toString().padLeft(2, '0');

    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  String get announcementsLabel {
    if (activeAnnouncements == 1) {
      return '1 anuncio vigente';
    }

    return '$activeAnnouncements anuncios vigentes';
  }
}
