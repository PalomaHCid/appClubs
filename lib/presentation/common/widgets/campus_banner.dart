
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/campus_theme.dart';

class CampusBanner extends StatelessWidget {
  const CampusBanner({
    super.key,
    required this.onExplore,
  });

  final VoidCallback onExplore;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Material(
        color: CampusTheme.blue,
        child: Stack(
          children: [
            const Positioned.fill(
              child: CustomPaint(
                painter: _CampusBannerPainter(),
              ),
            ),

            InkWell(
              onTap: onExplore,
              child: SizedBox(
                width: double.infinity,
                child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '01 / VIDA UNIVERSITARIA',
                        style: TextStyle(
                          color: CampusTheme.cream,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.2,
                        ),
                      ),

                      const SizedBox(height: 18),

                      const FractionallySizedBox(
                        widthFactor: 0.78,
                        child: Text(
                          'Las grandes\n'
                          'ideas nacen\n'
                          'en comunidad.',
                          style: TextStyle(
                            color: CampusTheme.cream,
                            fontSize: 29,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -1.3,
                            height: 1.05,
                          ),
                        ),
                      ),

                      const SizedBox(height: 22),

                      const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Explora tu campus',
                            style: TextStyle(
                              color: CampusTheme.cream,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),

                          SizedBox(width: 10),

                          Icon(
                            Icons.north_east_rounded,
                            color: CampusTheme.cream,
                            size: 18,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CampusBannerPainter extends CustomPainter {
  const _CampusBannerPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = CampusTheme.cream.withValues(alpha: 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..isAntiAlias = true;

    canvas.save();
    canvas.clipRect(Offset.zero & size);

    // Composición de círculos editoriales.
    canvas.save();

    canvas.translate(
      size.width * 1.08,
      size.height * 0.72,
    );

    canvas.rotate(-math.pi / 5);

    for (int i = 0; i < 8; i++) {
      final radius = 22.0 + i * 11.0;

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

    // Estrella decorativa.
    final center = Offset(
      size.width * 0.88,
      size.height * 0.16,
    );

    final starPaint = Paint()
      ..color = CampusTheme.cream
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;

    for (int i = 0; i < 8; i++) {
      final angle = i * math.pi / 4;

      canvas.drawLine(
        center,
        Offset(
          center.dx + math.cos(angle) * 13,
          center.dy + math.sin(angle) * 13,
        ),
        starPaint,
      );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(
    covariant _CampusBannerPainter oldDelegate,
  ) => false;
}
