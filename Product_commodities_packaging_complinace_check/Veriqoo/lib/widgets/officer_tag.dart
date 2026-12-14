import 'package:flutter/material.dart';
import '../theme/veriqo_theme.dart';

/// Small brass "OFFICER" tag for Authority Console header.
class OfficerTag extends StatelessWidget {
  const OfficerTag({super.key, this.label = 'OFFICER'});

  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Semantics(
      label: 'Authority Officer Mode',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 3),
        decoration: BoxDecoration(
          color: c.brassFill.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(color: c.brassFill, width: 1.2),
        ),
        child: Text(
          label,
          style: AppTypography.mono(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: c.brassText,
            letterSpacing: 0.8,
            height: 1.1,
          ),
        ),
      ),
    );
  }
}

enum AuthoritySection { overview, cases, products, inspections, safety }

/// Single-row horizontally scrollable tab strip for Authority Console.
/// Prevents wrapping and orphaning tabs like "Safety".
class AuthorityTabStrip extends StatelessWidget {
  const AuthorityTabStrip({
    super.key,
    required this.active,
    this.onNavigate,
  });

  final AuthoritySection active;
  final void Function(AuthoritySection section)? onNavigate;

  @override
  Widget build(BuildContext context) {
    final items = [
      (AuthoritySection.overview, 'Overview', '/dashboard'),
      (AuthoritySection.cases, 'Cases', '/authority/cases'),
      (AuthoritySection.products, 'Products', '/products'),
      (AuthoritySection.inspections, 'Inspections', '/inspections'),
      (AuthoritySection.safety, 'Safety', '/food-safety'),
    ];

    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (context, index) {
          final (section, label, route) = items[index];
          final isSelected = section == active;
          return _TabPill(
            label: label,
            selected: isSelected,
            onTap: isSelected
                ? null
                : () {
                    if (onNavigate != null) {
                      onNavigate!(section);
                    } else if (section == AuthoritySection.safety) {
                      Navigator.of(context).pushNamed(route);
                    } else {
                      Navigator.of(context).pushReplacementNamed(route);
                    }
                  },
          );
        },
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  const _TabPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Material(
      color: selected ? c.brandContainer : c.surface,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: Container(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 40),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(
              color: selected ? c.brand : c.hairline,
            ),
          ),
          child: Text(
            label,
            style: AppTypography.ui(
              fontSize: 13,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? c.onBrandContainer : c.ink2,
            ),
          ),
        ),
      ),
    );
  }
}
