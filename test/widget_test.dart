import 'package:flutter_test/flutter_test.dart';
import 'package:app_clubs/data/models/club_model.dart';

void main() {
  group('ClubHub - Modelo de clubes', () {
    test('Convierte correctamente los datos de la API', () {
      final club = ClubModel.fromApi({
        'id': 'club-001',
        'codigo': 'ALG',
        'nombre': 'Club de Algoritmia',
        'descripcion': 'Club de programación',
        'categoria': {'id': 'cat-001', 'nombre': 'Académico'},
        'responsable': {
          'nombre': 'Carlos',
          'apellidoPaterno': 'Mendoza',
          'apellidoMaterno': 'García',
        },
        'totalAlumnos': 10,
      });

      expect(club.id, 'club-001');
      expect(club.code, 'ALG');
      expect(club.name, 'Club de Algoritmia');
      expect(club.description, 'Club de programación');
      expect(club.categoryId, 'cat-001');
      expect(club.category, 'Académico');
      expect(club.manager, 'Carlos Mendoza García');
      expect(club.totalStudents, 10);
    });

    test('Admite clubes sin responsable asignado', () {
      final club = ClubModel.fromApi({
        'id': 'club-002',
        'codigo': 'ROB',
        'nombre': 'Club de Robótica',
        'responsable': null,
        'totalAlumnos': 0,
      });

      expect(club.manager, isNull);
      expect(club.totalStudents, 0);
    });

    test('Utiliza valores predeterminados en campos opcionales', () {
      final club = ClubModel.fromApi({
        'id': 'club-003',
        'nombre': 'Club de prueba',
      });

      expect(club.code, isEmpty);
      expect(club.description, isEmpty);
      expect(club.categoryId, isEmpty);
      expect(club.category, isEmpty);
      expect(club.manager, isNull);
      expect(club.totalStudents, 0);
    });
  });
}
