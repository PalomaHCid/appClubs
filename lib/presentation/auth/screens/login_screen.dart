
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/router/app_router.dart';
import '../../common/widgets/api_error_view.dart';
import '../../providers/auth_provider.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;

  ApiException? _error;

  // Identidad visual de ClubHub.
  static const Color _primary = Color(0xFF3466EF);
  static const Color _indigo = Color(0xFF4345D8);
  static const Color _dark = Color(0xFF14192F);
  static const Color _muted = Color(0xFF737E96);
  static const Color _field = Color(0xFFF5F7FC);
  static const Color _border = Color(0xFFE2E7F1);

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // Conservamos la integración original con AuthProvider.
  Future<void> _login() async {
    if (_isLoading) return;
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();

    setState(() {
      _isLoading = true;
      _error = null;
    });

    final error = await context.read<AuthProvider>().login(
          email: _emailController.text,
          password: _passwordController.text,
        );

    // GoRouter realiza la redirección automáticamente.
    if (mounted) {
      setState(() {
        _isLoading = false;
        _error = error;
      });
    }
  }

  // Estilo reutilizable para los campos del formulario.
  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        color: Color(0xFF929CB1),
        fontSize: 14,
      ),
      prefixIcon: Icon(
        icon,
        color: const Color(0xFF64769F),
        size: 22,
      ),
      suffixIcon: suffix,
      filled: true,
      fillColor: _field,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 19,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: _border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(
          color: _primary,
          width: 1.6,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(
          color: Color(0xFFE05260),
        ),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(
          color: Color(0xFFE05260),
          width: 1.5,
        ),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: _border),
      ),
    );
  }

  // Etiqueta situada encima de cada campo.
  Widget _fieldLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9, left: 2),
      child: Text(
        text,
        style: const TextStyle(
          color: _dark,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  // Encabezado decorativo de ClubHub.
  Widget _buildHeader() {
    return SizedBox(
      height: 245,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const CustomPaint(
            painter: _LoginBackgroundPainter(),
          ),

          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Logotipo principal.
                Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFF6395FF),
                        _primary,
                        _indigo,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(27),
                    boxShadow: [
                      BoxShadow(
                        color: _primary.withValues(alpha: 0.30),
                        blurRadius: 25,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.groups_rounded,
                    color: Colors.white,
                    size: 49,
                  ),
                ),

                const SizedBox(height: 20),

                const Text.rich(
                  TextSpan(
                    style: TextStyle(
                      fontSize: 37,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -1.7,
                      color: _dark,
                    ),
                    children: [
                      TextSpan(text: 'club'),
                      TextSpan(
                        text: 'hub.',
                        style: TextStyle(color: _primary),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 7),

                const Text(
                  'TU COMUNIDAD UNIVERSITARIA',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10,
                    letterSpacing: 2.2,
                    fontWeight: FontWeight.w600,
                    color: _muted,
                  ),
                ),

                const SizedBox(height: 16),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Botón principal con degradado.
  Widget _buildLoginButton() {
    return Container(
      height: 58,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: _isLoading
              ? [
                  _primary.withValues(alpha: 0.55),
                  _indigo.withValues(alpha: 0.55),
                ]
              : const [
                  Color(0xFF427DFA),
                  _indigo,
                ],
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: _primary.withValues(alpha: 0.25),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: _isLoading ? null : _login,
          child: Center(
            child: _isLoading
                ? const SizedBox(
                    height: 24,
                    width: 24,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2.5,
                    ),
                  )
                : Stack(
                    alignment: Alignment.center,
                    children: [
                      const Center(
                        child: Text(
                          'Iniciar sesión',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                      Positioned(
                        right: 12,
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(
                              alpha: 0.17,
                            ),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.arrow_forward_rounded,
                            size: 20,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  // Formulario de inicio de sesión.
  Widget _buildForm() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(27, 29, 27, 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(34),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF253A75)
                .withValues(alpha: 0.06),
            blurRadius: 30,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              '¡Hola de nuevo!',
              style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w800,
                letterSpacing: -1.0,
                color: _dark,
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'Tu próxima gran experiencia comienza aquí.',
              style: TextStyle(
                color: _muted,
                fontSize: 14,
                height: 1.5,
              ),
            ),

            const SizedBox(height: 30),

            // Correo electrónico.
            _fieldLabel('Correo electrónico'),

            TextFormField(
              controller: _emailController,
              enabled: !_isLoading,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              style: const TextStyle(
                color: _dark,
                fontSize: 15,
              ),
              decoration: _inputDecoration(
                hint: 'Ingresa tu correo',
                icon: Icons.mail_outline_rounded,
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Ingresa tu correo electrónico';
                }

                if (!RegExp(
                  r'^[^@]+@[^@]+\.[^@]+$',
                ).hasMatch(value.trim())) {
                  return 'Ingresa un correo válido';
                }

                return null;
              },
            ),

            const SizedBox(height: 20),

            // Contraseña.
            _fieldLabel('Contraseña'),

            TextFormField(
              controller: _passwordController,
              enabled: !_isLoading,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.done,
              autocorrect: false,
              enableSuggestions: false,
              onFieldSubmitted: (_) => _login(),
              style: const TextStyle(
                color: _dark,
                fontSize: 15,
              ),
              decoration: _inputDecoration(
                hint: 'Ingresa tu contraseña',
                icon: Icons.lock_outline_rounded,
                suffix: IconButton(
                  tooltip: _obscurePassword
                      ? 'Mostrar contraseña'
                      : 'Ocultar contraseña',
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: const Color(0xFF8290AC),
                    size: 21,
                  ),
                  onPressed: () {
                    setState(() {
                      _obscurePassword = !_obscurePassword;
                    });
                  },
                ),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Ingresa tu contraseña';
                }

                return null;
              },
            ),

            const SizedBox(height: 5),

            // Conservamos la ruta original de recuperación.
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _isLoading
                    ? null
                    : () => context.push(AppRoutes.recovery),
                style: TextButton.styleFrom(
                  foregroundColor: _primary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 0,
                    vertical: 8,
                  ),
                ),
                child: const Text(
                  '¿Olvidaste tu contraseña?',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 15),

            // Conservamos el manejo de errores de la API.
            if (_error != null) ...[
              ApiErrorView(error: _error!),
              const SizedBox(height: 16),
            ],

            _buildLoginButton(),

            const SizedBox(height: 24),

            // Conservamos la ruta original de registro.
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text(
                  '¿Aún no tienes cuenta?',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 13,
                  ),
                ),
                TextButton(
                  onPressed: _isLoading
                      ? null
                      : () => context.push(AppRoutes.register),
                  style: TextButton.styleFrom(
                    foregroundColor: _primary,
                  ),
                  child: const Text(
                    'Regístrate',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            const Divider(
              color: Color(0xFFEBEDF5),
              thickness: 1,
            ),

            const SizedBox(height: 17),

            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.school_outlined,
                  size: 19,
                  color: Color(0xFF8994B0),
                ),
                SizedBox(width: 9),
                Text(
                  'ESCOM · IPN',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.5,
                    color: Color(0xFF8994B0),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: const Color(0xFFE8EEFF),
        body: SafeArea(
          bottom: false,
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: 480,
                      minHeight: constraints.maxHeight,
                    ),
                    child: Stack(
                      children: [
                        const Positioned.fill(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Color(0xFFE8EEFF),
                                  Color(0xFFF0E9FF),
                                  Color(0xFFDDE7FF),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Column(
                          children: [
                            _buildHeader(),
                            _buildForm(),
                            const SizedBox(height: 12),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

// formas abstractas del encabezado.
// No requiere imágenes ni paquetes externos.
class _LoginBackgroundPainter extends CustomPainter {
  const _LoginBackgroundPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Forma superior izquierda.
    final leftShape = Path()
      ..moveTo(0, 0)
      ..lineTo(w * 0.46, 0)
      ..cubicTo(
        w * 0.56, h * 0.22,
        w * 0.35, h * 0.32,
        w * 0.20, h * 0.27,
      )
      ..cubicTo(
        w * 0.04, h * 0.22,
        w * 0.14, h * 0.58,
        0, h * 0.60,
      )
      ..close();

    canvas.drawPath(
      leftShape,
      Paint()
        ..shader = const LinearGradient(
          colors: [
            Color(0xFFACC7FF),
            Color(0xFFCDD9FF),
          ],
        ).createShader(
          Rect.fromLTWH(0, 0, w, h),
        ),
    );

    // Forma superior derecha.
    final rightShape = Path()
      ..moveTo(w * 0.76, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h * 0.63)
      ..cubicTo(
        w * 0.87, h * 0.65,
        w * 0.80, h * 0.51,
        w * 0.85, h * 0.35,
      )
      ..cubicTo(
        w * 0.90, h * 0.17,
        w * 0.70, h * 0.23,
        w * 0.76, 0,
      )
      ..close();

    canvas.drawPath(
      rightShape,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF83A7FF),
            Color(0xFF5558E6),
          ],
        ).createShader(
          Rect.fromLTWH(0, 0, w, h),
        ),
    );

    // Círculo decorativo translúcido.
    canvas.drawCircle(
      Offset(w, h * 0.88),
      66,
      Paint()
        ..color = const Color(0xFFC2D5FF)
            .withValues(alpha: 0.65),
    );

    // Líneas onduladas decorativas.
    final linePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9;

    for (int i = 0; i < 10; i++) {
      final y = h * 0.76 + i * 5;

      final wave = Path()
        ..moveTo(0, y)
        ..cubicTo(
          w * 0.30, y + 55,
          w * 0.60, y - 55,
          w, y + 15,
        );

      canvas.drawPath(wave, linePaint);
    }

    // Pequeños detalles de luz.
    canvas.drawCircle(
      Offset(w * 0.17, h * 0.40),
      5,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.7),
    );

    canvas.drawCircle(
      Offset(w * 0.78, h * 0.72),
      3,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.8),
    );
  }

  @override
  bool shouldRepaint(
    covariant _LoginBackgroundPainter oldDelegate,
  ) {
    return false;
  }
}
