# Indie Fighter — Current Handoff

Last updated: 2026-09-22 by Codex

This is the short, current cross-agent briefing. Read it with `CLAUDE.md` before
changing gameplay code. Load the topic files in `docs/` only when the task needs
their detail; Git history remains the authoritative change record.

## Latest development handoff

Current pass: `docs/playtest/ONGOING_DEVELOPMENT.md`; new player instructions:
`TRAINING_AND_CONTROLS.md`. The verified 0.8.5 build includes training dummy/reset tools,
combat key/button/trigger remapping, safe audio shutdown, malformed-setting
fallbacks and source-fingerprinted release/package validation. Final gate status
is in `outputs/development-qa/verification_manifest.json`; do not infer success
from a prior run. Version 0.8.3's replay work remains documented in
`docs/playtest/SECOND_DEVELOPMENT_REPORT_2026-09-21.md`. These bounded slices do
not establish manual acceptance. No networking, roster or art redesign occurred.
Version 0.8.5 additionally fixes menu-confirmation attacks leaking into combat
on resume/restart/entry/rematch. Release before repressing held attack buttons;
movement is unchanged. See `docs/playtest/INPUT_BOUNDARY_REPORT_2026-09-22.md`.

## Earlier overnight QA evidence

Read `docs/playtest/OVERNIGHT_QA_REPORT_2026-09-21.md` for the preceding build's
evidence and short manual retest. All four runtime sprite importers now preserve
complete poses at a uniform scale (Monster/Luchador 192x144; Nathan/Kemper
160x112). Paired-victim presentation stays full-size and lands on the floor.
DEMO CPU timing is staggered deterministically to break mirror-match double-KO
loops; normal Exhibition/DEV timings and snapshot schema 7 are unchanged.
Automated QA is complete; user playtest notes remain untouched. No purchase or
reset credit was used. Do not repeat the completed overnight pass unprompted.

## Current playable build

- Engine: Godot 4.x with deterministic integer/fixed-point GDScript simulation.
- Local modes: 1P Exhibition, Versus, and Training, with title, options, character select,
  pause, round flow, rematch, and return routes.
- Selectable fighters: Big Monster, Luchador, Nathan Black, and Kemper.
- Character select is a 2×2 grid. Big Monster versus Luchador remains the
  default pairing.
- Active random stages: PPW Pursuit Pro Wrestling, Neon Backstreet, Azure
  Ruins, and Sunlit Harbor. PPW is the only active wrestling venue.
- Combat is strike-based. Character props are presentation for atomic attacks
  resolved by the normal deterministic hitbox pipeline.
- Deterministic snapshot schema: `GameState.STATE_SCHEMA_VERSION == 7`.

Nathan Black's signature special is the Flatliner. Kemper's signature special is
the Chokeslam. Each uses one command, can be interrupted during startup or
blocked on contact, and automatically plays its complete attacker/victim sequence
after an unblocked hit. Their palette-compliant runtime atlases now contain
authored four-pose attacker sequences, while rendering-only presentation scripts
place each defender's own hit-reaction art through the catch, lift/fall, and
impact. Nathan's earlier microphone poses and Kemper's chain poses remain as
separate secondary-special rows for Mic Check and Black Chain Lash. Nathan also
has a dedicated 72-frame, non-combat taunt with a SIIIIZE speech bubble.

## Binding technical decisions

- Do not introduce Godot native physics or float-based gameplay simulation.
- Rendering, animation, audio, menus, and camera effects must not write back
  into deterministic combat state.
- Any change to `PlayerState`, `GameState.snapshot()`, or `state_hash()` changes
  rollback/save-state compatibility. Increment the schema and document it.
- Rollback networking remains deferred until the local vertical slice is
  reliable; preserve replayable input injection and deterministic architecture.
- Weapon-themed specials stay ordinary deterministic attacks.
- Keep the active stage set visually varied; do not turn every location into a
  dark neon venue or add another wrestling venue without explicit direction.

## Verification

Run the complete Windows release gate from the repository root:

```powershell
.\tools\run_offline_release_checks.ps1 -GodotExecutable '<godot-console.exe>' -PythonExecutable '<python.exe>'
```

The suite currently contains 120 named gameplay/session/presentation checks.
The full bounded developer gate is `tools/run_development_checks.ps1`, using the
same required executable parameters as the release gate above. It adds input
matrix/replays, CPU measurements, scene navigation, stage coverage, 128-match
recorder endurance and a 90-cycle graphical replay viewer lifecycle pass.
Version 0.8.5's executable is 116,184,904 bytes with SHA-256
`D0472F6D69B7B6A261A529D844744CC6C0B7F849EE9A893E74C2EC64C22E3F06`.
Its verified portable package is `build/packages/IndieFighter-0.8.5.0-D0472F6D69B7.zip`.
See `outputs/development-qa/verification_manifest.json` for the final gate result.
The release script counts tests dynamically. Human acceptance remains pending.

A hidden developer sandbox is available only when the game is launched with
`--dev-test`; it is not present in the title menu or ordinary player flow. The
live overlay can swap either fighter, rotate stages, select a static or
Easy/Normal/Hard CPU opponent, and show a non-modal compact command reference.
Its timer is disabled and damage wraps health back through a full bar without
triggering KO or round flow. See `DEV_TEST.md` for launch and key bindings.

Version 0.8.1 adds an isolated animation-review screen via title-screen F11 or
`-- --animation-review`: frame stepping/scrubbing, slow playback, facing flip,
attacker boxes and forced paired-special previews. See `ANIMATION_REVIEW.md`.
This tool is not a live combat simulation and cannot establish successful hit
contact or manual acceptance. The 0.8.2 independent pass adds recorded real-input
coverage, combat edge cases and reproducible failure/capture records. Match
snapshot schema remains 7, but armor behavior changed in 0.8.2. The 0.8.3 F10
viewer allows another version only after every recorded input/hash/snapshot
passes verification; a version match alone never establishes replay validity.
Playback reads local presentation state, not the live GameState. The strict
developer CLI checker continues requiring the same build by default.

## Next work

1. Play-test Nathan Black and Kemper with a controller and confirm that all six
   normal attacks, both specials, Nathan's taunt, and both paired signature
   sequences read distinctly in motion.
2. Check Flatliner and Chokeslam attacker/defender alignment for every playable
   pairing while facing both directions, including interruption and block cases.
3. Check fighter/background contrast for every pairing on PPW.
4. Add further characters only after explicit user direction, or return to
   rollback work when the local-play slice is approved.

Training dummy/reset controls and configurable input bindings are implemented in
the verified 0.8.4 build. The latest progress file separates completed automation work
from physical-controller and visual/feel acceptance. Device reassignment, dummy
input recording/looping and new game systems are not implemented by those tools.

Known limitations:

- The eight non-playable archetype records still share parametrically derived
  normal kits and do not have full state/attack atlases.
- Nathan Black and Kemper reuse some prototype source poses across normal rows.
- There is background MP3 playback and synthesized combat audio; online play and
  a hosted CI service are not implemented.

## Context map

- `CLAUDE.md` — non-negotiable engine and repository rules.
- `README.md` — player-facing overview, setup, controls, and current features.
- `OFFLINE_PLAYTEST.md` — how to run and evaluate the playable build.
- `data/characters/README.md` — roster profiles, move names, and commands.
- `assets/characters/README.md` — sprite provenance and atlas pipeline.
- `docs/handoff/HISTORY.md` — optional chronological implementation history.
- `docs/handoff/RELEASES.md` — optional release artifact/checksum history.
- `PLAYTEST.md` — completed historical two-fighter milestone gate.
- `DEV_TEST.md` — hidden live developer sandbox launch and controls.
- `ANIMATION_REVIEW.md` — frame-by-frame pose review controls and limitations.
- `DEVELOPMENT_QA.md` — opt-in capture/replay, safety and bounded release gate.
- `TRAINING_AND_CONTROLS.md` — dummy/reset tools and saved combat remapping.
- `OFFLINE_QUICKSTART.md` — standalone tester-package instructions.
- `docs/playtest/MANUAL_PLAYTEST_SCRIPTS.md` — release-acceptance manual QA
  procedures for normal modes, fighters, stages, CPU, signatures, and dev mode.
- `docs/playtest/MANUAL_PLAYTEST_RESULTS.md` — copyable results, coverage, and
  defect-report template.

## Ownership

Claude Cowork built the original Phase 0–3 foundation through commit `e2c590c`.
Codex continued after the user's Claude allowance ran out, repaired the test and
determinism foundations, completed the offline vertical slice, and most recently
added Nathan Black, Kemper, and PPW. Claude should resume from this handoff and
Git history rather than reconstructing state from old chat context.
