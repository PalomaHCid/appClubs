
import 'package:flutter/material.dart';

import '../theme/campus_theme.dart';

class CampusBottomNav extends StatelessWidget {
  const CampusBottomNav({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;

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
            16, 8, 16, 8,
          ),
          child: Row(
            children: [
              _buildItem(
                index: 0,
                icon: Icons.home_outlined,
                selectedIcon: Icons.home_rounded,
                label: 'Inicio',
              ),

              _buildItem(
                index: 1,
                icon: Icons.explore_outlined,
                selectedIcon: Icons.explore_rounded,
                label: 'Explorar',
              ),

              _buildItem(
                index: 2,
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
                    width: 49,
                    height: 32,
                    decoration: BoxDecoration(
                      color: selected
                          ? const Color(0xFFE4E9FF)
                          : Colors.transparent,
                      borderRadius:
                          BorderRadius.circular(10),
                    ),
                    child: Icon(
                      selected ? selectedIcon : icon,
                      size: 24,
                      color: color,
                    ),
                  ),

                  const SizedBox(height: 5),

                  Text(
                    label,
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
