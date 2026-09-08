# Indie Fighter

A 2D competitive fighting game for PC with deterministic GGPO-style rollback netcode, built in Godot 4 with a Capcom CPS-1 arcade hardware aesthetic (384×224 internal resolution, 4:3 stretch, 15-color sprite palettes).

See `CLAUDE.md` for the full architecture rules this project is built against — read it before touching any simulation code. See the project plan doc (kept in the Claude project, not this repo) for the phased roadmap.

## Getting set up locally

1. Install **Godot 4.3+** (standard build — GL Compatibility renderer is used, so no GPU requirements beyond what Godot 4 needs generally). Download from [godotengine.org](https://godotengine.org/download).
2. Clone this repo and open `project.godot` in the Godot editor. Do not create a new project over it.
3. (Optional, for Claude to keep working on this codebase with live editor access) Install the [GDAI MCP Server](https://gdaimcp.com/docs/installation) plugin:
   - Requires the `uv` Python package manager on your machine first.
   - Download the plugin, copy `addons/gdai-mcp-plugin-godot/` into this project's `addons/` folder, then enable it under Project Settings → Plugins.
   - Copy the MCP config it generates into whichever Claude client you're using.

## Project structure

```
scenes/           Godot scenes (.tscn) — characters, stages, menus, UI
scripts/
  autoload/       Singletons: SimClock (fixed-timestep frame counter),
                  GameState (the single global deterministic state object)
  simulation/     Core deterministic logic — math, state machine, input,
                  collision. Fixed-point only; see CLAUDE.md rule #3.
  rendering/      Visual-only code (sprites, animation, camera). Reads
                  simulation state, never writes to it (CLAUDE.md rule #5).
  network/        Rollback/input-sync code (Phase 4+)
assets/           Sprites and audio (source art, not exported builds)
data/             Frame data tables and per-character data files
tests/desync/     Headless tests comparing local/remote state hashes
```

## Controls (Phase 2 placeholder)

Hardcoded in `scripts/simulation/input/input_config.gd` — no remapping UI yet (that's a later phase). Movement: hold toward the opponent to walk forward, away to walk back or block.

| | Left | Right | Up | Down | LP |
|---|---|---|---|---|---|
| P1 | ← | → | ↑ | ↓ | Z |
| P2 | A | D | W | S | U |

(MP/HP/LK/MK/HK are bound too — see `InputConfig` — but only LP does anything until Phase 3 adds a real move list.)

## Status

Phase 0 (pre-production/tooling) and Phase 1 (deterministic foundation: fixed-point math, deterministic RNG, PlayerState/GameState) are complete. Phase 2 (input and core combat systems) is in place: deterministic keyboard input capture and a per-player InputBuffer, a numpad-notation MotionInput tracker (QCF/QCB/DP/RDP), fixed-point AABB hit/hurtbox collision (`scripts/simulation/collision/`), and hit resolution with hitstun/blockstun/hitstop/pushback, all wired together each tick by `scripts/simulation/simulation_step.gd`. There's a single placeholder move (`AttackData.test_jab()`) to exercise the whole pipeline end to end — walk into range, press LP (Z for P1 / U for P2), the opponent enters hitstun or blockstun depending on whether they were holding back.

Still open: no jump/vertical movement or gravity yet (deferred to keep Phase 2 scoped — see `simulation_step.gd`), no real per-character move list or frame-data resources (one hardcoded test move only), no rendering/sprites, and no rollback/snapshot wiring into actual netcode (Phase 4). `tests/desync/test_phase2_combat.gd` documents the expected behavior as headless GDScript assertions but isn't wired into a CI runner yet — verified during development via a Python port of the same logic (no reachable Godot binary in that environment) plus a live load-and-parse check in the real Godot 4.7.2 editor on this machine.

See `CLAUDE.md` for the engine decision record — Godot 4.x was chosen over Godot 3 + Castagne specifically to avoid tying this project to an engine line that's now in maintenance mode, which means the deterministic/rollback layer (Phases 1–4) is being built in-house rather than inherited from a framework.
