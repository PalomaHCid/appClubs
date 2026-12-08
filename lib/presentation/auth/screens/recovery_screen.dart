
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/router/app_router.dart';
import '../../common/widgets/api_error_view.dart';
import '../../providers/auth_provider.dart';
import '../password_reset_args.dart';

// ============================================================
// CLUBHUB — CAMPUS EDITION
// Recuperación de contraseña.
// Paso 01 de 03.
// ============================================================

class RecoveryScreen extends StatefulWidget {
  const RecoveryScreen({super.key});

  @override
  State<RecoveryScreen> createState() =>
      _RecoveryScreenState();
}

class _RecoveryScreenState extends State<RecoveryScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  bool _isLoading = false;

  ApiException? _error;

  // ==========================================================
  // IDENTIDAD VISUAL
  // ==========================================================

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
    super.dispose();
  }

  // ==========================================================
  // NAVEGACIÓN
  // ==========================================================

  void _goToLogin() {
    if (_isLoading) return;

    FocusScope.of(context).unfocus();

    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.login);
    }
  }

  // ==========================================================
  // RECUPERACIÓN DE CONTRASEÑA
  // Conservamos la integración original con AuthProvider.
  // ==========================================================

  Future<void> _sendRecoveryEmail() async {
    if (_isLoading) return;

    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();

    final email = _emailController.text.trim();

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final error = await context
          .read<AuthProvider>()
          .requestPasswordReset(email);

      if (!mounted) return;

      if (error != null) {
        setState(() {
          _error = error;
        });

        return;
      }

      setState(() {
        _isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(
                Icons.mail_outline_rounded,
                color: Colors.white,
              ),

              SizedBox(width: 12),

              Expanded(
                child: Text(
                  'Si el correo está registrado, '
                  'recibirás un código de recuperación.',
                ),
              ),
            ],
          ),

          backgroundColor: _blue,

          behavior: SnackBarBehavior.floating,

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
          ),
        ),
      );

      // Conservamos la ruta original.
      // El backend responde igual exista o no el correo.
      // Por seguridad, siempre avanzamos si no hubo error.

      context.push(
        AppRoutes.recoveryCode,

        extra: PasswordResetArgs(
          email: email,
        ),
      );

    } on ApiException catch (error) {
      if (mounted) {
        setState(() {
          _error = error;
        });
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'No se pudo completar la solicitud. '
              'Inténtalo nuevamente.',
            ),
          ),
        );
      }
    } finally {
      if (mounted && _isLoading) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // ==========================================================
  // ENCABEZADO EDITORIAL
  // ==========================================================

  Widget _buildHeader() {
    return SizedBox(
      height: 255,
      width: double.infinity,

      child: ClipRect(
        child: Stack(
          fit: StackFit.expand,

          children: [
            // Gráficos personalizados de recuperación.
            const CustomPaint(
              painter: _RecoveryEditorialPainter(),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(
                23,
                7,
                23,
                20,
              ),

              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,

                children: [
                  // Botón de regreso y logotipo.
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'Regresar',

                        onPressed: _isLoading
                            ? null
                            : _goToLogin,

                        color: _cream,

                        padding: EdgeInsets.zero,

                        icon: const Icon(
                          Icons.arrow_back_rounded,
                          size: 23,
                        ),
                      ),

                      const SizedBox(width: 5),

                      const Text(
                        'clubhub.',

                        style: TextStyle(
                          color: _cream,
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -1.3,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  // Título editorial.
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,

                      child: FractionallySizedBox(
                        widthFactor: 0.70,

                        child: const FittedBox(
                          fit: BoxFit.scaleDown,

                          alignment: Alignment.centerLeft,

                          child: Text(
                            'Todo\ntiene\nsolución.',

                            style: TextStyle(
                              color: _cream,
                              fontSize: 53,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -2.8,
                              height: 0.98,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  const Text(
                    'VOLVER TAMBIÉN ES AVANZAR.',

                    style: TextStyle(
                      color: _cream,
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================
  // INDICADOR DE PROGRESO
  // ==========================================================

  Widget _buildProgress() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,

      children: [
        const Row(
          children: [
            Text(
              '01 / 03',

              style: TextStyle(
                color: _blue,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),

            SizedBox(width: 12),

            Expanded(
              child: Text(
                'Recuperación de acceso',

                textAlign: TextAlign.right,

                style: TextStyle(
                  color: _muted,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 13),

        Row(
          children: List.generate(3, (index) {
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  right: index == 2 ? 0 : 6,
                ),

                child: Container(
                  height: 5,

                  decoration: BoxDecoration(
                    color: index == 0
                        ? _blue
                        : const Color(0xFFD5D5CD),

                    borderRadius:
                        BorderRadius.circular(10),
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  // ==========================================================
  // ESTILO DEL CAMPO
  // ==========================================================

  InputDecoration _emailDecoration() {
    final normalBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(11),

      borderSide: const BorderSide(
        color: _border,
      ),
    );

    return InputDecoration(
      hintText: 'correo@ejemplo.com',

      hintStyle: const TextStyle(
        color: _muted,
        fontSize: 14,
      ),

      prefixIcon: const Icon(
        Icons.mail_outline_rounded,
        color: _blue,
        size: 21,
      ),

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

  // ==========================================================
  // AVISO INFORMATIVO
  // ==========================================================

  Widget _buildInformationNotice() {
    return Container(
      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: const Color(0xFFEFEEE7),

        borderRadius: BorderRadius.circular(11),
      ),

      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Icon(
            Icons.info_outline_rounded,
            color: _blue,
            size: 23,
          ),

          SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [
                Text(
                  'Revisa tu bandeja de entrada.',

                  style: TextStyle(
                    color: _ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),

                SizedBox(height: 6),

                Text(
                  'Si el correo está registrado, recibirás '
                  'un código de 6 dígitos. Revisa también '
                  'tu carpeta de correo no deseado.',

                  style: TextStyle(
                    color: _muted,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // BOTÓN PRINCIPAL
  // ==========================================================

  Widget _buildSendButton() {
    return SizedBox(
      width: double.infinity,
      height: 57,

      child: ElevatedButton(
        onPressed: _isLoading
            ? null
            : _sendRecoveryEmail,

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
                      'Enviar código',

                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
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

  // ==========================================================
  // FORMULARIO DE RECUPERACIÓN
  // ==========================================================

  Widget _buildForm() {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.fromLTRB(
        25,
        27,
        25,
        24,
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
          crossAxisAlignment:
              CrossAxisAlignment.stretch,

          children: [
            // Indicador de recuperación.
            _buildProgress(),

            const SizedBox(height: 25),

            const Text(
              'Recupera tu acceso.',

              style: TextStyle(
                color: _ink,
                fontSize: 31,
                fontWeight: FontWeight.w800,
                letterSpacing: -1.3,
                height: 1.15,
              ),
            ),

            const SizedBox(height: 12),

            const Text(
              'No te preocupes. Ingresa el correo asociado '
              'a tu cuenta para solicitar un código '
              'de recuperación.',

              style: TextStyle(
                color: _muted,
                fontSize: 14,
                height: 1.5,
              ),
            ),

            const SizedBox(height: 28),

            // ------------------------------------------------
            // CORREO PERSONAL
            // ------------------------------------------------

            const Padding(
              padding: EdgeInsets.only(bottom: 8),

              child: Text(
                'Correo personal',

                style: TextStyle(
                  color: _ink,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

            TextFormField(
              controller: _emailController,

              enabled: !_isLoading,

              keyboardType: TextInputType.emailAddress,

              textInputAction: TextInputAction.done,

              autocorrect: false,
              enableSuggestions: false,

              style: const TextStyle(
                color: _ink,
                fontSize: 15,
              ),

              decoration: _emailDecoration(),

              onFieldSubmitted: (_) {
                _sendRecoveryEmail();
              },

              validator: (value) {
                if (value == null ||
                    value.trim().isEmpty) {
                  return 'Ingresa tu correo electrónico';
                }

                if (!RegExp(
                  r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                ).hasMatch(value.trim())) {
                  return 'Ingresa un correo válido';
                }

                return null;
              },
            ),

            const SizedBox(height: 22),

            _buildInformationNotice(),

            const SizedBox(height: 25),

            // ------------------------------------------------
            // ERRORES DEL BACKEND
            // ------------------------------------------------

            if (_error != null) ...[
              ApiErrorView(error: _error!),

              const SizedBox(height: 16),
            ],

            // ------------------------------------------------
            // ENVÍO DE CÓDIGO
            // ------------------------------------------------

            _buildSendButton(),

            const SizedBox(height: 20),

            // ------------------------------------------------
            // REGRESAR AL LOGIN
            // ------------------------------------------------

            Center(
              child: TextButton.icon(
                onPressed: _isLoading
                    ? null
                    : _goToLogin,

                icon: const Icon(
                  Icons.arrow_back_rounded,
                  size: 18,
                ),

                label: const Text(
                  'Volver al inicio de sesión',

                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),

                style: TextButton.styleFrom(
                  foregroundColor: _blue,
                ),
              ),
            ),

            const SizedBox(height: 16),

            const Divider(
              height: 1,
              thickness: 1,
              color: Color(0xFFDDDCD4),
            ),

            const SizedBox(height: 19),

            // ------------------------------------------------
            // PIE EDITORIAL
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

  // ==========================================================
  // ESTRUCTURA PRINCIPAL RESPONSIVA
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: _blue,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,

        systemNavigationBarColor: _paper,

        systemNavigationBarIconBrightness:
            Brightness.dark,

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

              return SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior
                        .onDrag,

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
                                SizedBox(
                                  height: topInset,
                                ),

                                _buildHeader(),
                              ],
                            ),
                          ),

                          // Bloque inferior marfil.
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

// ============================================================
// GRÁFICOS EDITORIALES DE RECUPERACIÓN
// Llave, candado, estrellas y detalles geométricos.
// Sin imágenes ni paquetes externos.
// ============================================================

class _RecoveryEditorialPainter extends CustomPainter {
  const _RecoveryEditorialPainter();

  static const Color _blue = Color(0xFF193CC6);
  static const Color _cream = Color(0xFFFFF1CF);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Fondo cobalto.
    canvas.drawRect(
      Offset.zero & size,

      Paint()..color = _blue,
    );

    canvas.save();

    canvas.clipRect(
      Offset.zero & size,
    );

    final stroke = Paint()
      ..color = _cream
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;

    final fill = Paint()
      ..color = _cream
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final scale = math.min(
      w / 390,
      h / 255,
    ).clamp(0.60, 1.10).toDouble();

    // ========================================================
    // LLAVE DECORATIVA
    // ========================================================

    canvas.save();

    canvas.translate(
      w * 0.83,
      h * 0.43,
    );

    canvas.scale(scale);

    canvas.rotate(math.pi / 5);

    _drawKey(
      canvas,
      stroke,
    );

    canvas.restore();

    // ========================================================
    // CANDADO
    // ========================================================

    canvas.save();

    canvas.translate(
      w * 0.88,
      h * 0.83,
    );

    canvas.scale(scale * 0.86);

    canvas.rotate(-math.pi / 12);

    _drawLock(
      canvas,
      stroke,
    );

    canvas.restore();

    // ========================================================
    // ESTRELLA EDITORIAL
    // ========================================================

    _drawStar(
      canvas,

      Offset(
        w * 0.88,
        h * 0.13,
      ),

      18 * scale,

      stroke,
    );

    // Cruces pequeñas.
    _drawPlus(
      canvas,

      Offset(
        w * 0.73,
        h * 0.59,
      ),

      6 * scale,

      stroke,
    );

    _drawPlus(
      canvas,

      Offset(
        w * 0.72,
        h * 0.91,
      ),

      4 * scale,

      stroke,
    );

    // Puntos decorativos.
    final dots = [
      Offset(w * 0.72, h * 0.20),
      Offset(w * 0.96, h * 0.58),
      Offset(w * 0.73, h * 0.74),
      Offset(w * 0.96, h * 0.29),
    ];

    for (final dot in dots) {
      canvas.drawCircle(
        dot,
        2.6 * scale,
        fill,
      );
    }

    canvas.restore();
  }

  // ==========================================================
  // DIBUJO DE LLAVE
  // ==========================================================

  void _drawKey(
    Canvas canvas,
    Paint paint,
  ) {
    canvas.drawCircle(
      const Offset(0, -22),
      22,
      paint,
    );

    canvas.drawCircle(
      const Offset(0, -22),
      9,
      paint,
    );

    final keyBody = Path()
      ..moveTo(-7, 0)
      ..lineTo(-7, 61)
      ..lineTo(8, 61)
      ..lineTo(8, 48)
      ..lineTo(20, 48)
      ..lineTo(20, 33)
      ..lineTo(8, 33)
      ..lineTo(8, 0);

    canvas.drawPath(
      keyBody,
      paint,
    );
  }

  // ==========================================================
  // DIBUJO DE CANDADO
  // ==========================================================

  void _drawLock(
    Canvas canvas,
    Paint paint,
  ) {
    final body = RRect.fromRectAndRadius(
      const Rect.fromLTWH(
        -25,
        -8,
        50,
        41,
      ),

      const Radius.circular(6),
    );

    canvas.drawRRect(
      body,
      paint,
    );

    final shackle = Path()
      ..moveTo(-16, -8)
      ..lineTo(-16, -24)
      ..quadraticBezierTo(
        -16,
        -41,
        0,
        -41,
      )
      ..quadraticBezierTo(
        16,
        -41,
        16,
        -24,
      )
      ..lineTo(16, -8);

    canvas.drawPath(
      shackle,
      paint,
    );

    canvas.drawCircle(
      const Offset(0, 7),
      4.5,
      paint,
    );

    canvas.drawLine(
      const Offset(0, 12),
      const Offset(0, 20),
      paint,
    );
  }

  // ==========================================================
  // ESTRELLA GEOMÉTRICA
  // ==========================================================

  void _drawStar(
    Canvas canvas,
    Offset center,
    double radius,
    Paint paint,
  ) {
    for (int i = 0; i < 8; i++) {
      final angle = i * math.pi / 4;

      final end = Offset(
        center.dx + math.cos(angle) * radius,

        center.dy + math.sin(angle) * radius,
      );

      canvas.drawLine(
        center,
        end,
        paint,
      );
    }
  }

  // ==========================================================
  // CRUCES DECORATIVAS
  // ==========================================================

  void _drawPlus(
    Canvas canvas,
    Offset center,
    double radius,
    Paint paint,
  ) {
    canvas.drawLine(
      center + Offset(-radius, 0),
      center + Offset(radius, 0),
      paint,
    );

    canvas.drawLine(
      center + Offset(0, -radius),
      center + Offset(0, radius),
      paint,
    );
  }

  @override
  bool shouldRepaint(
    covariant _RecoveryEditorialPainter oldDelegate,
  ) {
    return false;
  }
}
