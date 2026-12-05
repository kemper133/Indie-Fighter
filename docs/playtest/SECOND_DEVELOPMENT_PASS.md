# Second independent development pass

Authorized by "continue" following the proposed next-work list. Current scope:
endurance/recorder stress, deeper airborne/cross-up/input coverage, and a visual
viewer for existing saved QA replays. Balance/new art decisions stay unchanged.
Manual spreadsheet and acceptance notes remain protected.

- Passed initial 128-match accelerated endurance: 370,103 simulation frames,
  56,003 replay comparisons, no failures. The final gate reruns this against
  0.8.3 and the four active stage IDs.
- Passed 384 airborne contact/guard/replay cases, cross-ups in both directions,
  held-button recovery and round/input-history reset coverage.
- Added isolated visual replay viewer (title F10), frame stepping/scrubbing,
  playback speeds, boxes, health/state and recent input inspection.
- Fixed replay verification: reject altered stored snapshots even if their
  separate recorded hash still matches resimulation. Viewer may read another
  build version only when schema and full resimulation verification pass.
- Final GPU run passed 1,932 checks, including 592 live/replay pixel comparisons
  and 90 viewer lifecycle cycles. Node counts stayed at 9 after disposal;
  median memory growth was 4,420 bytes. Sidebar overlap and exit callback
  issues from the initial run are fixed; final logs contain no script errors.
- Complete: full 0.8.3 release gate and exported graphical pose/replay smoke.
  Executable: `build/IndieFighter-Offline-Playtest.exe`, 116,142,144 bytes.
  SHA-256: `5B4000B53064C808541284C13056DE65834E2A9F641CB4DB8708B1C76D77DD22`.
  Results: `SECOND_DEVELOPMENT_REPORT_2026-09-21.md`; controls and bounded
  gate instructions: `../../DEVELOPMENT_QA.md` (repository root).
  Manifest: `outputs/development-qa/verification_manifest.json` (repository root).

Follow-on items (not to mislabel as completed by this pass): richer training
tools, configurable controller bindings and more authored stage-art cleanup.
