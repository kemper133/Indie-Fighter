# Indie Fighter

A 2D competitive fighting game for PC with deterministic GGPO-style rollback netcode, built in Godot 4 with a Capcom CPS-1 arcade hardware aesthetic (384×224 internal resolution, 4:3 stretch, 15-color sprite palettes).

See `CLAUDE.md` for the full architecture rules this project is built against — read it before touching any simulation code. See `HANDOFF.md` for the current implementation status, verification commands, known gaps, and the Claude Cowork → Codex development handoff.

The current Windows two-fighter build and its testing instructions are in
`OFFLINE_PLAYTEST.md`. Run `build/IndieFighter-Offline-Playtest.exe` from this
workspace to begin the version 0.4.0 two-fighter playtest.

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

## Controls (placeholder scheme)

Keyboard bindings are hardcoded in `scripts/simulation/input/input_config.gd` — no remapping UI yet (that's a later phase). Hold toward the opponent to walk forward, away to walk back or block (standing or crouching depending on whether you're also holding down); hold up to jump.

The game opens on an offline playtest title screen. Use the arrow keys or WASD to move through ordinary menus, Enter or Space to select, and Escape to go back. Character select deliberately exposes only Big Monster and Luchador until their vertical slice is fully playtested. P1 uses left/right, Z to confirm, and V to cancel; P2 uses A/D, U to confirm, and J to cancel. Both players must confirm. Before P1 confirms, C toggles between Versus and Training.

| | Left | Right | Up | Down | Light Punch | Medium Punch | Heavy Punch | Light Kick | Medium Kick | Heavy Kick |
|---|---|---|---|---|---|---|---|---|---|---|
| P1 | ← | → | ↑ | ↓ | Z | X | C | V | B | N |
| P2 | A | D | W | S | U | I | O | J | K | L |

**Gamepads and fightsticks also work**, side by side with the keyboard — no setup needed. `scripts/simulation/input/input_bindings.gd` (an autoload) registers Xbox/XInput-style bindings alongside the keyboard scheme above: D-pad or left stick for movement; X and Y punch, A and B kick, RB is Heavy Punch, and LB is Heavy Kick. Joypad device 0 is player 1, device 1 is player 2. Most fightsticks work out of the box because they emulate an XInput controller for exactly this kind of PC compatibility; a stick with a non-standard raw button layout isn't guaranteed until a remapping screen exists (not built yet).

Escape or either controller's Start button opens the in-match pause menu. It
can resume, restart the match, return to character select, or return to the
title screen. Options persist master volume and fullscreen selection locally.

Training mode freezes the round clock, prevents KO, and shows both players'
current direction/buttons, state frame, position/health, and active move phase
with startup/active/recovery values. Press Light Punch + Light Kick together to
reset positions and health. For P1, Z+V resets, X+B toggles hit/hurtboxes, and
C+N returns to character select. Debug boxes are hidden in Versus.

All six buttons throw a real attack on a new button press—holding a button no longer repeats the move after recovery. Big Monster and Luchador now have separate named ground-normal tables rather than percentage-scaled copies: Monster attacks are slower, larger, and heavier, while Luchador attacks are faster and include a separate six-normal air table. Monster HP, HK, and Avalanche Lariat each absorb one hit during startup while still taking damage.

## Status

Phases 0–2 (tooling, deterministic foundation, input/collision/hit resolution) are complete. Phase 3 (frame data and character tooling) is in place: `CharacterStateMachine` (`scripts/simulation/state/character_state_machine.gd`) owns fixed-point movement and transitions, while `CharacterData` (`scripts/simulation/combat/character_data.gd`) supplies the six-button moveset and signature attacks. `scripts/rendering/combat_view.gd` reads that state to select generated placeholder sprite frames, flashes, hurtbox outlines, and active hitboxes without writing back to simulation—CLAUDE.md rule #5 made concrete. `tools/lint_sprite_palette.py` enforces the 15-color budget on every committed character strip.

Codex continuation update (2026-09-08): the headless tests now run through a real project scene, deterministic advancement accepts injected `InputFrame` values for future rollback replay, and programmer-art body rendering converts fixed-point coordinates correctly. State-specific standing/crouching/airborne hurtboxes and deterministic player pushboxes are also implemented, including stage-edge displacement transfer and airborne pass-over behavior.

The placeholder moveset now has explicit guard-height metadata: LP/MP are mids, HP is an overhead, and all three kicks are lows. A valid block requires an actual standing/crouching guard or continued blockstun state, closing the earlier loophole where holding back during an attack or jump could block.

Input primitives now include deterministic button press-edge tracking plus back→forward and down→up charge recognition (45-frame hold, 10-frame release/transition allowance), including facing-direction mirroring.

Every placeholder archetype now has two motion-command specials with unique frame data, range, damage, guard height, and pushback. Seven specials use character-associated weapons or props with simple placeholder combat visuals. The active move name appears in the combat HUD; commands are listed in `data/characters/README.md`.

The placeholder data contains ten wrestling archetype concepts, but only Big Monster and Luchador are exposed in this playtest. They have independently authored ground-normal kits; Luchador also has six dedicated air normals, while Monster has deterministic one-hit startup armor on selected power attacks. See `data/characters/README.md` for the complete current move names and commands.

Local matches now run as first-to-two-wins bouts with deterministic 99-second rounds, intro/fight/KO/time-up announcements, health bars, and round-win markers. After a match, either player's LP starts a rematch with the same characters and either player's LK returns to character select.

Hits now produce a brief state-driven spark and whole-scene impact shake during
hitstop; blocks use a distinct blue spark. Health bars flash red below 25% and
show a DANGER label. These effects only read deterministic state and never feed
back into combat. At match-over, HP returns directly to the title screen in
addition to LP rematch and LK character select.

Training mode is selectable from character select and supplies the basic tools needed to tune the animated matchup: infinite clock, non-lethal health, deterministic quick reset, live inputs and state frames, attack-phase frame data, and toggleable collision boxes.

All ten roster entries have generated, palette-compliant four-frame placeholder idle strips. Big Monster and Luchador now form the first complete visual test matchup, with dedicated walk, jump, crouch, block, hit, six normal-attack, and special-attack rows. Their 52-cel playtest atlases use one shared 15-colour palette per fighter. Combat routes X, Y, RB, A, B, and LB to six separate Light/Medium/Heavy Punch/Kick rows, including Luchador's corresponding air normals; special commands use the special row. The animations match the move identities—such as Masked Elbow, Skyward Chop, Enzuigiri, Boulder Hook, Colossus Hammer, and Earthshaker Kick—rather than sharing one generic punch or kick. The complete-pose importer prevents limbs crossing generated-image gutters from being truncated. The character-select screen continues to use the idle portrait. These remain replaceable prototype assets rather than final authored animation.

Four Street Fighter-style locations now rotate by a match seed: the Warehouse Ring, rainy Neon Backstreet, bright Mediterranean Azure Ruins, and colourful daytime Sunlit Harbor. Warehouse Ring is deliberately the only wrestling venue. Each uses a static sky, four-frame animated midground, and fighting-floor layer; the chosen stage ID is snapshotted so peers and replays show the same place. Short synthesized arcade cues cover round intros, fight start, landed hits, KO/time-up, and match victory. Cue playback is gated by the highest simulation frame already heard so rollback resimulation cannot duplicate old sounds.

Combat direction is strike-first. There will be no grapple/clinch/hold/submission system; grab-looking takedowns are allowed only as atomic attacks using ordinary deterministic hitbox resolution. Character-associated weapon specials follow the same rule. Still open: equivalent animation atlases for the other eight characters, deeper archetype mechanics, authored music/sound, and rollback/snapshot wiring into actual netcode (Phase 4). Phase 4 remains intentionally deferred in favor of local-play features. See `HANDOFF.md` for the verified test command and precise next tasks.

The current development finish line is the two-fighter offline build in
`PLAYTEST.md`. Additional characters are intentionally frozen until those gates
are complete and the Monster/Luchador matchup has been handed to the user.

See `CLAUDE.md` for the engine decision record — Godot 4.x was chosen over Godot 3 + Castagne specifically to avoid tying this project to an engine line that's now in maintenance mode, which means the deterministic/rollback layer (Phases 1–4) is being built in-house rather than inherited from a framework.
