# Indie Fighter — Engine Constraints & Working Rules

This file governs how Claude works on this codebase. It exists because the entire netcode architecture (GGPO-style rollback) only works if every system stays deterministic — one accidental float or one native-physics call can silently break cross-machine sync in a way that's very hard to debug later. Read this before touching simulation code.

## Engine & stack decision

**Godot 4.x (GDScript), no third-party fighting-game framework** — not Unity + Universal Fighting Engine 2, and not Godot 3 + Castagne.

Rationale:
- Godot's project files (`.gd`, `.tscn`, `.tres`, `project.godot`) are plain text by default, which matches the requirement that Claude read and edit "serialized scene text" directly via MCP rather than fighting binary formats.
- GDScript's simple, Python-like syntax is easier to keep deterministic and easier for an AI-assisted (non-traditional-coder) workflow to review than Unity/C#, which carries more implicit behavior (coroutines, Unity's own update-loop quirks, MonoBehaviour lifecycle).
- UFE2 targets Unity's standard physics/animation pipeline (float-based and non-deterministic by default) and would need substantial surgery to strip out before it could support real rollback.
- **Castagne was seriously considered** — it's purpose-built for deterministic, rollback-ready fighting games — but it only supports **Godot 3** (confirmed directly against its source: scene files use format 2, no Godot-4-era `@export`/`@tool` syntax anywhere in the codebase, and no Godot 4 port exists). Godot 3 is in maintenance mode (bugfixes only, tapering off) with no GDExtension and a weaker renderer than Godot 4. For a game meant to be downloaded and played by other people over a multi-year lifetime, that long-term engine-EOL risk outweighs the head start Castagne would give. Decision made explicitly on this trade-off — see the project plan doc for the date this was confirmed.
- Consequence of dropping Castagne: the deterministic/rollback layer described in **Phases 1–4 below is not optional infrastructure Castagne would have provided — it is now the actual work**. Fixed timestep, custom AABB collision, fixed-point math, the global state object, and the rollback/resimulation loop all have to be built from scratch in GDScript. Budget for this accordingly; it's the hardest and most failure-prone part of the project.
- Godot is free and open source, which fits a personal/indie project with no engine licensing overhead.
- MCP integration: the **GDAI MCP Server** (`3ddelano/gdai-mcp-plugin-godot`) for local file parsing and live scene tree edits — confirmed Godot-4-native (its scenes use format 3 with `uid://` resource IDs, a Godot 4 feature).

If this decision needs to be revisited later, treat it as a full Phase 0 redo — engines are not interchangeable mid-project given how much of Phases 1–4 is engine-specific.

## Non-negotiable architecture rules

1. **Fixed timestep.** Simulation runs at exactly 60Hz, decoupled from render framerate. Gameplay logic lives in the fixed-step callback (`_physics_process` configured to 60 ticks/sec); nothing that affects game state may live in `_process`.
2. **No native physics.** Godot's Physics2D server, `RigidBody2D`, `CharacterBody2D` collision, and built-in physics queries must never drive gameplay state. All hitbox/hurtbox collision is custom AABB, implemented with fixed-point integers.
3. **Fixed-point math only in simulation.** No `float` or float-backed `Vector2` in any code path that affects game state — position, velocity, timers, hitbox coordinates, RNG seeds. Use a dedicated fixed-point integer type everywhere simulation-relevant. Floats are allowed only in purely cosmetic code (visual interpolation, particle jitter, camera easing) that never feeds back into simulation state.
4. **One global state object.** A single serializable struct holds the complete frame state for both characters, all timers, and game variables. This is what gets hashed for desync testing and snapshotted for rollback — it must be the single source of truth.
5. **Logic/rendering separation.** Sprite and animation code reads from simulation state; it never writes to it. No gameplay decisions inside animation callbacks or `_process`.
6. **Determinism-first review.** Before adding any new system, ask "would this produce identical output on two machines given identical inputs?" When unsure, prefer integer/enum-driven logic over anything tied to delta time, real framerate, or unseeded randomness.

## Rendering / CPS-1 aesthetic constraints

- Internal viewport resolution: exactly **384×224**. Never render gameplay at any other internal resolution.
- Output stretched to a **4:3** aspect ratio to recreate CPS-1's non-square pixels — do not preserve square pixel aspect.
- Texture filtering: **nearest-neighbor only**. Disable bilinear/trilinear filtering project-wide for sprite textures.
- Sprite palettes: **15 colors max** per character (plus transparency). Flag any imported sprite sheet that exceeds this.
- No pure black outlines on character sprites; shading is hard-block along muscle curves, with exaggerated anatomical proportions (SFII-style direction).
- Stages use exactly three parallax layers: Floor (foreground), Midground (2–4 frame animation loop), Sky (static or slow scroll — visible 16-bit-style color banding is intentional, not a bug).

## File & repo hygiene

- Claude reads and edits only text-serialized engine files: `.gd`, `.tscn`, `.tres`, `.cfg`, `project.godot`, and source `.import` files. Never hand-edit Godot's generated binary/cache output (the `.godot/` import cache, compiled translation binaries, etc.) — regenerate those by opening the editor or reimporting.
- `.gitignore` must exclude `.godot/` and any platform-specific rendering cache so diffs stay limited to meaningful text changes.
- Any commit touching simulation-affecting code should note whether it changes the global state layout — that's what determines rollback/save-state compatibility and whether the desync test suite needs updating.
- `project.godot` gets silently rewritten by the editor (confirmed Phase 2: opening the project after adding new `class_name` scripts bumped `config/features` to the real engine version and, in the same resave, dropped inline comments and any explicit setting that matched the engine's built-in default — e.g. `physics/common/physics_ticks_per_second=60` disappeared because 60 is already Godot's default). Treat comments in `project.godot` as non-durable: put rationale in CLAUDE.md or the relevant `.gd` file's own comments instead, and re-check rule-critical settings (like the 60Hz tick rate) are still explicit after any editor session that touches this file — don't rely on "it matches the default anyway" surviving the next resave silently.

## Frame data conventions

- Every attack is defined by explicit **startup / active / recovery** frame counts (integers), never durations in seconds.
- Hitboxes/hurtboxes spawn and despawn only on specific frame numbers of the state machine, never on elapsed time.
- Hit stun, block stun, and pushback are computed from frame-data tables, not tuning floats.

## Networking (Phase 4+)

- Only the deterministic input array is ever sent over the network — never state deltas or interpolated values.
- Every input is tagged with an explicit frame number.
- Rollback = load the last-confirmed state snapshot, replay inputs forward. This must produce bit-identical results to the non-rollback path, verified by the desync test suite comparing state hashes across peers.
- VFX/audio triggers must be idempotent or gated so resimulation during rollback never double-fires particles or sounds.

## When Claude is unsure

If a task seems to require floating-point math, native physics, or non-deterministic timing to implement easily, stop and flag it rather than quietly working around the constraint — these rules are the foundation the entire netcode architecture depends on, and a quiet workaround here is a bug that only surfaces later, over the network, and is much harder to trace back.
