import 'package:flutter/material.dart';
import '../theme/veriqo_theme.dart';
import 'status_chip.dart';

/// One row in a Legal Metrology declaration checklist.
/// Displays status glyph, field label, extracted value in IBM Plex Mono,
/// and an optional rule-reference chip.
/// Missing values render as "Not found on label" in muted ink2, never bold black.
class DeclarationRow extends StatelessWidget {
  const DeclarationRow({
    super.key,
    required this.label,
    required this.value,
    this.ruleReference,
    this.isMissingOverride,
    this.isNeedsReview = false,
  });

  final String label;
  final String value;
  final String? ruleReference;
  final bool? isMissingOverride;
  final bool isNeedsReview;

  bool get _isMissing {
    if (isMissingOverride != null) return isMissingOverride!;
    final v = value.trim().toLowerCase();
    return v.isEmpty ||
        v == 'not found' ||
        v == 'not available' ||
        v == 'not found on label';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final missing = _isMissing;

    final StatusKind glyphKind;
    final Color glyphColor;
    if (!missing && !isNeedsReview) {
      glyphKind = StatusKind.compliant;
      glyphColor = c.compliant;
    } else if (missing && !isNeedsReview) {
      glyphKind = StatusKind.violation;
      glyphColor = c.violation;
    } else {
      glyphKind = StatusKind.needsReview;
      glyphColor = c.needsReview;
    }

    final displayValue = missing ? 'Not found on label' : value.trim();

    return Semantics(
      label: '$label: $displayValue',
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: StatusGlyph(
                kind: glyphKind,
                color: glyphColor,
                innerColor: c.surface,
                size: 17,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          label,
                          style: AppTypography.ui(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: c.ink2,
                          ),
                        ),
                      ),
                      if (ruleReference != null && ruleReference!.trim().isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: c.sunken,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                            border: Border.all(color: c.hairline),
                          ),
                          child: Text(
                            ruleReference!,
                            style: AppTypography.mono(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: c.ink2,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    displayValue,
                    style: missing
                        ? AppTypography.ui(
                            fontSize: 14,
                            fontWeight: FontWeight.w400,
                            color: c.ink2,
                          )
                        : AppTypography.mono(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: c.ink,
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
