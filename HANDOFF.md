# Indie Fighter — Current Handoff

Last updated: 2026-09-11 by Codex

This is the short, current cross-agent briefing. Read it with `CLAUDE.md` before
changing gameplay code. Load the topic files in `docs/` only when the task needs
their detail; Git history remains the authoritative change record.

## Current playable build

- Engine: Godot 4.x with deterministic integer/fixed-point GDScript simulation.
- Local modes: Versus and Training, with title, options, character select,
  pause, round flow, rematch, and return routes.
- Selectable fighters: Big Monster, Luchador, Nathan Black, and Kemper.
- Character select is a 2×2 grid. Big Monster versus Luchador remains the
  default pairing.
- Active random stages: PPW Pursuit Pro Wrestling, Neon Backstreet, Azure
  Ruins, and Sunlit Harbor. PPW is the only active wrestling venue.
- Combat is strike-based. Character props are presentation for atomic attacks
  resolved by the normal deterministic hitbox pipeline.
- Deterministic snapshot schema: `GameState.STATE_SCHEMA_VERSION == 6`.

Nathan Black's signature special is the Flatliner. Kemper's signature special is
the Chokeslam. Each uses one command, can be interrupted during startup or
blocked on contact, and automatically plays its complete attacker/victim sequence
after an unblocked hit. Their current runtime atlases are palette compliant but
still use the earlier microphone and chain poses as temporary special-row art;
the paired Flatliner and Chokeslam animation sequences remain to be authored.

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
.\tools\run_offline_release_checks.ps1
```

The underlying gameplay suite currently contains 66 checks. Version 0.5.0 also
passed architecture lint, all 22 tracked character-sheet palette checks, Windows
export, and a controlled launch smoke test. Its executable is 111,454,968 bytes
with SHA-256 `5BC0C223D9ED2A1D1EF96565A414D627CB3E950458DE765987B67E5E2BAECA40`.
Update the test count here and in the release script whenever it changes.

## Next work

1. Play-test Nathan Black and Kemper with a controller and confirm that all six
   normal attacks and both specials read distinctly in motion.
2. Author paired attacker/victim animation playback and complete pose sequences
   for Nathan's Flatliner and Kemper's Chokeslam.
3. Check fighter/background contrast for every pairing on PPW.
4. Add further characters only after explicit user direction, or return to
   rollback work when the local-play slice is approved.

Known limitations:

- The eight non-playable archetype records still share parametrically derived
  normal kits and do not have full state/attack atlases.
- Nathan Black and Kemper reuse some placeholder source poses across normal rows.
- There is no authored music, online play, or CI service.

## Context map

- `CLAUDE.md` — non-negotiable engine and repository rules.
- `README.md` — player-facing overview, setup, controls, and current features.
- `OFFLINE_PLAYTEST.md` — how to run and evaluate the playable build.
- `data/characters/README.md` — roster profiles, move names, and commands.
- `assets/characters/README.md` — sprite provenance and atlas pipeline.
- `docs/handoff/HISTORY.md` — optional chronological implementation history.
- `docs/handoff/RELEASES.md` — optional release artifact/checksum history.
- `PLAYTEST.md` — completed historical two-fighter milestone gate.

## Ownership

Claude Cowork built the original Phase 0–3 foundation through commit `e2c590c`.
Codex continued after the user's Claude allowance ran out, repaired the test and
determinism foundations, completed the offline vertical slice, and most recently
added Nathan Black, Kemper, and PPW. Claude should resume from this handoff and
Git history rather than reconstructing state from old chat context.
