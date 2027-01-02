---
name: emil-design-engineering
description: >-
  Use this skill whenever adding, reviewing, or refactoring animations, page transitions,
  gestures, swipe actions, loading feedback, haptics, or micro-interactions in KaryaHR
  (Flutter mobile or web HRIS).
---

# Emil Design Engineering (Purposeful Motion & Micro-Interactions)

Good motion engineering is knowing both *how* to animate and *what not to animate*.

## 1. Decision Framework (Should It Animate?)

- **Skip animation on ultra-frequent, low-value actions** where motion slows users down (instant state flips on dense tables or repeated keyboard actions).
- **Animate only with explicit purpose:**
  1. Spatial continuity (tab cross-fade, slide route transition, modal sheet entrance).
  2. Direct physical feedback (reversible slide-to-clock switch, press scale `0.96`, swipe-to-approve reveal).
  3. State change comprehension (collapsible plafon expand, privacy reveal switcher, validation shake on wrong login).

## 2. Core Motion Rules

- **Keep UI transitions fast & crisp:** Standard transitions **150ms–300ms** (`260ms–360ms` only for full modal sheets/popups). Never sluggishly over-animate.
- **Easing discipline:**
  - Entrances & exits: use **`ease-out`** / decelerating custom curves (`Curves.easeOutCubic`, `Curves.fastOutSlowIn`) so motion feels immediately responsive.
  - **Never** use `ease-in` for UI entrances (it feels slow to start).
  - Avoid dramatic `scale(0)` pops—start from subtle scales (e.g., `0.94–0.98`) combined with opacity/translation.
- **Interruptible & gesture-driven:** Sliders, drags, and dismissibles must track finger progress continuously (`onUpdate`), snap cleanly past threshold (`0.72` for Clock-In/Out), and stay strictly clipped to card radius.
- **Tactile pairing:** Pair meaningful thresholds and primary taps with subtle platform haptics (`HapticFeedback.lightImpact()`, `selectionClick()`, or `heavyImpact()` on error) rather than noisy feedback everywhere.
- **GPU-friendly properties only:** Prefer `transform` (translate/scale/rotate), `opacity`, and `ClipRRect`/`ShaderMask` over expensive layout thrashing every frame.

## 3. Flutter & Accessibility Constraints

- **Respect reduced motion:** Guard non-essential animations when `MediaQuery.maybeDisableAnimationsOf(context) ?? false` (or web `prefers-reduced-motion: reduce`).
- **Keep animations finite:** Avoid unbounded `.repeat()` tickers on always-mounted screens so Flutter widget tests (`pumpAndSettle()`) remain deterministic and battery usage stays low. Use finite pulses/shimmers or user-triggered animations instead.
- **Custom transitions consistency:** Route transitions must stay smooth across the entire app (fade for root switches, slide+fade for stack navigation, slide-up+scale+fade for full-screen modals like Clock-In/Out).
