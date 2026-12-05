# Indie Fighter — Four-Fighter Offline Playtest

Build version: **0.8.5**

Playable fighters: **Big Monster, Luchador, Nathan Black, and Kemper**

Mode: **One or two players on one Windows PC; no network connection required**

## Start the build

Run:

`build/IndieFighter-Offline-Playtest.exe`

Windows may show a SmartScreen warning because this prototype is not code
signed. Choose **More info → Run anyway** only if this copy came directly from
the project workspace. The executable size and SHA-256 are recorded in
`docs/handoff/RELEASES.md` after the complete release gate verifies a build.

The title screen offers 1P Exhibition, Local Versus, Training, Command List,
Options, and Quit.
The pause menu also includes Command List, focused on the two fighters in the
current match. Use left/right to change fighters and Escape (or controller B)
to return. Start with Training to learn each fighter, then play a first-to-two
Local Versus match.

Testers running a structured acceptance pass should follow
`docs/playtest/MANUAL_PLAYTEST_SCRIPTS.md` and record results in
`docs/playtest/MANUAL_PLAYTEST_RESULTS.md`.

## Controls

Combat bindings can be changed in **Options > Combat Controls**, with a draft
and explicit save/discard step. The table below lists defaults. Character
selection and menu navigation keep their original controls after remapping.
See `TRAINING_AND_CONTROLS.md` for supported inputs and limits.

Training: **F2** cycles dummy behaviour, **F3** chooses the reset setup and
**F4** resets. Controller users can change the same settings through the pause
menu's DUMMY / RESET / RESET & RESUME rows. Dummy choices include human, idle,
standing/low guard, crouch, jump and three CPU levels.

For sprite inspection, press **F11 on the title screen** to open Animation
Review. Pick a fighter and move, scrub or step through frames, slow playback,
flip direction, and choose a victim for Flatliner/Chokeslam. This is a pose
viewer, not a gameplay test. See `ANIMATION_REVIEW.md` for controls and limits.

Non-DEMO matches pause on focus loss or a participating controller disconnect.
Resume explicitly when ready. Launch with `-- --record-qa` to enable bounded
local recording and **F12** bug captures; see `DEVELOPMENT_QA.md`.
Press **F10 on the title screen** to open a saved capture, scrub recorded
frames, slow playback and inspect inputs/boxes. Verification runs before a
capture opens; playback does not affect a live match.

| | Movement | Light Punch | Medium Punch | Heavy Punch | Light Kick | Medium Kick | Heavy Kick | Taunt |
|---|---|---|---|---|---|---|---|---|
| P1 keyboard | Arrow keys | Z | X | C | V | B | N | T |
| P2 keyboard | W/A/S/D | U | I | O | J | K | L | P |
| Gamepad/fightstick | D-pad/left stick | X | Y | RB | A | B | LB | View/Back |

Controller 1 is P1 and controller 2 is P2. Escape or controller Start pauses.
On an Xbox controller, **X/Y punch and A/B kick**; RB/LB are the two heavy
attacks. Each face button selects a distinct move even when moves share a
general punch or kick animation family.
In ordinary menus, arrow keys navigate, Enter accepts, and Escape goes back.
On a controller, the D-pad or left stick navigates, A accepts, and B goes back.
In **1P Exhibition**, P1 uses left/right to choose a fighter, up/down to choose
the CPU opponent, C to cycle Easy/Normal/Hard, and Z to confirm. On an Xbox
controller those controls are the D-pad/left stick, RB, and X. Escape (B on a
controller) returns to the title screen.
Versus and Training remain two-player: P1 uses arrows, Z to confirm, and V to
cancel; P2 uses A/D, U to confirm, and J to cancel. Both players must show READY.

Hold away from the opponent to block standing. Hold down-away to block low.
Most kicks hit low; explicit overhead attacks must be blocked standing.

## Special moves

Commands are facing-relative:

- QCF: down, down-forward, forward
- DP: forward, down, down-forward
- Charge back → forward: hold back for about 45 frames, then forward

Big Monster:

- Avalanche Lariat: charge back → forward + Heavy Punch
- Chain-Line Smash: QCF + Medium Punch
- Colossus Hammer (Heavy Punch), Earthshaker Kick (Heavy Kick), and Avalanche Lariat absorb one
  hit during startup. Damage still applies; a second hit interrupts normally.

Luchador:

- Cometa Rana: QCF + Heavy Kick
- Sol Dropkick: DP + Medium Kick
- Every normal and both specials can be started in the air. Jump momentum and
  gravity continue throughout the strike.

Nathan Black:

- Flatliner: QCF + Medium Punch
- Mic Check: QCB + Medium Punch
- Taunt: T for P1, P for P2, or controller View/Back. Nathan turns to camera,
  flexes beneath a SIIIIZE speech bubble, and cannot move or attack for 72 frames.

Kemper:

- Chokeslam: QCF + Heavy Punch
- Black Chain Lash: QCB + Medium Punch

Flatliner and Chokeslam remain ordinary deterministic strikes for collision and
blocking. After an unblocked hit, their authored four-pose attacker sequences
pair with the defender's own hit-reaction art through the complete impact.

## Training controls

- Either player Light Punch + Light Kick: reset health and positions
- P1 X + B (Medium Punch + Medium Kick): toggle hitboxes and hurtboxes
- P1 C + N (Heavy Punch + Heavy Kick): return to character select

The training panel shows current input, state frame, position, health, attack
phase, frame data, and remaining Monster armor.

## What to evaluate

Please play at least one training session with each fighter and several Versus
matches with players swapping characters. Focus feedback on:

1. Does Monster feel powerful without making Luchador's speed irrelevant?
2. Are Monster's armored attacks understandable from what happens on screen?
3. Can Luchador approach and escape through air movement without feeling
   impossible to defend against?
4. Are low attacks, overheads, blocking, hit sparks, health danger, and round
   results readable without explanation?
5. Do any attacks miss when the sprites appear to connect, or connect from a
   visibly implausible distance?
6. Are the keyboard and controller layouts comfortable enough for a full set?
7. Which stage is clearest for reading the fighters, and which is least clear?
8. Do Nathan's Flatliner and Kemper's Chokeslam have believable startup and range?

When reporting a problem, include the fighters' sides (P1/P2), stage, move or
button, whether either fighter was jumping/crouching/blocking, and what you
expected to happen.

## Known prototype limitations

- Exhibition, local two-player, and training are offline only; there is no online play.
- Character and stage art, sound effects, names, and move balance are prototype
  material and are not final commercial content.
- All four fighters use four animation cels per state row. All six normal buttons
  now have distinct animation rows as well as distinct frame data, range,
  damage, and move names.
- Controls are fixed. Most XInput-compatible fightsticks work, but unusual raw
  button layouts cannot yet be remapped.
- Character props are visual parts of ordinary deterministic attacks.
- The remaining eight concept records are still unavailable from character select.

## Rebuild and verification

The tracked `export_presets.cfg` defines the Windows build. If Godot 4.7.2 lacks
templates, run `tools/install_windows_export_template.py`; it downloads only the
official Windows x86-64 release executable from Godot's all-platform TPZ. Then
run `tools/run_offline_release_checks.ps1` with the local Godot and Python paths.
Build output stays ignored by Git; source, tests, preset, and this guide are the
durable handoff.
