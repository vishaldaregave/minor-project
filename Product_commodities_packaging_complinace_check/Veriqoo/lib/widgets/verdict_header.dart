import 'package:flutter/material.dart';
import '../theme/veriqo_theme.dart';
import 'status_chip.dart';

/// Top verdict block for Inspection Reports:
/// Large Fraunces verdict, StatusChip, product name, inspected timestamp,
/// and a seal-style brass-outlined stamp.
class VerdictHeader extends StatelessWidget {
  const VerdictHeader({
    super.key,
    required this.verdictTitle,
    required this.statusLabel,
    required this.statusKind,
    required this.productName,
    this.manufacturer,
    this.timestampLabel,
    this.sealLabel = 'LM-2011',
    this.trailingBadge,
  });

  final String verdictTitle;
  final String statusLabel;
  final StatusKind statusKind;
  final String productName;
  final String? manufacturer;
  final String? timestampLabel;
  final String sealLabel;
  final Widget? trailingBadge;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return VeriqoPanel(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    StatusChip(label: statusLabel, kind: statusKind),
                    if (trailingBadge != null) trailingBadge!,
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  verdictTitle,
                  style: AppTypography.display(
                    fontSize: 26,
                    fontWeight: FontWeight.w600,
                    color: c.ink,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  productName,
                  style: AppTypography.ui(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: c.ink,
                  ),
                ),
                if (manufacturer != null && manufacturer!.trim().isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    manufacturer!,
                    style: AppTypography.ui(fontSize: 13.5, color: c.ink2),
                  ),
                ],
                if (timestampLabel != null && timestampLabel!.trim().isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    timestampLabel!,
                    style: AppTypography.mono(fontSize: 12, color: c.ink3),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          // Seal-style brass-outlined stamp
          Semantics(
            label: 'Official audit seal $sealLabel',
            child: Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: c.sunken,
                border: Border.all(color: c.brassFill, width: 1.75),
              ),
              padding: const EdgeInsets.all(4),
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: c.brassFill.withValues(alpha: 0.6),
                    width: 1,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    StatusGlyph(
                      kind: statusKind,
                      color: statusKind == StatusKind.compliant
                          ? c.compliant
                          : statusKind == StatusKind.violation
                              ? c.violation
                              : c.needsReview,
                      innerColor: c.sunken,
                      size: 18,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      sealLabel,
                      textAlign: TextAlign.center,
                      style: AppTypography.mono(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                        color: c.brassText,
                        height: 1.1,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
