---
version: 1
slug: "lib-main-dart"
primary_target: "lib/main.dart"
related_targets: ["lib/screens/food_safety/food_safety_screen.dart","lib/screens/dashboard/dashboard_screen.dart"]
---

## Direction contract

- **THESIS:** High-contrast, structured inspection console for VERIQO inspired by Vercel Console — crisp `#FAFAFA` canvas, pure `#FFFFFF` surface cards with `1px` `#E4E4E7` hairlines, `#09090B` primary ink and solid action controls, tabular numeric KPIs, and clean `#10B981` / `#EF4444` semantic status dots across consumer scanning and authority oversight.
- **OWN-WORLD:** Vercel Console visual grammar translated cleanly to Android Material 3 (`lib/theme/veriqo_theme.dart`) — neutral zinc surface hierarchy (`#FAFAFA` / `#FFFFFF` / `#F4F4F5` light; `#09090B` / `#18181B` / `#27272A` dark), `1px` hairline borders (`#E4E4E7` / `#27272A`), negative display/heading tracking, `tabularFigures` on all counts, scores, and prices, `10dp` card radius, `8dp` button radius, and single monochrome header bar (`VERIQO` mark + `+ Scan Label`).
- **STORY:** An everyday consumer opens VERIQO in a store or at home, sees live audit counts and one-tap `Inspect Product` / `Food Safety` actions immediately, scans multi-angle labels via on-device ML Kit OCR, reviews structured Legal Metrology declarations or EFSA additive verdicts with clear severity badges, and switches seamlessly to Authority Console (`Dashboard`, `Inspections`, `Products`, `Authority Cases`) or `History`.
- **FIRST VIEWPORT:** Monochrome `VERIQO` header bar with `+ Scan Label` CTA; hero `Compliance & Safety Audit` card with dual action buttons (`Inspect Product` dark fill + `Food Safety` hairlined outline); 3-column KPI strip (`Audits`, `Passed`, `Flagged`); inline filter tabs (`Recent Scans`, `Violations`, `Food`); and hairline-divided scan rows above a 5-destination Material 3 `NavigationBar` (`Home`, `Scan`, `Safety`, `Authority`, `History`).
- **FORM:** `seed:6772ecf4fa0a3c3d` — grounded Vercel-inspired console matching `.impeccable/mocks/decision/grounded-vercel.html`. Material 3 controls, 48x48dp minimum touch targets, zero decorative eyebrows/kickers above headings, zero side-bar borders on rounded cards, zero gradient text, crisp Material Icons, `SafeArea`, light + dark theme parity, and resilience to `1.3x` system font scaling.
- **FINISH:** Zero `flutter analyze` errors, 31/31 passing `flutter test` cases preserving `Key('report_violation_button')` and all routes (`/`, `/scan`, `/dashboard`, `/authority/cases`, `/inspections`, `/products`, `/food-safety`), release APK installed on `RZGYC1WKRKL`, real device screenshots (Light, Dark `uimode night yes`, `font_scale 1.3`, key workflows) verified with settings restored, `impeccable-finish-reviewer` and `impeccable-documenter` completed.
