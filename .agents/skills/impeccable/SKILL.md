---
name: impeccable
description: >-
  Use this skill when shaping new UI screens, conducting UI/UX audits, critiquing existing
  layouts, or polishing typography, spacing, empty states, settings, and visual hierarchy
  in KaryaHR mobile (Flutter) or web HRIS.
---

# Impeccable (Design Craft, Critique & Audit)

Apply a design director's vocabulary and quality bar across generation, critique, and polish passes.

## Modes of Work

Choose the pass that matches the request:
- **Shape / Design:** Structure information architecture before styling. Define primary status, secondary context, and one clear CTA.
- **Critique / Audit:** Inspect screens against heuristics, mark gaps clearly (`[ADA / SEBAGIAN / BELUM ADA]`), cite exact file/widget locations, and prioritize High / Medium / Low fixes.
- **Polish (Refine):**
  - *Bolder:* Strengthen weak focal points via scale, weight, surface contrast, or purposeful gradient wash.
  - *Quieter:* Tone down noisy screens by collapsing secondary details (e.g., collapsible plafon breakdowns), merging redundant containers, or reducing border contrast.
  - *Distill:* Cut duplicate controls, redundant navigation items, and verbose helper copy.

## Craft Fundamentals

- **Typographic hierarchy:** Differentiate Display/Hero figures, Section titles, Body text, and Meta/Caption clearly using size, weight, and muted foreground contrast. Avoid cramped or oversized body copy; keep mobile text comfortable to scan.
- **Spacing rhythm:** Follow a consistent 4/8dp grid (`4, 8, 12, 16, 20, 24, 32`). Keep inner card padding generous and outer section gaps noticeably larger than intra-card gaps (law of proximity).
- **Surface elevation:** Separate layers subtly—cool-slate canvas → white card (Light); Midnight Slate canvas → elevated slate card (Dark); darker floating pill nav for clear anchor separation.
- **Edge-to-edge & clip discipline:** Ensure shadows, splash ripples, swipe reveals, and badges respect parent border radii cleanly (`ClipRRect` / `Material` clipping) with zero rectangular bleed.
- **Balanced empty & loading states:** Empty states should feel grounded and useful—soft icon anchor, clear headline, concise guidance pointing to the real action trigger, and optional 3-step micro-guide—not a lonely icon in a huge blank box.

## Audit Scoring Rubric

Evaluate every touched screen across 5 axes before reporting completion:
1. **Hierarchy:** Can a user identify the main status and primary action in < 2 seconds?
2. **Clarity:** Are labels, roles, states, and errors unambiguous?
3. **Consistency:** Does it reuse shared widgets (`ScreenHeroCard`, `AppRefreshIndicator`, `BalancedEmptyCard`, `MetaPill`, theme tokens)?
4. **Theme Parity:** Do contrast, shadows, destructive colors, and surfaces hold up in both Light and Dark mode?
5. **Polish:** Are edge cases handled (zero items, long names, slow network, overflow on narrow phones, safe areas)?
