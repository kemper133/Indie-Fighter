# Independent development report — 0.8.2

The bounded independent-development backlog pass is complete. The Windows
build was rebuilt and passed the full developer gate. Manual acceptance is
still pending; spreadsheet and manual-result notes were not changed.

## Fixes and tools

- **Armor progress:** an absorbed hit incorrectly reset Big Monster's attack
  to frame zero. Attack progress is now preserved; real hit/block reactions
  still start at reaction frame zero. No state fields or schema changed
  (schema 7), but the deterministic behavior changed: use same-build replays.
- **Stage coverage:** the sky backing stopped at y=128 while transparent
  midground/floor cutouts continued below it. Neon Backstreet, Azure Ruins and
  Sunlit Harbor exposed the black clear color. The background now covers the
  full viewport; original art, foreground coordinates and fighter scale are
  unchanged. A new GPU test catches uncovered pixels on all four stage cels.
- **Capture/replay:** opt-in `--record-qa` enables F12 capture of two bounded
  300-frame input/state chunks, build/runtime metadata and a screenshot.
  The developer replay command reports the first divergent frame and fields.
- **Local-session safety:** non-DEMO matches pause on focus loss or a
  participating controller disconnect; reconnection does not auto-resume.
- **Release/tooling:** one command runs the complete bounded gate, rejects
  script errors even on exit code zero, and writes a build checksum manifest.
  Runtime asset lint checks all 220 cels plus lossless/unscaled/nearest imports.

Instructions: `DEVELOPMENT_QA.md`; per-slice status:
`docs/playtest/INDEPENDENT_DEVELOPMENT_BACKLOG.md`.

## Final verification

| Area | Result |
| --- | --- |
| Headless regression suite | 100 named tests pass |
| Input matrix | 270 cases; 32,206 replay frame comparisons; no failures |
| CPU measurement pass | 48 matches; 132,824 simulation frames; all finish within cap |
| Actual scene/session routes | 51 checks pass; live captured replay reloads and verifies |
| Combat sprite GPU matrix | 400 captures; 132 mirrors; 64 floor checks; 8 taunt checks; no failures |
| Review screen | 64 paired poses plus controls/navigation/state-isolation checks pass |
| Stage/HUD GPU checks | 16 fully covered stage captures; 12 timer-value checks pass |
| Asset pipeline | Four importer tests, four regeneration checks, 220 runtime cel/import checks and palette/architecture lint pass |
| Windows build | Headless startup and graphical review startup/clean exit pass |

Full manifest: `outputs/development-qa/verification_manifest.json`.
Input cases include grounded hit/block/whiff outcomes in both directions,
taunt/air-normal recovery, and Flatliner/Chokeslam with every opponent, including
startup interruption. Airborne contact across arbitrary trajectories is not
claimed. Synthetic input events verify controller capture separately from the
resolved-input simulation matrix. Physical hardware was not exercised.

One early live screenshot had an empty timer; a frozen follow-up and all 12
dedicated first-render timer checks passed. No reproducible HUD defect was
established, so no speculative font/engine change was made. The final reviewed
combat screenshot includes the timer. Stage cutout coverage is fixed, but
visible composition seams between independently authored layers still need
art-direction/manual acceptance rather than automatic replacement artwork.

## Measurements, not balance decisions

On this Ryzen 7 6800H / RTX 3060 Laptop GPU machine:

- Sampled simulation step: median **0.056 ms**, p95 **0.093 ms**, max **0.350 ms**
  across 8,322 samples (includes CPU decision/input capture).
- Rendered frame intervals: median **16.651 ms**, p95 **17.659 ms**, max
  **20.072 ms** across 180 samples with a 60 FPS cap. This includes pacing,
  not just GPU work. It is not a minimum-spec performance guarantee.
- Static-memory samples rose from 51.36 MB to 52.66 MB while the opt-in recorder
  filled. Unit checks confirm its two-chunk bound; this short run is not a
  long-session leak test.

Non-mirror CPU results (one seed per ordered matchup/difficulty, 18 appearances
per fighter): Big Monster 7 wins, Luchador 12, Nathan Black 11, Kemper 6. Mirror
matches are excluded. These numbers describe this CPU policy and small sample,
not human competitive balance. No damage/reach/stat rebalance was applied.

## Build and next manual checks

- File: `build/IndieFighter-Offline-Playtest.exe`
- Version: **0.8.2**; **116,106,120 bytes**
- SHA-256: `3FDBEF51835D0ABD06F9DEA2BF0409602097C9867ED5E4879DC4E2B5507B46F6`

When available, check animation feel and paired-special readability in an actual
match, the revised backgrounds, physical controller disconnect/reconnect and
longer sessions on target hardware. Use F11 review for exact sprite frames and
opt-in F12 captures for reproducible problems. New content, balance redesign,
controller remapping, online play and fresh stage art were not added.

No credits were purchased/redeemed, no paid API was used, no new recurring task
was enabled, and no manual notes were overwritten. Six initial harness-only
charge-input failures were retained in
`outputs/development-qa/archived-harness-fixtures/`; the final matrix passes.
