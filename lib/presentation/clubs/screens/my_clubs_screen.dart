
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/router/app_router.dart';
import '../../../data/models/my_club_model.dart';

import '../../common/theme/campus_theme.dart';
import '../../common/widgets/api_error_view.dart';
import '../../common/widgets/campus_bottom_nav.dart';

import '../../providers/auth_provider.dart';
import '../../providers/my_clubs_provider.dart';

import '../widgets/club_cover.dart';

// ============================================================
// CLUBHUB — CAMPUS EDITION
// Pantalla de comunidades del estudiante.
// ============================================================

class MyClubsScreen extends StatelessWidget {
  const MyClubsScreen({super.key});

  // ==========================================================
  // NAVEGACIÓN
  // ==========================================================

  void _goBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.catalog);
    }
  }

  void _navigateToCatalog(
    BuildContext context, {
    required bool explore,
  }) {
    if (context.canPop()) {
      context.pop<String>(
        explore ? 'explore' : 'home',
      );
    } else {
      context.go(AppRoutes.catalog);
    }
  }

  void _onNavigationSelected(
    BuildContext context,
    int index,
  ) {
    switch (index) {
      case CampusBottomNav.homeIndex:
        _navigateToCatalog(
          context,
          explore: false,
        );
        break;

      case CampusBottomNav.exploreIndex:
        _navigateToCatalog(
          context,
          explore: true,
        );
        break;

      case CampusBottomNav.myClubsIndex:
        // Ya estamos en Mis clubes.
        break;

      case CampusBottomNav.profileIndex:
        context.push(AppRoutes.profile);
        break;
    }
  }

  void _openClub(
    BuildContext context,
    MyClubModel membership,
  ) {
    context.push(
      AppRoutes.clubDetail(membership.id),
    );
  }

  // ==========================================================
  // ENCABEZADO SUPERIOR
  // ==========================================================

  Widget _buildTopBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        12, 8, 24, 14,
      ),

      child: Row(
        children: [
          IconButton(
            tooltip: 'Regresar',

            onPressed: () => _goBack(context),

            icon: const Icon(
              Icons.arrow_back_rounded,
              color: CampusTheme.ink,
            ),
          ),

          const SizedBox(width: 5),

          Expanded(
            child: Text(
              'clubhub.',

              style: CampusTheme.logo.copyWith(
                fontSize: 29,
              ),
            ),
          ),

          const Text(
            'COMUNIDAD / 02',

            style: TextStyle(
              color: CampusTheme.muted,
              fontSize: 10,
              fontWeight: FontWeight.w600,
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // BIENVENIDA EDITORIAL
  // ==========================================================

  Widget _buildWelcome() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        const Text(
          'TU RED / TUS EXPERIENCIAS',

          style: CampusTheme.editorialLabel,
        ),

        const SizedBox(height: 17),

        Row(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,

                children: [
                  Text(
                    'Somos',

                    style: CampusTheme.headline.copyWith(
                      fontSize: 40,
                    ),
                  ),

                  Text(
                    'comunidad.',

                    style: CampusTheme.headline.copyWith(
                      color: CampusTheme.blue,
                      fontSize: 40,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(width: 8),

            const SizedBox(
              width: 49,
              height: 49,

              child: CustomPaint(
                painter: _CommunitySymbolPainter(),
              ),
            ),
          ],
        ),

        const SizedBox(height: 16),

        const Text(
          'Aquí comienza todo lo que construyes '
          'con los demás.',

          style: CampusTheme.body,
        ),
      ],
    );
  }

  // ==========================================================
  // CONTADOR DE COMUNIDADES
  // ==========================================================

  Widget _buildParticipation(
    MyClubsProvider provider,
  ) {
    final count = provider.totalClubs
        .toString()
        .padLeft(2, '0');

    return ClipRRect(
      borderRadius: BorderRadius.circular(15),

      child: Container(
        width: double.infinity,

        color: CampusTheme.blue,

        child: Stack(
          children: [
            const Positioned.fill(
              child: CustomPaint(
                painter: _ParticipationPainter(),
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(22),

              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,

                children: [
                  const Text(
                    'TU PARTICIPACIÓN',

                    style: TextStyle(
                      color: CampusTheme.cream,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.3,
                    ),
                  ),

                  const SizedBox(height: 10),

                  Text(
                    '$count.',

                    style: const TextStyle(
                      color: CampusTheme.cream,
                      fontSize: 65,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -3.5,
                      height: 1,
                    ),
                  ),

                  const SizedBox(height: 12),

                  Text(
                    provider.totalClubs == 1
                        ? 'Comunidad inscrita'
                        : 'Comunidades inscritas',

                    style: const TextStyle(
                      color: CampusTheme.cream,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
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
  // TÍTULO DE MIS CLUBES
  // ==========================================================

  Widget _buildSectionTitle(
    MyClubsProvider provider,
  ) {
    return Row(
      children: [
        const Expanded(
          child: Text(
            'Mis clubes.',

            style: CampusTheme.sectionTitle,
          ),
        ),

        IconButton(
          tooltip: 'Actualizar mis clubes',

          onPressed:
              provider.isLoading || provider.isProcessing
                  ? null
                  : () => provider.refresh(),

          icon: provider.isLoading
              ? const SizedBox(
                  height: 20,
                  width: 20,

                  child: CircularProgressIndicator(
                    color: CampusTheme.blue,
                    strokeWidth: 2,
                  ),
                )

              : const Icon(
                  Icons.refresh_rounded,
                  color: CampusTheme.blue,
                ),
        ),
      ],
    );
  }

  // ==========================================================
  // ESTADO VACÍO
  // El estudiante aún no pertenece a ningún club.
  // ==========================================================

  Widget _buildEmptyState(BuildContext context) {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(24),

      decoration: BoxDecoration(
        color: CampusTheme.softBackground,

        borderRadius: BorderRadius.circular(15),

        border: Border.all(
          color: CampusTheme.divider,
        ),
      ),

      child: Column(
        children: [
          const Text(
            '01 / UN NUEVO COMIENZO',

            style: CampusTheme.editorialLabel,

            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 22),

          Container(
            height: 95,
            width: 95,

            decoration: const BoxDecoration(
              color: CampusTheme.blue,
              shape: BoxShape.circle,
            ),

            child: const Icon(
              Icons.group_add_outlined,
              size: 43,
              color: CampusTheme.cream,
            ),
          ),

          const SizedBox(height: 24),

          const Text(
            'Encuentra tu comunidad.',

            style: CampusTheme.sectionTitle,

            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 13),

          const Text(
            'Todavía no perteneces a ningún club. '
            'Explora las comunidades de ESCOM '
            'y comienza una nueva experiencia.',

            style: CampusTheme.body,

            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 24),

          SizedBox(
            width: double.infinity,

            child: ElevatedButton.icon(
              onPressed: () => _navigateToCatalog(
                context,
                explore: true,
              ),

              style: CampusTheme.primaryButton,

              icon: const Icon(
                Icons.explore_outlined,
              ),

              label: const Text(
                'Explorar clubes',
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // ESTADO DE ERROR
  // ==========================================================

  Widget _buildError(MyClubsProvider provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,

      children: [
        ApiErrorView(
          error: provider.error!,
        ),

        const SizedBox(height: 15),

        ElevatedButton.icon(
          onPressed:
              provider.isLoading || provider.isProcessing
                  ? null
                  : () => provider.refresh(),

          style: CampusTheme.primaryButton,

          icon: const Icon(
            Icons.refresh_rounded,
          ),

          label: const Text(
            'Reintentar',
          ),
        ),
      ],
    );
  }

  // ==========================================================
  // LISTA DE INSCRIPCIONES
  // ==========================================================

  Widget _buildMemberships(
    BuildContext context,
    MyClubsProvider provider,
  ) {
    // Primera carga.
    if (provider.isLoading && !provider.hasLoaded) {
      return const Padding(
        padding: EdgeInsets.all(40),

        child: Center(
          child: CircularProgressIndicator(
            color: CampusTheme.blue,
          ),
        ),
      );
    }

    // Error devuelto por la API.
    if (provider.error != null) {
      return _buildError(provider);
    }

    // Esperando la primera consulta.
    if (!provider.hasLoaded) {
      return const Padding(
        padding: EdgeInsets.all(40),

        child: Center(
          child: CircularProgressIndicator(
            color: CampusTheme.blue,
          ),
        ),
      );
    }

    // El estudiante no tiene clubes.
    if (provider.isEmpty) {
      return _buildEmptyState(context);
    }

    // Inscripciones reales.
    return Column(
      children: [
        for (final membership in provider.clubs)
          Padding(
            padding: const EdgeInsets.only(
              bottom: 14,
            ),

            child: _MembershipCard(
              membership: membership,

              onTap: () {
                _openClub(context, membership);
              },
            ),
          ),
      ],
    );
  }

  // ==========================================================
  // BOTÓN PARA EXPLORAR MÁS CLUBES
  // ==========================================================

  Widget _buildExploreButton(BuildContext context) {
    return OutlinedButton(
      onPressed: () => _navigateToCatalog(
        context,
        explore: true,
      ),

      style: OutlinedButton.styleFrom(
        foregroundColor: CampusTheme.blue,

        minimumSize: const Size(
          double.infinity,
          54,
        ),

        side: const BorderSide(
          color: CampusTheme.blue,
        ),

        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),

      child: const Row(
        children: [
          Expanded(
            child: Text(
              'Descubre más comunidades',

              style: TextStyle(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),

          Icon(
            Icons.north_east_rounded,
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // PIE EDITORIAL
  // ==========================================================

  Widget _buildFooter() {
    return const Column(
      children: [
        Divider(
          color: CampusTheme.divider,
        ),

        SizedBox(height: 12),

        Row(
          children: [
            Expanded(
              child: Text(
                'HECHO PARA LA COMUNIDAD ESCOM',

                style: TextStyle(
                  color: CampusTheme.muted,
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
              ),
            ),

            Icon(
              Icons.auto_awesome_outlined,
              color: CampusTheme.blue,
              size: 21,
            ),
          ],
        ),
      ],
    );
  }

  // ==========================================================
  // ACCESO RESTRINGIDO
  // Solo los estudiantes pueden consultar Mis clubes.
  // ==========================================================

  Widget _buildRestricted(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(25),

        child: Column(
          mainAxisSize: MainAxisSize.min,

          children: [
            const Icon(
              Icons.lock_outline_rounded,
              color: CampusTheme.blue,
              size: 48,
            ),

            const SizedBox(height: 20),

            const Text(
              'Acceso no disponible.',

              style: CampusTheme.sectionTitle,

              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 12),

            const Text(
              'Esta sección está disponible '
              'únicamente para estudiantes.',

              style: CampusTheme.body,

              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 24),

            ElevatedButton(
              onPressed: () => _goBack(context),

              style: CampusTheme.primaryButton,

              child: const Text(
                'Regresar',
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
    final auth = context.watch<AuthProvider>();

    final provider =
        context.watch<MyClubsProvider>();

    final isStudent =
        auth.profile?.isStudent ?? false;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: CampusTheme.paper,

        statusBarIconBrightness: Brightness.dark,

        statusBarBrightness: Brightness.light,

        systemNavigationBarColor: CampusTheme.paper,

        systemNavigationBarIconBrightness:
            Brightness.dark,

        systemNavigationBarDividerColor:
            CampusTheme.paper,

        systemNavigationBarContrastEnforced: false,
      ),

      child: Scaffold(
        backgroundColor: CampusTheme.paper,

        // ====================================================
        // MENÚ INFERIOR
        // ====================================================

        bottomNavigationBar: isStudent
            ? CampusBottomNav(
                selectedIndex:
                    CampusBottomNav.myClubsIndex,

                showMyClubs: true,

                onSelected: (index) {
                  _onNavigationSelected(
                    context,
                    index,
                  );
                },
              )
            : null,

        // ====================================================
        // CONTENIDO PRINCIPAL
        // ====================================================

        body: SafeArea(
          bottom: !isStudent,

          child: Column(
            children: [
              // Encabezado fijo.
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 650,
                  ),

                  child: _buildTopBar(context),
                ),
              ),

              const Divider(
                height: 1,
                color: CampusTheme.divider,
              ),

              Expanded(
                child: !isStudent
                    ? _buildRestricted(context)

                    : Center(
                        child: ConstrainedBox(
                          constraints:
                              const BoxConstraints(
                            maxWidth: 650,
                          ),

                          child: RefreshIndicator(
                            color: CampusTheme.blue,

                            backgroundColor:
                                CampusTheme.paper,

                            onRefresh: () async {
                              if (!provider.isProcessing) {
                                await provider.refresh();
                              }
                            },

                            child: ListView(
                              physics:
                                  const AlwaysScrollableScrollPhysics(),

                              padding:
                                  const EdgeInsets.fromLTRB(
                                24, 25, 24, 30,
                              ),

                              children: [
                                // Bienvenida editorial.
                                _buildWelcome(),

                                const SizedBox(height: 16),
                                ElevatedButton.icon(
                                  style: CampusTheme.primaryButton,
                                  onPressed: () async {
                                    await context.push(AppRoutes.myPostulaciones);
                                    if (context.mounted) {
                                      await context.read<MyClubsProvider>().refresh();
                                    }
                                  },
                                  icon: const Icon(Icons.assignment_outlined),
                                  label: const Text('Mis postulaciones'),
                                ),

                                const SizedBox(height: 26),

                                // Contador de inscripciones.
                                if (provider.hasLoaded &&
                                    provider.error == null) ...[
                                  _buildParticipation(
                                    provider,
                                  ),

                                  const SizedBox(height: 24),
                                ],

                                // Título y actualización.
                                _buildSectionTitle(
                                  provider,
                                ),

                                const SizedBox(height: 14),

                                // Lista de clubes.
                                _buildMemberships(
                                  context,
                                  provider,
                                ),

                                // Explorar más comunidades.
                                if (provider.hasLoaded &&
                                    provider.error == null &&
                                    !provider.isEmpty) ...[
                                  const SizedBox(height: 10),

                                  _buildExploreButton(
                                    context,
                                  ),
                                ],

                                const SizedBox(height: 25),

                                // Pie editorial.
                                _buildFooter(),
                              ],
                            ),
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// TARJETA DE INSCRIPCIÓN
// ============================================================

class _MembershipCard extends StatelessWidget {
  const _MembershipCard({
    required this.membership,
    required this.onTap,
  });

  final MyClubModel membership;

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: CampusTheme.paper,

      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),

        side: const BorderSide(
          color: CampusTheme.border,
        ),
      ),

      clipBehavior: Clip.antiAlias,

      child: InkWell(
        onTap: onTap,

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,

          children: [
            Padding(
              padding: const EdgeInsets.all(12),

              child: Row(
                children: [
                  // Portada gráfica del club.
                  SizedBox(
                    width: 90,
                    height: 90,

                    child: ClipRRect(
                      borderRadius:
                          BorderRadius.circular(9),

                      child: ClubCover(
                        club: membership.club,
                      ),
                    ),
                  ),

                  const SizedBox(width: 13),

                  // Información del club.
                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,

                      children: [
                        Text(
                          membership.category
                              .toUpperCase(),

                          style: const TextStyle(
                            color: CampusTheme.blue,
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                          ),
                        ),

                        const SizedBox(height: 7),

                        Text(
                          membership.name,

                          style: const TextStyle(
                            color: CampusTheme.ink,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            height: 1.2,
                          ),
                        ),

                        const SizedBox(height: 9),

                        const Row(
                          children: [
                            Icon(
                              Icons.check_circle_outline,

                              color: CampusTheme.success,

                              size: 14,
                            ),

                            SizedBox(width: 5),

                            Expanded(
                              child: Text(
                                'Inscripción activa',

                                style: TextStyle(
                                  color: CampusTheme.success,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 5),

                  const Icon(
                    Icons.north_east_rounded,
                    color: CampusTheme.blue,
                    size: 20,
                  ),
                ],
              ),
            ),

            const Divider(
              height: 1,
              color: CampusTheme.divider,
            ),

            // =================================================
            // FECHA DE INSCRIPCIÓN Y ANUNCIOS
            // =================================================

            Padding(
              padding: const EdgeInsets.all(12),

              child: Wrap(
                spacing: 18,

                runSpacing: 10,

                alignment:
                    WrapAlignment.spaceBetween,

                children: [
                  // Fecha real de inscripción.
                  Row(
                    mainAxisSize: MainAxisSize.min,

                    children: [
                      const Icon(
                        Icons.calendar_today_outlined,
                        color: CampusTheme.muted,
                        size: 13,
                      ),

                      const SizedBox(width: 6),

                      Text(
                        membership.enrollmentDate == null
                            ? 'Fecha no disponible'
                            : 'Desde '
                              '${membership.formattedEnrollmentDate}',

                        style: CampusTheme.caption,
                      ),
                    ],
                  ),

                  // Contador real de anuncios vigentes.
                  Row(
                    mainAxisSize: MainAxisSize.min,

                    children: [
                      const Icon(
                        Icons.campaign_outlined,
                        color: CampusTheme.blue,
                        size: 16,
                      ),

                      const SizedBox(width: 5),

                      Text(
                        membership.activeAnnouncements == 1
                            ? '1 anuncio'
                            : '${membership.activeAnnouncements} anuncios',

                        style: const TextStyle(
                          color: CampusTheme.blue,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// SÍMBOLO GRÁFICO DE COMUNIDAD
// ============================================================

class _CommunitySymbolPainter extends CustomPainter {
  const _CommunitySymbolPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = CampusTheme.blue
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..isAntiAlias = true;

    canvas.save();

    canvas.translate(
      size.width / 2,
      size.height / 2,
    );

    final rect = Rect.fromCenter(
      center: Offset.zero,

      width: size.width * 0.95,

      height: size.height * 0.4,
    );

    canvas.rotate(math.pi / 4);

    canvas.drawOval(
      rect,
      paint,
    );

    canvas.rotate(-math.pi / 2);

    canvas.drawOval(
      rect,
      paint,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(
    covariant _CommunitySymbolPainter oldDelegate,
  ) => false;
}

// ============================================================
// PATRÓN DEL CONTADOR DE COMUNIDADES
// ============================================================

class _ParticipationPainter extends CustomPainter {
  const _ParticipationPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = CampusTheme.cream.withValues(
        alpha: 0.45,
      )
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..isAntiAlias = true;

    canvas.save();

    canvas.clipRect(
      Offset.zero & size,
    );

    canvas.translate(
      size.width * 0.98,
      size.height * 0.65,
    );

    canvas.rotate(-math.pi / 5);

    for (int i = 0; i < 7; i++) {
      final radius = 18.0 + i * 12;

      canvas.drawOval(
        Rect.fromCenter(
          center: Offset.zero,

          width: radius * 2,

          height: radius * 2.7,
        ),

        paint,
      );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(
    covariant _ParticipationPainter oldDelegate,
  ) => false;
}
