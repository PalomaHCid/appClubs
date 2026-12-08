
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/router/app_router.dart';
import '../../common/widgets/api_error_view.dart';
import '../../providers/auth_provider.dart';

// ============================================================
// CLUBHUB — CAMPUS EDITION
// Restablecimiento de contraseña.
// Paso 03 de 03.
// ============================================================

class NewPasswordScreen extends StatefulWidget {
  const NewPasswordScreen({
    super.key,
    required this.email,
    required this.code,
  });

  final String email;
  final String code;

  @override
  State<NewPasswordScreen> createState() =>
      _NewPasswordScreenState();
}

class _NewPasswordScreenState
    extends State<NewPasswordScreen> {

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

  // ==========================================================
  // CONTROLADORES Y ESTADOS
  // ==========================================================

  final _formKey = GlobalKey<FormState>();

  final _passwordController =
      TextEditingController();

  final _confirmPasswordController =
      TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  ApiException? _error;

  // Conservamos la clasificación original de errores.
  // Permite solicitar otro código cuando corresponde.

  bool get _codeFailed =>
      _error != null &&
      !_error!.isConnectionError &&
      !_error!.details.any(
        (detail) => detail.contains('passwordNueva'),
      );

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  // ==========================================================
  // NAVEGACIÓN
  // ==========================================================

  void _goBack() {
    if (_isLoading) return;

    FocusScope.of(context).unfocus();

    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.recovery);
    }
  }

  void _requestNewCode() {
    if (_isLoading) return;

    _goBack();
  }

  // ==========================================================
  // RESTABLECIMIENTO DE CONTRASEÑA
  // Conservamos la integración original con el backend.
  // ==========================================================

  Future<void> _submit() async {
    if (_isLoading) return;

    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final error = await context
          .read<AuthProvider>()
          .resetPassword(
            email: widget.email,
            code: widget.code,
            newPassword: _passwordController.text,
          );

      if (!mounted) return;

      if (error != null) {
        setState(() {
          _error = error;
        });

        return;
      }

      // Limpiamos los campos después del cambio exitoso.
      _passwordController.clear();
      _confirmPasswordController.clear();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(
                Icons.check_circle_outline_rounded,
                color: Colors.white,
                size: 25,
              ),

              SizedBox(width: 12),

              Expanded(
                child: Text(
                  'Contraseña restablecida. Inicia '
                  'sesión con tu nueva contraseña.',
                ),
              ),
            ],
          ),

          backgroundColor: const Color(0xFF18794E),

          behavior: SnackBarBehavior.floating,

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
          ),
        ),
      );

      // Conservamos la navegación original al login.
      context.go(AppRoutes.login);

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
              'No se pudo restablecer la contraseña. '
              'Inténtalo nuevamente.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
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
            const CustomPaint(
              painter: _PasswordEditorialPainter(),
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
                  // Navegación y logotipo.
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'Regresar',

                        onPressed:
                            _isLoading ? null : _goBack,

                        padding: EdgeInsets.zero,
                        color: _cream,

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
                        widthFactor: 0.69,

                        child: const FittedBox(
                          fit: BoxFit.scaleDown,

                          alignment:
                              Alignment.centerLeft,

                          child: Text(
                            'Un\nnuevo\ncomienzo.',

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
                    'SIGUE CREANDO TU HISTORIA.',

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
              '03 / 03',

              style: TextStyle(
                color: _blue,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),

            SizedBox(width: 12),

            Expanded(
              child: Text(
                'Restablecimiento',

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
                    color: _blue,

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
  // INFORMACIÓN DE LA CUENTA
  // ==========================================================

  Widget _buildAccountNotice() {
    return Container(
      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: const Color(0xFFEFEEE7),

        borderRadius: BorderRadius.circular(11),
      ),

      child: Row(
        children: [
          const Icon(
            Icons.mail_outline_rounded,
            color: _blue,
            size: 25,
          ),

          const SizedBox(width: 13),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [
                const Text(
                  'Tu cuenta',

                  style: TextStyle(
                    color: _muted,
                    fontSize: 11,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  widget.email,

                  style: const TextStyle(
                    color: _ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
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
  // ESTILO DE LOS CAMPOS
  // ==========================================================

  InputDecoration _decoration({
    required String hint,
    required Widget suffix,
  }) {
    final normalBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(11),

      borderSide: const BorderSide(
        color: _border,
      ),
    );

    return InputDecoration(
      hintText: hint,

      hintStyle: const TextStyle(
        color: _muted,
        fontSize: 14,
      ),

      prefixIcon: const Icon(
        Icons.lock_outline_rounded,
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

  // ==========================================================
  // MOSTRAR Y OCULTAR CONTRASEÑA
  // ==========================================================

  Widget _visibilityToggle(
    bool obscure,
    VoidCallback onPressed,
  ) {
    return IconButton(
      tooltip: obscure
          ? 'Mostrar contraseña'
          : 'Ocultar contraseña',

      icon: Icon(
        obscure
            ? Icons.visibility_off_outlined
            : Icons.visibility_outlined,

        color: _blue,
        size: 21,
      ),

      onPressed: _isLoading ? null : onPressed,
    );
  }

  // ==========================================================
  // NUEVA CONTRASEÑA
  // ==========================================================

  Widget _buildPasswordField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,

      children: [
        _label('Nueva contraseña'),

        TextFormField(
          controller: _passwordController,

          enabled: !_isLoading,

          obscureText: _obscurePassword,

          autocorrect: false,
          enableSuggestions: false,

          textInputAction: TextInputAction.next,

          autofillHints: const [
            AutofillHints.newPassword,
          ],

          style: const TextStyle(
            color: _ink,
            fontSize: 15,
          ),

          decoration: _decoration(
            hint: 'Crea una contraseña',

            suffix: _visibilityToggle(
              _obscurePassword,

              () {
                setState(() {
                  _obscurePassword =
                      !_obscurePassword;
                });
              },
            ),
          ),

          // Validaciones originales.
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Ingresa la nueva contraseña';
            }

            if (value.length < 8 ||
                value.length > 72) {
              return 'Debe tener entre 8 y 72 caracteres';
            }

            return null;
          },
        ),
      ],
    );
  }

  // ==========================================================
  // CONFIRMAR CONTRASEÑA
  // ==========================================================

  Widget _buildConfirmPasswordField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,

      children: [
        _label('Confirmar contraseña'),

        TextFormField(
          controller: _confirmPasswordController,

          enabled: !_isLoading,

          obscureText: _obscureConfirmPassword,

          autocorrect: false,
          enableSuggestions: false,

          textInputAction: TextInputAction.done,

          onFieldSubmitted: (_) {
            _submit();
          },

          style: const TextStyle(
            color: _ink,
            fontSize: 15,
          ),

          decoration: _decoration(
            hint: 'Repite tu contraseña',

            suffix: _visibilityToggle(
              _obscureConfirmPassword,

              () {
                setState(() {
                  _obscureConfirmPassword =
                      !_obscureConfirmPassword;
                });
              },
            ),
          ),

          // Validaciones originales.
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
    );
  }

  // ==========================================================
  // AVISO DE SEGURIDAD
  // ==========================================================

  Widget _buildSecurityNotice() {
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
            Icons.verified_user_outlined,
            color: _blue,
            size: 25,
          ),

          SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [
                Text(
                  'Protege tu cuenta.',

                  style: TextStyle(
                    color: _ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),

                SizedBox(height: 6),

                Text(
                  'Utiliza entre 8 y 72 caracteres. '
                  'Procura utilizar una contraseña única '
                  'y evita compartirla.',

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

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      height: 57,

      child: ElevatedButton(
        onPressed: _isLoading ? null : _submit,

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
                      'Guardar contraseña',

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
  // SOLICITAR OTRO CÓDIGO
  // Se muestra únicamente cuando corresponde
  // según la lógica original de _codeFailed.
  // ==========================================================

  Widget _buildNewCodeNotice() {
    return Container(
      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: const Color(0xFFFFF0E9),

        borderRadius: BorderRadius.circular(11),

        border: Border.all(
          color: const Color(0xFFE8C6BA),
        ),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,

        children: [
          const Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                color: _errorColor,
                size: 22,
              ),

              SizedBox(width: 10),

              Expanded(
                child: Text(
                  '¿Problemas con tu código?',

                  style: TextStyle(
                    color: _ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          const Text(
            'Puedes regresar y solicitar un nuevo '
            'código de recuperación para continuar.',

            style: TextStyle(
              color: _muted,
              fontSize: 12,
              height: 1.5,
            ),
          ),

          const SizedBox(height: 12),

          OutlinedButton.icon(
            onPressed:
                _isLoading ? null : _requestNewCode,

            icon: const Icon(
              Icons.refresh_rounded,
              size: 20,
            ),

            label: const Text(
              'Solicitar un código nuevo',
            ),

            style: OutlinedButton.styleFrom(
              foregroundColor: _blue,

              minimumSize: const Size(
                double.infinity,
                48,
              ),

              side: const BorderSide(
                color: _blue,
              ),

              shape: RoundedRectangleBorder(
                borderRadius:
                    BorderRadius.circular(11),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // FORMULARIO PRINCIPAL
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
            // Progreso 03 / 03.
            _buildProgress(),

            const SizedBox(height: 25),

            const Text(
              'Renueva tu acceso.',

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
              'Crea una nueva contraseña para volver '
              'a disfrutar de tu comunidad.',

              style: TextStyle(
                color: _muted,
                fontSize: 14,
                height: 1.5,
              ),
            ),

            const SizedBox(height: 23),

            // Información de la cuenta.
            _buildAccountNotice(),

            const SizedBox(height: 25),

            // Nueva contraseña.
            _buildPasswordField(),

            const SizedBox(height: 19),

            // Confirmación.
            _buildConfirmPasswordField(),

            const SizedBox(height: 23),

            // Información de seguridad.
            _buildSecurityNotice(),

            const SizedBox(height: 25),

            // Errores originales de la API.
            if (_error != null) ...[
              ApiErrorView(error: _error!),

              const SizedBox(height: 16),
            ],

            // Guardar contraseña.
            _buildSubmitButton(),

            // Conservamos la opción de pedir otro código.
            if (_codeFailed) ...[
              const SizedBox(height: 20),

              _buildNewCodeNotice(),
            ],

            const SizedBox(height: 26),

            const Divider(
              height: 1,
              thickness: 1,
              color: Color(0xFFDDDCD4),
            ),

            const SizedBox(height: 19),

            // Pie de página editorial.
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
  // ESTRUCTURA RESPONSIVA
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: _blue,

        statusBarIconBrightness:
            Brightness.light,

        statusBarBrightness:
            Brightness.dark,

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

                      minHeight:
                          constraints.maxHeight,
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

                          // Formulario sobre fondo marfil.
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
// GRÁFICOS EDITORIALES
// Escudo de seguridad, estrella y conexiones.
// Sin imágenes ni dependencias externas.
// ============================================================

class _PasswordEditorialPainter extends CustomPainter {
  const _PasswordEditorialPainter();

  static const Color _blue = Color(0xFF193CC6);
  static const Color _cream = Color(0xFFFFF1CF);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = _blue,
    );

    canvas.save();

    canvas.clipRect(Offset.zero & size);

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
    ).clamp(0.50, 1.10).toDouble();

    // ========================================================
    // ESCUDO PRINCIPAL
    // ========================================================

    canvas.save();

    canvas.translate(
      w * 0.83,
      h * 0.57,
    );

    canvas.scale(scale);

    canvas.rotate(math.pi / 22);

    _drawShield(canvas, stroke);

    canvas.restore();

    // ========================================================
    // ESTRELLA EDITORIAL
    // ========================================================

    _drawStar(
      canvas,

      Offset(
        w * 0.87,
        h * 0.13,
      ),

      18 * scale,

      stroke,
    );

    // ========================================================
    // CRUCES DECORATIVAS
    // ========================================================

    _drawPlus(
      canvas,

      Offset(
        w * 0.69,
        h * 0.28,
      ),

      5 * scale,

      stroke,
    );

    _drawPlus(
      canvas,

      Offset(
        w * 0.91,
        h * 0.91,
      ),

      5 * scale,

      stroke,
    );

    // ========================================================
    // PUNTOS DECORATIVOS
    // ========================================================

    final dots = [
      Offset(w * 0.70, h * 0.12),
      Offset(w * 0.95, h * 0.27),
      Offset(w * 0.68, h * 0.88),
      Offset(w * 0.96, h * 0.76),
    ];

    for (final dot in dots) {
      canvas.drawCircle(
        dot,
        2.6 * scale,
        fill,
      );
    }

    // ========================================================
    // LÍNEA DE CONEXIÓN
    // ========================================================

    final connectionPaint = Paint()
      ..color = _cream.withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;

    final connection = Path()
      ..moveTo(
        w * 0.80,
        h * 0.24,
      )
      ..quadraticBezierTo(
        w * 0.96,
        h * 0.23,
        w * 0.97,
        h * 0.39,
      );

    for (final metric in connection.computeMetrics()) {
      double distance = 0;

      while (distance < metric.length) {
        final end = math.min(
          distance + 4,
          metric.length,
        );

        canvas.drawPath(
          metric.extractPath(distance, end),
          connectionPaint,
        );

        distance += 10;
      }
    }

    canvas.restore();
  }

  // ==========================================================
  // DIBUJO DEL ESCUDO
  // ==========================================================

  void _drawShield(
    Canvas canvas,
    Paint paint,
  ) {
    final shield = Path()
      ..moveTo(0, -54)

      ..quadraticBezierTo(
        22,
        -36,
        43,
        -34,
      )

      ..lineTo(43, 3)

      ..quadraticBezierTo(
        43,
        35,
        0,
        59,
      )

      ..quadraticBezierTo(
        -43,
        35,
        -43,
        3,
      )

      ..lineTo(-43, -34)

      ..quadraticBezierTo(
        -22,
        -36,
        0,
        -54,
      )

      ..close();

    canvas.drawPath(
      shield,
      paint,
    );

    // Símbolo interior de confirmación.
    final checkPaint = Paint()
      ..color = _cream
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final check = Path()
      ..moveTo(-20, 0)
      ..lineTo(-6, 15)
      ..lineTo(22, -14);

    canvas.drawPath(
      check,
      checkPaint,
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
    covariant _PasswordEditorialPainter oldDelegate,
  ) {
    return false;
  }
}
