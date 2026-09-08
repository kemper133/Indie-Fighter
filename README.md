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

## Status

Phase 0 (pre-production/tooling) complete. Phase 1 (deterministic foundation) underway: fixed-point math, deterministic RNG, the PlayerState/GameState data shape, and a native-physics repo lint are in place. Still open in Phase 1: nothing actually steps state yet — no input, no movement, no collision — that begins in Phase 2. See `CLAUDE.md` for the engine decision record — Godot 4.x was chosen over Godot 3 + Castagne specifically to avoid tying this project to an engine line that's now in maintenance mode, which means the deterministic/rollback layer (Phases 1–4) is being built in-house rather than inherited from a framework.
