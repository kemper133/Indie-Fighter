# Replay viewer and deeper QA — 2026-09-21

## Deliverable

Version 0.8.3 adds a visual viewer for saved `.ifr` QA captures. Press **F10 on
the title screen**, select a capture, then scrub, frame-step or play slowly.
The sidebar exposes both fighters' health, meter, facing, move/state frame,
hitstop and recent inputs. Optional hit/hurt boxes are available. F11 remains
the separate forced-pose animation reviewer; F12 recording remains opt-in.

Instructions: `DEVELOPMENT_QA.md`. UI example:
`outputs/replay-viewer/viewer.png`. Generated paired-signature sample captures
are in `outputs/replay-viewer/`; they are QA fixtures, not manual playtest data.

## Correctness and compatibility

- Loading verifies all recorded input frames, hashes and stored snapshots.
  Previously the checker compared simulated hashes but did not independently
  reject an altered stored snapshot with an unchanged hash. That gap is fixed
  and covered by a regression test.
- The viewer accepts another build version only if its schema matches and its
  entire recording verifies against the current simulation. The strict CLI
  checker still defaults to same-version files. An actual 252-frame capture
  from 0.8.1 passed in the exported 0.8.3 viewer; this is not a promise that all
  captures from that older build are behaviorally compatible.
- Verification saves/restores GameState and external input-buffer history.
  Playback uses isolated local recorded state and shared combat/stage drawing
  code; rendering never rewrites live gameplay state.
- No simulation behavior, snapshot fields, schema (7), moves, balance, artwork,
  physical-controller mapping or networking changed in this pass.

## Evidence

- **108 named headless regressions** passed, including 384 new airborne
  contact/standing-guard/replay cases for Luchador's six air normals against all
  four opponents, both directions and four timings. There were 92 successful
  unguarded contacts; late whiffs are allowed, but each move/opponent/direction
  must connect at least once. Cross-up/facing, held-recovery-input behavior and
  round/input-buffer reset checks passed.
- **128 additional seeded CPU/recorder matches** completed: 370,103 simulation
  frames (about 102.8 minutes at 60 Hz), 56,003 end-of-match buffered replay-frame
  comparisons, zero failures. Accelerated elapsed time was 32.5 seconds. Each
  match was bounded to 12,000 frames. All 16 ordered fighter pairings ran eight
  seeds across difficulty profiles; active stage IDs were used.
- Empty-recorder memory was sampled consistently after warm-up. Median growth
  between the first/last eight samples was **389,172 bytes** (0.37 MiB), below
  the 8 MiB guard. This is a bounded local check, not proof of no possible leak.
- Existing gate checks passed: 270 input cases / 32,206 replay comparisons,
  48 CPU matches / 132,824 frames, 51 session-navigation checks, 400 sprite
  captures, 64 animation-review paired poses, 16 stage captures and 12 timer
  checks. All four runtime atlas regeneration checks, four importer tests,
  220 runtime-cel/import checks, palette/architecture lint and Windows export
  plus headless startup smoke passed.
- **1,932 graphical viewer checks** passed with zero failures: 592 pixel-exact
  live/replay comparisons across both paired signatures, all four victims and
  both directions; keyboard/slider/file-dialog routing; failed-load recovery;
  isolation from unrelated live state; and 90 open/play/close cycles. The
  lifecycle portion took 93.7 seconds. Post-disposal node counts stayed at 9;
  median memory growth was 4,420 bytes. This is a short bounded GPU test, not
  long-session certification. Final UI and file-dialog screenshots were also
  visually inspected after the layout fix.
- **Complete development gate passed**, including the exact exported binary's
  graphical pose-review startup and successful 110-frame replay load. Logs
  were checked for script errors, not only process exit status.

During development, the graphical run identified a sidebar text overlap and an
exit callback accessing a detached viewport. Both were corrected before the
final gate. A cross-up test was also corrected to distinguish equal X positions
(both fighters deliberately face right) from actually passing an opponent.
That was a fixture assumption, not a gameplay defect.

## Verified Windows build

`build/IndieFighter-Offline-Playtest.exe` — version **0.8.3.0**, 116,142,144 bytes.

SHA-256: `5B4000B53064C808541284C13056DE65834E2A9F641CB4DB8708B1C76D77DD22`.

Gate manifest: `outputs/development-qa/verification_manifest.json`.
Detailed results: `outputs/endurance-qa/simulation.json` and
`outputs/replay-viewer/results.json`. Source/import/test/smoke logs are under
`.godot/`. No test engine or game processes remain running after this pass.

## Limits and next work

This pass does not claim a multi-hour wall-clock GPU/live-combat soak. CPU
endurance is accelerated, and only the bounded recorder chunks at each match
end are replayed. Visual replay does not reproduce audio, pause menus or
hardware-capture timing. Pixel agreement proves consistency with the renderer,
not that poses, perceived size, contrast or fighting-game feel are satisfactory.

Manual spreadsheet entries and acceptance notes remain untouched. Physical-pad
feel/hotplug and the user's sprite/paired-animation acceptance remain open.
Safe follow-on development slices are richer training controls and configurable
input bindings, with focused regression tests. New characters, authored art
replacement, rebalancing and rollback networking are not included in this pass.
The completed overnight automation remains off; no credit purchase/reset or
billing change was made.
