import 'package:flutter/material.dart';
import '../theme/veriqo_theme.dart';

/// Camera / preview viewfinder with brass corner brackets and dimmed scrim.
class ScanFrame extends StatelessWidget {
  const ScanFrame({
    super.key,
    required this.child,
    this.height = 240,
    this.badgeText,
  });

  final Widget child;
  final double height;
  final String? badgeText;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    // Always use dark instrument chamber for camera preview
    const chamberBg = Color(0xFF0E1817);
    const scrimColor = Color(0x660A1312);

    return Container(
      width: double.infinity,
      height: height,
      decoration: BoxDecoration(
        color: chamberBg,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: c.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          child,
          // Subtle dimmed scrim around edges for contrast
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(color: scrimColor, width: 10),
              ),
            ),
          ),
          // Brass corner brackets
          IgnorePointer(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: CustomPaint(
                painter: _BrassBracketsPainter(color: c.brassFill),
              ),
            ),
          ),
          if (badgeText != null)
            Positioned(
              top: AppSpacing.md,
              left: AppSpacing.md,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xCC0A1312),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(color: c.brassFill.withValues(alpha: 0.7)),
                ),
                child: Text(
                  badgeText!,
                  style: AppTypography.mono(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFFF4F1EA),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _BrassBracketsPainter extends CustomPainter {
  const _BrassBracketsPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const len = 22.0;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.square;

    // Top-left
    canvas.drawPath(
      Path()
        ..moveTo(0, len)
        ..lineTo(0, 0)
        ..lineTo(len, 0),
      paint,
    );
    // Top-right
    canvas.drawPath(
      Path()
        ..moveTo(size.width - len, 0)
        ..lineTo(size.width, 0)
        ..lineTo(size.width, len),
      paint,
    );
    // Bottom-left
    canvas.drawPath(
      Path()
        ..moveTo(0, size.height - len)
        ..lineTo(0, size.height)
        ..lineTo(len, size.height),
      paint,
    );
    // Bottom-right
    canvas.drawPath(
      Path()
        ..moveTo(size.width - len, size.height)
        ..lineTo(size.width, size.height)
        ..lineTo(size.width, size.height - len),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _BrassBracketsPainter oldDelegate) =>
      oldDelegate.color != color;
}
