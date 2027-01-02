---
name: anti-ai-slop
description: >-
  Use this skill whenever creating, redesigning, reviewing, or refactoring UI screens,
  components, copywriting, or visual styles in KaryaHR (Flutter mobile or web HRIS).
  Prevents generic AI-generated visual clichés, template layouts, and boilerplate copy.
---

# Anti AI Slop (KaryaHR Design Gate)

Ensure every screen looks intentionally crafted for **KaryaHR** rather than a statistically average AI template.

## Banned Visual Clichés

- **No generic AI palettes:** Never introduce arbitrary purple/indigo/pink neon gradients, rainbow glows, or pure `#000000` dark backgrounds. Use KaryaHR's **Slate & Ocean Teal / Midnight Slate** design tokens (`app_theme.dart` / `app.css`).
- **No decorative blur-blob soup:** Limit ambient orbs/washes to subtle, purposeful hero anchors. Never scatter glowing circles behind every card.
- **No nested box soup:** Avoid putting bordered cards inside bordered cards inside bordered containers. Use spacing, surface elevation, hairlines, and typographic contrast to create grouping.
- **No uniform three-card grids / filler metrics:** Do not invent fake stats, decorative badges, or duplicate KPI cards (e.g., repeating Beranda data that already lives in Riwayat/Layanan).
- **No icon/button clutter:** Do not place two buttons doing the same action on one screen (e.g., duplicate "Ajukan" button in both empty state and FAB).

## Banned Copywriting & Code Patterns

- **No generic SaaS buzzwords or robotic Bahasa Indonesia:** Write concise, natural, task-oriented UI copy (e.g., `Geser untuk Clock-In`, `Belum ada pengajuan`, `Detail plafon`). Never repeat the same phrase in both title and subtitle.
- **No marketing fluff inside transactional screens:** Keep ESS/MSS screens focused on status, dates, amounts, and next actions.
- **No redundant comments or placeholder scaffolding:** Never ship `// TODO` stubs, unused parameters, dead dummy branches, or comments that merely restate the next line of code.

## Pre-Ship Checklist

1. Does this screen use existing KaryaHR color/surface tokens in both **Light** and **Dark** themes?
2. Is every card, badge, icon, and metric earning its space with real domain data?
3. Is there a single primary action per view/section with clear visual weight?
4. Is all copy natural Bahasa Indonesia without repetition or placeholder jargon?
5. If removed, would anything look cleaner? Remove the noise before finishing.
