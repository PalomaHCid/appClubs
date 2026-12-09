import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/router/app_router.dart';
import '../../../data/models/club_model.dart';

import '../../common/theme/campus_theme.dart';
import '../../common/widgets/api_error_view.dart';
import '../../common/widgets/campus_banner.dart';
import '../../common/widgets/campus_bottom_nav.dart';

import '../../providers/auth_provider.dart';
import '../../providers/clubs_provider.dart';
import '../../providers/preferences_provider.dart';
import '../../../core/storage/preferences_storage.dart';

import '../widgets/campus_club_card.dart';

// ============================================================
// CLUBHUB — CAMPUS EDITION
// Pantalla principal y catálogo de clubes.
// Navegación adaptable según el rol del usuario.
// ============================================================

class ClubCatalogScreen extends StatefulWidget {
  const ClubCatalogScreen({super.key});

  @override
  State<ClubCatalogScreen> createState() =>
      _ClubCatalogScreenState();
}

class _ClubCatalogScreenState
    extends State<ClubCatalogScreen> {

  // ==========================================================
  // CONTROLADORES Y ESTADO
  // ==========================================================

  final _scrollController = ScrollController();

  final _catalogKey = GlobalKey();

  late final TextEditingController _searchController;

  int _selectedIndex = CampusBottomNav.homeIndex;

  bool _isLoggingOut = false;

  @override
  void initState() {
    super.initState();

    _searchController = TextEditingController(
      text: context.read<ClubsProvider>().searchQuery,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();

    super.dispose();
  }

  // ==========================================================
  // BÚSQUEDA Y FILTROS
  // ==========================================================

  void _onSearchChanged(String query) {
    context.read<ClubsProvider>().setSearchQuery(query);
  }

  void _clearSearch() {
    _searchController.clear();
    _onSearchChanged('');
  }

  void _clearFilters() {
    final provider = context.read<ClubsProvider>();

    _searchController.clear();

    provider.setSearchQuery('');

    provider.selectCategory(
      ClubsProvider.allCategories,
    );

    FocusScope.of(context).unfocus();
  }

  // ==========================================================
  // NAVEGACIÓN — INICIO
  // ==========================================================

  void _goHome() {
    FocusScope.of(context).unfocus();

    setState(() {
      _selectedIndex = CampusBottomNav.homeIndex;
    });

    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  // ==========================================================
  // NAVEGACIÓN — EXPLORAR
  // ==========================================================

  void _exploreClubs() {
    FocusScope.of(context).unfocus();

    setState(() {
      _selectedIndex = CampusBottomNav.exploreIndex;
    });

    final catalogContext = _catalogKey.currentContext;

    if (catalogContext != null) {
      Scrollable.ensureVisible(
        catalogContext,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOutCubic,
        alignment: 0,
      );
    }
  }

  // ==========================================================
  // NAVEGACIÓN — PERFIL
  // ==========================================================

  Future<void> _openProfile() async {
    FocusScope.of(context).unfocus();

    await context.push(AppRoutes.profile);
  }

  // ==========================================================
  // NAVEGACIÓN — MIS CLUBES
  // Disponible únicamente para estudiantes.
  // ==========================================================

  Future<void> _openMyClubs() async {
    final auth = context.read<AuthProvider>();

    // Verificar el rol antes de navegar.
    if (!(auth.profile?.isStudent ?? false)) {
      return;
    }

    FocusScope.of(context).unfocus();

    // Abrir la pantalla de Mis clubes.
    final destination = await context.push<String>(
      AppRoutes.myClubs,
    );

    if (!mounted) return;

    // Si el usuario selecciona Explorar desde Mis clubes,
    // regresar directamente a la sección del catálogo.
    if (destination == 'explore') {
      _exploreClubs();
    } else if (destination == 'home') {
      _goHome();
    }
  }

  // ==========================================================
  // CONTROL DEL MENÚ INFERIOR
  // ==========================================================

  void _onNavigationSelected(int index) {
    switch (index) {
      case CampusBottomNav.homeIndex:
        _goHome();
        break;

      case CampusBottomNav.exploreIndex:
        _exploreClubs();
        break;

      case CampusBottomNav.profileIndex:
        _openProfile();
        break;

      case CampusBottomNav.myClubsIndex:
        _openMyClubs();
        break;

      case CampusBottomNav.managementIndex:
        final profile = context.read<AuthProvider>().profile;
        if (profile?.isAdmin ?? false) {
          context.push(AppRoutes.admin);
        } else if (profile?.isClubManager ?? false) {
          context.push(AppRoutes.manager);
        }
        break;
    }
  }

  // ==========================================================
  // ABRIR DETALLES DE UN CLUB
  // ==========================================================

  void _openClub(ClubModel club) {
    FocusScope.of(context).unfocus();

    context.push(
      AppRoutes.clubDetail(club.id),
    );
  }

  // ==========================================================
  // CIERRE DE SESIÓN
  // ==========================================================

  Future<void> _logout() async {
    if (_isLoggingOut) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: CampusTheme.paper,

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),

          icon: const Icon(
            Icons.logout_rounded,
            color: CampusTheme.blue,
            size: 35,
          ),

          title: const Text(
            '¿Nos vemos pronto?',
            style: CampusTheme.sectionTitle,
          ),

          content: const Text(
            '¿Estás seguro de que deseas cerrar sesión?',
            style: CampusTheme.body,
          ),

          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },

              style: TextButton.styleFrom(
                foregroundColor: CampusTheme.muted,
              ),

              child: const Text('Cancelar'),
            ),

            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },

              style: CampusTheme.primaryButton,

              child: const Text('Cerrar sesión'),
            ),
          ],
        );
      },
    );

    if (confirm != true || !mounted) return;

    setState(() {
      _isLoggingOut = true;
    });

    try {
      // El router redirige automáticamente al login.
      await context.read<AuthProvider>().logout();
    } finally {
      if (mounted) {
        setState(() {
          _isLoggingOut = false;
        });
      }
    }
  }

  // ==========================================================
  // NOMBRE E INICIALES DEL USUARIO
  // ==========================================================

  String _firstName(String? fullName) {
    final name = fullName?.trim() ?? '';

    if (name.isEmpty) {
      return 'estudiante';
    }

    final first = name.split(RegExp(r'\s+')).first;

    return first.substring(0, 1).toUpperCase() +
        first.substring(1);
  }

  String _initials(String? fullName) {
    final name = fullName?.trim() ?? '';

    if (name.isEmpty) return 'C';

    final parts = name.split(RegExp(r'\s+'));

    return parts
        .take(2)
        .map((part) => part.substring(0, 1))
        .join()
        .toUpperCase();
  }

  // ==========================================================
  // ENCABEZADO PRINCIPAL
  // ==========================================================

  Widget _buildTopBar(String? fullName) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        24, 15, 24, 17,
      ),

      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [
                Text(
                  'clubhub.',
                  style: CampusTheme.logo,
                ),

                SizedBox(height: 6),

                Text(
                  'ESCOM — IPN',

                  style: TextStyle(
                    color: CampusTheme.muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 2,
                  ),
                ),
              ],
            ),
          ),

          // Menú de cuenta y cierre de sesión.
          PopupMenuButton<String>(
            tooltip: 'Mi cuenta',

            enabled: !_isLoggingOut,

            color: CampusTheme.paper,

            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),

            onSelected: (value) {
              switch (value) {
                case 'profile':
                  _openProfile();
                  break;

                case 'logout':
                  _logout();
                  break;
              }
            },

            itemBuilder: (context) => [
              const PopupMenuItem<String>(
                value: 'profile',

                child: Row(
                  children: [
                    Icon(
                      Icons.person_outline_rounded,
                      color: CampusTheme.blue,
                    ),

                    SizedBox(width: 12),

                    Text('Mi perfil'),
                  ],
                ),
              ),

              const PopupMenuDivider(),

              const PopupMenuItem<String>(
                value: 'logout',

                child: Row(
                  children: [
                    Icon(
                      Icons.logout_rounded,
                      color: CampusTheme.error,
                    ),

                    SizedBox(width: 12),

                    Text('Cerrar sesión'),
                  ],
                ),
              ),
            ],

            child: Container(
              width: 46,
              height: 46,

              alignment: Alignment.center,

              decoration: const BoxDecoration(
                color: CampusTheme.blue,
                shape: BoxShape.circle,
              ),

              child: _isLoggingOut
                  ? const SizedBox(
                      width: 20,
                      height: 20,

                      child: CircularProgressIndicator(
                        color: CampusTheme.cream,
                        strokeWidth: 2,
                      ),
                    )
                  : Text(
                      _initials(fullName),

                      style: const TextStyle(
                        color: CampusTheme.cream,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // BIENVENIDA PERSONALIZADA
  // ==========================================================

  Widget _buildWelcome(String? fullName) {
    final name = _firstName(fullName);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        const Text(
          'TU ESPACIO / TU COMUNIDAD',

          style: CampusTheme.editorialLabel,
        ),

        const SizedBox(height: 18),

        Row(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,

                children: [
                  Text(
                    'Hola, $name.',

                    style: CampusTheme.headline,
                  ),

                  const SizedBox(height: 4),

                  Text(
                    'Haz que suceda.',

                    style: CampusTheme.headline.copyWith(
                      color: CampusTheme.blue,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(width: 8),

            const SizedBox(
              width: 35,
              height: 35,

              child: CustomPaint(
                painter: _CampusStarPainter(),
              ),
            ),
          ],
        ),

        const SizedBox(height: 15),

        const Text(
          'Descubre personas, proyectos y experiencias '
          'que van más allá del salón de clases.',

          style: CampusTheme.body,
        ),
      ],
    );
  }

  // ==========================================================
  // BUSCADOR DE CLUBES
  // ==========================================================

  Widget _buildSearch(ClubsProvider provider) {
    return TextField(
      controller: _searchController,

      onChanged: _onSearchChanged,

      textInputAction: TextInputAction.search,

      onSubmitted: (_) {
        _exploreClubs();
      },

      style: const TextStyle(
        color: CampusTheme.ink,
        fontSize: 14,
      ),

      decoration: CampusTheme.inputDecoration(
        hint: 'Busca clubes o responsables...',

        icon: Icons.search_rounded,

        suffix: provider.searchQuery.isEmpty
            ? null
            : IconButton(
                tooltip: 'Limpiar búsqueda',

                onPressed: _clearSearch,

                icon: const Icon(
                  Icons.close_rounded,
                  color: CampusTheme.muted,
                  size: 20,
                ),
              ),
      ),
    );
  }

  // ==========================================================
  // CATEGORÍAS DINÁMICAS
  // ==========================================================

  Widget _buildCategories(ClubsProvider provider) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,

      child: Row(
        children: provider.categories.map((category) {
          final selected =
              provider.selectedCategory == category;

          return Padding(
            padding: const EdgeInsets.only(right: 8),

            child: ChoiceChip(
              label: Text(category),

              selected: selected,

              showCheckmark: false,

              onSelected: (_) {
                provider.selectCategory(category);
              },

              backgroundColor: CampusTheme.paper,

              selectedColor: CampusTheme.blue,

              labelStyle: TextStyle(
                color: selected
                    ? CampusTheme.cream
                    : CampusTheme.ink,

                fontSize: 12,

                fontWeight: selected
                    ? FontWeight.w700
                    : FontWeight.w500,
              ),

              padding: const EdgeInsets.symmetric(
                horizontal: 9,
                vertical: 10,
              ),

              side: BorderSide(
                color: selected
                    ? CampusTheme.blue
                    : CampusTheme.border,
              ),

              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(9),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ==========================================================
  // ESTADOS DE CARGA, ERROR Y RESULTADOS VACÍOS
  // ==========================================================

  Widget _buildMessage({
    required IconData icon,
    required String title,
    required String description,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(25),

      decoration: BoxDecoration(
        color: CampusTheme.softBackground,

        borderRadius: BorderRadius.circular(16),
      ),

      child: Column(
        children: [
          Icon(
            icon,
            size: 42,
            color: CampusTheme.blue,
          ),

          const SizedBox(height: 17),

          Text(
            title,

            textAlign: TextAlign.center,

            style: CampusTheme.cardTitle,
          ),

          const SizedBox(height: 10),

          Text(
            description,

            textAlign: TextAlign.center,

            style: CampusTheme.body,
          ),

          if (actionLabel != null &&
              onAction != null) ...[
            const SizedBox(height: 18),

            ElevatedButton(
              onPressed: onAction,

              style: CampusTheme.primaryButton,

              child: Text(actionLabel),
            ),
          ],
        ],
      ),
    );
  }

  // ==========================================================
  // TARJETAS DE CLUBES
  // Distribución adaptable al ancho de la pantalla.
  // ==========================================================

  Widget _buildClubGrid(List<ClubModel> clubs, ClubView view) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = 12.0;

        final width = constraints.maxWidth;

        final columns = view == ClubView.list ? 1 : width >= 760
            ? 3
            : width >= 280
                ? 2
                : 1;

        final cardWidth =
            (width - spacing * (columns - 1)) /
                columns;

        return Wrap(
          spacing: spacing,

          runSpacing: spacing,

          children: clubs.map((club) {
            return SizedBox(
              width: cardWidth,

              child: CampusClubCard(
                club: club,

                onTap: () => _openClub(club),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  // ==========================================================
  // SECCIÓN DEL CATÁLOGO
  // ==========================================================

  String _sortKey(String value) {
    return value.trim().toLowerCase().replaceAll('á', 'a').replaceAll('é', 'e')
        .replaceAll('í', 'i').replaceAll('ó', 'o').replaceAll('ú', 'u')
        .replaceAll('ü', 'u').replaceAll('ñ', 'n\uFFFF');
  }

  Widget _buildCatalog(ClubsProvider provider) {
    final prefs = context.watch<PreferencesProvider>();
    final clubs = List<ClubModel>.of(provider.visibleClubs);
    int byName(ClubModel a, ClubModel b) => _sortKey(a.name).compareTo(_sortKey(b.name));
    switch (prefs.value.sort) {
      case ClubSort.original: break;
      case ClubSort.az: clubs.sort(byName); break;
      case ClubSort.za: clubs.sort((a, b) => byName(b, a)); break;
      case ClubSort.category:
        clubs.sort((a, b) {
          final result = _sortKey(a.category).compareTo(_sortKey(b.category));
          return result == 0 ? byName(a, b) : result;
        });
        break;
    }

    return Column(
      key: _catalogKey,

      crossAxisAlignment: CrossAxisAlignment.stretch,

      children: [
        const Divider(
          height: 1,
          color: CampusTheme.divider,
        ),

        const SizedBox(height: 25),

        const Text(
          '02 / DESCUBRE TU COMUNIDAD',

          style: CampusTheme.editorialLabel,
        ),

        const SizedBox(height: 10),

        Row(
          children: [
            const Expanded(
              child: Text(
                'Encuentra tu lugar.',

                style: CampusTheme.sectionTitle,
              ),
            ),

            IconButton(
              tooltip: 'Actualizar clubes',

              onPressed: provider.isLoading
                  ? null
                  : () {
                      provider.refresh();
                    },

              icon: const Icon(
                Icons.refresh_rounded,
                color: CampusTheme.blue,
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        const Text(
          'Explora los clubes disponibles en ESCOM.',

          style: CampusTheme.body,
        ),

        const SizedBox(height: 18),

        // Categorías disponibles desde la API.
        _buildCategories(provider),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 4, children: [
          PopupMenuButton<ClubSort>(
            enabled: !prefs.busy, initialValue: prefs.value.sort,
            tooltip: 'Ordenar clubes',
            onSelected: (value) async {
              final ok = await prefs.setSort(value);
              if (!ok && mounted && prefs.error != null) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(prefs.error!)));
              }
            },
            itemBuilder: (_) => ClubSort.values.map((v) => PopupMenuItem(value: v, child: Text(v.label))).toList(),
            child: Chip(avatar: const Icon(Icons.sort, size: 18, color: CampusTheme.blue), label: Text(prefs.value.sort.label), backgroundColor: CampusTheme.paper),
          ),
          IconButton(
            tooltip: prefs.value.view == ClubView.grid ? 'Ver lista' : 'Ver cuadrícula',
            onPressed: prefs.busy ? null : () async {
              final ok = await prefs.setView(prefs.value.view == ClubView.grid ? ClubView.list : ClubView.grid);
              if (!ok && mounted && prefs.error != null) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(prefs.error!)));
              }
            },
            icon: Icon(prefs.value.view == ClubView.grid ? Icons.view_list_outlined : Icons.grid_view, color: CampusTheme.blue),
          ),
        ]),

        const SizedBox(height: 23),

        Row(
          children: [
            const Expanded(
              child: Text(
                'Clubes registrados',

                style: CampusTheme.cardTitle,
              ),
            ),

            Text(
              clubs.length == 1
                  ? '1 club'
                  : '${clubs.length} clubes',

              style: CampusTheme.caption,
            ),
          ],
        ),

        const SizedBox(height: 16),

        // ----------------------------------------------------
        // ESTADO DE CARGA
        // ----------------------------------------------------

        if (provider.isLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 45),

            child: Center(
              child: CircularProgressIndicator(
                color: CampusTheme.blue,
              ),
            ),
          )

        // ----------------------------------------------------
        // ERROR DEL BACKEND
        // ----------------------------------------------------

        else if (provider.error != null)
          Column(
            crossAxisAlignment:
                CrossAxisAlignment.stretch,

            children: [
              ApiErrorView(
                error: provider.error!,
              ),

              const SizedBox(height: 15),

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
          )

        // ----------------------------------------------------
        // NO EXISTEN CLUBES
        // ----------------------------------------------------

        else if (provider.clubs.isEmpty)
          _buildMessage(
            icon: Icons.groups_outlined,

            title: 'Todavía no hay clubes registrados',

            description:
                'Cuando se registren clubes, '
                'podrás encontrarlos aquí.',

            actionLabel: 'Actualizar',

            onAction: () {
              provider.refresh();
            },
          )

        // ----------------------------------------------------
        // BÚSQUEDA SIN RESULTADOS
        // ----------------------------------------------------

        else if (clubs.isEmpty)
          _buildMessage(
            icon: Icons.search_off_rounded,

            title: 'No encontramos coincidencias',

            description:
                'Prueba con otro nombre, responsable '
                'o categoría.',

            actionLabel: 'Limpiar filtros',

            onAction: _clearFilters,
          )

        // ----------------------------------------------------
        // CLUBES DISPONIBLES
        // ----------------------------------------------------

        else
          _buildClubGrid(clubs, prefs.value.view),
      ],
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

        SizedBox(height: 15),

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
              size: 21,
              color: CampusTheme.blue,
            ),
          ],
        ),
      ],
    );
  }

  // ==========================================================
  // ESTRUCTURA PRINCIPAL
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    final provider = context.watch<ClubsProvider>();

    final fullName = auth.profile?.fullName;

    // Identificar si el usuario es estudiante.
    final isStudent = auth.profile?.isStudent ?? false;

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
        // MENÚ INFERIOR SEGÚN EL ROL
        // ====================================================

        bottomNavigationBar: CampusBottomNav(
          selectedIndex: _selectedIndex,

          onSelected: _onNavigationSelected,

          // Solo los estudiantes visualizan Mis clubes.
          showMyClubs: isStudent,
          managementLabel: (auth.profile?.isAdmin ?? false) ? 'Gestionar' : (auth.profile?.isClubManager ?? false) ? 'Mi gestión' : null,
        ),

        body: SafeArea(
          bottom: false,

          child: Column(
            children: [
              // Encabezado fijo.
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 950,
                  ),

                  child: _buildTopBar(fullName),
                ),
              ),

              const Divider(
                height: 1,
                color: CampusTheme.divider,
              ),

              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: 950,
                    ),

                    child: RefreshIndicator(
                      color: CampusTheme.blue,

                      backgroundColor: CampusTheme.paper,

                      onRefresh: provider.refresh,

                      child: ListView(
                        controller: _scrollController,

                        physics:
                            const AlwaysScrollableScrollPhysics(),

                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior
                                .onDrag,

                        padding: const EdgeInsets.fromLTRB(
                          24, 25, 24, 30,
                        ),

                        children: [
                          // Bienvenida personalizada.
                          _buildWelcome(fullName),

                          const SizedBox(height: 24),

                          // Buscador.
                          _buildSearch(provider),

                          const SizedBox(height: 22),

                          // Banner Campus Edition.
                          CampusBanner(
                            onExplore: _exploreClubs,
                          ),

                          const SizedBox(height: 28),

                          // Catálogo dinámico.
                          _buildCatalog(provider),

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
// ESTRELLA GRÁFICA DE CAMPUS EDITION
// ============================================================

class _CampusStarPainter extends CustomPainter {
  const _CampusStarPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(
      size.width / 2,
      size.height / 2,
    );

    final radius = size.width * 0.42;

    final paint = Paint()
      ..color = CampusTheme.blue
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;

    // Línea horizontal.
    canvas.drawLine(
      center + Offset(-radius, 0),
      center + Offset(radius, 0),
      paint,
    );

    // Línea vertical.
    canvas.drawLine(
      center + Offset(0, -radius),
      center + Offset(0, radius),
      paint,
    );

    // Diagonales.
    final diagonal = radius * 0.7071;

    canvas.drawLine(
      center + Offset(-diagonal, -diagonal),
      center + Offset(diagonal, diagonal),
      paint,
    );

    canvas.drawLine(
      center + Offset(-diagonal, diagonal),
      center + Offset(diagonal, -diagonal),
      paint,
    );
  }

  @override
  bool shouldRepaint(
    covariant _CampusStarPainter oldDelegate,
  ) => false;
}
