import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/veriqo_theme.dart';

/// Animated Verdigris progress ring for Compliance Pulse and Child-Suitability Gauge.
/// Uses brand Verdigris (never signals "pass" on its own) or an explicit color when provided.
class PulseRing extends StatelessWidget {
  const PulseRing({
    super.key,
    required this.percentage,
    required this.centerLabel,
    this.centerSublabel,
    this.size = 96,
    this.strokeWidth = 8,
    this.ringColor,
    this.showBrassTick = true,
  });

  final double percentage; // 0.0 to 1.0
  final String centerLabel;
  final String? centerSublabel;
  final double size;
  final double strokeWidth;
  final Color? ringColor;
  final bool showBrassTick;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final clamped = percentage.clamp(0.0, 1.0);
    final duration = AppMotion.effective(context, AppMotion.emphasis);

    return Semantics(
      label: '$centerLabel ${centerSublabel ?? ''}'.trim(),
      child: SizedBox(
        width: size,
        height: size,
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: clamped),
          duration: duration,
          curve: AppMotion.curve,
          builder: (context, value, _) {
            return CustomPaint(
              painter: _PulseRingPainter(
                progress: value,
                trackColor: c.sunken,
                ringColor: ringColor ?? c.brand,
                brassColor: c.brassFill,
                strokeWidth: strokeWidth,
                showBrassTick: showBrassTick,
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      centerLabel,
                      style: AppTypography.display(
                        fontSize: size * 0.23,
                        fontWeight: FontWeight.w600,
                        color: c.ink,
                        height: 1.05,
                      ),
                    ),
                    if (centerSublabel != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        centerSublabel!,
                        style: AppTypography.ui(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: c.ink3,
                          height: 1.1,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _PulseRingPainter extends CustomPainter {
  const _PulseRingPainter({
    required this.progress,
    required this.trackColor,
    required this.ringColor,
    required this.brassColor,
    required this.strokeWidth,
    required this.showBrassTick,
  });

  final double progress;
  final Color trackColor;
  final Color ringColor;
  final Color brassColor;
  final double strokeWidth;
  final bool showBrassTick;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );

    if (progress > 0) {
      final sweep = progress * 2 * math.pi;
      canvas.drawArc(
        rect,
        -math.pi / 2,
        sweep,
        false,
        Paint()
          ..color = ringColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.round,
      );

      if (showBrassTick) {
        final endAngle = -math.pi / 2 + sweep;
        final tip = Offset(
          center.dx + radius * math.cos(endAngle),
          center.dy + radius * math.sin(endAngle),
        );
        canvas.drawCircle(
          tip,
          strokeWidth * 0.36,
          Paint()..color = brassColor,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PulseRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.ringColor != ringColor;
}
