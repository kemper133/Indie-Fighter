# Two-Fighter Offline Playtest Gate

> Historical milestone: this gate was completed for Big Monster and Luchador.
> On 2026-09-09, the user explicitly expanded the current playable roster with
> Nathan Black and Kemper. See `HANDOFF.md` for current scope.

This is the acceptance checklist for the first complete local playtest build.
It deliberately covers only Big Monster and Luchador. The other eight concept
records must remain unavailable from character select until every required gate
below is complete and the user has had an opportunity to play this matchup.

## Complete

- [x] Deterministic 60 Hz fixed-point combat foundation and replay tests
- [x] Big Monster and Luchador full 13-row playtest animation atlases
- [x] Four seeded arcade stages, with only one wrestling venue
- [x] Two-player keyboard, XInput controller, and common fightstick controls
- [x] First-to-two round flow, timer, health bars, win markers, and rematch
- [x] Training mode with reset, live frame/input data, and collision boxes
- [x] First default-matchup tuning pass and Luchador air attacks
- [x] Offline title screen with direct Versus and Training routes
- [x] Single-player Exhibition with selectable Easy, Normal, and Hard CPU behavior
- [x] Persistent master-volume/fullscreen options and control reference
- [x] High-resolution fighter command lists in the title and pause menus
- [x] In-match pause with resume, command list, restart, select, and title navigation
- [x] Character select limited to Big Monster, Luchador, Nathan Black, and Kemper
- [x] One control per menu action: arrows/Enter/Escape or D-pad-or-stick/A/B
- [x] Xbox face-button routing verified; separate punch/kick rows and repaired Luchador leg cels

## Required before handing the build to the user

- [x] Replace the shared six-normal tuning with distinct Monster/Luchador kits
- [x] Add Big Monster's deterministic one-hit startup armor/poise identity
- [x] Add hit sparks, camera impact feedback, and readable low-health feedback
- [x] Verify a scripted complete match from intro through match-over/rematch
- [x] Add Windows export settings and produce a launchable offline build
- [x] Run all tests, scene smokes, architecture lint, palette lint, and build smoke
- [x] Write tester-facing controls, known limitations, and feedback prompts

**Gate status: COMPLETE.** Version 0.4.0 included the first controller-playtest
fixes. The restriction on additional characters below is retained as historical
scope; the user's later Nathan Black/Kemper direction superseded it.

## Explicitly out of scope for this gate

- Additional playable characters or animation work for the other eight concepts
- Online play, matchmaking, rollback transport, accounts, or lobbies
- Final commercial art, music, voice acting, branding, or store packaging

Every completed checkpoint must update `HANDOFF.md` and be committed with a
message stating whether the serialized deterministic state schema changed.
