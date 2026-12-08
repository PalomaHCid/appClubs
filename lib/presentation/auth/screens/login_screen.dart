
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/router/app_router.dart';
import '../../common/widgets/api_error_view.dart';
import '../../providers/auth_provider.dart';

// CLUBHUB — CAMPUS EDITION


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

  // IDENTIDAD VISUAL
  // 

  static const Color _blue = Color(0xFF193CC6);
  static const Color _cream = Color(0xFFFFF1CF);
  static const Color _paper = Color(0xFFFFFDF6);
  static const Color _ink = Color(0xFF17213B);
  static const Color _muted = Color(0xFF62636C);
  static const Color _border = Color(0xFFCCCBC2);
  static const Color _errorColor = Color(0xFFBD3434);

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // 
  // AUTENTICACIÓN
  // 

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

    // GoRouter realiza la redirección automáticamente
    // cuando el inicio de sesión es exitoso.

    if (mounted) {
      setState(() {
        _isLoading = false;
        _error = error;
      });
    }
  }

  // 
  // ESTILO DE LOS CAMPOS
  // 

  InputDecoration _decoration({
    required String hint,
    required IconData icon,
    Widget? suffix,
  }) {
    final normalBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(11),
      borderSide: const BorderSide(
        color: _border,
        width: 1,
      ),
    );

    return InputDecoration(
      hintText: hint,

      hintStyle: const TextStyle(
        color: _muted,
        fontSize: 14,
        fontWeight: FontWeight.w400,
      ),

      prefixIcon: Icon(
        icon,
        color: _blue,
        size: 21,
      ),

      suffixIcon: suffix,

      filled: true,
      fillColor: _paper,

      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 18,
      ),

      border: normalBorder,
      enabledBorder: normalBorder,
      disabledBorder: normalBorder,

      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(
          color: _blue,
          width: 1.6,
        ),
      ),

      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(
          color: _errorColor,
        ),
      ),

      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(
          color: _errorColor,
          width: 1.5,
        ),
      ),

      errorMaxLines: 2,
    );
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          color: _ink,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  // 
  // ENCABEZADO CAMPUS EDITION
  // 

  Widget _buildHeader(double height) {
    return SizedBox(
      height: height,
      width: double.infinity,

      child: ClipRect(
        child: Stack(
          fit: StackFit.expand,

          children: [
            // Patrón universitario.
            const CustomPaint(
              painter: _CampusPatternPainter(),
            ),

            // Logotipo central.
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                ),

                child: SizedBox(
                  width: double.infinity,
                  height: height * 0.47,

                  child: const FittedBox(
                    fit: BoxFit.scaleDown,

                    child: Column(
                      mainAxisSize: MainAxisSize.min,

                      children: [
                        Text(
                          'clubhub.',
                          maxLines: 1,

                          style: TextStyle(
                            color: _cream,
                            fontSize: 76,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -5,
                            height: 1,
                          ),
                        ),

                        SizedBox(height: 17),

                        Text(
                          'CAMPUS COMMUNITY',
                          textAlign: TextAlign.center,

                          style: TextStyle(
                            color: _cream,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 3.5,
                          ),
                        ),

                        SizedBox(height: 14),

                        Text(
                          'ESCOM — IPN',

                          style: TextStyle(
                            color: _cream,
                            fontSize: 13,
                            fontWeight: FontWeight.w400,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 
  // BOTÓN DE INICIO DE SESIÓN
  // 

  Widget _buildLoginButton() {
    return SizedBox(
      width: double.infinity,
      height: 57,

      child: ElevatedButton(
        onPressed: _isLoading ? null : _login,

        style: ElevatedButton.styleFrom(
          backgroundColor: _blue,
          foregroundColor: _cream,

          disabledBackgroundColor:
              _blue.withValues(alpha: 0.55),

          disabledForegroundColor: _cream,

          elevation: 0,
          shadowColor: Colors.transparent,

          padding: const EdgeInsets.symmetric(
            horizontal: 20,
          ),

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
          ),
        ),

        child: _isLoading
            ? const SizedBox(
                width: 23,
                height: 23,

                child: CircularProgressIndicator(
                  color: _cream,
                  strokeWidth: 2.5,
                ),
              )

            : const Row(
                children: [
                  Expanded(
                    child: Text(
                      'Iniciar sesión',

                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.1,
                      ),
                    ),
                  ),

                  Icon(
                    Icons.north_east_rounded,
                    size: 23,
                  ),
                ],
              ),
      ),
    );
  }

  // 
  // FORMULARIO
  // 

  Widget _buildForm() {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.fromLTRB(
        25,
        27,
        25,
        23,
      ),

      decoration: const BoxDecoration(
        color: _paper,

        borderRadius: BorderRadius.vertical(
          top: Radius.circular(30),
        ),
      ),

      child: Form(
        key: _formKey,

        autovalidateMode:
            AutovalidateMode.onUserInteraction,

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,

          children: [
            // ------------------------------------------------
            // BIENVENIDA
            // ------------------------------------------------

            const Text(
              'TU ESPACIO. TU COMUNIDAD.',

              style: TextStyle(
                color: _blue,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.7,
              ),
            ),

            const SizedBox(height: 17),

            const Text(
              'Qué gusto verte.',

              style: TextStyle(
                color: _ink,
                fontSize: 32,
                fontWeight: FontWeight.w800,
                letterSpacing: -1.3,
                height: 1.15,
              ),
            ),

            const SizedBox(height: 12),

            const Text(
              'Vuelve a conectar con lo que te apasiona.',

              style: TextStyle(
                color: _muted,
                fontSize: 14,
                height: 1.5,
              ),
            ),

            const SizedBox(height: 25),

            // ------------------------------------------------
            // CORREO PERSONAL
            // ------------------------------------------------

            _label('Correo personal'),

            TextFormField(
              controller: _emailController,

              enabled: !_isLoading,

              keyboardType: TextInputType.emailAddress,

              textInputAction: TextInputAction.next,

              autocorrect: false,
              enableSuggestions: false,

              style: const TextStyle(
                color: _ink,
                fontSize: 15,
              ),

              decoration: _decoration(
                hint: 'Ingresa tu correo',
                icon: Icons.mail_outline_rounded,
              ),

              validator: (value) {
                if (value == null ||
                    value.trim().isEmpty) {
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

            const SizedBox(height: 19),

            // ------------------------------------------------
            // CONTRASEÑA
            // ------------------------------------------------

            _label('Contraseña'),

            TextFormField(
              controller: _passwordController,

              enabled: !_isLoading,
              obscureText: _obscurePassword,

              textInputAction: TextInputAction.done,

              autocorrect: false,
              enableSuggestions: false,

              onFieldSubmitted: (_) => _login(),

              style: const TextStyle(
                color: _ink,
                fontSize: 15,
              ),

              decoration: _decoration(
                hint: 'Tu contraseña',

                icon: Icons.lock_outline_rounded,

                suffix: IconButton(
                  tooltip: _obscurePassword
                      ? 'Mostrar contraseña'
                      : 'Ocultar contraseña',

                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,

                    color: _blue,
                    size: 21,
                  ),

                  onPressed: _isLoading
                      ? null
                      : () {
                          setState(() {
                            _obscurePassword =
                                !_obscurePassword;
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

            const SizedBox(height: 3),

            // ------------------------------------------------
            // RECUPERAR CONTRASEÑA
            // ------------------------------------------------

            Align(
              alignment: Alignment.centerRight,

              child: TextButton(
                onPressed: _isLoading
                    ? null
                    : () {
                        context.push(AppRoutes.recovery);
                      },

                style: TextButton.styleFrom(
                  foregroundColor: _blue,
                  padding: EdgeInsets.zero,
                ),

                child: const Text(
                  '¿Olvidaste tu contraseña?',

                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 12),

            // ------------------------------------------------
            // ERRORES DE LA API
            // ------------------------------------------------

            if (_error != null) ...[
              ApiErrorView(error: _error!),
              const SizedBox(height: 16),
            ],

            // ------------------------------------------------
            // BOTÓN PRINCIPAL
            // ------------------------------------------------

            _buildLoginButton(),

            const SizedBox(height: 18),

            // ------------------------------------------------
            // REGISTRO
            // ------------------------------------------------

            Wrap(
              alignment: WrapAlignment.center,

              crossAxisAlignment:
                  WrapCrossAlignment.center,

              spacing: 3,

              children: [
                const Text(
                  '¿Eres nuevo aquí?',

                  style: TextStyle(
                    color: _muted,
                    fontSize: 13,
                  ),
                ),

                TextButton(
                  onPressed: _isLoading
                      ? null
                      : () {
                          context.push(AppRoutes.register);
                        },

                  style: TextButton.styleFrom(
                    foregroundColor: _blue,

                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                    ),
                  ),

                  child: const Text(
                    'Regístrate',

                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,

                      decoration:
                          TextDecoration.underline,

                      decorationColor: _blue,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            const Divider(
              height: 1,
              thickness: 1,
              color: Color(0xFFDDDCD4),
            ),

            const SizedBox(height: 19),

            // ------------------------------------------------
            // PIE DE PÁGINA
            // ------------------------------------------------

            const Row(
              mainAxisAlignment:
                  MainAxisAlignment.spaceBetween,

              children: [
                Flexible(
                  child: Text(
                    'HECHO PARA LA COMUNIDAD ESCOM',

                    style: TextStyle(
                      color: _muted,
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),

                SizedBox(width: 10),

                Icon(
                  Icons.auto_awesome_outlined,
                  color: _blue,
                  size: 20,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // 
  // ESTRUCTURA PRINCIPAL
  // 

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: _blue,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,

        systemNavigationBarColor: _paper,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarDividerColor: _paper,

        systemNavigationBarContrastEnforced: false,
      ),

      child: Scaffold(
        backgroundColor: _paper,

        resizeToAvoidBottomInset: true,

        body: SafeArea(
          top: false,
          bottom: true,

          child: LayoutBuilder(
            builder: (context, constraints) {
              final topInset =
                  MediaQuery.of(context).padding.top;

              final keyboardVisible =
                  MediaQuery.of(context).viewInsets.bottom > 0;

              final headerHeight = keyboardVisible
                  ? 230.0
                  : (constraints.maxHeight * 0.32)
                      .clamp(230.0, 310.0)
                      .toDouble();

              return SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,

                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: 500,
                      minHeight: constraints.maxHeight,
                    ),

                    child: ColoredBox(
                      color: _paper,

                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.stretch,

                        children: [
                          // Encabezado azul.
                          ColoredBox(
                            color: _blue,

                            child: Column(
                              children: [
                                SizedBox(height: topInset),

                                _buildHeader(headerHeight),
                              ],
                            ),
                          ),

                          // El fondo azul únicamente se usa
                          // detrás de las esquinas superiores.
                          Stack(
                            children: [
                              const Positioned(
                                top: 0,
                                left: 0,
                                right: 0,
                                height: 32,

                                child: ColoredBox(
                                  color: _blue,
                                ),
                              ),

                              _buildForm(),
                            ],
                          ),
                        ],
                      ),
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

// 

class _CampusPatternPainter extends CustomPainter {
  const _CampusPatternPainter();

  static const Color cream = Color(0xFFFFF1CF);
  static const Color blue = Color(0xFF193CC6);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Fondo principal.
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = blue,
    );

    // Estilo de las figuras.
    final stroke = Paint()
      ..color = cream.withValues(alpha: 0.95)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;

    final fill = Paint()
      ..color = cream.withValues(alpha: 0.95)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    // Escala adaptable a las dimensiones del teléfono.
    final scale = math.min(
      w / 390,
      h / 270,
    ).clamp(0.50, 1.15).toDouble();

    // Distribución controlada de las figuras.
    // Se reserva el espacio central para el logotipo.
    final positions = <Offset>[
      // Fila superior.
      Offset(w * 0.12, h * 0.14),
      Offset(w * 0.37, h * 0.14),
      Offset(w * 0.63, h * 0.14),
      Offset(w * 0.88, h * 0.14),

      // Fila inferior.
      Offset(w * 0.12, h * 0.85),
      Offset(w * 0.37, h * 0.85),
      Offset(w * 0.63, h * 0.85),
      Offset(w * 0.88, h * 0.85),
    ];

    final rotations = <double>[
      -0.28,
      0.15,
      -0.20,
      0.26,
      0.24,
      -0.18,
      0.20,
      -0.26,
    ];

    // Orden de las figuras.
    final figureTypes = <int>[
      0, // Código.
      1, // Robot.
      2, // Libro.
      3, // Planeta.

      2, // Libro.
      3, // Planeta.
      0, // Código.
      1, // Robot.
    ];

    for (int i = 0; i < positions.length; i++) {
      canvas.save();

      canvas.translate(
        positions[i].dx,
        positions[i].dy,
      );

      canvas.scale(scale);

      canvas.rotate(rotations[i]);

      switch (figureTypes[i]) {
        case 0:
          _drawCode(canvas, stroke);
          break;

        case 1:
          _drawRobot(canvas, stroke, fill);
          break;

        case 2:
          _drawBook(canvas, stroke);
          break;

        case 3:
          _drawPlanet(canvas, stroke);
          break;
      }

      canvas.restore();
    }

    // --------------------------------------------------------
    // SÍMBOLOS DECORATIVOS
    // --------------------------------------------------------

    final plusPositions = <Offset>[
      Offset(w * 0.24, h * 0.23),
      Offset(w * 0.50, h * 0.08),
      Offset(w * 0.76, h * 0.23),

      Offset(w * 0.045, h * 0.43),
      Offset(w * 0.955, h * 0.43),

      Offset(w * 0.24, h * 0.77),
      Offset(w * 0.76, h * 0.77),
      Offset(w * 0.50, h * 0.94),
    ];

    for (final position in plusPositions) {
      _drawPlus(canvas, position, stroke);
    }

    // Puntos pequeños.
    final dotPositions = <Offset>[
      Offset(w * 0.24, h * 0.06),
      Offset(w * 0.76, h * 0.06),

      Offset(w * 0.055, h * 0.64),
      Offset(w * 0.945, h * 0.64),

      Offset(w * 0.24, h * 0.95),
      Offset(w * 0.76, h * 0.95),
    ];

    for (final position in dotPositions) {
      canvas.drawCircle(
        position,
        2.5,
        fill,
      );
    }
  }

  // 
  // SÍMBOLO DE PROGRAMACIÓN
  // 

  void _drawCode(Canvas canvas, Paint paint) {
    final left = Path()
      ..moveTo(-12, -9)
      ..lineTo(-23, 0)
      ..lineTo(-12, 9);

    final right = Path()
      ..moveTo(12, -9)
      ..lineTo(23, 0)
      ..lineTo(12, 9);

    canvas.drawPath(left, paint);
    canvas.drawPath(right, paint);

    canvas.drawLine(
      const Offset(5, -16),
      const Offset(-5, 16),
      paint,
    );
  }

  // 
  // ROBOT
  // 

  void _drawRobot(
    Canvas canvas,
    Paint stroke,
    Paint fill,
  ) {
    final head = RRect.fromRectAndRadius(
      const Rect.fromLTWH(
        -19,
        -13,
        38,
        28,
      ),

      const Radius.circular(6),
    );

    canvas.drawRRect(head, stroke);

    // Antena.
    canvas.drawLine(
      const Offset(0, -13),
      const Offset(0, -21),
      stroke,
    );

    canvas.drawCircle(
      const Offset(0, -23),
      2.5,
      fill,
    );

    // Ojo izquierdo.
    canvas.drawCircle(
      const Offset(-8, -2),
      2.8,
      fill,
    );

    // Ojo derecho.
    canvas.drawCircle(
      const Offset(8, -2),
      2.8,
      fill,
    );

    // Boca.
    canvas.drawLine(
      const Offset(-7, 8),
      const Offset(7, 8),
      stroke,
    );

    // Orejas izquierdas.
    canvas.drawLine(
      const Offset(-24, -5),
      const Offset(-19, -5),
      stroke,
    );

    canvas.drawLine(
      const Offset(-24, 6),
      const Offset(-19, 6),
      stroke,
    );

    // Orejas derechas.
    canvas.drawLine(
      const Offset(19, -5),
      const Offset(24, -5),
      stroke,
    );

    canvas.drawLine(
      const Offset(19, 6),
      const Offset(24, 6),
      stroke,
    );
  }

  // 
  // LIBRO ABIERTO
  // 

  void _drawBook(Canvas canvas, Paint paint) {
    final book = Path()
      ..moveTo(0, -11)
      ..lineTo(-22, -17)
      ..lineTo(-22, 11)
      ..lineTo(0, 18)
      ..lineTo(22, 11)
      ..lineTo(22, -17)
      ..lineTo(0, -11)
      ..lineTo(0, 18);

    canvas.drawPath(book, paint);
  }

  // ==========================================================
  // PLANETA
  // 

  void _drawPlanet(Canvas canvas, Paint paint) {
    canvas.drawCircle(
      Offset.zero,
      15,
      paint,
    );

    canvas.save();

    canvas.rotate(-math.pi / 4);

    canvas.drawOval(
      const Rect.fromLTWH(
        -26,
        -8,
        52,
        16,
      ),

      paint,
    );

    canvas.restore();
  }

  // ==========================================================
  // SÍMBOLOS PEQUEÑOS
  // ==========================================================

  void _drawPlus(
    Canvas canvas,
    Offset center,
    Paint paint,
  ) {
    canvas.drawLine(
      center + const Offset(-4, 0),
      center + const Offset(4, 0),
      paint,
    );

    canvas.drawLine(
      center + const Offset(0, -4),
      center + const Offset(0, 4),
      paint,
    );
  }

  @override
  bool shouldRepaint(
    covariant _CampusPatternPainter oldDelegate,
  ) {
    return false;
  }
}
