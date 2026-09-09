# Indie Fighter — Development Handoff

Last updated: 2026-09-09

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
- Combat is strike-first. Do not build a grapple, clinch, hold, struggle, or
  submission subsystem. Grab-looking throws/takedowns may exist only as atomic
  attack animations resolved by the normal deterministic hitbox pipeline.
- Character-associated weapon specials are in scope when implemented through
  those same attack rules; do not add physics-driven weapons or inventories.
- Stages should feel like varied arcade-fighter locations. Warehouse Ring is
  the only wrestling-themed stage in the current roster.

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

The input-completion pass adds serialized `PlayerState.previous_buttons` for
deterministic press-edge detection, preventing held buttons from automatically
restarting attacks after recovery. This **changes the serialized frame-state
layout** and therefore invalidates snapshots from commits before this change.
`GameState.STATE_SCHEMA_VERSION` is now `1`; snapshots include this value and
restore asserts compatibility rather than silently accepting an older shape.
`MotionInput` now recognizes mirrored back→forward and down→up charge motions
after a 45-frame continuous hold, with up to 10 transition/release frames. The
current suite contains 26 passing assertions.

The placeholder-roster pass adds all ten user-supplied wrestling archetypes in
`character_roster.gd`. Each has distinct deterministic health, walk speed,
jump/gravity, body dimensions, damage, startup, and reach tuning. Big Monster
versus Luchador is the default matchup. `PlayerState.character_id` is now part
of snapshots and hashes, so `GameState.STATE_SCHEMA_VERSION` is `2`; snapshots
from schema 1 are intentionally incompatible. The current suite contains 29
passing assertions. The roster is still parametric programmer data, not final
character kits or culturally specific art.

The character-select pass changes the project startup scene to
`scenes/menus/CharacterSelect.tscn`. Both players browse with their configured
left/right inputs, confirm with LP, and cancel with LK; the selected IDs are
passed to `GameState.start_match()` before loading combat. `simulation_enabled`
pauses fixed-step combat while the menu is open and is session flow rather than
serialized rollback state. Combat now displays selected character names and
health. The current suite contains 31 passing assertions.

The signature-move pass gives every archetype one unique motion-command attack
whose frame data, reach, damage, hit/block stun, pushback, and guard height
reflect its profile. `CharacterData.select_move_key()` checks the current input
buffer on a new button press, so the system remains deterministic and replayable.
Combat displays the active move name. This does not change serialized state
layout (`STATE_SCHEMA_VERSION` remains `2`). Commands and deferred mechanics are
listed in `data/characters/README.md`. The suite contains 34 passing assertions.

The round-flow pass adds a deterministic first-to-two match loop: 99-second
round clock, intro/fight freeze, KO and proportional-health timeout judging,
between-round fighter resets, round-win tracking, and match victory. All match
variables live in `GameState`, snapshots, and `state_hash()`. This **changes the
serialized frame-state layout**; `STATE_SCHEMA_VERSION` is now `3`, so schema-2
snapshots are intentionally incompatible. The combat presentation now includes
health bars, timer, win markers, announcements, and match-over navigation. Either
player's LP rematches with the same characters; either player's LK returns to
character select. The suite contains 39 passing assertions.

The first visual-content pass adds one generated four-frame idle strip for each
of the ten placeholder archetypes. `tools/prepare_sprite_strip.gd` turns source
concepts into consistent 4×64×96 sheets using per-cel cropping, nearest-neighbor
scaling, binary alpha, and deterministic 15-color reduction. The committed PNGs
all pass `lint_sprite_palette.py`; provenance and the normalized prompt brief are
in `assets/characters/README.md`. `CharacterSpriteLibrary` maps roster IDs to
textures, combat chooses frames from simulation state, and character select uses
frame zero as a portrait. Rendering remains read-only and this does **not** alter
serialized state (`STATE_SCHEMA_VERSION` remains `3`). The suite contains 40
passing assertions.

The Warehouse Ring presentation pass fulfills the exact three-layer stage
contract: static 384×128 warehouse/sky, four-frame 1536×72 crowd-and-ropes
midground, and static 384×64 ring floor. Source prompts and processing are
documented in `assets/stages/warehouse_ring/README.md`; the committed assets are
normalized by `tools/prepare_stage_layer.gd`. `StageView` draws them behind the
fighters and advances the midground from `GameState.frame`. `CombatAudio`
synthesizes short round/fight/hit/KO/time-up/match cues at runtime and retains a
presentation-side highest-heard frame, preventing rollback replay from
double-emitting old cues. Headless runs skip dummy audio initialization. This is
presentation-only, leaves `STATE_SCHEMA_VERSION` at `3`, and brings the suite to
41 passing assertions.

The multi-location pass adds Neon Backstreet, bright Mediterranean Azure Ruins,
and colourful daytime Sunlit Harbor alongside Warehouse Ring. Local character
confirm and rematch choose a stage from a one-time session seed; the resulting
ID is then deterministic match data. `StageLibrary` owns presentation assets and
marks Warehouse Ring as the sole wrestling venue. Because `stage_id` is now in
snapshots and `state_hash()`, this changes the serialized compatibility surface:
`STATE_SCHEMA_VERSION` is `4`, and schema-3 snapshots are intentionally
incompatible. The user's strike-first/no-grappling direction and allowance for
character weapon specials are recorded above and in `data/characters/README.md`.
The suite contains 43 passing assertions.

The second-special pass expands every character from one special to two without
adding any new simulation state or grapple mechanics. `CharacterData` now keeps
an ordered list of motion/button bindings while preserving the original
signature move keys; secondary keys use a separate stable range. Seven moves
use lightweight presentation-only prop types (cane, loaded glove, chain,
lantern, chair, or staff), drawn by `CombatView`; collision remains ordinary
frame-data hitboxes. This leaves `STATE_SCHEMA_VERSION` at `4` and brings the
suite to 45 passing assertions.

The first full-animation vertical slice gives Big Monster and Luchador dedicated
idle, walk, jump, crouch, block, hit-reaction, normal-strike, and signature-
strike rows. `prepare_character_animation_atlas.gd` combines each fighter's
seven generated sources with the existing idle strip and performs one shared
15-colour quantization pass across the resulting 256×768 atlas. `CombatView`
selects rows and frames strictly from `PlayerState` and immutable character
data; no animation callback affects simulation. The other eight fighters retain
idle-strip fallback behavior. This is presentation-only, leaves
`STATE_SCHEMA_VERSION` at `4`, and brings the suite to 46 passing assertions.

The training-tools pass adds a Versus/Training toggle to character select and a
training overlay with input notation, pressed buttons, state/state-frame,
position, health, move phase, and startup/active/recovery data. Training keeps
the 99-second clock fixed and clamps damage at one health. LP+LK quick reset is
detected from recorded `InputFrame` button edges inside `SimulationStep`, so it
is deterministic rather than a render-frame menu callback. P1 MP+MK toggles
presentation-only hit/hurtboxes and P1 HP+HK exits. Versus now hides debug boxes.
Because match mode changes simulation timer and KO behavior, it is included in
snapshots and hashes: `STATE_SCHEMA_VERSION` is `5`, intentionally invalidating
schema-4 snapshots. The suite contains 50 passing assertions.

The first Big Monster/Luchador tuning pass uses those tools to correct the
default matchup's largest paper imbalance. Big Monster moves from 1400 health
and 135%-scaled normals to 1250 and 120%; Luchador moves from 950 and 90% to
1000 and 95%. Monster retains the larger body, 25% health lead, added reach,
slower startup, and stronger normals/specials. Luchador now turns the intended
aerial profile into an actual mechanic: only this prototype fighter may start
normals or either motion special during a jump, and ATTACK continues the
existing fixed-point momentum and gravity until landing or recovery. This is
still the ordinary strike hitbox pipeline and introduces no grapple or native
physics system. Three matchup-contract tests cover the tuned ratios, exclusive
air access, and non-suspending air attack lifecycle. No serialized field was
added, so `STATE_SCHEMA_VERSION` remains `5`; identical inputs may naturally
produce different combat results than the pre-tuning build. The suite contains
53 passing assertions. This work was completed by Codex and is ready for Claude
to continue from this commit and handoff rather than its expired chat context.

The offline-session-shell pass changes project startup to `Title.tscn` and adds
direct Local Versus, Training, Options, and Quit routes. Presentation-only
`SessionSettings` persists integer master volume and fullscreen preferences;
the options view also carries the complete two-player keyboard/controller
reference. Escape or either controller's Start button opens a combat overlay
with resume, restart, character-select, and title routes while stopping
`SimClock` through the existing session-only `simulation_enabled` switch.
Character select now iterates `CharacterRoster.PLAYTEST_IDS`, which intentionally
contains only Big Monster and Luchador even though the eight earlier concept
records remain in programmer data. `PLAYTEST.md` is the binding completion gate:
do not resume work on those other characters before it is satisfied and this
two-fighter build is handed to the user. This pass adds no deterministic fields,
so `STATE_SCHEMA_VERSION` remains `5`, and the suite contains 56 passing checks.

The two-fighter kit pass replaces the parameter-scaled shared six normals for
Big Monster and Luchador with twelve independently named/tuned ground strikes.
Luchador also receives six dedicated air-normal records, so an airborne button
does not reuse its grounded hitbox or frame data. Big Monster's Colossus Hammer,
Earthshaker Kick, and Avalanche Lariat seed one hit of startup armor. Armor
still takes damage but consumes the hit without changing ATTACK to HITSTUN;
after consumption or startup, normal interruption resumes. The remaining count
is stored as `PlayerState.armor_hits_remaining`, included in snapshots and
`state_hash()`. This intentionally changes the serialized layout and advances
`STATE_SCHEMA_VERSION` from `5` to `6`; older snapshots are incompatible.
Training frame data displays remaining armor. The suite contains 59 passing
checks, including unique-kit, air-normal, armor-consumption, and snapshot/hash
coverage. Codex completed and documented this pass for a later Claude resume.

The playtest-feedback pass derives impact presentation entirely from existing
state: hitstop drives a short whole-scene shake and flash, HITSTUN/BLOCKSTUN
locates yellow/blue contact sparks, and health at or below 25% drives a flashing
red bar plus DANGER label. No effect writes to simulation. Match-over now offers
HP to return directly to title. `CombatSession.rematch(seed)` is testable as a
session operation, and the new end-to-end scenario advances through round-one
intro/fight/KO, round-two reset/intro/fight/KO, match victory, and a clean
rematch. `STATE_SCHEMA_VERSION` remains `6`; no serialized fields changed. The
suite contains 61 passing checks.

The Windows-offline-release pass completes every gate in `PLAYTEST.md`.
`export_presets.cfg` is now intentionally tracked and defines the 64-bit
embedded-PCK version 0.3.0 executable. Because the official all-platform Godot
4.7.2 TPZ is 1.28 GB, `tools/install_windows_export_template.py` reads its ZIP
directory with HTTPS range requests and installs only the 109,268,480-byte
Windows release template. `tools/run_offline_release_checks.ps1` is the single
release command: it validates the 61 checks via the real autoload test scene,
architecture lint, all 12 character sheets' palette budgets, Windows export,
and a controlled three-second exported-binary launch. The verified ignored
artifact is `build/IndieFighter-Offline-Playtest.exe`, 110,685,984 bytes, SHA-256
`ADEC7EC7066CE05CD1ED9AFAE8EF49F7DA3C71693773A5F4A648AF129E29DCF9`.
`OFFLINE_PLAYTEST.md` gives the user controls, moves, test route, focused
feedback questions, and honest prototype limitations. This release pass is
tooling/documentation only and leaves `STATE_SCHEMA_VERSION` at `6`.

The first user playtest feedback identified menu controls as unclear: ordinary
screens used fighting-game abbreviations and attack buttons rather than familiar
UI controls, while character select did not say that both players must confirm.
The usability correction adds presentation-only `menu_*` actions: arrows or
WASD navigate, Enter/Space selects, and Escape goes back; gamepad D-pad/A/B are
also mapped without changing combat capture. Title, options, and pause now use
those actions. Character select retains per-player controls but names the exact
P1/P2 keys and READY requirement, and other player-facing prompts spell out
attack names or show concrete key combinations. This leaves schema `6` and
brings the suite to 62 checks. Rebuild the ignored executable and update its
documented checksum after any change to these scripts.

The rebuilt menu-usability artifact is 110,687,424 bytes with SHA-256
`A9EBB356DD08FE36E0C0163B6577576D4E0AE29B91990050F9D4DAA57FA3CC95`.
During rebuild verification, Codex also corrected the release checker's Windows
process cleanup to wait for confirmed termination of only the exact process it
started; this prevents both executable locks and accidental closure of a user's
separate game. The full release gate passes after that correction.

The first Xbox-controller playtest found that A, B, X, and Y appeared to play
the same kick and that the Luchador's lower leg disappeared during the strike.
Codex verified that the hardware map and deterministic move records were already
distinct (X/Y are punches; A/B are kicks): the presentation renderer was sending
all normal buttons to one shared animation row. The repair expands the two
runtime atlases from eight to nine rows—idle, walk, jump, crouch, block, hit,
punch, kick, special—and routes ground and air normals by their actual button
family. The Luchador punch, kick, and acrobatic special strips and Big Monster
kick strip were generated specifically for the relevant profiles; the damaged
Luchador leg cels are no longer used. Two new headless checks lock the Xbox face
button map to four distinct move records and lock punch/kick/air-normal animation
routing. All 64 gameplay/session checks, architecture lint, palette
lint, export, and launch smoke pass. This is presentation and test coverage only:
`STATE_SCHEMA_VERSION` remains `6`, snapshots are compatible, and no grapple
system or gameplay-state field was added. Claude can resume from this Codex
handoff and the associated commit without reconstructing the diagnosis.
The verified version 0.3.1 artifact is 110,845,800 bytes with SHA-256
`AE3EC84CF690B27AC6E394E922CF8B41715473FD7FD2B695F8FD16DF85983418`.

Do not distribute that 0.3.1 artifact. The user's immediate visual review caught
that several newly generated complete poses were nevertheless truncated in the
runtime sheets. The fault was deterministic atlas preparation, not the source
art: `expand_attack_animation_atlas.gd` split a wide source into four exact
quarters even when an extended punch, kick, or dropkick crossed a quarter line.
Codex corrected the importer to locate transparent gutters between poses and to
ignore isolated one-pixel generation speckles when calculating pose bounds.
Both playtest atlases were rebuilt and visually inspected at original resolution;
the whole torso, arms, legs, and boots are now present in every attack cel. A
65th headless check rejects attack cels without meaningful complete-pose image
coverage. Version 0.3.2 supersedes 0.3.1, leaves deterministic schema `6`
unchanged, and is the only build Claude should continue or distribute.
The corrected artifact is 110,887,840 bytes with SHA-256
`3CEAA8F3FA644B1DA6E4277336CBA58A817117BBC097F0ADDC727EABD1D2C258`;
all 65 checks, tracked-sheet palette lint, architecture lint, export, and launch
smoke pass.

While the user deferred another late-night controller test, Codex advanced move
readability instead of expanding the roster. Version 0.4.0 replaces the shared
punch/kick presentation families with six dedicated normal rows per fighter:
LP, MP, HP, LK, MK, and HK. The Luchador gains distinct Flash Palm, Masked
Elbow, Skyward Chop, Toe Tap, Spinning Kick, and Enzuigiri silhouettes; Big
Monster gains Hammer Jab, Boulder Hook, Colossus Hammer, Ankle Crusher, Iron
Boot, and Earthshaker Kick silhouettes. Air normals choose the matching button
row while retaining their separately authored frame data. The atlases are now
256×1248, 13 rows, and 52 cels, still using one 15-colour palette per fighter.
The gutter-aware importer and complete-pose coverage test remain in force.
This is presentation-only: `STATE_SCHEMA_VERSION` remains `6`, no hitbox or
balance values changed, and no grapple system was introduced. Codex used the
built-in image workflow with each current atlas as the identity/style reference;
generation constraints and move list are recorded in `assets/characters/README.md`.
The release was verified from a clean clone so concurrent uncommitted stage and
character concept work could remain untouched. That exposed and fixed a prior
release-script dependency on an already-populated `.godot` cache: the checker
now initializes imports/classes before parsing tests. All 65 checks, all 16
tracked character-sheet palette checks, architecture lint, Windows export, and
launch smoke pass from that clean state. The verified ignored version 0.4.0
artifact is 110,933,912 bytes with SHA-256
`1D97F3E4F76D881DC9848B399B2B0E27F7D5D94F6AEA8A10240C2D949B683BFA`.

## Known gaps and next work

The complete two-fighter offline build defined in `PLAYTEST.md` is ready. The
next action is user playtesting, not speculative character expansion:

1. have the user run the build and collect Monster/Luchador feel, readability, collision, control, and stage feedback using `OFFLINE_PLAYTEST.md`;
2. fix and retest issues from that session while keeping selection limited to these two fighters;
3. only after explicit user direction, decide whether to expand the roster or return to rollback.

Other known limitations:

- the eight non-playtest concept records still derive their six normals from
  one parametrically tuned base rather than unique authored kits;
- eight roster members still lack state/attack atlases; no authored music or
  networking; no grapple system is planned by design;
- the tests are locally runnable but not connected to CI.

Any change to `PlayerState`, `GameState.snapshot()`, or `state_hash()` changes
the rollback/save-state compatibility surface and must be noted here and in the
commit message.
