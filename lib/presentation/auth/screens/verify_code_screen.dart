import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/router/app_router.dart';
import '../../common/widgets/api_error_view.dart';
import '../../providers/auth_provider.dart';
import '../password_reset_args.dart';
import '../widgets/auth_form_card.dart';

/// Paso 2 de la recuperación: el usuario escribe el código de 6 dígitos
/// que recibió por correo (`POST /auth/recuperar/verificar`).
class VerifyCodeScreen extends StatefulWidget {
  const VerifyCodeScreen({super.key, required this.email});

  final String email;

  @override
  State<VerifyCodeScreen> createState() => _VerifyCodeScreenState();
}

class _VerifyCodeScreenState extends State<VerifyCodeScreen> {
  static final _codeRegExp = RegExp(r'^\d{6}$');

  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();

  bool _isLoading = false;
  bool _isResending = false;

  /// Último error que devolvió la API.
  ApiException? _error;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    final code = _codeController.text.trim();
    final error = await context.read<AuthProvider>().verifyResetCode(
      email: widget.email,
      code: code,
    );

    if (!mounted) return;

    setState(() {
      _isLoading = false;
      _error = error;
    });

    if (error != null) return;

    // Código válido: se reemplaza esta pantalla para que "atrás" desde la
    // nueva contraseña regrese a pedir el correo, no a este código.
    context.pushReplacement(
      AppRoutes.recoveryNewPassword,
      extra: PasswordResetArgs(email: widget.email, code: code),
    );
  }

  Future<void> _resend() async {
    setState(() {
      _isResending = true;
      _error = null;
    });

    final error = await context.read<AuthProvider>().requestPasswordReset(
      widget.email,
    );

    if (!mounted) return;

    setState(() {
      _isResending = false;
      _error = error;
    });

    if (error == null) {
      _codeController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Te enviamos un código nuevo. Si lo pediste hace menos de un '
            'minuto, usa el que ya tienes.',
          ),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthFormCard(
      appBarTitle: 'Recuperar contraseña',
      icon: Icons.mark_email_read_outlined,
      title: 'Ingresa el código',
      subtitle:
          'Escribe el código de 6 dígitos que enviamos a '
          '${widget.email}. Vence en 15 minutos.',
      children: [
        Form(
          key: _formKey,
          child: TextFormField(
            controller: _codeController,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            maxLength: 6,
            autofocus: true,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: const TextStyle(fontSize: 22, letterSpacing: 8),
            decoration: const InputDecoration(
              labelText: 'Código',
              counterText: '',
              border: OutlineInputBorder(),
            ),
            onFieldSubmitted: (_) => _verify(),
            validator: (value) {
              final text = value?.trim() ?? '';
              if (text.isEmpty) return 'Ingresa el código';
              if (!_codeRegExp.hasMatch(text)) {
                return 'El código debe tener 6 dígitos';
              }
              return null;
            },
          ),
        ),
        const SizedBox(height: 24),
        if (_error != null) ...[
          ApiErrorView(error: _error!),
          const SizedBox(height: 16),
        ],
        AuthSubmitButton(
          label: 'Verificar código',
          isLoading: _isLoading,
          onPressed: _verify,
        ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: _isLoading || _isResending ? null : _resend,
          child: Text(
            _isResending
                ? 'Enviando código...'
                : '¿No te llegó? Reenviar código',
          ),
        ),
      ],
    );
  }
}
