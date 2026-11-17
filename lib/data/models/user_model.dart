/// Roles disponibles para un usuario.
///
/// [value] es el texto que se guarda en Firestore; no debe cambiarse
/// porque las reglas de seguridad dependen de él.
enum UserRole {
  estudiante('estudiante', 'Estudiante'),
  responsable('responsable', 'Responsable de club');

  const UserRole(this.value, this.label);

  final String value;
  final String label;

  static UserRole fromValue(String? value) {
    return UserRole.values.firstWhere(
      (role) => role.value == value,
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
}
