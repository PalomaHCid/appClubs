
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/router/app_router.dart';
import '../../../data/models/register_data.dart';
import '../../common/widgets/api_error_view.dart';
import '../../providers/auth_provider.dart';

// ============================================================
// CLUBHUB — CAMPUS EDITION
// Registro de estudiantes en tres pasos.
// ============================================================

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() =>
      _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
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
  // VALIDACIONES Y CONTROLADORES
  // ==========================================================

  static final _emailRegExp =
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static final _boletaRegExp = RegExp(r'^\d{10}$');

  final _formKeys = List.generate(
    3,
    (_) => GlobalKey<FormState>(),
  );

  final _scrollController = ScrollController();

  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _secondLastNameController =
      TextEditingController();

  final _birthDateController = TextEditingController();
  final _boletaController = TextEditingController();
  final _emailController = TextEditingController();

  final _institutionalEmailController =
      TextEditingController();

  final _passwordController = TextEditingController();

  final _confirmPasswordController =
      TextEditingController();

  DateTime? _birthDate;

  int _currentStep = 0;

  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  ApiException? _error;

  static const _stepTitles = [
    'Información personal',
    'Información académica',
    'Seguridad de tu cuenta',
  ];

  static const _headlines = [
    'Aquí\nempieza\ntodo.',
    'Ideas que\nnos\nconectan.',
    'Tu espacio.\nTu nueva\nhistoria.',
  ];

  @override
  void dispose() {
    _scrollController.dispose();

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

  // ==========================================================
  // NAVEGACIÓN ENTRE PASOS
  // ==========================================================

  void _scrollToTop() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) {
        return;
      }

      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    });
  }

  void _nextStep() {
    if (_isLoading) return;

    final valid =
        _formKeys[_currentStep].currentState?.validate()
            ?? false;

    if (!valid) return;

    FocusScope.of(context).unfocus();

    if (_currentStep < 2) {
      setState(() {
        _currentStep++;
        _error = null;
      });

      _scrollToTop();
    } else {
      _register();
    }
  }

  void _previousStep() {
    if (_isLoading) return;

    FocusScope.of(context).unfocus();

    if (_currentStep > 0) {
      setState(() {
        _currentStep--;
        _error = null;
      });

      _scrollToTop();
    } else {
      _goToLogin();
    }
  }

  void _goToLogin() {
    if (_isLoading) return;

    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.login);
    }
  }

  // ==========================================================
  // SELECTOR DE FECHA DE NACIMIENTO
  // ==========================================================

  Future<void> _pickBirthDate() async {
    if (_isLoading) return;

    FocusScope.of(context).unfocus();

    final now = DateTime.now();

    final picked = await showDatePicker(
      context: context,

      initialDate:
          _birthDate ?? DateTime(now.year - 20),

      firstDate: DateTime(1900),
      lastDate: now,

      helpText: 'Fecha de nacimiento',
      cancelText: 'Cancelar',
      confirmText: 'Aceptar',

      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: _blue,
              onPrimary: _cream,
              surface: _paper,
              onSurface: _ink,
            ),
          ),

          child: child!,
        );
      },
    );

    if (picked == null || !mounted) return;

    setState(() {
      _birthDate = picked;

      _birthDateController.text =
          '${picked.day.toString().padLeft(2, '0')}/'
          '${picked.month.toString().padLeft(2, '0')}/'
          '${picked.year}';
    });
  }

  // ==========================================================
  // REGISTRO CON EL BACKEND ORIGINAL
  // ==========================================================

  Future<void> _register() async {
    if (_isLoading) return;

    // Comprueba los tres formularios antes de enviar.
    for (int i = 0; i < _formKeys.length; i++) {
      final form = _formKeys[i].currentState;

      if (form == null || !form.validate()) {
        setState(() {
          _currentStep = i;
        });

        _scrollToTop();
        return;
      }
    }

    if (_birthDate == null) {
      setState(() {
        _currentStep = 0;
      });

      _scrollToTop();
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _isLoading = true;
      _error = null;
    });

    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);

    try {
      // Se conserva el modelo RegisterData original.
      final result = await context
          .read<AuthProvider>()
          .registerStudent(
            RegisterData(
              firstName:
                  _firstNameController.text,

              lastName:
                  _lastNameController.text,

              secondLastName:
                  _secondLastNameController.text,

              birthDate: _birthDate!,

              personalEmail:
                  _emailController.text,

              institutionalEmail:
                  _institutionalEmailController.text,

              boleta:
                  _boletaController.text,

              password:
                  _passwordController.text,
            ),
          );

      // Cuenta creada correctamente.
      if (result.accountCreated && messenger.mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(
                  Icons.check_circle_outline,
                  color: Colors.white,
                ),

                SizedBox(width: 12),

                Expanded(
                  child: Text(
                    '¡Cuenta creada correctamente!',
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
      }

      // Si se creó la cuenta pero no se inició sesión,
      // se regresa al login.
      if (result.accountCreated && !result.isSuccess) {
        if (mounted) {
          if (router.canPop()) {
            router.pop();
          } else {
            router.go(AppRoutes.login);
          }
        }

        return;
      }

      // Si todo salió correctamente, GoRouter
      // redirige automáticamente al catálogo.

      if (mounted) {
        setState(() {
          _error = result.error;
        });
      }
    } on ApiException catch (error) {
      if (mounted) {
        setState(() {
          _error = error;
        });
      }
    } catch (_) {
      if (mounted) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text(
              'No se pudo completar el registro. '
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
  // VALIDADORES ORIGINALES
  // ==========================================================

  String? _required(String? value, String message) {
    if (value == null || value.trim().isEmpty) {
      return message;
    }

    return null;
  }

  String? _optionalEmail(String? value) {
    final text = value?.trim() ?? '';

    if (text.isEmpty) return null;

    if (!_emailRegExp.hasMatch(text)) {
      return 'Ingresa un correo válido';
    }

    if (text.toLowerCase() ==
        _emailController.text.trim().toLowerCase()) {
      return 'Debe ser distinto del correo personal';
    }

    return null;
  }

  // ==========================================================
  // DISEÑO DE CAMPOS — CAMPUS EDITION
  // ==========================================================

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

      errorMaxLines: 3,
    );
  }

  // Etiquetas superiores de los campos.
  Widget _label(
    String text, {
    bool optional = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),

      child: Wrap(
        spacing: 6,

        crossAxisAlignment: WrapCrossAlignment.center,

        children: [
          Text(
            text,

            style: const TextStyle(
              color: _ink,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),

          if (optional)
            const Text(
              '(Opcional)',

              style: TextStyle(
                color: _muted,
                fontSize: 11,
              ),
            ),
        ],
      ),
    );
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
              painter: _RegisterEditorialPainter(),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(
                23,
                7,
                23,
                19,
              ),

              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,

                children: [
                  // Navegación superior y logotipo.
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'Regresar',

                        onPressed: _isLoading
                            ? null
                            : _previousStep,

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

                  // Frase editorial que cambia por paso.
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,

                      child: AnimatedSwitcher(
                        duration: const Duration(
                          milliseconds: 250,
                        ),

                        layoutBuilder: (
                          currentChild,
                          previousChildren,
                        ) {
                          return Stack(
                            alignment:
                                Alignment.centerLeft,

                            children: [
                              ...previousChildren,

                              if (currentChild != null)
                                currentChild,
                            ],
                          );
                        },

                        child: SizedBox(
                          key: ValueKey(_currentStep),

                          width: double.infinity,

                          child: FittedBox(
                            fit: BoxFit.scaleDown,

                            alignment: Alignment.centerLeft,

                            child: Text(
                              _headlines[_currentStep],

                              style: const TextStyle(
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
                  ),

                  const SizedBox(height: 12),

                  const Text(
                    'HAZ QUE TUS IDEAS CONECTEN.',

                    style: TextStyle(
                      color: _cream,
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 1.3,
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
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,

          children: [
            Text(
              '0${_currentStep + 1} / 03',

              style: const TextStyle(
                color: _blue,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),

            const SizedBox(width: 15),

            Expanded(
              child: Text(
                _stepTitles[_currentStep],

                textAlign: TextAlign.right,

                style: const TextStyle(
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

                child: AnimatedContainer(
                  duration: const Duration(
                    milliseconds: 250,
                  ),

                  height: 5,

                  decoration: BoxDecoration(
                    color: index <= _currentStep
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
  // PASO 01 — INFORMACIÓN PERSONAL
  // ==========================================================

  Widget _buildPersonalStep() {
    return Form(
      key: _formKeys[0],

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,

        children: [
          _label('Nombre(s)'),

          TextFormField(
            controller: _firstNameController,

            enabled: !_isLoading,

            textCapitalization:
                TextCapitalization.words,

            textInputAction: TextInputAction.next,

            decoration: _decoration(
              hint: 'Ingresa tu nombre',
              icon: Icons.person_outline_rounded,
            ),

            validator: (value) =>
                _required(value, 'Ingresa tu nombre'),
          ),

          const SizedBox(height: 18),

          _label('Apellido paterno'),

          TextFormField(
            controller: _lastNameController,

            enabled: !_isLoading,

            textCapitalization:
                TextCapitalization.words,

            textInputAction: TextInputAction.next,

            decoration: _decoration(
              hint: 'Tu primer apellido',
              icon: Icons.person_outline_rounded,
            ),

            validator: (value) => _required(
              value,
              'Ingresa tu apellido paterno',
            ),
          ),

          const SizedBox(height: 18),

          _label(
            'Apellido materno',
            optional: true,
          ),

          TextFormField(
            controller: _secondLastNameController,

            enabled: !_isLoading,

            textCapitalization:
                TextCapitalization.words,

            textInputAction: TextInputAction.next,

            decoration: _decoration(
              hint: 'Tu segundo apellido',
              icon: Icons.person_outline_rounded,
            ),
          ),

          const SizedBox(height: 18),

          _label('Fecha de nacimiento'),

          TextFormField(
            controller: _birthDateController,

            enabled: !_isLoading,

            readOnly: true,

            onTap: _pickBirthDate,

            decoration: _decoration(
              hint: 'DD/MM/AAAA',
              icon: Icons.cake_outlined,

              suffix: const Icon(
                Icons.calendar_month_outlined,
                color: _blue,
                size: 21,
              ),
            ),

            validator: (_) {
              if (_birthDate == null) {
                return 'Selecciona tu fecha de nacimiento';
              }

              return null;
            },
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // PASO 02 — INFORMACIÓN ACADÉMICA
  // ==========================================================

  Widget _buildAcademicStep() {
    return Form(
      key: _formKeys[1],

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,

        children: [
          _label('Número de boleta'),

          TextFormField(
            controller: _boletaController,

            enabled: !_isLoading,

            keyboardType: TextInputType.number,

            textInputAction: TextInputAction.next,

            maxLength: 10,

            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
            ],

            decoration: _decoration(
              hint: 'Tu boleta de 10 dígitos',
              icon: Icons.badge_outlined,
            ).copyWith(
              counterText: '',
            ),

            validator: (value) {
              final text = value?.trim() ?? '';

              if (text.isEmpty) {
                return 'Ingresa tu boleta';
              }

              if (!_boletaRegExp.hasMatch(text)) {
                return 'La boleta debe tener 10 dígitos';
              }

              return null;
            },
          ),

          const SizedBox(height: 18),

          _label('Correo personal'),

          TextFormField(
            controller: _emailController,

            enabled: !_isLoading,

            keyboardType: TextInputType.emailAddress,

            textInputAction: TextInputAction.next,

            autocorrect: false,
            enableSuggestions: false,

            decoration: _decoration(
              hint: 'correo@ejemplo.com',
              icon: Icons.mail_outline_rounded,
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

          const SizedBox(height: 18),

          _label(
            'Correo institucional',
            optional: true,
          ),

          TextFormField(
            controller: _institutionalEmailController,

            enabled: !_isLoading,

            keyboardType: TextInputType.emailAddress,

            textInputAction: TextInputAction.done,

            autocorrect: false,
            enableSuggestions: false,

            decoration: _decoration(
              hint: 'Tu correo institucional',
              icon: Icons.school_outlined,
            ),

            validator: _optionalEmail,

            onFieldSubmitted: (_) {
              _nextStep();
            },
          ),

          const SizedBox(height: 18),

          // Nota informativa.
          Container(
            padding: const EdgeInsets.all(14),

            decoration: BoxDecoration(
              color: const Color(0xFFEEEEE7),

              borderRadius: BorderRadius.circular(11),
            ),

            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Icon(
                  Icons.info_outline_rounded,
                  color: _blue,
                  size: 20,
                ),

                SizedBox(width: 10),

                Expanded(
                  child: Text(
                    'Utilizarás tu correo personal '
                    'para iniciar sesión en ClubHub.',

                    style: TextStyle(
                      color: _muted,
                      fontSize: 12,
                      height: 1.5,
                    ),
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
  // PASO 03 — SEGURIDAD
  // ==========================================================

  Widget _buildSecurityStep() {
    return Form(
      key: _formKeys[2],

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,

        children: [
          _label('Contraseña'),

          TextFormField(
            controller: _passwordController,

            enabled: !_isLoading,

            obscureText: _obscurePassword,

            autocorrect: false,
            enableSuggestions: false,

            textInputAction: TextInputAction.next,

            decoration: _decoration(
              hint: 'Crea una contraseña',
              icon: Icons.lock_outline_rounded,

              suffix: IconButton(
                tooltip: _obscurePassword
                    ? 'Mostrar contraseña'
                    : 'Ocultar contraseña',

                onPressed: _isLoading
                    ? null
                    : () {
                        setState(() {
                          _obscurePassword =
                              !_obscurePassword;
                        });
                      },

                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,

                  color: _blue,
                  size: 21,
                ),
              ),
            ),

            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Ingresa una contraseña';
              }

              if (value.length < 8 ||
                  value.length > 72) {
                return 'Debe tener entre 8 y 72 caracteres';
              }

              return null;
            },
          ),

          const SizedBox(height: 10),

          const Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                color: _muted,
                size: 15,
              ),

              SizedBox(width: 7),

              Expanded(
                child: Text(
                  'Utiliza entre 8 y 72 caracteres.',

                  style: TextStyle(
                    color: _muted,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          _label('Confirmar contraseña'),

          TextFormField(
            controller: _confirmPasswordController,

            enabled: !_isLoading,

            obscureText: _obscureConfirmPassword,

            autocorrect: false,
            enableSuggestions: false,

            textInputAction: TextInputAction.done,

            onFieldSubmitted: (_) {
              _nextStep();
            },

            decoration: _decoration(
              hint: 'Repite tu contraseña',
              icon: Icons.lock_outline_rounded,

              suffix: IconButton(
                tooltip: _obscureConfirmPassword
                    ? 'Mostrar contraseña'
                    : 'Ocultar contraseña',

                onPressed: _isLoading
                    ? null
                    : () {
                        setState(() {
                          _obscureConfirmPassword =
                              !_obscureConfirmPassword;
                        });
                      },

                icon: Icon(
                  _obscureConfirmPassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,

                  color: _blue,
                  size: 21,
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

          const SizedBox(height: 23),

          _buildStudentNotice(),
        ],
      ),
    );
  }

  // ==========================================================
  // AVISO DEL ROL DE ESTUDIANTE
  // ==========================================================

  Widget _buildStudentNotice() {
    return Container(
      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: const Color(0xFFE8EBFA),

        borderRadius: BorderRadius.circular(11),

        border: Border.all(
          color: const Color(0xFFD1DAF5),
        ),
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
                  'Cuenta de estudiante',

                  style: TextStyle(
                    color: _ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),

                SizedBox(height: 5),

                Text(
                  'Al registrarte, tu cuenta tendrá '
                  'el rol de estudiante.',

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

  Widget _buildMainButton() {
    return SizedBox(
      width: double.infinity,
      height: 57,

      child: ElevatedButton(
        onPressed: _isLoading ? null : _nextStep,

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

            : Row(
                children: [
                  Expanded(
                    child: Text(
                      _currentStep == 2
                          ? 'Crear cuenta'
                          : 'Continuar',

                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),

                  const Icon(
                    Icons.north_east_rounded,
                    size: 23,
                  ),
                ],
              ),
      ),
    );
  }

  // ==========================================================
  // FORMULARIOS POR PASO
  // Los tres permanecen montados para conservar sus datos
  // y permitir validar nuevamente antes del registro.
  // ==========================================================

  Widget _buildStepForms() {
    final forms = [
      _buildPersonalStep(),
      _buildAcademicStep(),
      _buildSecurityStep(),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,

      children: List.generate(3, (index) {
        final active = index == _currentStep;

        return Offstage(
          offstage: !active,

          child: ExcludeFocus(
            excluding: !active,

            child: TickerMode(
              enabled: active,
              child: forms[index],
            ),
          ),
        );
      }),
    );
  }

  // ==========================================================
  // CONTENEDOR PRINCIPAL DEL REGISTRO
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

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,

        children: [
          const Text(
            'Crea tu cuenta.',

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
            'Forma parte de la comunidad ESCOM.',

            style: TextStyle(
              color: _muted,
              fontSize: 14,
              height: 1.5,
            ),
          ),

          const SizedBox(height: 25),

          _buildProgress(),

          const SizedBox(height: 25),

          _buildStepForms(),

          const SizedBox(height: 26),

          // Manejo original de errores de la API.
          if (_error != null) ...[
            ApiErrorView(error: _error!),

            const SizedBox(height: 16),
          ],

          _buildMainButton(),

          // Regresar al paso anterior.
          if (_currentStep > 0) ...[
            const SizedBox(height: 12),

            OutlinedButton.icon(
              onPressed: _isLoading
                  ? null
                  : _previousStep,

              icon: const Icon(
                Icons.arrow_back_rounded,
                size: 18,
              ),

              label: const Text('Regresar'),

              style: OutlinedButton.styleFrom(
                foregroundColor: _blue,

                minimumSize: const Size(
                  double.infinity,
                  48,
                ),

                side: const BorderSide(
                  color: _border,
                ),

                shape: RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.circular(11),
                ),
              ),
            ),
          ],

          const SizedBox(height: 17),

          // Regreso al inicio de sesión.
          Wrap(
            alignment: WrapAlignment.center,

            crossAxisAlignment:
                WrapCrossAlignment.center,

            spacing: 3,

            children: [
              const Text(
                '¿Ya tienes cuenta?',

                style: TextStyle(
                  color: _muted,
                  fontSize: 13,
                ),
              ),

              TextButton(
                onPressed: _isLoading
                    ? null
                    : _goToLogin,

                style: TextButton.styleFrom(
                  foregroundColor: _blue,

                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                  ),
                ),

                child: const Text(
                  'Inicia sesión',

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
    );
  }

  // ==========================================================
  // ESTRUCTURA RESPONSIVA DE LA PANTALLA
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
                controller: _scrollController,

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
                          // Encabezado editorial.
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
// GRÁFICOS EDITORIALES — CAMPUS EDITION
// Círculos concéntricos y estrella geométrica.
// No utiliza imágenes ni dependencias externas.
// ============================================================

class _RegisterEditorialPainter extends CustomPainter {
  const _RegisterEditorialPainter();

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

    // Círculos concéntricos.
    // Se mantienen del lado derecho para no
    // interferir con el texto principal.

    final ringPaint = Paint()
      ..color = _cream.withValues(alpha: 0.72)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..isAntiAlias = true;

    canvas.save();

    canvas.translate(
      w * 1.02,
      h * 0.80,
    );

    canvas.rotate(-math.pi / 5);

    for (int i = 0; i < 8; i++) {
      final radius = 29.0 + i * 11.0;

      canvas.drawOval(
        Rect.fromCenter(
          center: Offset.zero,

          width: radius * 2,

          height: radius * 2.65,
        ),

        ringPaint,
      );
    }

    canvas.restore();

    // Estrella geométrica de ocho puntas.
    final starCenter = Offset(
      w * 0.86,
      h * 0.17,
    );

    final starRadius = 23.0;

    final starPaint = Paint()
      ..color = _cream
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    for (int i = 0; i < 8; i++) {
      final angle = i * math.pi / 4;

      final end = Offset(
        starCenter.dx +
            math.cos(angle) * starRadius,

        starCenter.dy +
            math.sin(angle) * starRadius,
      );

      canvas.drawLine(
        starCenter,
        end,
        starPaint,
      );
    }

    // Pequeño detalle gráfico.
    canvas.drawCircle(
      Offset(
        w * 0.73,
        h * 0.12,
      ),

      2.5,

      Paint()..color = _cream,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(
    covariant _RegisterEditorialPainter oldDelegate,
  ) {
    return false;
  }
}
