# Overnight QA checkpoint

Approved scope (20 September 2026): review all playable fighter attacks in both
directions, taunt, paired Flatliner/Chokeslam with every opponent; long CPU soak
and deterministic replay; fix reproducible in-scope defects, regression test,
rebuild and produce morning report. Preserve user spreadsheet and manual notes.
No purchases, reset-credit redemption, paid API fallback, or limit bypass.

## Complete (21 September)

- Fixed DEMO CPU symmetry causing endless mirror-match double KOs. Added a
  deterministic 3-frame player-slot stagger, alternating by round. Exhibition
  and DEV timings are unchanged; no snapshot schema change.
- Final soak: 96/96 matches completed, 275696 live simulation frames, 240 replay
  frames checked per case, no invariant/replay failures. Results:
  `outputs/overnight-qa/soak_results.json`; `.godot/overnight-soak-fixed.log`.
- Actual GPU render matrix passed: 400 captures, 132 pixel-exact left/right
  mirror comparisons, 64 victim floor checks, 8 taunt-overlay checks and 400 read-only state checks.
  `outputs/overnight-qa/render/results.json` and labelled review PNGs.
- Fixed paired-animation victim shrinking and floor penetration using 1:1
  scales and opaque-silhouette ground contact. Texture readback is prewarmed
  outside draw callbacks. Reviewed both specials with all four victims.
- Found and fixed intact fists/boots crossing old Nathan/Kemper source cell
  boundaries. New reference importer separates complete figures, preserves
  every opaque source pixel, and uses 160x112 runtime cells. Original source
  PNGs unchanged. Four importer unit tests pass; --check added for regeneration.
- Added DEMO mirror-match, full-scale victim and mirrored floor regressions.
  Final release gate: 88 named Godot tests, four importer tests, all four atlas
  regeneration checks, lints, export and headless smoke passed. A separate
  graphical startup/clean-exit check passed on the exported binary.
- Morning report: `docs/playtest/OVERNIGHT_QA_REPORT_2026-09-21.md`.
- Build SHA-256: `69AEB4F0FC1D0A9369F928F3970425F874ECF1CA65A73B6CFF4601657AFCBA72`.
- No QA work remains. Disable the hourly continuation; await manual feedback.

## Scheduling

User approved an hourly same-conversation follow-up for unfinished QA. Keep the
PC awake and Codex app open. This is a scheduled continuation opportunity, not
a guarantee of immediate recovery from an interrupted rate-limited turn.
