import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_exception.dart';
import '../../../data/models/register_data.dart';
import '../../common/widgets/api_error_view.dart';
import '../../providers/auth_provider.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  static final _emailRegExp = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final _boletaRegExp = RegExp(r'^\d{10}$');

  final _formKey = GlobalKey<FormState>();

  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _secondLastNameController = TextEditingController();
  final _birthDateController = TextEditingController();
  final _boletaController = TextEditingController();
  final _emailController = TextEditingController();
  final _institutionalEmailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  DateTime? _birthDate;
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  /// Último error que devolvió la API al registrar.
  ApiException? _error;

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _secondLastNameController.dispose();
    _birthDateController.dispose();
    _boletaController.dispose();
    _emailController.dispose();
    _institutionalEmailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(now.year - 20),
      firstDate: DateTime(1900),
      lastDate: now,
      helpText: 'Fecha de nacimiento',
    );

    if (picked == null) return;

    setState(() {
      _birthDate = picked;
      _birthDateController.text = '${picked.day.toString().padLeft(2, '0')}/'
          '${picked.month.toString().padLeft(2, '0')}/${picked.year}';
    });
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    // Se obtienen antes del await: si el registro y el login funcionan,
    // el router cambia de pantalla y este widget deja de estar montado.
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);

    final result = await context.read<AuthProvider>().registerStudent(
          RegisterData(
            firstName: _firstNameController.text,
            lastName: _lastNameController.text,
            secondLastName: _secondLastNameController.text,
            birthDate: _birthDate!,
            personalEmail: _emailController.text,
            institutionalEmail: _institutionalEmailController.text,
            boleta: _boletaController.text,
            password: _passwordController.text,
          ),
        );

    if (result.accountCreated) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('¡Cuenta creada correctamente!'),
          backgroundColor: Colors.green,
        ),
      );
    }

    // Cuenta creada pero sin sesión: se manda al login para reintentar.
    if (result.accountCreated && !result.isSuccess) {
      router.pop();
      return;
    }

    // Si todo salió bien, el router redirige al catálogo automáticamente.
    if (mounted) {
      setState(() {
        _isLoading = false;
        _error = result.error;
      });
    }
  }

  String? _required(String? value, String message) {
    if (value == null || value.trim().isEmpty) return message;
    return null;
  }

  String? _optionalEmail(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    if (!_emailRegExp.hasMatch(text)) return 'Ingresa un correo válido';
    if (text.toLowerCase() == _emailController.text.trim().toLowerCase()) {
      return 'Debe ser distinto del correo personal';
    }
    return null;
  }

  InputDecoration _decoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      border: const OutlineInputBorder(),
    );
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF3949AB);
    const gap = SizedBox(height: 18);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FC),
      appBar: AppBar(
        title: const Text('Crear cuenta'),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: Card(
              color: Colors.white,
              elevation: 3,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(
                        Icons.person_add_alt_1,
                        size: 55,
                        color: primaryColor,
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Únete a nuestra comunidad',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 28),
                      TextFormField(
                        controller: _firstNameController,
                        textCapitalization: TextCapitalization.words,
                        decoration:
                            _decoration('Nombre(s)', Icons.person_outline),
                        validator: (value) =>
                            _required(value, 'Ingresa tu nombre'),
                      ),
                      gap,
                      TextFormField(
                        controller: _lastNameController,
                        textCapitalization: TextCapitalization.words,
                        decoration: _decoration(
                          'Apellido paterno',
                          Icons.person_outline,
                        ),
                        validator: (value) =>
                            _required(value, 'Ingresa tu apellido paterno'),
                      ),
                      gap,
                      TextFormField(
                        controller: _secondLastNameController,
                        textCapitalization: TextCapitalization.words,
                        decoration: _decoration(
                          'Apellido materno (opcional)',
                          Icons.person_outline,
                        ),
                      ),
                      gap,
                      TextFormField(
                        controller: _birthDateController,
                        readOnly: true,
                        onTap: _pickBirthDate,
                        decoration: _decoration(
                          'Fecha de nacimiento',
                          Icons.cake_outlined,
                        ),
                        validator: (_) => _birthDate == null
                            ? 'Selecciona tu fecha de nacimiento'
                            : null,
                      ),
                      gap,
                      TextFormField(
                        controller: _boletaController,
                        keyboardType: TextInputType.number,
                        maxLength: 10,
                        decoration: _decoration(
                          'Número de boleta',
                          Icons.badge_outlined,
                        ).copyWith(counterText: ''),
                        validator: (value) {
                          final text = value?.trim() ?? '';
                          if (text.isEmpty) return 'Ingresa tu boleta';
                          if (!_boletaRegExp.hasMatch(text)) {
                            return 'La boleta debe tener 10 dígitos';
                          }
                          return null;
                        },
                      ),
                      gap,
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: _decoration(
                          'Correo personal',
                          Icons.email_outlined,
                        ),
                        validator: (value) {
                          final text = value?.trim() ?? '';
                          if (text.isEmpty) {
                            return 'Ingresa tu correo personal';
                          }
                          if (!_emailRegExp.hasMatch(text)) {
                            return 'Ingresa un correo válido';
                          }
                          return null;
                        },
                      ),
                      gap,
                      TextFormField(
                        controller: _institutionalEmailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: _decoration(
                          'Correo institucional (opcional)',
                          Icons.school_outlined,
                        ),
                        validator: _optionalEmail,
                      ),
                      gap,
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        decoration: _decoration(
                          'Contraseña',
                          Icons.lock_outline,
                        ).copyWith(
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                            ),
                            onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Ingresa una contraseña';
                          }
                          if (value.length < 8 || value.length > 72) {
                            return 'Debe tener entre 8 y 72 caracteres';
                          }
                          return null;
                        },
                      ),
                      gap,
                      TextFormField(
                        controller: _confirmPasswordController,
                        obscureText: _obscureConfirmPassword,
                        decoration: _decoration(
                          'Confirmar contraseña',
                          Icons.lock_outline,
                        ).copyWith(
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscureConfirmPassword
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                            ),
                            onPressed: () => setState(
                              () => _obscureConfirmPassword =
                                  !_obscureConfirmPassword,
                            ),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Confirma tu contraseña';
                          }
                          if (value != _passwordController.text) {
                            return 'Las contraseñas no coinciden';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 26),
                      if (_error != null) ...[
                        ApiErrorView(error: _error!),
                        const SizedBox(height: 16),
                      ],
                      SizedBox(
                        height: 50,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _register,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryColor,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: _isLoading
                              ? const CircularProgressIndicator(
                                  color: Colors.white,
                                )
                              : const Text(
                                  'Crear cuenta',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Al registrarte, tu cuenta tendrá el rol de estudiante.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
