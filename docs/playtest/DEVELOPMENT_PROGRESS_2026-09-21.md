# Independent development progress — 2026-09-21

This document records the completed **0.8.1 animation-review slice**. The user
subsequently authorized all remaining independent backlog slices; follow
`INDEPENDENT_DEVELOPMENT_BACKLOG.md` and `DEVELOPMENT_QA.md` for the 0.8.2 work.

Scope authorized by "continue with work": start the proposed independent
development queue with an animation-review tool. The earlier bounded overnight
QA pass remains complete; its hourly automation is not expanded or restarted.

## Implemented

- Separate F11/title and `--animation-review` entry; return to title.
- Data-driven move selection for all four playable fighters, including air
  normals and supported taunt; exact frame stepping/scrubbing; four playback
  speeds; direction flip; optional attacker hit/hurt boxes.
- Flatliner/Chokeslam forced paired previews with every playable opponent.
- Local presentation fixtures, independent of live GameState. Shared combat
  drawing accepts an explicit preview attack instead of querying live players.
- Three new headless regression tests and a GPU/control integration runner.
- Instructions in `ANIMATION_REVIEW.md`. Manual QA notes/spreadsheets untouched.

## Verification — complete

- 91 named headless tests passed (88 existing plus three new).
- GPU review checks passed, including keyboard controls, picker/toggle wiring,
  shorter-move slider reset, 64 paired poses, title F11 entry, Escape return and
  unchanged deterministic state. Screen captures inspected for layout.
- Combat GPU regression: 400 captures, 132 exact mirrors, 64 victim floor
  checks, eight taunt checks; no failures after shared-renderer refactor.
- Full 0.8.1 release gate passed: 91 tests, four importer tests, all four atlas
  regeneration checks, architecture/palette lints, export and headless smoke.
- Exported graphical `--animation-review` launch reached `ANIMATION REVIEW READY`
  and exited cleanly with code 0; no engine/script errors. Log:
  `.godot/release-review-smoke.log`.
- Build: `build/IndieFighter-Offline-Playtest.exe`, 116,064,376 bytes; SHA-256
  `F55AB15671CD54EF8EAD767A0BEE69A4A85EF0F04458AD65FFF9C738EB459BF6`.
- This slice is complete. No manual playtest results are claimed or changed.

## Next independent development slice

Real-input move coverage: drive each playable normal, special and supported
taunt through recorded inputs in both directions; test contact/whiff/block and
interruption separately from these forced presentation fixtures. Add bounded
combat edge cases and reproducible failure records afterward. Do not infer
manual acceptance, change balance, add roster/art or start networking.
