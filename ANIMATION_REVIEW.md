# Animation Review

Available in Windows playtest **0.8.1**. Press **F11 on the title screen**, or
launch directly from the repository root:

```powershell
& .\build\IndieFighter-Offline-Playtest.exe -- --animation-review
```

For the project rather than the exported build:

```powershell
& .\Godot_v4.7.2-stable_win64_console.exe --path . -- --animation-review
```

Choose any playable fighter and a move. The list is derived from current move
data: idle, six normals, both specials, Luchador's additional air normals and
Nathan's taunt. Fighter/move changes rewind to the first frame.

| Control | Action |
| --- | --- |
| Slider | Scrub to an exact frame and pause |
| Left / Right or Frame buttons | Pause and step one frame; wrap at either end |
| Space or Play/Pause | Loop the selected move |
| Speed dropdown | 0.1x, 0.25x (default), 0.5x or real-time 60 Hz playback |
| F or Facing button | Mirror the preview |
| Home | Pause and rewind |
| Opponent dropdown | Choose the victim for Flatliner or Chokeslam |
| Connected sequence toggle | Switch paired specials between forced paired and solo poses |
| Boxes toggle | Show attacker hurtbox (blue) and active hitbox (yellow) |
| Esc or Back to title | Return to the title; direct launch is consumed only once |

Frames and sprite cels are displayed one-based. Startup/active/recovery durations
come directly from move data. The viewport renders at 384x224 and is displayed
at 4:3 with nearest filtering, using the same sprite and paired-special drawing
functions as combat. Grid lines and floor provide a stable scale reference.

## What this does not test

This is an isolated **presentation fixture**, not a paused live match. It does
not run collisions, inputs, health, hitstop, interruption, blocking or physics.
The connected option forces victim poses even during startup so every cel is
inspectable; it does not imply that contact would succeed at that frame. Air
normals stay at a fixed height instead of following a simulated jump. Victim
poses are cosmetic, so attacker boxes are not evidence of paired contact.

Use Training or the live sandbox in `DEV_TEST.md` for actual move execution.
No changes are made to manual-test results, spreadsheet notes or match snapshots.

## Automated checks

The normal headless suite includes review move coverage/isolation, frame
controls/phase boundaries and paired eligibility for every opponent/direction.
For keyboard, scene navigation and GPU review captures, run:

```powershell
& .\Godot_v4.7.2-stable_win64_console.exe --path . --scene res://tests/qa/animation_review_runner.tscn --audio-driver Dummy
```

This requires a real graphics renderer; do not add `--headless`. Results and
screenshots go to `outputs/animation-review/`. The existing 400-capture combat
render matrix remains a separate regression check.
