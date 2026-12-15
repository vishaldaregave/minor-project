import 'package:flutter/material.dart';
import '../theme/veriqo_theme.dart';
import 'status_chip.dart';

/// Empty state with a short line of text and an optional single action.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return VeriqoPanel(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xl,
        vertical: AppSpacing.xxl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: c.sunken,
              shape: BoxShape.circle,
              border: Border.all(color: c.hairline),
            ),
            child: Icon(icon, size: 22, color: c.ink2),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTypography.ui(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: c.ink,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTypography.ui(fontSize: 14, color: c.ink2),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              onPressed: onAction,
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

/// Error state with retry action.
class ErrorState extends StatelessWidget {
  const ErrorState({
    super.key,
    required this.title,
    required this.message,
    required this.onRetry,
    this.icon = Icons.cloud_off_outlined,
  });

  final String title;
  final String message;
  final VoidCallback onRetry;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return VeriqoPanel(
      padding: const EdgeInsets.all(AppSpacing.xl),
      backgroundColor: c.violationContainer.withValues(alpha: 0.55),
      borderColor: c.violation.withValues(alpha: 0.3),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 40, color: c.violation),
          const SizedBox(height: AppSpacing.md),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTypography.ui(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: c.ink,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            message,
            textAlign: TextAlign.center,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.ui(fontSize: 14, color: c.ink2),
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}

/// Offline / Supabase fallback indicator banner.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({
    super.key,
    this.message = 'Offline mode: showing locally cached inspections.',
  });

  final String message;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Semantics(
      label: message,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: c.needsReviewContainer,
          borderRadius: BorderRadius.circular(AppRadius.input),
          border: Border.all(color: c.needsReview.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            StatusGlyph(
              kind: StatusKind.needsReview,
              color: c.needsReview,
              innerColor: c.needsReviewContainer,
              size: 16,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                message,
                style: AppTypography.ui(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: c.onNeedsReviewContainer,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Loading skeleton list with subtle pulse (respects reduce-motion).
class SkeletonList extends StatefulWidget {
  const SkeletonList({super.key, this.itemCount = 4});

  final int itemCount;

  @override
  State<SkeletonList> createState() => _SkeletonListState();
}

class _SkeletonListState extends State<SkeletonList>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final disableAnim = MediaQuery.disableAnimationsOf(context);

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final alpha = disableAnim ? 0.65 : (0.45 + 0.45 * _controller.value);
        return VeriqoPanel(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            children: [
              for (int i = 0; i < widget.itemCount; i++) ...[
                if (i > 0) Divider(height: AppSpacing.xl, color: c.hairline),
                Opacity(
                  opacity: alpha,
                  child: Row(
                    children: [
                      Container(
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          color: c.sunken,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              height: 14,
                              width: double.infinity,
                              decoration: BoxDecoration(
                                color: c.sunken,
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Container(
                              height: 11,
                              width: 160,
                              decoration: BoxDecoration(
                                color: c.sunken,
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
