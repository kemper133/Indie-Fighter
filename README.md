# Indie Fighter

A 2D fighting-game prototype for PC with deterministic simulation designed for future rollback networking, built in Godot 4 with a Capcom CPS-1 arcade hardware aesthetic (384×224 internal resolution, 4:3 stretch, 15-color sprite palettes). The current build is local/offline; online play is not implemented.

See `CLAUDE.md` for the full architecture rules this project is built against — read it before touching any simulation code. See `HANDOFF.md` for the current implementation status, verification commands, known gaps, and the Claude Cowork → Codex development handoff.

The current Windows offline build and its testing instructions are in
`OFFLINE_PLAYTEST.md`. Run `build/IndieFighter-Offline-Playtest.exe` from this
workspace to begin the four-fighter playtest.

Choose **DEMO MODE** from the title menu to watch CPU vs CPU. Matches restart
automatically after the result. Press **Esc** on the keyboard or **B / Start**
on a controller at any time to return to the title menu. Demo uses the CPU
difficulty selected in Options.

Press **F11 at the title screen** for the frame-by-frame animation review tool.
It includes slow playback, both facing directions, hit/hurt boxes, and paired
special previews against all four fighters. See `ANIMATION_REVIEW.md`.

Press **F10 at the title screen** to watch saved QA replays: frame stepping,
scrubbing, slow playback, hit/hurt boxes and recorded inputs. See
`DEVELOPMENT_QA.md` for capture and playback instructions.

For opt-in **F12 bug captures**, reproducible replay checks and the full bounded
development gate, see `DEVELOPMENT_QA.md`. Non-DEMO matches now pause on window
focus loss or a participating controller disconnect.

Training now includes selectable dummy behaviour and repeatable position resets.
Options > Combat Controls supports saved keyboard, controller-button and trigger
bindings. See `TRAINING_AND_CONTROLS.md`. A verified portable tester package can
be produced with `tools/package_offline_playtest.ps1` after the full release gate;
it excludes local preferences, recordings and manual-test notes.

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

The game opens on an offline playtest title screen. Use the arrow keys to move through ordinary menus, Enter to select, and Escape to go back. On a controller, use the D-pad or left stick, A to select, and B to go back. The title and pause menus both include a high-resolution Command List with movement, defence, attack buttons, and each fighter's two special-move inputs; its labels switch to Xbox controls when a controller is assigned. Character select exposes Big Monster, Luchador, Nathan Black, and Kemper in a four-portrait row. In 1P Exhibition, left/right chooses your fighter, up/down chooses the CPU fighter, C (RB) cycles Easy/Normal/Hard, and Z (X) confirms. In Versus and Training, P1 uses the arrow keys, Z to confirm, and V to cancel; P2 uses WASD, U to confirm, and J to cancel. Both players must confirm, and before P1 confirms C toggles between Versus and Training.

| | Left | Right | Up | Down | Light Punch | Medium Punch | Heavy Punch | Light Kick | Medium Kick | Heavy Kick |
|---|---|---|---|---|---|---|---|---|---|---|
| P1 | ← | → | ↑ | ↓ | Z | X | C | V | B | N |
| P2 | A | D | W | S | U | I | O | J | K | L |

**Gamepads and fightsticks also work**, side by side with the keyboard — no setup needed. `scripts/simulation/input/input_bindings.gd` (an autoload) registers Xbox/XInput-style bindings alongside the keyboard scheme above: D-pad or left stick for movement; X and Y punch, A and B kick, RB is Heavy Punch, and LB is Heavy Kick. Joypad device 0 is player 1, device 1 is player 2. Most fightsticks work out of the box because they emulate an XInput controller for exactly this kind of PC compatibility; a stick with a non-standard raw button layout isn't guaranteed until a remapping screen exists (not built yet).

Escape or either controller's Start button opens the in-match pause menu. It
can resume, show the current fighters' command lists, restart the match, return
to character select, or return to the title screen. Options persist master
volume and fullscreen selection locally.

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

The data roster contains ten supplied wrestling archetype concepts plus Nathan Black and Kemper. Four fighters are exposed in this playtest, each with independently authored ground-normal data; Luchador also has six dedicated air normals, while Monster has deterministic one-hit startup armor on selected power attacks. Nathan is a mobile main-event striker whose signature is the Flatliner, while Kemper is a tougher pressure fighter whose signature is the Chokeslam. See `data/characters/README.md` for the complete current move names and commands.

Local matches now run as first-to-two-wins bouts with deterministic 99-second rounds, intro/fight/KO/time-up announcements, health bars, and round-win markers. 1P Exhibition drives player two through the ordinary deterministic input pipeline; Easy, Normal, and Hard scale reaction time, guard accuracy, attack cadence, spacing, jumps, and special-move use without changing fighter stats. After a match, either player's LP starts a rematch with the same characters and either player's LK returns to character select.

Hits now produce a brief state-driven spark and whole-scene impact shake during
hitstop; blocks use a distinct blue spark. Health bars flash red below 25% and
show a DANGER label. These effects only read deterministic state and never feed
back into combat. At match-over, HP returns directly to the title screen in
addition to LP rematch and LK character select.

Training mode is selectable from character select and supplies the basic tools needed to tune the animated matchup: infinite clock, non-lethal health, deterministic quick reset, live inputs and state frames, attack-phase frame data, and toggleable collision boxes.

All twelve roster entries have rendering coverage. Big Monster, Luchador, Nathan Black, and Kemper have complete 13-row runtime atlases covering walk, jump, crouch, block, hit, six normal buttons, and specials. Each atlas uses one shared 15-colour palette. Nathan's approved microphone poses and Kemper's approved chain poses form their special rows; both remain ordinary strike-resolution attacks. The new reference-sheet converter fits complete poses into the established 64×96 cel contract. These remain replaceable prototype assets rather than final authored animation.

Four Street Fighter-style locations now rotate by a match seed: PPW Pursuit Pro Wrestling, rainy Neon Backstreet, bright Mediterranean Azure Ruins, and colourful daytime Sunlit Harbor. PPW is deliberately the only active wrestling venue; Warehouse Ring remains in the asset library but is no longer selected. Each uses a static sky, four-frame animated midground, and fighting-floor layer; the chosen stage ID is snapshotted so peers and replays show the same place.

Combat is strike-based. Character-associated weapon specials are atomic attacks using ordinary deterministic hitbox resolution. Still open: equivalent animation atlases for the other eight characters, deeper character mechanics, authored music/sound, and rollback/snapshot wiring into actual netcode (Phase 4). Phase 4 remains intentionally deferred in favor of local-play features. See `HANDOFF.md` for the verified test command and precise next tasks.

`PLAYTEST.md` records the original two-fighter completion gate. The user has now
explicitly opened the roster to Nathan Black and Kemper; `HANDOFF.md` records
the resulting four-fighter source state for future Claude/Codex continuation.

See `CLAUDE.md` for the engine decision record — Godot 4.x was chosen over Godot 3 + Castagne specifically to avoid tying this project to an engine line that's now in maintenance mode, which means the deterministic/rollback layer (Phases 1–4) is being built in-house rather than inherited from a framework.
