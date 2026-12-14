import 'package:flutter/material.dart';
import '../theme/veriqo_theme.dart';

/// Compact KPI tile for Authority Console and summary grids.
class KpiTile extends StatelessWidget {
  const KpiTile({
    super.key,
    required this.label,
    required this.value,
    this.caption,
    this.delta,
    this.valueColor,
    this.deltaColor,
    this.onTap,
    this.isHero = false,
  });

  final String label;
  final String value;
  final String? caption;
  final String? delta;
  final Color? valueColor;
  final Color? deltaColor;
  final VoidCallback? onTap;
  final bool isHero;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final content = Container(
      constraints: BoxConstraints(minHeight: isHero ? 88 : 74),
      padding: EdgeInsets.all(isHero ? AppSpacing.lg : AppSpacing.md),
      decoration: BoxDecoration(
        color: isHero ? c.brandContainer.withValues(alpha: 0.45) : c.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: isHero ? c.brand.withValues(alpha: 0.25) : c.hairline,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.ui(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: c.ink2,
                  ),
                ),
              ),
              if (delta != null && delta!.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 2),
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    border: Border.all(color: c.hairline),
                  ),
                  child: Text(
                    delta!,
                    style: AppTypography.mono(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: deltaColor ?? c.brand,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: AppTypography.display(
                  fontSize: isHero ? 32 : 24,
                  fontWeight: FontWeight.w600,
                  color: valueColor ?? c.ink,
                  height: 1.05,
                ),
              ),
              if (caption != null && caption!.isNotEmpty) ...[
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    caption!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.ui(fontSize: 12, color: c.ink3),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );

    if (onTap == null) return content;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: content,
      ),
    );
  }
}
