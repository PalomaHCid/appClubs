/// Roles disponibles para un usuario.
///
/// [apiValue] es el texto que usa la API (`usuario.rol`).
enum UserRole {
  estudiante('Estudiante', 'ESTUDIANTE'),
  responsable('Responsable de club', 'RESPONSABLE'),
  admin('Administrador', 'ADMIN');

  const UserRole(this.label, this.apiValue);

  final String label;
  final String apiValue;

  static UserRole fromApi(String? value) {
    return UserRole.values.firstWhere(
      (role) => role.apiValue == value,
      orElse: () => UserRole.estudiante,
    );
  }
}

class UserModel {
  final String uid;
  final String fullName;
  final String email;
  final UserRole role;
  final String? clubId;
  final String? avatarUrl;
  final String firstName, lastName, secondLastName, institutionalEmail;
  final DateTime? birthDate;

  const UserModel({
    required this.uid,
    required this.fullName,
    required this.email,
    required this.role,
    this.clubId,
    this.avatarUrl,
    this.firstName = "",
    this.lastName = "",
    this.secondLastName = "",
    this.institutionalEmail = "",
    this.birthDate,
  });

  /// Construye el usuario a partir del objeto `usuario` de la API
  /// (login y `/auth/me`).
  factory UserModel.fromApi(Map<String, dynamic> json) {
    final fullName =
        [json['nombre'], json['apellidoPaterno'], json['apellidoMaterno']]
            .whereType<String>()
            .map((part) => part.trim())
            .where((part) => part.isNotEmpty)
            .join(' ');

    final club = json['club'];

    return UserModel(
      firstName: json['nombre'] as String? ?? '',
      lastName: json['apellidoPaterno'] as String? ?? '',
      secondLastName: json['apellidoMaterno'] as String? ?? '',
      institutionalEmail: json['correoInstitucional'] as String? ?? '',
      birthDate: DateTime.tryParse(json['fechaNacimiento']?.toString() ?? ''),
      avatarUrl: json['avatarUrl'] as String?,
      uid: json['id'] as String? ?? '',
      fullName: fullName,
      email: json['correoPersonal'] as String? ?? '',
      role: UserRole.fromApi(json['rol'] as String?),
      clubId: club is Map<String, dynamic> ? club['id'] as String? : null,
    );
  }

  bool get isStudent => role == UserRole.estudiante;

  bool get isClubManager => role == UserRole.responsable;

  bool get isAdmin => role == UserRole.admin;
}
