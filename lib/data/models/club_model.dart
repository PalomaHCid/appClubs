/// Club tal como lo devuelve `GET /api/clubs`.
class ClubModel {
  final String id;
  final String code;
  final String name;
  final String description;
  final String categoryId;
  final String category;

  /// Nombre completo del responsable, o `null` si el club no tiene uno.
  final String? manager;

  /// Alumnos inscritos.
  final int totalStudents;

  const ClubModel({
    required this.id,
    required this.code,
    required this.name,
    required this.description,
    required this.categoryId,
    required this.category,
    this.manager,
    this.totalStudents = 0,
  });

  factory ClubModel.fromApi(Map<String, dynamic> json) {
    final categoria = json['categoria'];
    final responsable = json['responsable'];

    String? manager;
    if (responsable is Map<String, dynamic>) {
      manager =
          [
                responsable['nombre'],
                responsable['apellidoPaterno'],
                responsable['apellidoMaterno'],
              ]
              .whereType<String>()
              .map((part) => part.trim())
              .where((part) => part.isNotEmpty)
              .join(' ');
    }

    return ClubModel(
      id: json['id'] as String? ?? '',
      code: json['codigo'] as String? ?? '',
      name: json['nombre'] as String? ?? '',
      description: json['descripcion'] as String? ?? '',
      categoryId: categoria is Map<String, dynamic>
          ? categoria['id'] as String? ?? ''
          : '',
      category: categoria is Map<String, dynamic>
          ? categoria['nombre'] as String? ?? ''
          : '',
      manager: manager == null || manager.isEmpty ? null : manager,
      totalStudents: (json['totalAlumnos'] as num?)?.toInt() ?? 0,
    );
  }
}
