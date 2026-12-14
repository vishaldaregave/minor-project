import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/veriqo_theme.dart';

enum StatusKind { compliant, violation, needsReview, info, neutral }

enum SeverityLevel { critical, major, minor }

/// Shape-distinct filled status glyph so status is never conveyed by colour alone:
/// - compliant: check-in-circle
/// - violation: octagon-with-X
/// - needsReview: triangle-with-!
/// - info: info-circle
/// - neutral: hollow circle
class StatusGlyph extends StatelessWidget {
  const StatusGlyph({
    super.key,
    required this.kind,
    required this.color,
    this.innerColor,
    this.size = 16,
  });

  final StatusKind kind;
  final Color color;
  final Color? innerColor;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final fg = innerColor ?? c.surface;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _StatusGlyphPainter(kind: kind, color: color, innerColor: fg),
      ),
    );
  }
}

class _StatusGlyphPainter extends CustomPainter {
  const _StatusGlyphPainter({
    required this.kind,
    required this.color,
    required this.innerColor,
  });

  final StatusKind kind;
  final Color color;
  final Color innerColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h / 2;
    final r = math.min(w, h) / 2;
    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final stroke = Paint()
      ..color = innerColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.5, w * 0.115)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (kind) {
      case StatusKind.compliant:
        canvas.drawCircle(Offset(cx, cy), r, fill);
        final path = Path()
          ..moveTo(w * 0.27, h * 0.52)
          ..lineTo(w * 0.44, h * 0.69)
          ..lineTo(w * 0.74, h * 0.34);
        canvas.drawPath(path, stroke);
        break;

      case StatusKind.violation:
        final oct = Path();
        for (int i = 0; i < 8; i++) {
          final angle = (math.pi / 8) + i * (math.pi / 4);
          final px = cx + r * math.cos(angle);
          final py = cy + r * math.sin(angle);
          if (i == 0) {
            oct.moveTo(px, py);
          } else {
            oct.lineTo(px, py);
          }
        }
        oct.close();
        canvas.drawPath(oct, fill);
        final d = w * 0.22;
        canvas.drawLine(Offset(cx - d, cy - d), Offset(cx + d, cy + d), stroke);
        canvas.drawLine(Offset(cx + d, cy - d), Offset(cx - d, cy + d), stroke);
        break;

      case StatusKind.needsReview:
        final tri = Path()
          ..moveTo(cx, h * 0.08)
          ..lineTo(w * 0.94, h * 0.88)
          ..lineTo(w * 0.06, h * 0.88)
          ..close();
        canvas.drawPath(tri, fill);
        canvas.drawLine(Offset(cx, h * 0.36), Offset(cx, h * 0.61), stroke);
        canvas.drawCircle(
          Offset(cx, h * 0.74),
          math.max(1.0, w * 0.065),
          Paint()..color = innerColor,
        );
        break;

      case StatusKind.info:
        canvas.drawCircle(Offset(cx, cy), r, fill);
        canvas.drawCircle(
          Offset(cx, h * 0.30),
          math.max(1.0, w * 0.065),
          Paint()..color = innerColor,
        );
        canvas.drawLine(Offset(cx, h * 0.45), Offset(cx, h * 0.72), stroke);
        break;

      case StatusKind.neutral:
        canvas.drawCircle(
          Offset(cx, cy),
          r - 1.2,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6,
        );
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _StatusGlyphPainter oldDelegate) =>
      oldDelegate.kind != kind ||
      oldDelegate.color != color ||
      oldDelegate.innerColor != innerColor;
}

/// Tinted-container status chip: shape glyph + word + colour, with Semantics.
class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.label,
    required this.kind,
    this.semanticsLabel,
    this.compact = false,
  });

  final String label;
  final StatusKind kind;
  final String? semanticsLabel;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final (Color bg, Color fg, Color glyphColor) = switch (kind) {
      StatusKind.compliant => (c.compliantContainer, c.onCompliantContainer, c.compliant),
      StatusKind.violation => (c.violationContainer, c.onViolationContainer, c.violation),
      StatusKind.needsReview => (c.needsReviewContainer, c.onNeedsReviewContainer, c.needsReview),
      StatusKind.info => (c.infoContainer, c.onInfoContainer, c.info),
      StatusKind.neutral => (c.sunken, c.ink2, c.ink3),
    };

    return Semantics(
      label: semanticsLabel ?? 'Status: $label',
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? AppSpacing.sm : AppSpacing.md,
          vertical: compact ? AppSpacing.xs : 5,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(color: fg.withValues(alpha: 0.18)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            StatusGlyph(
              kind: kind,
              color: glyphColor,
              innerColor: bg,
              size: compact ? 13 : 15,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.ui(
                  fontSize: compact ? 12 : 12.5,
                  fontWeight: FontWeight.w600,
                  color: fg,
                  height: 1.2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Severity badge so violation lists don't become a wall of identical red.
/// Only Critical uses solid violation fill; Major uses tinted container; Minor uses quieter sunken surface.
class SeverityBadge extends StatelessWidget {
  const SeverityBadge({
    super.key,
    required this.severity,
    this.customLabel,
  });

  final SeverityLevel severity;
  final String? customLabel;

  static SeverityLevel fromString(String? raw) {
    final v = (raw ?? '').trim().toLowerCase();
    if (v == 'critical' || v == 'high' || v == 'legally_verified') {
      return SeverityLevel.critical;
    }
    if (v == 'major' || v == 'medium' || v == 'possible_concern') {
      return SeverityLevel.major;
    }
    return SeverityLevel.minor;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final (String label, Color bg, Color fg, Color border, StatusKind glyph) = switch (severity) {
      SeverityLevel.critical => (
          customLabel ?? 'Critical',
          c.violation,
          c.onViolationSolid,
          c.violation,
          StatusKind.violation,
        ),
      SeverityLevel.major => (
          customLabel ?? 'Major',
          c.violationContainer,
          c.onViolationContainer,
          c.violation.withValues(alpha: 0.35),
          StatusKind.violation,
        ),
      SeverityLevel.minor => (
          customLabel ?? 'Minor',
          c.sunken,
          c.needsReview,
          c.hairline,
          StatusKind.needsReview,
        ),
    };

    return Semantics(
      label: 'Severity: $label',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 3),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(color: border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            StatusGlyph(
              kind: glyph,
              color: severity == SeverityLevel.critical ? fg : (severity == SeverityLevel.major ? c.violation : c.needsReview),
              innerColor: bg,
              size: 12,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: AppTypography.ui(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: fg,
                height: 1.15,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
