# Independent development QA

Current feature build: **0.8.5**. Training dummy/reset tools and configurable
combat bindings extend 0.8.3's visual replay viewer and bounded QA. Training
directional-reset behaviour changed; ordinary match move data, roster, balance,
artwork and networking did not. Manual acceptance is still required.

## Capture a reproducible problem

Recording is opt-in and local. From the project root, launch normal play with:

```powershell
& .\build\IndieFighter-Offline-Playtest.exe -- --record-qa
```

Or record in the live developer sandbox:

```powershell
& .\build\IndieFighter-Offline-Playtest.exe -- --dev-test --record-qa
```

Press **F12** after the problem occurs. A confirmation appears on screen. Files
are saved under `%APPDATA%\Godot\app_userdata\Indie Fighter\qa-captures\`, with a
unique timestamped directory so earlier captures are not overwritten:

- `current.ifr`: latest input/state chunk, up to 300 simulation frames.
- `previous.ifr`: preceding chunk, when available. Each chunk replays separately.
- `details.json`: build, engine, schema, frame, state hash and readable state.
- `screen.png`: next rendered frame after capture; not a lockstep replay frame.

Two bounded chunks retain approximately five to ten seconds during uninterrupted
60 Hz play. Recording restarts after a reset or developer state replacement, so
the previous chunk may belong to the preceding match/configuration. Without
`--record-qa`, no continuous recording or F12 capture runs. Recording does not
change simulation state or inputs. Pauses do not fill the recorder.

Binary `.ifr` files preserve integer precision. They must come from this game
and require the same state schema. They are developer QA artifacts, not a public
replay format. The command-line checker requires the same playtest version.
The visual viewer can open a different version only after every input frame,
state hash AND stored snapshot verifies against the current simulation. A
gameplay change can cause divergence even when the state layout is unchanged.

To check a capture using the project engine:

```powershell
& .\Godot_v4.7.2-stable_win64_console.exe --headless --path . --scene res://tests/qa/development_runner.tscn -- --replay 'C:\full\path\current.ifr'
```

The result reports success or the first divergent frame, hashes and changed
state fields. Verification restores the caller's state and input history.
The `.ifr` is sufficient for deterministic reproduction; include the screenshot
and notes when the concern is visual rather than a hash mismatch.

## Watch and inspect a capture

Press **F10 on the title screen** to open QA Replay Viewer, then **Open capture**.
The browser starts in the capture folder above. Open a timestamped folder and
choose `current.ifr` or `previous.ifr`. Nothing is uploaded or overwritten.

- Drag the timeline or use Left/Right to step individual recorded frames.
- Space plays/pauses; choose 0.1x, 0.25x, 0.5x or 1x playback.
- Home/End select the initial/final snapshot. Playback stops at the end;
  pressing Play there restarts it.
- Show hit/hurt boxes for inspection. The side panel shows health, meter,
  facing, attack/state frame, hitstop and recent inputs for both players.
- Input directions use numpad notation (5 neutral, 2 down, 4 left, 6 right,
  8 up; diagonals 1/3/7/9). T means taunt. Inputs are world-relative, not
  automatically mirrored toward an opponent.
- Esc returns to the title. A failed file load leaves the previous capture
  paused and displays an error; it never labels the failed capture verified.

Launch directly into a specific capture if convenient:

```powershell
& .\build\IndieFighter-Offline-Playtest.exe -- --replay-viewer --replay-file 'C:\full\path\current.ifr'
```

Unlike F11's forced pose preview, F10 displays actual recorded match snapshots.
Playback does not run a live match or rewrite GameState. Verification briefly
resimulates on load and restores the caller's snapshot and input history.
Stage and fighter rendering use the same presentation code as combat, at
384×224 stretched to 4:3. The sidebar replaces the live HUD; audio, pause menus,
hardware timing, and screenshot-capture timing are not replayed. Verification
proves internal consistency from the stored initial state, not a capture's
authenticity or human acceptance. There is no seeking across separate chunks.

## Session safety

Active non-DEMO matches pause when the window loses focus or a participating
controller disconnects. Reconnection does not automatically resume the match;
use the pause menu. A CPU opponent's controller slot and unrelated device IDs
do not trigger a pause. Keyboard play remains available. Existing fixed device
IDs (0 for P1, 1 for P2) are unchanged; hot-swap device reassignment is not
implemented. Combat key/button/trigger remapping is available in Options;
see `TRAINING_AND_CONTROLS.md`. An automatic training dummy does not require a
P2 pad. Synthetic event tests do not replace testing a physical pad. Title Quit
and main-window close stop audio before disposal to avoid lingering resources.

## Run the complete bounded gate

```powershell
.\tools\run_development_checks.ps1 -GodotExecutable '.\Godot_v4.7.2-stable_win64_console.exe' -PythonExecutable '<full path to Python with Pillow>'
```

This runs source regeneration, importer tests, 120 headless regression checks,
asset/import lint, Windows export/smoke, the input/replay matrix, 48 bounded CPU
matches, real rendered session routes, the 400-capture sprite matrix and the
animation-review UI tests. Stage coverage also checks 16 stage cels and 12 timer
values, including newly requested numeric glyphs. It also runs 128 additional
seeded CPU/recorder matches and the replay viewer's 592 pixel comparisons plus
90 graphical open/play/close cycles. It then smoke-tests exported graphical
pose review, replay loading and the controls editor, and writes
`outputs/development-qa/verification_manifest.json` with the build's
checksum. GPU stages run sequentially. Script errors fail the gate even if Godot
exits with code zero. `-SkipBuild` runs the engine/GPU QA stages but skips the
importer/lint/export release gate; it does not claim an existing executable has
been verified. The manifest is marked running/failed until all gates pass;
it also fingerprints runtime source/assets and rejects changes during the run.
Do not edit source/assets while the final gate runs.

The training/control stage checks real scene routes, draft/conflict/cancel/save/
discard behaviour, trigger capture, fixed menu recovery, reset controls and clean
window shutdown. Tests write fixtures under `outputs/training-controls/`, never
the user's binding/settings files; before/after hashes enforce that boundary.

After the complete gate passes, create a portable tester ZIP with:

```powershell
.\tools\package_offline_playtest.ps1
```

Packaging requires a passed full gate, matching executable SHA-256 and unchanged
source fingerprint. It creates a uniquely identified ZIP under `build/packages/`
containing only the executable, quickstart, training/control guide and a compact
release-info file without local paths. It streams the compressed executable back
to verify its hash. Existing packages are never overwritten. No upload occurs.

This gate requires graphics hardware and a few minutes; it is not an overnight
or indefinite monitor. It does not purchase credits or alter scheduled tasks.
Source/import logs are under `.godot/`; reports and diagnostic screenshots are
under `outputs/development-qa/`. The existing combat image matrix stays under
`outputs/overnight-qa/render/`, and review-screen captures under
`outputs/animation-review/`. Endurance data is in `outputs/endurance-qa/`;
replay viewer samples, screenshots and lifecycle metrics are in
`outputs/replay-viewer/`. Manual-test spreadsheets and notes are not edited.

## Coverage and limits

- 270 direction/button-sequence cases include all grounded normals/specials,
  both directions, hit/block/whiff outcomes, supported taunt, air-normal command
  and landing recovery, and both paired signatures against every opponent with
  interruption tests. Air-normal cases do not promise contact against every
  airborne trajectory. Inputs exercise the real simulation pipeline; hardware
  capture is independently checked with synthetic controller events.
- 384 further airborne cases check every Luchador air normal against all four
  opponents in both directions, at four timings, with/without standing guard.
  At least one timing per move/opponent/direction must hit; late whiffs remain
  valid. Cross-up tests cover a real jump past the opponent and attack-facing
  locks. Held recovery inputs require release/repress; no attack queue was added.
- Training adds 288 dummy/replay cases and 160 directional-reset/replay cases.
  Remapping adds 66 player/action/input-kind routes, conflicts, reserved inputs,
  disk round-trip, malformed profile and malformed presentation-setting checks.
- Replays compare every recorded simulation frame; a separate regression starts
  mid-motion to check that external input history survives checkpointing.
- Corner tests cover every playable pairing at both walls. Trades/double KO,
  hitstop and armor progress have dedicated regression tests.
- GPU tests check layout, mirroring, floor contact, static repeatability and
  state isolation. They cannot decide whether animation feels good to a player.
- CPU measurements use one fixed seed per ordered pairing/difficulty. Results
  describe this CPU policy, not competitive balance. No stats are automatically
  adjusted from these results.
- Performance samples are local observations, not minimum-system requirements
  or proof that long sessions are leak-free. The diagnostic recorder intentionally
  grows until its bounded history fills.
- The 128-match pass is accelerated simulation, not hours of wall-clock GPU
  play. Recorder history is checked at each match end; it does not replay every
  tick of every match. Memory is sampled at comparable empty-recorder points.
  The graphical pass separately exercises about 90 seconds of viewer playback
  and 90 scene lifecycles, not a multi-hour live-combat hardware soak.
