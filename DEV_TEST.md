# Hidden Developer Test Mode

This sandbox is intentionally absent from the title menu and ordinary playtest
flow. Launch it explicitly from the repository root:

```powershell
& .\build\IndieFighter-Offline-Playtest.exe -- --dev-test
```

When launching the Godot project directly, pass the flag after Godot's user-arg
separator:

```powershell
& <godot-console.exe> --path . -- --dev-test
```

The mode starts immediately with no character-select screen. Combat has no
timer, KO, rounds, or match-over state. Damage crossing zero wraps through a
fresh health bar, so repeated attacks can be tested continuously.

## Live controls

| Key | Action |
| --- | --- |
| F1 | Show or hide the developer status panel |
| F2 / F3 | Previous / next player-one fighter |
| F4 / F5 | Previous / next opponent fighter |
| F6 | Cycle opponent through Static, Easy, Normal, and Hard |
| F7 / F8 | Previous / next environment |
| F9 | Show or hide the compact command reference |
| F10 | Show player one or opponent commands |

Fighter, opponent, CPU, and stage changes take effect immediately without
leaving combat. The command reference is translucent and non-modal: gameplay,
simulation, and ordinary fight controls continue while it is visible. Escape or
controller Start still opens the normal pause menu.

The complete developer-mode acceptance procedure is Script M-16 in
`docs/playtest/MANUAL_PLAYTEST_SCRIPTS.md`.

Add `--record-qa` after `--dev-test` to enable bounded local input recording.
Press F12 after a problem to save replay chunks, readable diagnostics and a
screenshot. See `DEVELOPMENT_QA.md`. The separate F11 animation-review screen is
entered from the normal title screen; it uses forced poses, not live combat.
