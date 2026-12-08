
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/router/app_router.dart';
import '../../../data/models/user_model.dart';
import '../../common/theme/campus_theme.dart';
import '../../providers/auth_provider.dart';
import 'profile_edit_screen.dart';

// ============================================================
// CLUBHUB — CAMPUS EDITION
// Perfil editorial minimalista.
// ============================================================

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isLoggingOut = false;
  bool _isRefreshing = false;

  bool get _isBusy => _isLoggingOut || _isRefreshing;

  // ==========================================================
  // NAVEGACIÓN
  // ==========================================================

  void _goBack() {
    if (_isLoggingOut) return;

    if (context.canPop()) {
      context.pop();
    }
  }

  // ==========================================================
  // ACTUALIZACIÓN DEL PERFIL
  // ==========================================================

  Future<void> _refreshProfile() async {
    if (_isBusy) return;

    setState(() {
      _isRefreshing = true;
    });

    try {
      await context.read<AuthProvider>().loadProfile();
    } finally {
      if (mounted) {
        setState(() {
          _isRefreshing = false;
        });
      }
    }
  }

  // ==========================================================
  // CIERRE DE SESIÓN
  // ==========================================================

  Future<void> _logout() async {
    if (_isBusy) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: CampusTheme.paper,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            '¿Nos vemos pronto?',
            style: CampusTheme.sectionTitle,
          ),
          content: const Text(
            '¿Estás seguro de que deseas cerrar '
            'tu sesión en ClubHub?',
            style: CampusTheme.body,
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              style: TextButton.styleFrom(
                foregroundColor: CampusTheme.muted,
              ),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              style: CampusTheme.primaryButton,
              child: const Text('Cerrar sesión'),
            ),
          ],
        );
      },
    );

    if (!mounted || confirm != true) return;

    setState(() {
      _isLoggingOut = true;
    });

    try {
      await context.read<AuthProvider>().logout();

      if (!mounted) return;

      context.go(AppRoutes.login);
    } finally {
      if (mounted) {
        setState(() {
          _isLoggingOut = false;
        });
      }
    }
  }

  // ==========================================================
  // DATOS DINÁMICOS DEL USUARIO
  // ==========================================================

  String _displayName(UserModel profile) {
    final name = profile.fullName.trim();

    return name.isEmpty ? 'Usuario ClubHub' : name;
  }

  String _initials(String fullName) {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();

    if (parts.isEmpty) return 'CH';

    return parts
        .take(2)
        .map((part) => part.characters.first)
        .join()
        .toUpperCase();
  }

  String _capitalize(String value) {
    if (value.isEmpty) return value;

    final first = value.characters.first;

    return first.toUpperCase() +
        value.substring(first.length);
  }

  // ==========================================================
  // BARRA SUPERIOR MINIMALISTA
  // ==========================================================

  Widget _buildTopBar() {
    return Container(
      color: CampusTheme.paper,
      padding: const EdgeInsets.fromLTRB(12, 8, 24, 14),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Regresar al inicio',
            onPressed: _isLoggingOut ? null : _goBack,
            icon: const Icon(
              Icons.arrow_back_rounded,
              color: CampusTheme.ink,
              size: 24,
            ),
          ),

          const SizedBox(width: 4),

          Expanded(
            child: Text(
              'clubhub.',
              style: CampusTheme.logo.copyWith(
                fontSize: 29,
                letterSpacing: -1.7,
              ),
            ),
          ),

          const Text(
            'PERFIL / 01',
            style: TextStyle(
              color: CampusTheme.muted,
              fontSize: 10,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // ETIQUETA EDITORIAL Y ACTUALIZACIÓN
  // ==========================================================

  Widget _buildEditorialLabel() {
    return Row(
      children: [
        const Expanded(
          child: Text(
            'ESTA ES TU COMUNIDAD.',
            style: CampusTheme.editorialLabel,
          ),
        ),

        IconButton(
          tooltip: 'Actualizar perfil',
          onPressed: _isBusy ? null : _refreshProfile,
          icon: _isRefreshing
              ? const SizedBox(
                  height: 19,
                  width: 19,
                  child: CircularProgressIndicator(
                    color: CampusTheme.blue,
                    strokeWidth: 2,
                  ),
                )
              : const Icon(
                  Icons.refresh_rounded,
                  color: CampusTheme.blue,
                  size: 22,
                ),
        ),
      ],
    );
  }

  // ==========================================================
  // PÓSTER GRÁFICO DEL USUARIO
  // ==========================================================

  Widget _buildPortrait(UserModel profile) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(5),
      child: Container(
        height: 205,
        width: double.infinity,
        color: const Color(0xFFEAE8DA),
        child: Stack(
          fit: StackFit.expand,
          children: [
            const CustomPaint(
              painter: _EditorialPortraitPainter(),
            ),

            // Avatar asimétrico de iniciales.
            Center(
              child: Transform.rotate(
                angle: -math.pi / 20,
                child: Container(
                  width: 123,
                  height: 148,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: CampusTheme.blue,
                    borderRadius: BorderRadius.circular(65),
                  ),

                  // El texto permanece recto.
                  child: Transform.rotate(
                    angle: math.pi / 20,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          _initials(profile.fullName),
                          style: const TextStyle(
                            color: CampusTheme.cream,
                            fontSize: 55,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -3,
                            height: 1,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Etiquetas inferiores del póster.
            const Positioned(
              left: 13,
              right: 13,
              bottom: 13,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'THE CAMPUS CLUB.',
                      style: TextStyle(
                        color: CampusTheme.blue,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                      ),
                    ),
                  ),
                  Text(
                    'ESCOM',
                    style: TextStyle(
                      color: CampusTheme.blue,
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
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
  // NOMBRE CON TIPOGRAFÍA EDITORIAL
  // ==========================================================

  Widget _buildName(UserModel profile) {
    final name = _displayName(profile);

    final parts = name.split(RegExp(r'\s+'));

    final firstName = _capitalize(parts.first);

    final remainingName = parts
        .skip(1)
        .map(_capitalize)
        .join(' ');

    const nameStyle = TextStyle(
      fontSize: 48,
      fontWeight: FontWeight.w900,
      letterSpacing: -2.8,
      height: 1.03,
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                remainingName.isEmpty
                    ? '$firstName.'
                    : firstName,
                style: nameStyle.copyWith(
                  color: CampusTheme.ink,
                ),
              ),

              if (remainingName.isNotEmpty)
                Text(
                  '$remainingName.',
                  style: nameStyle.copyWith(
                    color: CampusTheme.blue,
                  ),
                ),
            ],
          ),
        ),

        const SizedBox(width: 12),

        const Padding(
          padding: EdgeInsets.only(top: 8),
          child: Icon(
            Icons.north_east_rounded,
            color: CampusTheme.blue,
            size: 40,
          ),
        ),
      ],
    );
  }

  // ==========================================================
  // IDENTIFICACIÓN DEL ROL
  // ==========================================================

  Widget _buildRole(UserModel profile) {
    return Wrap(
      spacing: 12,
      runSpacing: 10,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 8,
          ),
          decoration: BoxDecoration(
            color: CampusTheme.blue,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            profile.role.label.toUpperCase(),
            style: const TextStyle(
              color: CampusTheme.cream,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.9,
            ),
          ),
        ),

        const Text(
          'ESCOM · IPN',
          style: TextStyle(
            color: CampusTheme.muted,
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.1,
          ),
        ),
      ],
    );
  }

  // ==========================================================
  // INFORMACIÓN PERSONAL
  // ==========================================================

  Widget _buildInformation(UserModel profile) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Mi información.',
          style: TextStyle(
            color: CampusTheme.ink,
            fontSize: 26,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.9,
          ),
        ),

        const SizedBox(height: 23),

        _EditorialInfo(
          number: '01',
          label: 'NOMBRE COMPLETO',
          value: _displayName(profile),
        ),

        const _EditorialDivider(),

        _EditorialInfo(
          number: '02',
          label: 'CORREO PERSONAL',
          value: profile.email.trim().isEmpty
              ? 'No disponible'
              : profile.email,
        ),

        const _EditorialDivider(),

        _EditorialInfo(
          number: '03',
          label: 'TIPO DE USUARIO',
          value: profile.role.label,
        ),

        const _EditorialDivider(),
      ],
    );
  }

  // ==========================================================
  // BOTÓN DE CIERRE DE SESIÓN
  // ==========================================================

  Widget _buildLogoutButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: _isBusy ? null : _logout,

        style: ElevatedButton.styleFrom(
          backgroundColor: CampusTheme.ink,
          foregroundColor: CampusTheme.cream,
          disabledBackgroundColor:
              CampusTheme.ink.withValues(alpha: 0.5),
          disabledForegroundColor: CampusTheme.cream,
          elevation: 0,
          padding: const EdgeInsets.symmetric(
            horizontal: 19,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),

        child: _isLoggingOut
            ? const SizedBox(
                height: 22,
                width: 22,
                child: CircularProgressIndicator(
                  color: CampusTheme.cream,
                  strokeWidth: 2.5,
                ),
              )
            : const Row(
                children: [
                  Expanded(
                    child: Text(
                      'Cerrar sesión',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),

                  Icon(
                    Icons.logout_rounded,
                    size: 22,
                  ),
                ],
              ),
      ),
    );
  }

  // ==========================================================
  // PIE EDITORIAL
  // ==========================================================

  Widget _buildFooter() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Text(
        'HECHO PARA LA COMUNIDAD ESCOM',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: CampusTheme.muted,
          fontSize: 9,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.1,
        ),
      ),
    );
  }

  // ==========================================================
  // CONTENIDO DEL PERFIL
  // ==========================================================

  Widget _buildProfile(UserModel profile) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: 580,
        ),

        child: RefreshIndicator(
          color: CampusTheme.blue,
          backgroundColor: CampusTheme.paper,
          onRefresh: _refreshProfile,

          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),

            padding: const EdgeInsets.fromLTRB(
              24, 13, 24, 25,
            ),

            children: [
              // Etiqueta editorial.
              _buildEditorialLabel(),

              const SizedBox(height: 11),

              // Póster con iniciales.
              _buildPortrait(profile),

              const SizedBox(height: 24),

              // Nombre en gran formato.
              _buildName(profile),

              const SizedBox(height: 18),

              // Rol y comunidad.
              _buildRole(profile),

              const SizedBox(height: 25),

              const Divider(
                height: 1,
                color: CampusTheme.border,
              ),

              const SizedBox(height: 25),

              // Datos del usuario.
              _buildInformation(profile),

              const SizedBox(height: 13),

              OutlinedButton.icon(onPressed: _isBusy ? null : () async { final saved = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => const ProfileEditScreen())); if (mounted && saved == true) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Perfil actualizado.'))); }, icon: const Icon(Icons.edit_outlined), label: const Text('Editar perfil')),
              OutlinedButton.icon(onPressed: _isBusy ? null : () async { final saved = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => const ProfileEditScreen(password: true))); if (mounted && saved == true) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Contraseña actualizada.'))); }, icon: const Icon(Icons.lock_outline), label: const Text('Cambiar contraseña')),
              // Cierre de sesión.
              _buildLogoutButton(),

              const SizedBox(height: 20),

              _buildFooter(),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================================
  // ESTADO DE PERFIL NO DISPONIBLE
  // ==========================================================

  Widget _buildUnavailableProfile() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.person_off_outlined,
              color: CampusTheme.blue,
              size: 60,
            ),

            const SizedBox(height: 24),

            const Text(
              'No encontramos tu perfil.',
              style: CampusTheme.headline,
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 14),

            const Text(
              'No se pudo cargar tu información. '
              'Intenta actualizar los datos de tu cuenta.',
              style: CampusTheme.body,
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 25),

            ElevatedButton(
              onPressed: _isBusy ? null : _refreshProfile,
              style: CampusTheme.primaryButton,
              child: Text(
                _isRefreshing
                    ? 'Actualizando...'
                    : 'Reintentar',
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================
  // ESTRUCTURA PRINCIPAL
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();

    final profile = authProvider.profile;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: CampusTheme.paper,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,

        systemNavigationBarColor: CampusTheme.paper,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarDividerColor: CampusTheme.paper,
        systemNavigationBarContrastEnforced: false,
      ),

      child: Scaffold(
        backgroundColor: CampusTheme.paper,

        body: SafeArea(
          child: Column(
            children: [
              _buildTopBar(),

              const Divider(
                height: 1,
                color: CampusTheme.divider,
              ),

              Expanded(
                child: profile == null
                    ? authProvider.isLoadingProfile
                        ? const Center(
                            child: CircularProgressIndicator(
                              color: CampusTheme.blue,
                            ),
                          )
                        : _buildUnavailableProfile()
                    : _buildProfile(profile),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// COMPONENTE EDITORIAL DE INFORMACIÓN
// ============================================================

class _EditorialInfo extends StatelessWidget {
  const _EditorialInfo({
    required this.number,
    required this.label,
    required this.value,
  });

  final String number;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        Text(
          '$number / $label',
          style: const TextStyle(
            color: CampusTheme.blue,
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.9,
          ),
        ),

        const SizedBox(height: 9),

        SelectableText(
          value,
          style: const TextStyle(
            color: CampusTheme.ink,
            fontSize: 16,
            fontWeight: FontWeight.w600,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}

// ============================================================
// DIVISOR EDITORIAL
// ============================================================

class _EditorialDivider extends StatelessWidget {
  const _EditorialDivider();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 18),
      child: Divider(
        height: 1,
        color: CampusTheme.divider,
      ),
    );
  }
}

// ============================================================
// PATRÓN GRÁFICO DEL PÓSTER
// No utiliza imágenes ni dependencias adicionales.
// ============================================================

class _EditorialPortraitPainter extends CustomPainter {
  const _EditorialPortraitPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final center = Offset(
      w / 2,
      h / 2,
    );

    canvas.save();
    canvas.clipRect(Offset.zero & size);

    // Círculos concéntricos.
    final circlePaint = Paint()
      ..color = CampusTheme.blue.withValues(alpha: 0.19)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..isAntiAlias = true;

    for (int i = 0; i < 7; i++) {
      canvas.drawCircle(
        center,
        55.0 + i * 15.0,
        circlePaint,
      );
    }

    // Estrella geométrica.
    final detailPaint = Paint()
      ..color = CampusTheme.blue
      ..strokeWidth = 2.3
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;

    final starCenter = Offset(
      w * 0.87,
      h * 0.20,
    );

    for (int i = 0; i < 8; i++) {
      final angle = i * math.pi / 4;

      canvas.drawLine(
        starCenter,
        Offset(
          starCenter.dx + math.cos(angle) * 17,
          starCenter.dy + math.sin(angle) * 17,
        ),
        detailPaint,
      );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(
    covariant _EditorialPortraitPainter oldDelegate,
  ) => false;
}
