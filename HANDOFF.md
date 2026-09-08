# Indie Fighter — Development Handoff

Last updated: 2026-09-08

This file is the durable cross-agent handoff for the project. Read it together
with `CLAUDE.md`, whose deterministic-simulation constraints remain binding no
matter whether development is being performed by Claude, Codex, or a person.

## Ownership history

- Claude Cowork created the Godot project and implemented the original Phase
  0–3 foundation through commit `e2c590c` (`Add gamepad/fightstick input support
  alongside keyboard`).
- Codex took over after the user's Claude usage allowance ran out. The first
  Codex pass reviewed the repository, ran it using the installed Godot 4.7.2
  build, identified gaps in the claimed verification, and repaired the most
  immediate foundation issues.
- If work returns to Claude later, continue from this file and Git history; do
  not reconstruct state from old Claude chat context.

## Roadmap decisions to preserve

- Godot 4.x and GDScript remain the chosen stack. Do not introduce native
  Godot physics or float-based gameplay simulation.
- Phase 4 rollback networking is intentionally deferred while the local-play
  character, art, stage, round-flow, and UI experience is developed.
- The current priority is a reliable local vertical slice. Networking should
  still influence architecture (for example, deterministic input injection),
  but it is not the next player-facing milestone.

## Codex foundation repair

The first Codex change set:

- corrected the placeholder renderer's Q16.16-to-float conversion for body
  rectangles;
- split `SimulationStep.run()` hardware capture from
  `SimulationStep.advance(inputs)`, allowing future rollback code and tests to
  replay recorded `InputFrame` values without sampling live devices;
- replaced the broken `godot -s` test invocation with a scene-based runner that
  initializes the real project autoloads;
- added a snapshot/restore/resimulation hash test;
- documented the working test command; and
- added an LF line-ending policy to avoid Windows-only diff churn.

## Verification

Run all GDScript tests from the repository root:

```sh
godot --headless --path . --scene res://tests/desync/test_runner.tscn --quit-after 600
```

Also run the repository hygiene checks:

```sh
python tools/lint_no_native_physics.py
python tools/lint_sprite_palette.py
```

At the first Codex handoff, 14 GDScript assertions passed, including deterministic replay
after a state snapshot restore. Both hygiene checks pass. The main scene also
completes a short headless smoke run without project script errors.

The subsequent local-play collision pass brings the current total to 19
passing GDScript assertions and adds state-specific standing,
crouching, and airborne hurtboxes plus deterministic two-player pushbox
separation. Pushbox penetration is divided between both players, with excess
displacement transferred away from a pinned stage edge. Airborne fighters only
push grounded fighters while their vertical boxes actually overlap. Airborne
hitstun also continues gravity and returns to the jump state on recovery, so an
air hit cannot strand a fighter above the ground.

The guard-height pass adds explicit MID/LOW/OVERHEAD metadata without changing
the serialized frame-state layout. The placeholder HP is an overhead, kicks
are lows, and LP/MP remain mids. Blocking now requires a guard-capable state as
well as holding back, so ATTACK/JUMP/HITSTUN cannot accidentally guard. The
current suite contains 22 passing assertions.

## Known gaps and next work

The immediate next implementation task is input press-edge tracking and charge
motion recognition. Follow that with:

1. input edge detection and charge-motion recognition;
2. two genuinely distinct character definitions;
3. sprite animation, stage presentation, health bars, round flow, and audio;
4. rollback/networking only when local-play priorities permit.

Other known limitations:

- one shared placeholder six-button moveset;
- attacks are level-triggered while held rather than triggered on a press edge;
- `MotionInput` recognizes QCF/QCB/DP/RDP but not the roadmap's promised charge
  motions;
- no actual sprite art, animation assets, stage, UI, match flow, or networking;
- the tests are locally runnable but not connected to CI.

Any change to `PlayerState`, `GameState.snapshot()`, or `state_hash()` changes
the rollback/save-state compatibility surface and must be noted here and in the
commit message.
