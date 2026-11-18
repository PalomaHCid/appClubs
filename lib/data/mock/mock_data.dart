import '../models/club_model.dart';
import '../models/user_model.dart';

/// Datos de ejemplo para trabajar el frontend sin backend.
///
/// Se pierden al reiniciar la app. Se eliminarán cuando la app se
/// conecte a Supabase.
abstract final class MockData {
  /// Cuenta de prueba disponible al iniciar la app.
  static const String demoEmail = 'demo@escom.mx';
  static const String demoPassword = 'demo1234';

  static const UserModel demoStudent = UserModel(
    uid: 'demo-student',
    fullName: 'Estudiante de Prueba',
    email: demoEmail,
    role: UserRole.estudiante,
  );

  static final List<ClubModel> clubs = [
    ClubModel(
      id: 'mini-robotica',
      name: 'Club de Mini-Robótica',
      category: 'Tecnológico',
      description:
          'Diseño, construcción y programación de robots pequeños para '
          'competencias.',
      requirements: const [
        'Ser alumno inscrito en ESCOM.',
        'Interés en electrónica y programación.',
      ],
      isOpen: true,
      statusConfirmed: true,
    ),
    ClubModel(
      id: 'algoritmia',
      name: 'Club de Algoritmia (ACM Student Chapter)',
      category: 'Académico',
      description:
          'Preparación para concursos de programación competitiva y '
          'estudio de algoritmos.',
      requirements: const [
        'Conocimientos básicos de programación.',
      ],
      isOpen: true,
      statusConfirmed: true,
    ),
    ClubModel(
      id: 'bio-robotica',
      name: 'Club de Bio-Robótica',
      category: 'Tecnológico',
      description:
          'Proyectos de robótica inspirados en sistemas biológicos.',
      statusConfirmed: true,
    ),
    ClubModel(
      id: 'dsc-escom',
      name: 'Developer Student Club ESCOM-IPN',
      category: 'Tecnológico',
      description:
          'Comunidad de desarrollo de software, talleres y proyectos con '
          'tecnologías actuales.',
    ),
    ClubModel(
      id: 'seguridad-hacking',
      name: 'Club de Seguridad y Hacking Ético',
      category: 'Tecnológico',
      description:
          'Aprendizaje de seguridad informática, CTFs y buenas prácticas '
          'de ciberseguridad.',
    ),
    ClubModel(
      id: 'ciencia-datos',
      name: 'Club de Ciencia de Datos (We Are Tukey)',
      category: 'Académico',
      description:
          'Análisis de datos, estadística y aprendizaje automático '
          'aplicados a proyectos reales.',
    ),
  ];
}
