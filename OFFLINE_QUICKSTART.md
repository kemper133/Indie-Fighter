# Indie Fighter — offline playtest

Extract this whole ZIP, then run `IndieFighter-Offline-Playtest.exe`. Windows,
keyboard and optional XInput-style controllers/fightsticks are supported.
No Godot editor, account or network connection is needed to play. This is an
unsigned local prototype; only run a copy you trust. `RELEASE_INFO.json` records
the verified executable's version and SHA-256. Manual acceptance remains pending.

## First match

Use arrows / Enter / Esc for menus, or D-pad / A / B on a controller. Choose
1P Exhibition against the CPU, Local Versus for two people, or Training.
Character selection uses its original fixed controls, even after combat remaps:

- P1: arrows to move, Z ready, V cancel, C mode/difficulty.
- P2: W/A/S/D to move, U ready, J cancel.
- Controllers: D-pad/left stick to move, X ready, A cancel, RB mode/difficulty.
- Exhibition: P1 left/right chooses your fighter; up/down chooses the CPU.

Default combat attacks are P1 Z/X/C (punches), V/B/N (kicks), T (taunt);
P2 U/I/O, J/K/L, P (taunt). On Xbox-style controllers: X/Y/RB (punches),
A/B/LB (kicks), View (taunt). Only Nathan Black has a taunt animation.
Hold away from the opponent to block. Pause with Esc or Start and open Command
List for the current fighters' moves. Losing focus/controller connection pauses
a human match; resume explicitly when ready.

Options > Combat Controls supports draft/save/discard remapping. Menu and
character-selection controls stay fixed. See `TRAINING_AND_CONTROLS.md` for
training dummies, reset positions, binding rules and known limits.

## Inspect a visual problem

- F11 on the title: forced animation poses, slow motion, frame stepping and
  paired Flatliner/Chokeslam previews. This is not a live match.
- F10 on the title: verified playback of previously recorded QA captures.
- Recording is optional. In PowerShell, launch from the extracted directory:

```powershell
& .\IndieFighter-Offline-Playtest.exe -- --record-qa
```

Press F12 soon after a problem. Open the resulting `current.ifr` or
`previous.ifr` in F10's file browser. Captures live under
`%APPDATA%\Godot\app_userdata\Indie Fighter\qa-captures\` with a screenshot and
metadata. No capture is uploaded. The bounded buffer retains about 5–10 seconds
of uninterrupted play; resets can split chunks. Old captures must verify against
the current simulation before the viewer accepts them.

Settings and captures remain outside the extracted folder. This package does
not include the developer's settings, manual-test notes, source art or captures.
Online play and the eight unplayable roster archetypes are not implemented.
