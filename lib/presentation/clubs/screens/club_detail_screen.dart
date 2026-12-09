
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../data/models/club_model.dart';

import '../../common/theme/campus_theme.dart';
import '../../common/widgets/api_error_view.dart';
import '../../providers/clubs_provider.dart';
import '../../providers/auth_provider.dart';
import '../widgets/club_announcements_feed.dart';
import '../widgets/club_application_panel.dart';

import '../widgets/club_cover.dart';

// ============================================================
// CLUBHUB — CAMPUS EDITION
// Pantalla de detalles del club.
// ============================================================

class ClubDetailScreen extends StatefulWidget {
  const ClubDetailScreen({
    super.key,
    required this.clubId,
  });

  final String clubId;

  @override
  State<ClubDetailScreen> createState() => _ClubDetailScreenState();
}

class _ClubDetailScreenState extends State<ClubDetailScreen> {
  // Permite recargar el feed de anuncios con el pull-to-refresh.
  final _feedKey = GlobalKey<ClubAnnouncementsFeedState>();

  Future<void> _refresh(ClubsProvider provider) async {
    await Future.wait([
      provider.refresh(),
      _feedKey.currentState?.reload() ?? Future<void>.value(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final clubsProvider = context.watch<ClubsProvider>();

    final club = clubsProvider.clubById(widget.clubId);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: CampusTheme.ink,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,

        systemNavigationBarColor: CampusTheme.paper,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarDividerColor: CampusTheme.paper,
        systemNavigationBarContrastEnforced: false,
      ),

      child: Scaffold(
        backgroundColor: CampusTheme.paper,

        body: SafeArea(
          top: false,

          child: Column(
            children: [
              // Encabezado fijo.
              _DetailTopBar(
                code: club?.code,
              ),

              Expanded(
                child: _buildContent(
                  clubsProvider,
                  club,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================================
  // ESTADOS DE LA PANTALLA
  // ==========================================================

  Widget _buildContent(
    ClubsProvider provider,
    ClubModel? club,
  ) {
    // Estado de carga.
    if (provider.isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: CampusTheme.blue,
        ),
      );
    }

    // Error al consultar los clubes.
    if (club == null && provider.error != null) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),

          child: Column(
            mainAxisSize: MainAxisSize.min,

            children: [
              ApiErrorView(
                error: provider.error!,
              ),

              const SizedBox(height: 20),

              ElevatedButton.icon(
                onPressed: () {
                  provider.refresh();
                },

                style: CampusTheme.primaryButton,

                icon: const Icon(
                  Icons.refresh_rounded,
                ),

                label: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }

    // Club no encontrado.
    if (club == null) {
      return const _ClubNotFound();
    }

    // Información disponible.
    return RefreshIndicator(
      color: CampusTheme.blue,

      backgroundColor: CampusTheme.paper,

      onRefresh: () => _refresh(provider),

      child: _ClubDetail(
        club: club,
        feedKey: _feedKey,
      ),
    );
  }
}

// ============================================================
// ENCABEZADO SUPERIOR
// ============================================================

class _DetailTopBar extends StatelessWidget {
  const _DetailTopBar({
    this.code,
  });

  final String? code;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: CampusTheme.ink,

      child: SafeArea(
        bottom: false,

        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            12, 8, 24, 12,
          ),

          child: Row(
            children: [
              IconButton(
                tooltip: 'Regresar al catálogo',

                onPressed: () {
                  Navigator.of(context).maybePop();
                },

                icon: const Icon(
                  Icons.arrow_back_rounded,
                  color: CampusTheme.cream,
                  size: 24,
                ),
              ),

              const SizedBox(width: 5),

              Expanded(
                child: Text(
                  'clubhub.',

                  style: CampusTheme.logo.copyWith(
                    color: CampusTheme.cream,
                    fontSize: 28,
                    letterSpacing: -1.5,
                  ),
                ),
              ),

              if (code != null && code!.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),

                  decoration: BoxDecoration(
                    border: Border.all(
                      color: CampusTheme.cream
                          .withValues(alpha: 0.35),
                    ),

                    borderRadius: BorderRadius.circular(8),
                  ),

                  child: Text(
                    code!,

                    style: const TextStyle(
                      color: CampusTheme.cream,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.3,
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
// INFORMACIÓN COMPLETA DEL CLUB
// ============================================================

class _ClubDetail extends StatelessWidget {
  const _ClubDetail({
    required this.club,
    required this.feedKey,
  });

  final ClubModel club;
  final GlobalKey<ClubAnnouncementsFeedState> feedKey;

  String get _managerName {
    final manager = club.manager?.trim();

    if (manager == null || manager.isEmpty) {
      return 'Sin responsable asignado';
    }

    return manager;
  }

  String get _description {
    final description = club.description.trim();

    if (description.isEmpty) {
      return 'Este club todavía no cuenta con una descripción.';
    }

    return description;
  }

  bool get _hasManager {
    return club.manager != null &&
        club.manager!.trim().isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: 750,
        ),

        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),

          padding: EdgeInsets.zero,

          children: [
            // Portada dinámica del club.
            _buildHeader(),

            // Información sobre fondo marfil.
            Stack(
              children: [
                const Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: 32,

                  child: ColoredBox(
                    color: CampusTheme.ink,
                  ),
                ),

                _buildInformation(),
              ],
            ),
            if (context.watch<AuthProvider>().profile?.isStudent == true)
              ClubApplicationPanel(
                key: ValueKey('${context.read<AuthProvider>().uid}:${club.id}'),
                club: club,
              ),

            // Anuncios del club, estilo Instagram.
            ClubAnnouncementsFeed(
              key: feedKey,
              club: club,
            ),

            // Pie editorial al final del feed.
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 30),
              child: _buildFooter(),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================
  // PORTADA EDITORIAL
  // Reutilizamos ClubCover del catálogo.
  // ==========================================================

  Widget _buildHeader() {
    return Container(
      width: double.infinity,

      color: CampusTheme.ink,

      padding: const EdgeInsets.fromLTRB(
        24, 8, 24, 28,
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          // Portada gráfica según el club.
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 500,
              ),

              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),

                child: ClubCover(
                  club: club,
                ),
              ),
            ),
          ),

          const SizedBox(height: 25),

          // Categoría real.
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              Container(
                width: 8,
                height: 8,

                margin: const EdgeInsets.only(
                  top: 4,
                ),

                decoration: const BoxDecoration(
                  color: CampusTheme.cream,
                  shape: BoxShape.circle,
                ),
              ),

              const SizedBox(width: 9),

              Expanded(
                child: Text(
                  club.category.toUpperCase(),

                  style: const TextStyle(
                    color: CampusTheme.cream,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.4,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Nombre real del club.
          Text(
            club.name,

            style: const TextStyle(
              color: CampusTheme.cream,
              fontSize: 36,
              fontWeight: FontWeight.w900,
              letterSpacing: -1.7,
              height: 1.06,
            ),
          ),

          const SizedBox(height: 17),

          Text(
            'COMUNIDAD UNIVERSITARIA / ESCOM',

            style: TextStyle(
              color: CampusTheme.cream
                  .withValues(alpha: 0.75),

              fontSize: 9,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // CONTENIDO PRINCIPAL
  // ==========================================================

  Widget _buildInformation() {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.fromLTRB(
        24, 27, 24, 30,
      ),

      decoration: const BoxDecoration(
        color: CampusTheme.paper,

        borderRadius: BorderRadius.vertical(
          top: Radius.circular(30),
        ),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,

        children: [
          // Indicadores del club.
          _buildStats(),

          const SizedBox(height: 32),

          // Descripción.
          _buildAboutSection(),

          const SizedBox(height: 26),

          const Divider(
            height: 1,
            color: CampusTheme.divider,
          ),

          const SizedBox(height: 26),

          // Responsable.
          _buildManagerSection(),
        ],
      ),
    );
  }

  // ==========================================================
  // INDICADORES DEL CLUB
  // ==========================================================

  Widget _buildStats() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        Expanded(
          child: _ClubStatCard(
            icon: Icons.groups_outlined,

            value: '${club.totalStudents}',

            label: club.totalStudents == 1
                ? 'Alumno inscrito'
                : 'Alumnos inscritos',
          ),
        ),

        const SizedBox(width: 12),

        Expanded(
          child: _ClubStatCard(
            icon: Icons.tag_rounded,

            value: club.code,

            label: 'Código del club',
          ),
        ),
      ],
    );
  }

  // ==========================================================
  // SECCIÓN 01 — SOBRE EL CLUB
  // ==========================================================

  Widget _buildAboutSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        const Text(
          '01 / CONOCE LA COMUNIDAD',

          style: CampusTheme.editorialLabel,
        ),

        const SizedBox(height: 12),

        const Text(
          'Sobre el club.',

          style: CampusTheme.sectionTitle,
        ),

        const SizedBox(height: 15),

        // Conservamos la descripción completa.
        SelectableText(
          _description,

          style: const TextStyle(
            color: CampusTheme.muted,
            fontSize: 15,
            height: 1.7,
          ),
        ),
      ],
    );
  }

  // ==========================================================
  // SECCIÓN 02 — RESPONSABLE DEL CLUB
  // ==========================================================

  Widget _buildManagerSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        const Text(
          '02 / QUIÉN ESTÁ DETRÁS',

          style: CampusTheme.editorialLabel,
        ),

        const SizedBox(height: 12),

        const Text(
          'Responsable del club.',

          style: CampusTheme.sectionTitle,
        ),

        const SizedBox(height: 18),

        Container(
          width: double.infinity,

          padding: const EdgeInsets.all(16),

          decoration: BoxDecoration(
            color: CampusTheme.softBackground,

            borderRadius: BorderRadius.circular(14),

            border: Border.all(
              color: CampusTheme.divider,
            ),
          ),

          child: Row(
            children: [
              // Avatar dinámico del responsable.
              Container(
                width: 54,
                height: 54,

                alignment: Alignment.center,

                decoration: const BoxDecoration(
                  color: Color(0xFFE4E9FF),
                  shape: BoxShape.circle,
                ),

                child: _hasManager
                    ? Text(
                        _managerInitials(),

                        style: const TextStyle(
                          color: CampusTheme.blue,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      )

                    : const Icon(
                        Icons.person_outline_rounded,
                        color: CampusTheme.blue,
                        size: 29,
                      ),
              ),

              const SizedBox(width: 15),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [
                    SelectableText(
                      _managerName,

                      style: const TextStyle(
                        color: CampusTheme.ink,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        height: 1.4,
                      ),
                    ),

                    const SizedBox(height: 6),

                    const Text(
                      'Coordinación del club',

                      style: CampusTheme.caption,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _managerInitials() {
    final parts = _managerName
        .trim()
        .split(RegExp(r'\s+'));

    return parts
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part.substring(0, 1))
        .join()
        .toUpperCase();
  }

  // ==========================================================
  // PIE EDITORIAL
  // ==========================================================

  Widget _buildFooter() {
    return const Column(
      children: [
        Divider(
          height: 1,
          color: CampusTheme.divider,
        ),

        SizedBox(height: 20),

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

            SizedBox(width: 10),

            Icon(
              Icons.auto_awesome_outlined,
              color: CampusTheme.blue,
              size: 22,
            ),
          ],
        ),
      ],
    );
  }
}

// ============================================================
// COMPONENTE DE ESTADÍSTICAS
// ============================================================

class _ClubStatCard extends StatelessWidget {
  const _ClubStatCard({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(
        minHeight: 140,
      ),

      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: CampusTheme.paper,

        borderRadius: BorderRadius.circular(14),

        border: Border.all(
          color: CampusTheme.border,
        ),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Icon(
            icon,
            color: CampusTheme.blue,
            size: 27,
          ),

          const SizedBox(height: 13),

          FittedBox(
            fit: BoxFit.scaleDown,

            alignment: Alignment.centerLeft,

            child: Text(
              value,

              style: const TextStyle(
                color: CampusTheme.ink,
                fontSize: 32,
                fontWeight: FontWeight.w900,
                letterSpacing: -1.5,
                height: 1,
              ),
            ),
          ),

          const SizedBox(height: 10),

          Text(
            label,

            style: CampusTheme.caption,
          ),
        ],
      ),
    );
  }
}

// ============================================================
// ESTADO: CLUB NO ENCONTRADO
// ============================================================

class _ClubNotFound extends StatelessWidget {
  const _ClubNotFound();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),

        child: Column(
          mainAxisSize: MainAxisSize.min,

          children: [
            Container(
              width: 100,
              height: 100,

              decoration: const BoxDecoration(
                color: Color(0xFFE4E9FF),
                shape: BoxShape.circle,
              ),

              child: const Icon(
                Icons.search_off_rounded,
                color: CampusTheme.blue,
                size: 48,
              ),
            ),

            const SizedBox(height: 26),

            const Text(
              'No encontramos este club.',

              textAlign: TextAlign.center,

              style: CampusTheme.headline,
            ),

            const SizedBox(height: 14),

            const Text(
              'Es posible que el club ya no esté disponible. '
              'Regresa al catálogo para explorar otras comunidades.',

              textAlign: TextAlign.center,

              style: CampusTheme.body,
            ),

            const SizedBox(height: 25),

            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(context).maybePop();
              },

              style: CampusTheme.primaryButton,

              icon: const Icon(
                Icons.arrow_back_rounded,
              ),

              label: const Text(
                'Volver al catálogo',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
