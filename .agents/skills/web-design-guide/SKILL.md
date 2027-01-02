---
name: web-design-guide
description: >-
  Use this skill when auditing or implementing UI accessibility, typography formatting,
  forms, numeric display, touch targets, error messages, and responsive layout quality
  in KaryaHR (Flutter mobile or web HRIS / React).
---

# Web & Interface Design Guidelines (Quality & A11y Checklist)

Use this checklist to audit changed UI files concisely (reporting exact file and line numbers when reviewing).

## 1. Accessibility & Semantics

- **Contrast (WCAG AA):** Maintain at least **4.5:1** contrast for normal text and **3:1** for large text/icons in both Light and Dark themes (destructive/error reds on dark slate must be lightened, never muddy dark red).
- **Icon-only controls:** Every icon-only button, FAB, avatar trigger, or close button MUST have an accessible label (`Semantics(label: ...)` / `tooltip` in Flutter; `aria-label` in web/React).
- **Touch targets:** Keep all interactive controls at least **44–48dp** (Flutter) / **44×44px** (mobile web), including list row actions, switches, and header icons.
- **Keyboard & focus (Web):** Preserve visible focus rings (`:focus-visible`), semantic HTML elements (`<button>`, `<a>`, `<label>`), and logical tab order.

## 2. Typography & Numeric Precision

- **Tabular figures:** Apply `FontFeature.tabularFigures()` (Flutter) / `font-variant-numeric: tabular-nums` (CSS) to all clocks, durations, percentages, leave balances, and Rupiah amounts so digits never jitter during updates.
- **Currency & date formatting:** Use consistent Indonesian formatting (`Rp 1.500.000`, `intl` locale `id_ID`), server-provided timezone (`server_now` / `timezone`) for attendance times, and currency input formatters on every nominal text field.
- **Loading & status phrasing:** End active loading labels with ellipsis (`Memproses…`, `Memuat data…`). Keep numbers attached to their units with non-breaking spaces where appropriate (`8\u00A0jam`, `12\u00A0hari`).
- **Line balance & overflow:** Prevent single-word awkward wraps where practical (`text-wrap: balance` on web headings); guard Flutter `Row` text with `Expanded` / `Flexible` and deliberate `maxLines` + `TextOverflow.ellipsis`.

## 3. Forms, Inputs & Error Handling

- **Explicit validation & recovery:** Write actionable error messages that tell the user what failed and what to do next (e.g., permission denied → guide to enable location/camera). Never swallow errors silently or show raw backend stack traces.
- **Smart autofill & input types:** Set proper keyboard types, `textInputAction`, `AutofillHints` (email/password on login), and call autofill finish on success. Never log or store plaintext passwords/tokens.
- **Confirm destructive/irreversible actions:** Use bottom sheets or concise dialogs for cancellations, logouts, and rejections—with clear destructive labeling.
- **Respect safe areas & insets:** Honor `SafeArea` / bottom keyboard `viewInsets` (Flutter) and `env(safe-area-inset-*)` (web) so sticky bars and submit buttons are never obscured.

## 4. Audit Output Format

When asked to run a UI guidelines audit, list concrete findings grouped by file:
- `path/to/file.dart:line` — concise issue + specific fix.
- Verify fixes pass `flutter analyze` and relevant widget tests (mobile) or lint/build checks (web).
