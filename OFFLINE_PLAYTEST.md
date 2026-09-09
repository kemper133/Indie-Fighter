# Indie Fighter — Two-Fighter Offline Playtest

Build version: **0.3.0**

Playable fighters: **Big Monster and Luchador only**

Mode: **Two players on one Windows PC; no network connection required**

## Start the build

Run:

`build/IndieFighter-Offline-Playtest.exe`

Windows may show a SmartScreen warning because this prototype is not code
signed. Choose **More info → Run anyway** only if this copy came directly from
the project workspace. The current verified executable is 110,685,984 bytes and
has SHA-256:

`ADEC7EC7066CE05CD1ED9AFAE8EF49F7DA3C71693773A5F4A648AF129E29DCF9`

The title screen offers Local Versus, Training, Options, and Quit. Start with
Training to learn each fighter, then play a first-to-two Local Versus match.

## Controls

| | Movement | LP | MP | HP | LK | MK | HK |
|---|---|---|---|---|---|---|---|
| P1 keyboard | Arrow keys | Z | X | C | V | B | N |
| P2 keyboard | W/A/S/D | U | I | O | J | K | L |
| Gamepad/fightstick | D-pad/left stick | X | Y | RB | A | B | LB |

Controller 1 is P1 and controller 2 is P2. Escape or controller Start pauses.
In menus, P1 up/down navigates, LP accepts, and LK cancels. Both players use
left/right and LP on character select.

Hold away from the opponent to block standing. Hold down-away to block low.
Most kicks hit low; explicit overhead attacks must be blocked standing.

## Special moves

Commands are facing-relative:

- QCF: down, down-forward, forward
- DP: forward, down, down-forward
- Charge back → forward: hold back for about 45 frames, then forward

Big Monster:

- Avalanche Lariat: charge back → forward + HP
- Chain-Line Smash: QCF + MP
- Colossus Hammer (HP), Earthshaker Kick (HK), and Avalanche Lariat absorb one
  hit during startup. Damage still applies; a second hit interrupts normally.

Luchador:

- Cometa Rana: QCF + HK
- Sol Dropkick: DP + MK
- Every normal and both specials can be started in the air. Jump momentum and
  gravity continue throughout the strike.

## Training controls

- Either player LP + LK: reset health and positions
- P1 MP + MK: toggle hitboxes and hurtboxes
- P1 HP + HK: return to character select

The training panel shows current input, state frame, position, health, attack
phase, frame data, and remaining Monster armor.

## What to evaluate

Please play at least one training session with each fighter and two Versus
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

When reporting a problem, include the fighters' sides (P1/P2), stage, move or
button, whether either fighter was jumping/crouching/blocking, and what you
expected to happen.

## Known prototype limitations

- Local two-player and training only; there is no CPU opponent or online play.
- Character and stage art, sound effects, names, and move balance are prototype
  material and are not final commercial content.
- Both fighters use four animation cels per state row, so individual normals
  share a general strike animation even though their frame data is distinct.
- Controls are fixed. Most XInput-compatible fightsticks work, but unusual raw
  button layouts cannot yet be remapped.
- There is no grapple, clinch, hold, submission, or weapon-inventory system by
  design. Any future grab-looking move will remain one ordinary hitbox attack.
- The other eight archetype concepts are intentionally unavailable until this
  two-fighter playtest is reviewed.

## Rebuild and verification

The tracked `export_presets.cfg` defines the Windows build. If Godot 4.7.2 lacks
templates, run `tools/install_windows_export_template.py`; it downloads only the
official Windows x86-64 release executable from Godot's all-platform TPZ. Then
run `tools/run_offline_release_checks.ps1` with the local Godot and Python paths.
Build output stays ignored by Git; source, tests, preset, and this guide are the
durable handoff.
