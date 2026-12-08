
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../data/models/club_model.dart';
import '../../common/theme/campus_theme.dart';

class ClubCover extends StatelessWidget {
  const ClubCover({
    super.key,
    required this.club,
  });

  final ClubModel club;

  IconData get _clubIcon {
    final text = '${club.name} ${club.category} ${club.code}'
        .toLowerCase();

    if (text.contains('automotr') ||
        text.contains('vehículo')) {
      return Icons.directions_car_outlined;
    }

    if (text.contains('robót') ||
        text.contains('robot') ||
        text.contains('robótica')) {
      return Icons.smart_toy_outlined;
    }

    if (text.contains('seguridad') ||
        text.contains('hacking')) {
      return Icons.security_rounded;
    }

    if (text.contains('datos')) {
      return Icons.bar_chart_rounded;
    }

    if (text.contains('program') ||
        text.contains('algorit') ||
        text.contains('developer') ||
        text.contains('software')) {
      return Icons.code_rounded;
    }

    if (text.contains('ajedrez')) {
      return Icons.psychology_outlined;
    }

    if (text.contains('deport') ||
        text.contains('fútbol')) {
      return Icons.sports_soccer_outlined;
    }

    if (text.contains('música') ||
        text.contains('musica')) {
      return Icons.music_note_outlined;
    }

    if (text.contains('arte') ||
        text.contains('cultura')) {
      return Icons.palette_outlined;
    }

    if (text.contains('ingeniería') ||
        text.contains('tecnología')) {
      return Icons.memory_rounded;
    }

    return Icons.groups_outlined;
  }

  int get _colorIndex {
    return club.code.codeUnits.fold<int>(
      0,
      (total, value) => total + value,
    ) % 4;
  }

  @override
  Widget build(BuildContext context) {
    const backgrounds = [
      CampusTheme.blue,
      Color(0xFFEAE8DA),
      CampusTheme.ink,
      Color(0xFFDDE5FF),
    ];

    final background = backgrounds[_colorIndex];

    final foreground =
        _colorIndex == 0 || _colorIndex == 2
            ? CampusTheme.cream
            : CampusTheme.blue;

    return AspectRatio(
      aspectRatio: 1.35,
      child: ColoredBox(
        color: background,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(
              painter: _ClubCoverPainter(
                color: foreground,
              ),
            ),

            Center(
              child: Icon(
                _clubIcon,
                size: 65,
                color: foreground,
              ),
            ),

            Positioned(
              top: 12,
              left: 12,
              child: Text(
                club.code,
                style: TextStyle(
                  color: foreground,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.6,
                ),
              ),
            ),

            Positioned(
              bottom: 12,
              right: 12,
              child: Text(
                'ESCOM / IPN',
                style: TextStyle(
                  color: foreground,
                  fontSize: 8,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ClubCoverPainter extends CustomPainter {
  const _ClubCoverPainter({
    required this.color,
  });

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.23)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;

    canvas.save();
    canvas.clipRect(Offset.zero & size);

    final center = Offset(
      size.width * 0.50,
      size.height * 0.50,
    );

    final radius = math.min(
      size.width,
      size.height,
    );

    for (int i = 0; i < 4; i++) {
      canvas.drawCircle(
        center,
        radius * (0.31 + i * 0.09),
        paint,
      );
    }

    final detailPaint = Paint()
      ..color = color
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round;

    final positions = [
      Offset(size.width * 0.83, size.height * 0.18),
      Offset(size.width * 0.17, size.height * 0.78),
    ];

    for (final point in positions) {
      canvas.drawLine(
        point + const Offset(-5, 0),
        point + const Offset(5, 0),
        detailPaint,
      );

      canvas.drawLine(
        point + const Offset(0, -5),
        point + const Offset(0, 5),
        detailPaint,
      );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(
    covariant _ClubCoverPainter oldDelegate,
  ) {
    return oldDelegate.color != color;
  }
}
