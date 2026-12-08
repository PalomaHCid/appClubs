
import 'package:flutter/material.dart';

import '../theme/campus_theme.dart';

// ============================================================
// CLUBHUB — CAMPUS EDITION
// Navegación inferior adaptable al rol.
// ============================================================

class CampusBottomNav extends StatelessWidget {
  const CampusBottomNav({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
    this.showMyClubs = false,
    this.managementLabel,
  });

  // Identificadores fijos de navegación.
  static const int homeIndex = 0;

  static const int exploreIndex = 1;

  static const int profileIndex = 2;

  static const int myClubsIndex = 3;
  static const int managementIndex = 4;

  final int selectedIndex;

  final ValueChanged<int> onSelected;

  /// Únicamente debe ser true para estudiantes.
  final bool showMyClubs;
  final String? managementLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: CampusTheme.paper,

        border: Border(
          top: BorderSide(
            color: CampusTheme.divider,
          ),
        ),
      ),

      child: SafeArea(
        top: false,

        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            12, 8, 12, 8,
          ),

          child: Row(
            children: [
              // INICIO
              _buildItem(
                index: homeIndex,

                icon: Icons.home_outlined,

                selectedIcon: Icons.home_rounded,

                label: 'Inicio',
              ),

              // EXPLORAR
              _buildItem(
                index: exploreIndex,

                icon: Icons.explore_outlined,

                selectedIcon: Icons.explore_rounded,

                label: 'Explorar',
              ),

              // MIS CLUBES
              // Solo aparece para estudiantes.
              if (showMyClubs)
                _buildItem(
                  index: myClubsIndex,

                  icon: Icons.groups_outlined,

                  selectedIcon: Icons.groups_rounded,

                  label: 'Mis clubes',
                ),

              if (managementLabel != null)
                _buildItem(index: managementIndex, icon: Icons.dashboard_outlined, selectedIcon: Icons.dashboard_rounded, label: managementLabel!),

              // PERFIL
              _buildItem(
                index: profileIndex,

                icon: Icons.person_outline_rounded,

                selectedIcon: Icons.person_rounded,

                label: 'Perfil',
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================================
  // ELEMENTO REUTILIZABLE DE NAVEGACIÓN
  // ==========================================================

  Widget _buildItem({
    required int index,
    required IconData icon,
    required IconData selectedIcon,
    required String label,
  }) {
    final selected = selectedIndex == index;

    final color = selected
        ? CampusTheme.blue
        : CampusTheme.muted;

    return Expanded(
      child: Semantics(
        button: true,

        selected: selected,

        child: Material(
          color: Colors.transparent,

          child: InkWell(
            borderRadius: BorderRadius.circular(12),

            onTap: () => onSelected(index),

            child: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: 8,
              ),

              child: Column(
                mainAxisSize: MainAxisSize.min,

                children: [
                  AnimatedContainer(
                    duration: const Duration(
                      milliseconds: 180,
                    ),

                    width: 46,

                    height: 32,

                    decoration: BoxDecoration(
                      color: selected
                          ? const Color(0xFFE4E9FF)
                          : Colors.transparent,

                      borderRadius:
                          BorderRadius.circular(10),
                    ),

                    child: Icon(
                      selected
                          ? selectedIcon
                          : icon,

                      size: 24,

                      color: color,
                    ),
                  ),

                  const SizedBox(height: 5),

                  Text(
                    label,

                    maxLines: 1,

                    overflow: TextOverflow.ellipsis,

                    style: TextStyle(
                      color: color,

                      fontSize: 11,

                      fontWeight: selected
                          ? FontWeight.w800
                          : FontWeight.w500,
                    ),
                  ),

                  const SizedBox(height: 5),

                  Container(
                    width: 16,

                    height: 3,

                    decoration: BoxDecoration(
                      color: selected
                          ? CampusTheme.blue
                          : Colors.transparent,

                      borderRadius:
                          BorderRadius.circular(5),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
