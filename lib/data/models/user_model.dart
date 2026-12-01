/// Roles disponibles para un usuario.
///
/// [value] es el texto que se guarda en Firestore; no debe cambiarse
/// porque las reglas de seguridad dependen de él.
/// [apiValue] es el texto que usa la API (`usuario.rol`).
enum UserRole {
  estudiante('estudiante', 'Estudiante', 'ESTUDIANTE'),
  responsable('responsable', 'Responsable de club', 'RESPONSABLE'),
  admin('admin', 'Administrador', 'ADMIN');

  const UserRole(this.value, this.label, this.apiValue);

  final String value;
  final String label;
  final String apiValue;

  static UserRole fromValue(String? value) {
    return UserRole.values.firstWhere(
      (role) => role.value == value,
      orElse: () => UserRole.estudiante,
    );
  }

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

  const UserModel({
    required this.uid,
    required this.fullName,
    required this.email,
    required this.role,
    this.clubId,
  });

  factory UserModel.fromMap(
    String uid,
    Map<String, dynamic> data,
  ) {
    return UserModel(
      uid: uid,
      fullName: data['fullName'] ?? '',
      email: data['email'] ?? '',
      role: UserRole.fromValue(data['role'] as String?),
      clubId: data['clubId'],
    );
  }

  /// Construye el usuario a partir del objeto `usuario` de la API
  /// (login y `/auth/me`).
  factory UserModel.fromApi(Map<String, dynamic> json) {
    final fullName = [
      json['nombre'],
      json['apellidoPaterno'],
      json['apellidoMaterno'],
    ]
        .whereType<String>()
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .join(' ');

    final club = json['club'];

    return UserModel(
      uid: json['id'] as String? ?? '',
      fullName: fullName,
      email: json['correoPersonal'] as String? ?? '',
      role: UserRole.fromApi(json['rol'] as String?),
      clubId: club is Map<String, dynamic> ? club['id'] as String? : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'fullName': fullName,
      'email': email,
      'role': role.value,
      if (clubId != null) 'clubId': clubId,
    };
  }

  bool get isStudent => role == UserRole.estudiante;

  bool get isClubManager => role == UserRole.responsable;

  bool get isAdmin => role == UserRole.admin;
}
