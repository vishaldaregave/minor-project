# Product

<!-- impeccable:product-schema 1 -->

## Platform

android

## Users

Primary users are everyday consumers in India checking packaged commodities and food labels in retail stores or at home (often one-handed, under bright retail lighting or indoor ambient light) to verify mandatory Legal Metrology declarations (MRP, net quantity, manufacture/packing date, manufacturer/packer address, customer care) and check food ingredient additives for safety and child-health suitability. Secondary workflows serve enforcement/authority oversight via the Authority Dashboard, Inspections, Products, and Authority Case Queue screens.

## Product Purpose

VERIQO turns multi-angle phone camera captures of packaged products into clear, plain-language compliance checks and food additive safety audits in seconds—helping consumers spot missing declarations, suspicious pricing/date issues, or risky food additives and report violations when needed.

## Positioning

Combines on-device multi-angle ML Kit OCR, Legal Metrology (Packaged Commodities) Rules 2011 RAG verification with Gemini structured reasoning, and LabelLens EFSA OpenFoodTox (3,175+ substances) additive & child-safety analysis in one mobile app.

## Operating Context

- **Environment:** Mobile phone (`android`), portrait orientation, one-handed retail/home scanning, occasional offline fallback when Supabase or backend is unreachable.
- **Key Workflows:**
  1. **Home:** Quick launch into scanning or LabelLens, view real scan summary counts and recent inspections, search scanned history.
  2. **Scan & Analysis Results:** Capture/pick multiple product angles, extract OCR text on-device, run Legal Metrology RAG + Gemini analysis, auto-save to Supabase `inspections`, inspect structured findings/legal basis/OCR evidence, and report violations.
  3. **Food Safety (LabelLens):** Upload label photo or paste ingredients text for additive risk, child-health verdict, E-number normalization, and EFSA database search.
  4. **Authority Dashboard & Records:** Monitor compliance KPIs, 30-day trend, risk breakdown, top violations, recent scans, product registry, and authority case queue.
  5. **History:** Browse, search, filter (all vs violations), and open past inspection details.

## Capabilities and Constraints

- **Framework:** Flutter (`lib/`) using Material Design 3, targeting Android (`SM M366B` and general Android devices) while keeping Web compatibility (`flutter test`).
- **Functional Preservation:** Existing Supabase schema (`inspections` table columns), `ConsumerIssueApiService`, `AuthorityApiService`, `FoodSafetyApiService`, `GeminiAIAnalysisService`, `LegalRulesRetrievalService`, ML Kit OCR pipeline, and all 31 existing unit/widget test keys (`report_violation_button`, routes `/`, `/scan`, `/dashboard`, `/authority/cases`, `/inspections`, `/products`, `/food-safety`) must remain intact and passing.
- **Hardware & System Integration:** Honor Android safe-area insets, system Back navigation, 48x48 dp minimum touch targets, font scaling, and light/dark readability.

## Brand Commitments

- **Canonical Name:** `VERIQO` across all screens, app bars, and launcher label.
- **Aesthetic Constraint (User-Specified):** High-contrast, structured professional UI taking direct inspiration from **Vercel Console** (crisp `#FAFAFA` canvas, pure `#FFFFFF` surface panels with `1px` `#E4E4E7` hairline borders, `#09090B` primary ink and primary action controls, `#71717A` secondary copy, tabular numbers, dense scannable KPIs and audit rows, and `#10B981` / `#EF4444` semantic status dots/badges; with matching `#09090B` / `#18181B` / `#27272A` dark theme support).

## Evidence on Hand

- Live Supabase `inspections` dataset (29+ real product scans), EFSA OpenFoodTox database, Legal Metrology (Packaged Commodities) Rules 2011 RAG corpus, and existing Flutter test suite (`test/`).

## Product Principles

- **Clarity in seconds:** Surface the compliance verdict, key declarations (MRP, quantity, manufacturer, date), and safety status immediately without visual clutter.
- **Trust through restraint:** Avoid loud marketing gradients, cluttered chrome, or gimmicky widgets; let clean typography, quiet surfaces, and crisp semantic status badges earn consumer confidence.
- **Evidence-first transparency:** Always tie flagged issues back to extracted OCR evidence and legal/EFSA references.
- **Mobile ergonomics first:** Comfortable touch targets, responsive spacing, zero overflow, and effortless one-handed navigation between scanning and history.

## Accessibility & Inclusion

- Minimum 4.5:1 body contrast and 3:1 large text contrast, minimum 48x48 dp touch targets, semantic status labels alongside color indicators, and resilience to Android system font scaling (`1.3x`).
