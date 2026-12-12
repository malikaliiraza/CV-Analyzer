import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

/// The score figure: the ATS score out of 100, ringed by an arc coloured
/// by band (green 70+, amber 40-69, red below 40). The number is always
/// shown in the middle, so colour is never the only signal.
class ScoreRing extends StatelessWidget {
  const ScoreRing({super.key, required this.score, this.size = 180});

  final int score;
  final double size;

  @override
  Widget build(BuildContext context) {
    final arcColor = AppTheme.bandColorOf(context, score);
    final trackColor = AppTheme.raisedOf(context);
    return Semantics(
      label: 'ATS score $score out of 100',
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _ScoreRingPainter(score, arcColor, trackColor),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$score',
                  style: TextStyle(
                    fontSize: size * 0.3,
                    fontWeight: FontWeight.w600,
                    color: arcColor,
                    fontFeatures: AppTheme.tabular,
                  ),
                ),
                Text(
                  'out of 100',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.mutedOf(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ScoreRingPainter extends CustomPainter {
  _ScoreRingPainter(this.score, this.arcColor, this.trackColor);

  final int score;
  final Color arcColor;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 10;
    const stroke = 10.0;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, trackPaint);

    final arcPaint = Paint()
      ..color = arcColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * (score / 100),
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(_ScoreRingPainter oldDelegate) =>
      oldDelegate.score != score ||
      oldDelegate.arcColor != arcColor ||
      oldDelegate.trackColor != trackColor;
}
