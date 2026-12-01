import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/router/app_router.dart';
import '../../common/widgets/api_error_view.dart';
import '../../providers/auth_provider.dart';
import '../widgets/auth_form_card.dart';

/// Paso 3 de la recuperación: nueva contraseña (`POST /auth/restablecer`).
class NewPasswordScreen extends StatefulWidget {
  const NewPasswordScreen({super.key, required this.email, required this.code});

  final String email;
  final String code;

  @override
  State<NewPasswordScreen> createState() => _NewPasswordScreenState();
}

class _NewPasswordScreenState extends State<NewPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  /// Último error que devolvió la API.
  ApiException? _error;

  /// El error es del código (vencido, incorrecto o sin intentos) y no de
  /// la contraseña: hay que pedir un código nuevo.
  bool get _codeFailed =>
      _error != null &&
      !_error!.isConnectionError &&
      !_error!.details.any((detail) => detail.contains('passwordNueva'));

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    final error = await context.read<AuthProvider>().resetPassword(
      email: widget.email,
      code: widget.code,
      newPassword: _passwordController.text,
    );

    if (!mounted) return;

    if (error != null) {
      setState(() {
        _isLoading = false;
        _error = error;
      });
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Contraseña restablecida, inicia sesión con tu nueva contraseña.',
        ),
        backgroundColor: Colors.green,
      ),
    );
    context.go(AppRoutes.login);
  }

  Widget _visibilityToggle(bool obscure, VoidCallback onPressed) {
    return IconButton(
      icon: Icon(obscure ? Icons.visibility_off : Icons.visibility),
      onPressed: onPressed,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AuthFormCard(
      appBarTitle: 'Recuperar contraseña',
      icon: Icons.lock_reset,
      title: 'Nueva contraseña',
      subtitle:
          'Elige una contraseña de 8 a 72 caracteres para '
          '${widget.email}.',
      children: [
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: 'Nueva contraseña',
                  prefixIcon: const Icon(Icons.lock_outline),
                  border: const OutlineInputBorder(),
                  suffixIcon: _visibilityToggle(
                    _obscurePassword,
                    () => setState(() => _obscurePassword = !_obscurePassword),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Ingresa la nueva contraseña';
                  }
                  if (value.length < 8 || value.length > 72) {
                    return 'Debe tener entre 8 y 72 caracteres';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: _confirmPasswordController,
                obscureText: _obscureConfirmPassword,
                decoration: InputDecoration(
                  labelText: 'Confirmar contraseña',
                  prefixIcon: const Icon(Icons.lock_outline),
                  border: const OutlineInputBorder(),
                  suffixIcon: _visibilityToggle(
                    _obscureConfirmPassword,
                    () => setState(
                      () => _obscureConfirmPassword = !_obscureConfirmPassword,
                    ),
                  ),
                ),
                onFieldSubmitted: (_) => _submit(),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Confirma la contraseña';
                  }
                  if (value != _passwordController.text) {
                    return 'Las contraseñas no coinciden';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        if (_error != null) ...[
          ApiErrorView(error: _error!),
          const SizedBox(height: 16),
        ],
        AuthSubmitButton(
          label: 'Cambiar contraseña',
          isLoading: _isLoading,
          onPressed: _submit,
        ),
        if (_codeFailed) ...[
          const SizedBox(height: 12),
          // Regresa a la pantalla del correo para pedir otro código.
          TextButton(
            onPressed: () => context.pop(),
            child: const Text('Solicitar un código nuevo'),
          ),
        ],
      ],
    );
  }
}
