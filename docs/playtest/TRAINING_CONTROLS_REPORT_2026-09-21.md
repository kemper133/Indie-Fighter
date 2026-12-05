# Training, controls and release integrity — 2026-09-21

User request: keep progressing independently, then resume. Manual spreadsheet
and test notes are protected. No roster, artwork, balance redesign, networking,
external publication, billing or scheduled-automation changes were made.

## Implemented in 0.8.4

- Nine training input modes: human P2, idle, standing/low guard, crouch, jump,
  and Easy/Normal/Hard CPU. Five repeatable reset setups: centre, close, left
  corner, right corner and swapped sides. F2/F3/F4 or controller pause rows
  select/apply them. Reset requests enter the recorded input pipeline.
- Per-player combat keyboard, button and trigger remapping. Draft/save/discard,
  conflict and reserved-input rejection, wrong-device rejection, defaults,
  cancellation and atomic config replacement. Fixed menu/selection controls
  prevent a combat remap from blocking access to menus. Combat prompts update.
- Robust type validation for malformed presentation settings and combat maps.
  QA fixtures never overwrite the user's settings; before/after hashes are
  checked in the graphical integration stage.
- Fixed a pre-existing training exit chord that could bypass the pause screen.
  Automatic dummy P2 no longer requires a P2 controller for disconnect safety.
- Fixed audio references lingering on abrupt graphical shutdown. Title Quit and
  the main-window close handler stop music/generated audio, briefly allow the
  mixer to release references, then exit. Force-killing a process is not covered.
- Release manifest explicitly records running/failed/passed status. Source and
  asset fingerprints reject edits during QA; a failed run cannot leave a stale
  passed manifest. Portable packaging checks source and executable identity,
  excludes private settings/captures/notes, never overwrites an existing package,
  and streams the compressed executable back to verify its SHA-256.

Instructions: `TRAINING_AND_CONTROLS.md`, `DEVELOPMENT_QA.md`,
`OFFLINE_QUICKSTART.md`. Screenshots: `outputs/training-controls/`.

## Verification

- 117 named headless tests passed, including 288 training dummy/replay cases,
  160 directional reset/replay cases, all 66 player/action/input-kind remap
  routes, conflict/persistence/fallback checks and existing combat regressions.
- 32 graphical training/control checks passed, covering Options entry, draft
  isolation, conflict/cancel, wrong pad, button/trigger capture, save/read-back,
  discard confirmation, fixed character selection, training hotkeys/pause rows,
  paused shortcut suppression and settings-file preservation.
- Both live-combat window close and title-menu Quit passed without the audio
  resource warnings reproduced in the initial integration run.
- Controls, Options, training and pause screenshots were visually inspected.
  Crowded selected-row highlights were reduced so adjacent labels remain legible.
- Full current-source release gate passed: input matrix, 48 CPU measurements,
  128-match recorder endurance, 51 session checks, 400 sprite captures, stage
  and pose checks, and 1,932 replay-viewer checks. Three exported graphical
  smoke checks passed (pose review, replay load and controls).
- Portable package verified on 2026-09-22:
  `build/packages/IndieFighter-0.8.4.0-6FDD3B659A4E.zip`.
  Executable: 116,181,544 bytes; SHA-256
  `6FDD3B659A4E5B922ECBBAE7A1E5C18AC183BA5E057A431C4BA8BBC834C0A1F6`.
  ZIP SHA-256: `68B299C56347F1E8AB71D8B11E349A82FCA5A675D9F56385F62A5A6ACB78CAC6`.
  Only the executable, two player guides and release metadata are included.

## Compatibility and remaining decisions

Ordinary match moves/balance and snapshot layout are unchanged (schema 7).
Training directional resets now have defined positions; older captures using
that chord with a direction may diverge and are correctly rejected by the
verified viewer. Bindings and dummy settings affect only local input sourcing;
recordings contain the resolved inputs needed for deterministic playback.

Physical-controller/fightstick feel, hotplug on real devices and visual/animation
acceptance remain human checks. The completed tools do not add device reassignment,
dummy input recording/looping, new characters, new authored poses, online play or
a hosted CI service. Those are separate future features, not silently claimed
complete by this pass. No unattended overnight task was re-enabled.
