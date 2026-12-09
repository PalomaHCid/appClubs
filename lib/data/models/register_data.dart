/// Datos del formulario de registro de alumnos (`POST /auth/registro`).
class RegisterData {
  const RegisterData({
    required this.firstName,
    required this.lastName,
    this.secondLastName,
    required this.birthDate,
    required this.personalEmail,
    this.institutionalEmail,
    required this.boleta,
    required this.password,
  });

  final String firstName;
  final String lastName;
  final String? secondLastName;
  final DateTime birthDate;
  final String personalEmail;
  final String? institutionalEmail;
  final String boleta;
  final String password;

  Map<String, dynamic> toApi() {
    String? optional(String? value) {
      final trimmed = value?.trim();
      return trimmed == null || trimmed.isEmpty ? null : trimmed;
    }

    final date =
        '${birthDate.year.toString().padLeft(4, '0')}-'
        '${birthDate.month.toString().padLeft(2, '0')}-'
        '${birthDate.day.toString().padLeft(2, '0')}';

    return {
      'nombre': firstName.trim(),
      'apellidoPaterno': lastName.trim(),
      if (optional(secondLastName) != null)
        'apellidoMaterno': optional(secondLastName),
      'fechaNacimiento': date,
      'correoPersonal': personalEmail.trim(),
      if (optional(institutionalEmail) != null)
        'correoInstitucional': optional(institutionalEmail),
      'boleta': boleta.trim(),
      'password': password,
    };
  }
}
