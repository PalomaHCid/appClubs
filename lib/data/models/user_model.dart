
class UserModel {
  final String uid;
  final String fullName;
  final String email;
  final String role;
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
      role: data['role'] ?? 'estudiante',
      clubId: data['clubId'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'fullName': fullName,
      'email': email,
      'role': role,
      if (clubId != null) 'clubId': clubId,
    };
  }

  bool get isStudent => role == 'estudiante';

  bool get isClubManager => role == 'responsable';
}
