# Ongoing independent development

User authorization: keep working through available development work without
manual input (2026-09-21). Preserve user notes and the dirty worktree. No new
roster/art direction, balancing, networking, billing or scheduling changes.

- Implemented: nine training dummy modes and five deterministic reset positions,
  F2/F3/F4 shortcuts and controller-accessible pause settings. Initial checks:
  288 dummy/replay cases and 160 reset/replay cases passed.
- Implemented: configurable combat keys/buttons/triggers, draft/save/discard,
  conflict/reserved-key checks, atomic persistence, defaults and dynamic prompts.
  Character-selection navigation is deliberately fixed separately from combat.
- Fixed in review: training exit chord bypassed pause; crowded selected rows
  obscured adjacent text; live audio resources lingered on abrupt shutdown.
  Clean title/window-close paths now stop audio before disposal. Initial 32 GPU
  integration checks passed, user settings hashes preserved, no shutdown errors.
- Added validation for malformed presentation-setting types and expanded input
  routing coverage to all 66 player/action/input-kind combinations.
- Completed: 0.8.4 full release gate and three exported graphical smoke checks.
  Portable package verified on 2026-09-22; executable SHA-256 starts 6FDD3B659A4E.
- Reproduced: controller A used to resume leaked LK into the next combat input.
  Fixed in the verified 0.8.5 build with local release-before-repress filtering
  at resume, restart, rematch and scene entry. Directions are unaffected.
  120 headless checks passed, including 14 button/replay cases and release/repress
  between fixed ticks. Full rebuilt release gate passed, including 38 graphical
  controls checks and three exact exported smoke checks. Verified package:
  `build/packages/IndieFighter-0.8.5.0-D0472F6D69B7.zip`; 0.8.4 ZIP preserved.
  Evidence: `INPUT_BOUNDARY_REPORT_2026-09-22.md`. No unfinished automated gate.
- Still requires a human: physical controller/hotplug acceptance, animation feel
  and authored-art preferences. This list is not a claim that the entire game
  or every possible future feature is complete.
