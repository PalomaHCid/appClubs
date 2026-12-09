
import 'package:flutter/material.dart';
import '../../../data/models/postulacion_model.dart';
import '../../common/theme/campus_theme.dart';

class PostulacionStatus extends StatelessWidget {
  const PostulacionStatus({
    super.key,
    required this.application,
  });

  final PostulacionModel application;

  @override
  Widget build(BuildContext context) {
    final color = switch (application.status) {
      'BORRADOR' => CampusTheme.ink,
      'CORRECCION' => Colors.orange.shade800,
      'APROBADA' => CampusTheme.success,
      'RECHAZADA' => CampusTheme.error,
      _ => CampusTheme.blue,
    };

    final icon = switch (application.status) {
      'BORRADOR' => Icons.edit_note_rounded,
      'CORRECCION' => Icons.assignment_late_outlined,
      'APROBADA' => Icons.check_circle_outline,
      'RECHAZADA' => Icons.cancel_outlined,
      _ => Icons.schedule_rounded,
    };

    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 7,
        ),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                application.label,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
