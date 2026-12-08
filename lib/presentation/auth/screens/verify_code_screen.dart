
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
// Verificación del código de recuperación.
// Paso 02 de 03.
// ============================================================

class VerifyCodeScreen extends StatefulWidget {
  const VerifyCodeScreen({
    super.key,
    required this.email,
  });

  final String email;

  @override
  State<VerifyCodeScreen> createState() =>
      _VerifyCodeScreenState();
}

class _VerifyCodeScreenState
    extends State<VerifyCodeScreen> {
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
  // CONTROLADORES Y ESTADO
  // ==========================================================

  static final _codeRegExp = RegExp(r'^\d{6}$');

  final _formKey = GlobalKey<FormState>();

  final _codeController = TextEditingController();

  final _codeFocusNode = FocusNode();

  bool _isLoading = false;
  bool _isResending = false;

  ApiException? _error;

  bool get _isBusy => _isLoading || _isResending;

  @override
  void initState() {
    super.initState();

    _codeController.addListener(_refreshCode);
    _codeFocusNode.addListener(_refreshCode);
  }

  void _refreshCode() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _codeController.removeListener(_refreshCode);
    _codeFocusNode.removeListener(_refreshCode);

    _codeController.dispose();
    _codeFocusNode.dispose();

    super.dispose();
  }

  // ==========================================================
  // NAVEGACIÓN
  // ==========================================================

  void _goBack() {
    if (_isBusy) return;

    FocusScope.of(context).unfocus();

    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.recovery);
    }
  }

  // ==========================================================
  // VERIFICACIÓN DEL CÓDIGO
  // Conservamos la integración original con AuthProvider.
  // ==========================================================

  Future<void> _verify() async {
    if (_isBusy) return;

    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();

    final code = _codeController.text.trim();

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final error = await context
          .read<AuthProvider>()
          .verifyResetCode(
            email: widget.email,
            code: code,
          );

      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _error = error;
      });

      if (error != null) return;

      // Conservamos pushReplacement del código original.
      // Así, al regresar desde la nueva contraseña,
      // se vuelve a la solicitud del correo.

      context.pushReplacement(
        AppRoutes.recoveryNewPassword,

        extra: PasswordResetArgs(
          email: widget.email,
          code: code,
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
              'No se pudo verificar el código. '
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
  // REENVÍO DEL CÓDIGO
  // Conservamos el método original del backend.
  // ==========================================================

  Future<void> _resend() async {
    if (_isBusy) return;

    FocusScope.of(context).unfocus();

    setState(() {
      _isResending = true;
      _error = null;
    });

    try {
      final error = await context
          .read<AuthProvider>()
          .requestPasswordReset(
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
          SnackBar(
            content: const Row(
              children: [
                Icon(
                  Icons.mark_email_read_outlined,
                  color: Colors.white,
                ),

                SizedBox(width: 12),

                Expanded(
                  child: Text(
                    'Si tu correo está registrado, '
                    'recibirás un código. Si lo pediste '
                    'hace menos de un minuto, utiliza '
                    'el que ya tienes.',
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
      }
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
              'No se pudo reenviar el código. '
              'Inténtalo nuevamente.',
            ),
          ),
        );
      }
    } finally {
      if (mounted && _isResending) {
        setState(() {
          _isResending = false;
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
              painter: _VerifyEditorialPainter(),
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
                            _isBusy ? null : _goBack,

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

                  // Título principal.
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,

                      child: FractionallySizedBox(
                        widthFactor: 0.68,

                        child: const FittedBox(
                          fit: BoxFit.scaleDown,

                          alignment:
                              Alignment.centerLeft,

                          child: Text(
                            'Un\npaso\nmás.',

                            style: TextStyle(
                              color: _cream,
                              fontSize: 58,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -3,
                              height: 0.98,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  const Text(
                    'ESTÁS CERCA DE VOLVER.',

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
              '02 / 03',

              style: TextStyle(
                color: _blue,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),

            SizedBox(width: 12),

            Expanded(
              child: Text(
                'Verificación de identidad',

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
                    color: index <= 1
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
  // INFORMACIÓN DEL CORREO PERSONAL
  // ==========================================================

  Widget _buildEmailNotice() {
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
                  'Correo personal',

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
  // CAMPO DE CÓDIGO CON SEIS CASILLAS VISUALES
  //
  // Utiliza un solo controlador para permitir:
  // - Escribir los seis dígitos.
  // - Pegar el código completo.
  // - Borrar y corregir.
  // - Autocompletar cuando el dispositivo lo permita.
  // ==========================================================

  Widget _buildCodeInput() {
    return FormField<String>(
      initialValue: _codeController.text,

      validator: (_) {
        final text = _codeController.text.trim();

        if (text.isEmpty) {
          return 'Ingresa el código de verificación';
        }

        if (!_codeRegExp.hasMatch(text)) {
          return 'El código debe tener 6 dígitos';
        }

        return null;
      },

      builder: (field) {
        final code = _codeController.text;

        return Column(
          crossAxisAlignment:
              CrossAxisAlignment.stretch,

          children: [
            const Text(
              'Código de verificación',

              style: TextStyle(
                color: _ink,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),

            const SizedBox(height: 13),

            SizedBox(
              height: 60,

              child: Stack(
                fit: StackFit.expand,

                children: [
                  // Representación gráfica de los dígitos.
                  ExcludeSemantics(
                    child: Row(
                      children: List.generate(
                        6,
                        (index) {
                          final hasDigit =
                              index < code.length;

                          final digit = hasDigit
                              ? code[index]
                              : '';

                          final active =
                              _codeFocusNode.hasFocus &&
                              index ==
                                  _codeController
                                      .selection
                                      .extentOffset
                                      .clamp(0, 5);

                          final hasError =
                              field.hasError;

                          return Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(
                                right:
                                    index == 5 ? 0 : 7,
                              ),

                              child: AnimatedContainer(
                                duration: const Duration(
                                  milliseconds: 150,
                                ),

                                alignment: Alignment.center,

                                decoration: BoxDecoration(
                                  color: hasDigit
                                      ? const Color(
                                          0xFFEEEFDF,
                                        )
                                      : _paper,

                                  borderRadius:
                                      BorderRadius.circular(
                                    11,
                                  ),

                                  border: Border.all(
                                    color: hasError
                                        ? _errorColor
                                        : active || hasDigit
                                            ? _blue
                                            : _border,

                                    width: active ? 2 : 1,
                                  ),
                                ),

                                child: Text(
                                  hasDigit
                                      ? digit
                                      : '–',

                                  style: TextStyle(
                                    fontSize: 25,

                                    fontWeight:
                                        FontWeight.w800,

                                    color: hasDigit
                                        ? _ink
                                        : const Color(
                                            0xFFB8B8B0,
                                          ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),

                  // Campo de texto real.
                  // Permanece disponible para el teclado,
                  // selección y pegado del código.

                  Positioned.fill(
                    child: Semantics(
                      label: 'Código de seis dígitos',

                      child: TextField(
                        controller: _codeController,

                        focusNode: _codeFocusNode,

                        enabled: !_isBusy,

                        keyboardType:
                            TextInputType.number,

                        textInputAction:
                            TextInputAction.done,

                        autofillHints: const [
                          AutofillHints.oneTimeCode,
                        ],

                        maxLength: 6,

                        inputFormatters: [
                          FilteringTextInputFormatter
                              .digitsOnly,
                          LengthLimitingTextInputFormatter(
                            6,
                          ),
                        ],

                        textAlign: TextAlign.center,

                        showCursor: false,

                        cursorColor: Colors.transparent,

                        style: const TextStyle(
                          color: Colors.transparent,
                          fontSize: 24,
                        ),

                        decoration:
                            const InputDecoration(
                          counterText: '',

                          border: InputBorder.none,

                          enabledBorder:
                              InputBorder.none,

                          focusedBorder:
                              InputBorder.none,

                          disabledBorder:
                              InputBorder.none,

                          filled: false,

                          contentPadding:
                              EdgeInsets.zero,
                        ),

                        onChanged: (value) {
                          field.didChange(value);
                        },

                        onSubmitted: (_) {
                          _verify();
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Mensaje de validación del formulario.
            if (field.hasError) ...[
              const SizedBox(height: 8),

              Text(
                field.errorText!,

                style: const TextStyle(
                  color: _errorColor,
                  fontSize: 12,
                ),
              ),
            ],

            const SizedBox(height: 13),

            const Row(
              children: [
                Icon(
                  Icons.schedule_rounded,
                  color: _muted,
                  size: 17,
                ),

                SizedBox(width: 8),

                Expanded(
                  child: Text(
                    'El código vence en 15 minutos.',

                    style: TextStyle(
                      color: _muted,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  // ==========================================================
  // BOTÓN DE VERIFICACIÓN
  // ==========================================================

  Widget _buildVerifyButton() {
    return SizedBox(
      width: double.infinity,
      height: 57,

      child: ElevatedButton(
        onPressed: _isBusy ? null : _verify,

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
                      'Verificar código',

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
  // REENVÍO DEL CÓDIGO
  // ==========================================================

  Widget _buildResendSection() {
    return Column(
      children: [
        const Text(
          '¿No recibiste el mensaje?',

          style: TextStyle(
            color: _muted,
            fontSize: 13,
          ),
        ),

        TextButton(
          onPressed: _isBusy ? null : _resend,

          style: TextButton.styleFrom(
            foregroundColor: _blue,
          ),

          child: _isResending
              ? const Row(
                  mainAxisSize: MainAxisSize.min,

                  children: [
                    SizedBox(
                      height: 17,
                      width: 17,

                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: _blue,
                      ),
                    ),

                    SizedBox(width: 10),

                    Text(
                      'Enviando código...',

                      style: TextStyle(
                        fontSize: 13,
                      ),
                    ),
                  ],
                )

              : const Text(
                  'Reenviar código',

                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,

                    decoration:
                        TextDecoration.underline,

                    decorationColor: _blue,
                  ),
                ),
        ),
      ],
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
            _buildProgress(),

            const SizedBox(height: 25),

            const Text(
              'Revisa tu correo.',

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
              'Ingresa el código de 6 dígitos para '
              'continuar con la recuperación de tu cuenta.',

              style: TextStyle(
                color: _muted,
                fontSize: 14,
                height: 1.5,
              ),
            ),

            const SizedBox(height: 23),

            // Correo al que se solicitó el código.
            _buildEmailNotice(),

            const SizedBox(height: 25),

            // Seis casillas de verificación.
            _buildCodeInput(),

            const SizedBox(height: 25),

            // Errores originales del backend.
            if (_error != null) ...[
              ApiErrorView(error: _error!),

              const SizedBox(height: 16),
            ],

            _buildVerifyButton(),

            const SizedBox(height: 23),

            _buildResendSection(),

            const SizedBox(height: 12),

            const Divider(
              height: 1,
              thickness: 1,
              color: Color(0xFFDDDCD4),
            ),

            const SizedBox(height: 19),

            // Pie editorial.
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
// GRÁFICOS EDITORIALES DE VERIFICACIÓN
// Sobre, símbolo de confirmación y conexiones.
// Sin imágenes ni dependencias externas.
// ============================================================

class _VerifyEditorialPainter extends CustomPainter {
  const _VerifyEditorialPainter();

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
    ).clamp(0.55, 1.10).toDouble();

    // ========================================================
    // SOBRE DECORATIVO
    // ========================================================

    canvas.save();

    canvas.translate(
      w * 0.80,
      h * 0.46,
    );

    canvas.scale(scale);

    canvas.rotate(-math.pi / 11);

    _drawEnvelope(canvas, stroke);

    canvas.restore();

    // ========================================================
    // SÍMBOLO DE VERIFICACIÓN
    // ========================================================

    canvas.save();

    canvas.translate(
      w * 0.83,
      h * 0.81,
    );

    canvas.scale(scale);

    _drawCheck(canvas, stroke);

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
        w * 0.68,
        h * 0.27,
      ),

      5 * scale,

      stroke,
    );

    _drawPlus(
      canvas,

      Offset(
        w * 0.65,
        h * 0.83,
      ),

      5 * scale,

      stroke,
    );

    // ========================================================
    // PUNTOS DECORATIVOS
    // ========================================================

    final dots = [
      Offset(w * 0.69, h * 0.10),
      Offset(w * 0.95, h * 0.65),
      Offset(w * 0.65, h * 0.69),
      Offset(w * 0.94, h * 0.23),
    ];

    for (final dot in dots) {
      canvas.drawCircle(
        dot,
        2.6 * scale,
        fill,
      );
    }

    // ========================================================
    // LÍNEAS DE CONEXIÓN
    // ========================================================

    final connectionPaint = Paint()
      ..color = _cream.withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;

    final connection = Path()
      ..moveTo(
        w * 0.85,
        h * 0.24,
      )
      ..quadraticBezierTo(
        w * 0.98,
        h * 0.27,
        w * 0.96,
        h * 0.40,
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
  // DIBUJO DEL SOBRE
  // ==========================================================

  void _drawEnvelope(
    Canvas canvas,
    Paint paint,
  ) {
    final envelope = RRect.fromRectAndRadius(
      const Rect.fromLTWH(
        -42,
        -28,
        84,
        56,
      ),

      const Radius.circular(6),
    );

    canvas.drawRRect(envelope, paint);

    final flap = Path()
      ..moveTo(-40, -25)
      ..lineTo(0, 7)
      ..lineTo(40, -25);

    canvas.drawPath(flap, paint);

    canvas.drawLine(
      const Offset(-40, 25),
      const Offset(-12, -3),
      paint,
    );

    canvas.drawLine(
      const Offset(40, 25),
      const Offset(12, -3),
      paint,
    );
  }

  // ==========================================================
  // DIBUJO DE VERIFICACIÓN
  // ==========================================================

  void _drawCheck(
    Canvas canvas,
    Paint paint,
  ) {
    canvas.drawCircle(
      Offset.zero,
      22,
      paint,
    );

    final check = Path()
      ..moveTo(-10, 0)
      ..lineTo(-3, 8)
      ..lineTo(12, -9);

    canvas.drawPath(check, paint);
  }

  // ==========================================================
  // ESTRELLA EDITORIAL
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
    covariant _VerifyEditorialPainter oldDelegate,
  ) {
    return false;
  }
}
