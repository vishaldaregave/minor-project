---
name: VERIQO
description: High-contrast monochrome inspection console for Legal Metrology compliance and EFSA food safety audits.
colors:
  canvas: "#FAFAFA"
  surface: "#FFFFFF"
  surface-subtle: "#F4F4F5"
  border: "#E4E4E7"
  border-strong: "#D4D4D8"
  ink: "#09090B"
  ink-secondary: "#3F3F46"
  muted: "#71717A"
  primary-fill: "#09090B"
  primary-on-fill: "#FFFFFF"
  success: "#047857"
  success-bg: "#ECFDF5"
  warning: "#B45309"
  warning-bg: "#FFFBEB"
  danger: "#B91C1C"
  danger-bg: "#FEF2F2"
  info: "#2563EB"
  info-bg: "#EFF6FF"
  dark-canvas: "#09090B"
  dark-surface: "#18181B"
  dark-surface-subtle: "#27272A"
  dark-border: "#27272A"
  dark-border-strong: "#3F3F46"
  dark-ink: "#FAFAFA"
  dark-ink-secondary: "#D4D4D8"
  dark-muted: "#A1A1AA"
  dark-primary-fill: "#FAFAFA"
  dark-primary-on-fill: "#09090B"
  dark-success: "#34D399"
  dark-success-bg: "#064E3B"
  dark-warning: "#FBBF24"
  dark-warning-bg: "#451A03"
  dark-danger: "#F87171"
  dark-danger-bg: "#450A0A"
  dark-info: "#60A5FA"
  dark-info-bg: "#172554"
typography:
  display:
    fontFamily: "Roboto, sans-serif"
    fontSize: "2rem"
    fontWeight: 700
    lineHeight: 1.15
    fontFeature: "tnum"
  headline:
    fontFamily: "Roboto, sans-serif"
    fontSize: "1.375rem"
    fontWeight: 700
    lineHeight: 1.25
    letterSpacing: "-0.4px"
  title-lg:
    fontFamily: "Roboto, sans-serif"
    fontSize: "1.125rem"
    fontWeight: 700
    lineHeight: 1.3
    letterSpacing: "-0.3px"
  title-md:
    fontFamily: "Roboto, sans-serif"
    fontSize: "0.9375rem"
    fontWeight: 600
    lineHeight: 1.35
    letterSpacing: "-0.2px"
  body:
    fontFamily: "Roboto, sans-serif"
    fontSize: "0.875rem"
    fontWeight: 400
    lineHeight: 1.45
  body-sm:
    fontFamily: "Roboto, sans-serif"
    fontSize: "0.75rem"
    fontWeight: 400
    lineHeight: 1.4
  label:
    fontFamily: "Roboto, sans-serif"
    fontSize: "0.8125rem"
    fontWeight: 600
    lineHeight: 1.2
  tabular-kpi:
    fontFamily: "Roboto, sans-serif"
    fontSize: "1.25rem"
    fontWeight: 700
    lineHeight: 1.2
    fontFeature: "tnum"
rounded:
  xs: "2px"
  sm: "6px"
  control: "7px"
  md: "8px"
  lg: "10px"
  xl: "12px"
spacing:
  xs: "4px"
  sm: "8px"
  md: "12px"
  lg: "16px"
  xl: "24px"
components:
  button-primary:
    backgroundColor: "{colors.primary-fill}"
    textColor: "{colors.primary-on-fill}"
    typography: "{typography.label}"
    rounded: "{rounded.md}"
    padding: "12px 16px"
    height: "48px"
  button-secondary:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.ink}"
    typography: "{typography.label}"
    rounded: "{rounded.md}"
    padding: "12px 16px"
    height: "48px"
  panel:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.ink}"
    rounded: "{rounded.lg}"
    padding: "16px"
  input:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.ink}"
    typography: "{typography.body}"
    rounded: "{rounded.md}"
    padding: "12px 14px"
  status-badge-success:
    backgroundColor: "{colors.success-bg}"
    textColor: "{colors.success}"
    rounded: "{rounded.sm}"
    padding: "4px 8px"
  status-badge-warning:
    backgroundColor: "{colors.warning-bg}"
    textColor: "{colors.warning}"
    rounded: "{rounded.sm}"
    padding: "4px 8px"
  status-badge-danger:
    backgroundColor: "{colors.danger-bg}"
    textColor: "{colors.danger}"
    rounded: "{rounded.sm}"
    padding: "4px 8px"
  status-badge-neutral:
    backgroundColor: "{colors.surface-subtle}"
    textColor: "{colors.ink-secondary}"
    rounded: "{rounded.sm}"
    padding: "4px 8px"
  filter-tab-active:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.ink}"
    rounded: "{rounded.control}"
    padding: "13px 12px"
    height: "48px"
  nav-bar:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.ink}"
---

# Design System: VERIQO

## Overview
**Creative North Star: "The Monochrome Inspection Console"**

VERIQO adapts the crisp, high-contrast discipline of the Vercel Console into a Material Design 3 mobile and web inspection workspace. Rather than decorative gradients, drop shadows, or warm consumer ornamentation, every screen separates information through stark neutral zinc luminance tiers, 1dp hairline borders, and tight typographic hierarchy so compliance verdicts and additive toxicology findings read immediately under retail lighting or dark-mode evening use.

Semantic color appears strictly as diagnostic signal—emerald for passed declarations, amber for possible concerns and child-safety warnings, crimson for statutory violations and harmful additives, and cobalt for indeterminate authority states. Primary actions and brand identity stay anchored in pure monochrome (`#09090B` / `#FAFAFA`), giving consumer label scanning and authority enforcement oversight one unified operational language.

**Key Characteristics:**
- Neutral zinc surface hierarchy (`#FAFAFA` / `#FFFFFF` / `#F4F4F5` in light; `#09090B` / `#18181B` / `#27272A` in dark) with zero legacy green or cream surfaces.
- Flat, shadowless `1dp` hairline borders (`#E4E4E7` light; `#27272A` dark) defining all panels, inputs, dividers, and navigation chrome.
- Tabular figures (`FontFeature.tabularFigures()`) on every KPI count, health score, price, and timestamp.
- Minimum `48x48dp` interactive touch targets across buttons, filter tabs, icon actions, and authority nav links, resilient to `1.3x` system font scaling.

## Colors
The palette pairs an achromatic zinc neutral scale with contrast-hardened semantic accents (`VeriqoColors` in `lib/theme/veriqo_theme.dart`), ensuring >=4.5:1 text legibility across both light and dark themes. *(Note: planning briefs referenced nominal `#10B981` and `#EF4444`; the shipped build intentionally uses `#047857` / `#B91C1C` in light mode and `#34D399` / `#F87171` in dark mode for WCAG contrast.)*

### Primary
- **Obsidian Ink / Primary Fill** (`#09090B` light, `#FAFAFA` dark): Primary solid buttons (`Inspect Product`, `Scan Label`, `Analyze Ingredients & Additives`), primary headings, active navigation icons, and the `VERIQO` rotated-diamond brand mark.
- **Pure Inverse** (`#FFFFFF` light, `#09090B` dark): Foreground text and icons seated on primary solid action buttons.

### Semantic Status
- **Verified Emerald** (`#047857` on `#ECFDF5` light; `#34D399` on `#064E3B` dark): Passed compliance KPIs, compliant status dots and badges, safe health scores (`>= 75`), and safe ingredient tags.
- **Caution Amber** (`#B45309` on `#FFFBEB` light; `#FBBF24` on `#451A03` dark): Missing-information warnings, moderate-concern additives (`50–74` score band), and child-safety advisories.
- **Violation Crimson** (`#B91C1C` on `#FEF2F2` light; `#F87171` on `#450A0A` dark): Flagged violations, `LEGALLY VERIFIED VIOLATION` / `Review Required` badges, harmful additive panels, and `Report Violation to Legal Metrology`.
- **Audit Cobalt** (`#2563EB` on `#EFF6FF` light; `#60A5FA` on `#172554` dark): Authority completion metrics and `CANNOT DETERMINE` legal verification badges.

### Neutral
- **Console Canvas** (`#FAFAFA` light, `#09090B` dark): Root scaffold background behind all scrolling surfaces and recessed input fills on `FoodSafetyScreen`.
- **Crisp Panel Surface** (`#FFFFFF` light, `#18181B` dark): Primary card/panel fill (`VeriqoPanel`), `AppBar`, `NavigationBar`, `Dialog`, and `TextField` surfaces.
- **Subtle Surface** (`#F4F4F5` light, `#27272A` dark): Active `NavigationBar` pill indicator, active authority console tab fill, OCR extracted text panel, and neutral status badge background.
- **Hairline Border** (`#E4E4E7` light, `#27272A` dark): Default `1dp` panel borders, list dividers, chart gridlines, and AppBar/NavigationBar edge hairlines.
- **Strong Border** (`#D4D4D8` light, `#3F3F46` dark): `OutlinedButton` strokes, active authority tab borders, and camera preview frame boundaries.
- **Secondary Ink & Muted Slate** (`#3F3F46` / `#71717A` light; `#D4D4D8` / `#A1A1AA` dark): Body copy (`inkSecondary`), metadata, hints, timestamps, and inactive navigation labels (`muted`).

### Named Rules
**The Diagnostic Signal Rule.** Reserve emerald, amber, crimson, and cobalt exclusively for compliance verdicts, risk charts, and status indicators; never color decorative backgrounds, headers, or primary CTAs with brand hues.
**The Contrast-Hardened Pair Rule.** Always pair semantic status text with its matched light or dark tinted background (`successBg`, `warningBg`, `dangerBg`, `infoBg`) and a `0.25–0.40` alpha semantic border.

## Typography
**Display / Body / Numeric Fonts:** Material 3 system sans-serif (`Roboto` on Android, system sans-serif fallback) with negative display/title letter-spacing and `FontFeature.tabularFigures()` (`VeriqoTheme.tabularNumber`) enforced on numerical readouts.

### Hierarchy
- **Display Score** (700 weight, 32px / 2rem, 1.15 line-height, `tnum`): LabelLens overall health and child-safety numerical scores (`food_safety_screen.dart`).
- **Headline** (700 weight, 22px / 1.375rem, 1.25 line-height, -0.4px tracking): Product analysis titles (`AnalysisResultScreen`) and theme `headlineMedium`.
- **Title Large** (700 weight, 18–20px, 1.3 line-height, -0.3px to -0.35px tracking): Hero card headings (`Compliance & Safety Audit`), `Authority Dashboard` header, and section titles (`titleLarge`).
- **Title Medium** (600–700 weight, 15–16px, 1.35 line-height, -0.2px to -0.3px tracking): `VERIQO` AppBar wordmark (`16px` bold), panel section titles, and `titleMedium`.
- **Body** (400–600 weight, 13.5–14px, 1.45 line-height): Verdict narratives, inspection list titles (`13.5px` 600 weight), legal basis explanations, and form inputs (`bodyMedium`).
- **Body Small / Metadata** (400–600 weight, 11–12.5px, 1.4 line-height): Subtitles, manufacturer/MRP/net quantity lines, timestamps, and badge/nav labels (`bodySmall`).
- **Tabular KPI** (700 weight, 20–23px, `tnum`): Home 3-column KPI strip (`20px`) and Authority Dashboard stat cards (`23px`).

### Named Rules
**The Tabular Lock Rule.** Every dynamic integer, percentage, MRP currency figure, and relative or clock timestamp uses `VeriqoTheme.tabularNumber` so column figures and live updates never jitter horizontally.
**The Zero-Kicker Rule.** Lead every card and section directly with its title; never place uppercase eyebrow or kicker labels above card headings.

## Layout
Single-column portrait mobile layout inside `SafeArea` (`16px` horizontal padding, `14px` top, `28px` bottom) with `12px` vertical gaps between stacked panels, expanding to responsive multi-column grids (`maxWidth: 1440px` on `DashboardScreen`, `1100px` on `InspectionDetailsScreen`) at breakpoints `520px`, `680px`, `720px`, and `850px`.

On narrow viewports (`< 680px` or when `MediaQuery.textScalerOf(context).scale(14) >= 16.5`), dual-button rows (`Inspect Product` + `Food Safety`; `Take Photo` + `Upload Photo`) stack vertically with `8px` spacing, and desktop tables collapse into hairline-divided mobile scan rows. Every interactive control honors a `48x48dp` minimum tap target.

## Elevation & Depth
VERIQO operates as a strictly flat, shadowless `0dp` elevation system (`elevation: 0`, `scrolledUnderElevation: 0`, `surfaceTintColor: Colors.transparent` on `AppBar`, `Card`, `NavigationBar`, and all button themes).

Depth is communicated strictly through surface luminance contrast (`canvas` -> `surface` -> `surfaceSubtle`) and `1dp` hairline strokes (`border` / `borderStrong`).

### Shadow Vocabulary
- **None (`elevation: 0`)**: No ambient, drop, or offset shadows are used anywhere in the shipped Material 3 theme or custom panels.

### Named Rules
**The Hairline Plane Rule.** Separate nested or adjacent containers with a `1dp` border (`#E4E4E7` light, `#27272A` dark) and surface step (`#FAFAFA` to `#FFFFFF`) rather than `BoxShadow` or Material elevation tinting.

## Shapes
Clean, lightly softened geometric rectangles (`8px` controls, `10px` cards/panels, `12px` dialogs) paired with circular status dots (`6px` inside badges, `8px` in scan rows) and the signature `45deg`-rotated `10–12px` rounded-square diamond mark (`2px` corner radius).

- **Micro Mark (`2px`)**: Rotated diamond inside `VeriqoBrandMark`.
- **Badges & Pills (`6px`)**: `VeriqoStatusBadge` and dashboard violation count pills.
- **Compact Controls (`7px`)**: AppBar `+ Scan Label` CTA, home `_filterTab`, and authority `_Nav` tabs.
- **Interactive Controls (`8px`)**: `FilledButton`, `ElevatedButton`, `OutlinedButton`, `TextField`, `SnackBar`, and nested legal reference containers.
- **Panels & Media (`10px`)**: `CardThemeData`, `VeriqoPanel`, `_kpiTile`, camera preview frame, and `FoodSafetyScreen` uploaded image preview.
- **Dialogs (`12px`)**: `DialogThemeData` modal containers.

## Components

### VeriqoBrandMark (`lib/theme/veriqo_theme.dart`)
Signature identity mark combining a `45deg`-rotated square diamond (`12px` default, `10px` compact, `2px` radius, `ink` fill) with a `10px` gap and the bold `VERIQO` wordmark (`16px` / `15px` compact, `-0.3px` tracking).

### Primary & Secondary Action Buttons (`FilledButton` / `OutlinedButton`)
Crisp rectangular controls (`8px` radius, `48px` minimum height, `12px 16px` padding, `13px` 600-weight text, `0dp` elevation). Primary buttons use solid `primaryFill` (`#09090B` light, `#FAFAFA` dark) with `primaryOnFill` text; secondary buttons use `surface` fill with a `1dp` `borderStrong` stroke. Disabled states dim automatically via Material 3 color schemes while showing inline `16px` spinners during async OCR or EFSA calls.

### VeriqoPanel (`lib/theme/veriqo_theme.dart`)
Core structural card container (`surface` background, `1dp` `border` stroke, `10px` radius, `16px` default padding, `0dp` elevation). Supports semantic overrides (`dangerBg`/`warningBg`/`successBg` with translucent status borders) for alert and violation blocks without side-bar accent stripes.

### VeriqoStatusBadge & VeriqoStatusDot (`lib/theme/veriqo_theme.dart`)
Compact inline status chip (`6px` radius, `4px 8px` padding, optional `6px` leading dot, `11px` 600-weight label) supporting five semantic kinds (`success`, `warning`, `danger`, `info`, `neutral`). Standalone `VeriqoStatusDot` (`8px` circle) anchors inspection list rows.

### Text Inputs (`InputDecorationTheme`)
Filled `surface` (or `canvas` when recessed inside a panel) fields with `8px` radius, `12px 14px` content padding, `1dp` `border` default/enabled stroke, `1.4dp` `ink` focused border, and `muted` `13px` hint text.

### Navigation Chrome (`AppBar` & `NavigationBar`)
Monochrome `AppBar` (`surface` fill, `0dp` elevation, `1dp` bottom `border`, `16px` title spacing) paired with a 5-destination Material 3 `NavigationBar` (`Home`, `Scan`, `Safety`, `Authority`, `History`) topped by a `1dp` `border` hairline, `surfaceSubtle` active indicator pill, `22px` icons, and `11px` labels (`700` weight active, `500` inactive).

### Inspection List Tile & KPI Tile (`lib/main.dart`)
Hairline-separated `58px`-minimum-height list rows (`14px 12px` padding) pairing an `8px` `VeriqoStatusDot`, truncated title (`13.5px` 600-weight), manufacturer/MRP/quantity metadata (`11.5px` `muted`), right-aligned status label, tabular relative timestamp, and chevron. KPI tiles use `68px`-minimum-height clickable panels (`12px` padding) with `20px` `tnum` counts above `11px` labels.

## Do's and Don'ts

### Do:
- **Do** use `context.vColors` tokens from `VeriqoColors` (`canvas`, `surface`, `surfaceSubtle`, `border`, `ink`, `muted`, and semantic pairs) so light and dark themes stay synchronized.
- **Do** apply `VeriqoTheme.tabularNumber` to all KPI counters, health scores, MRP prices, percentages, and timestamps.
- **Do** enforce at least `48x48dp` interactive hit areas and stack side-by-side button rows vertically when `MediaQuery.textScalerOf(context).scale(14) >= 16.5`.
- **Do** separate grouped scan rows inside a single `VeriqoPanel` with `1dp` `Divider(height: 1, color: c.border)` hairlines instead of nested card boxes.

### Don't:
- **Don't** introduce legacy green/cream brand palettes, gradient fills, gradient text, or elevated drop shadows (`elevation > 0`) on panels or AppBars.
- **Don't** add decorative uppercase eyebrows/kickers above card titles or colored vertical side-bars on rounded cards.
- **Don't** rely on color alone for compliance or additive risk—always pair status dots and tinted panels with explicit text labels (`Compliant`, `Flagged`, `Violation`, `LEGALLY VERIFIED VIOLATION`).
- **Don't** hardcode raw hex values inside screens when a `VeriqoColors` semantic or neutral token already exists (with the sole documented exception of the dark camera preview viewport `#18181B`).
