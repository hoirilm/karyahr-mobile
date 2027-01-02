---
name: taste-skill
description: >-
  Use this skill when establishing art direction, choosing layout composition (bento grids,
  hero cards, navigation structure, drawers/bottom sheets), or elevating visual restraint
  and product taste across KaryaHR mobile and web interfaces.
---

# Taste Skill (Art Direction & Intentional Restraint)

Make deliberate visual and structural decisions so KaryaHR feels calm, trustworthy, modern, and distinctly tailored to Indonesian HR/payroll workflows.

## Art Direction Rules

- **Calm operational authority:** HRIS handles attendance, leave, money, and approvals. Aim for composed clarity—crisp Ocean Teal accents against cool Slate surfaces—never flashy gaming UI or sterile legacy spreadsheets.
- **Composition over decoration:** Prefer purposeful asymmetric layouts (e.g., 2-column Bento grid with live context strips, unified Hero card with collapsible detail drawer) over flat vertical stacks of identical tiles.
- **Restraint principle:** Pick **one** hero moment per screen (e.g., Clock-In/Out slide card on Beranda, leave balance hero on Cuti & Izin, privacy hero on Slip Gaji). Keep surrounding items quieter so the focal point breathes.
- **Progressive disclosure:** Show high-frequency summary data up front; tuck secondary breakdowns (per-category reimbursement ceilings, approval timelines, receipt previews) inside collapsible sections or bottom sheets.
- **Iconography & visual coherence:** Use a single coherent icon family and matching stroke weight across related screens (e.g., identical icons between Profile and Settings rows).

## Navigation & Mobile Ergonomics

- **Minimal primary navigation:** Keep the floating pill bottom bar to 4–5 distinct destinations with zero content duplication across tabs.
- **Thumb-zone priority:** Place primary actions (Clock-In/Out slider, FAB submit, approval confirm sheet, modal CTAs) within easy lower-screen reach.
- **Native mobile behavior:**
  - Preserve scroll state across tabs.
  - Hardware/system back from secondary tabs returns to **Beranda** instead of exiting immediately.
  - Role-aware surfaces: only expose manager/approver controls when the active user has the permission or pending items.
  - Sensitive financial data (e.g., payslips) defaults to masked display with deliberate reveal.

## Verification

Before finalizing a visual change, verify mentally or on-device across:
- **Compact mobile width** (no horizontal overflow, balanced vertical whitespace, readable line lengths).
- **Light & Dark themes** (Midnight Slate warmth, non-harsh destructive red, crisp pill contrast).
- **Empty vs populated vs error states** (no jarring layout shifts or awkward dead space).
