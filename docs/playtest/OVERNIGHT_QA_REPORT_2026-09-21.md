# Morning handoff — 21 September 2026

**Automated QA complete. Fresh Windows build ready for manual acceptance.**

Run `build/IndieFighter-Offline-Playtest.exe` after closing any older copy.
Size: 116,040,896 bytes. SHA-256:
`69AEB4F0FC1D0A9369F928F3970425F874ECF1CA65A73B6CFF4601657AFCBA72`.
Version metadata remains 0.8.0; the checksum distinguishes this local QA build.

## Fixed during the pass

1. **Nathan/Kemper missing or floating limb ends.** Their preserved source
   sheets contained intact figures, but equal-width crop boundaries cut through
   extended fists and boots. The importer now separates full figures before
   packing, preserves every opaque source pixel, and uses wider 160x112 cells
   at the existing uniform scale. This complements the prior Monster/Luchador
   192x144 repair. Original source sheets are unchanged.
2. **Paired-move victim shrinking and floor penetration.** Flatliner no longer
   scales victims down to 88–90%. Both paired moves use full-size victims,
   appropriate upright reaction poses for rotation, and ground contact computed
   from visible pixels. All four opponents were checked in both directions.
3. **DEMO mirror-match loops.** Identical CPUs repeatedly attacked in lockstep,
   causing endless double KOs. A deterministic three-frame timing stagger,
   alternating by round, breaks this symmetry. Normal Exhibition/DEV CPU timing
   is unchanged. Snapshot schema remains 7; DEMO input behaviour changes, not
   state layout, attack data, hitboxes or player controls.

## Verification

| Check | Result |
| --- | --- |
| Headless gameplay/session regressions | 88 named checks passed; no script errors |
| Importer regression fixtures | 4 passed |
| Runtime atlas regeneration | All four reproduce exactly from preserved sources |
| CPU-versus-CPU matches | 96/96 completed: 16 ordered matchups × 3 difficulties × 2 seeds |
| Soak coverage | 275,696 live frames (about 76.6 aggregate simulated minutes) |
| Mid-match deterministic replay | 23,040 frame-by-frame hash comparisons passed |
| Actual GPU render captures | 400; zero reported failures |
| Render breakdown | 132 exact left/right mirror comparisons, 64 victim floor checks, 8 taunt-overlay checks, 400 read-only simulation-state checks |
| Architecture / palette | Passed; at most 15 opaque colours per runtime fighter |
| Windows export | Passed |
| Exported executable launch | Headless smoke and graphical OpenGL startup/clean exit passed |

The first soak deliberately exposed 24 failing mirror-match cases before the
fix. The final run above passed all 96. The rendering review used the real
CombatView draw paths on the NVIDIA GPU, not just PNG inspection. Labelled
contact sheets were visually reviewed for all four fighters and both paired
specials. Nathan's speech bubble appears during the intended middle portion of
his taunt and remains readable when facing left.

## Tomorrow's short manual pass

- All four fighters: six normals and both specials, facing left and right.
  Check complete fists/boots and stable body scale through strikes.
- Flatliner and Chokeslam: try each playable opponent; check lift/fall/impact
  positioning and that nobody shrinks or sinks through the mat.
- Nathan: trigger the taunt and check the SIIIIZE bubble.
- Quick sanity check: character portraits, walking/jumping, one normal CPU
  match, and one same-fighter DEMO match.

Manual acceptance is still pending. Timing, readability, fun and animation
quality cannot be certified by these checks. Nathan/Kemper still reuse some
reference poses across normals; this pass does not add bespoke animations or
rebalance fighters. Your spreadsheet and manual result notes were not edited.

## Evidence / rerunning

- `outputs/overnight-qa/soak_results.json`
- `outputs/overnight-qa/render/results.json`
- `outputs/overnight-qa/render/review_0.png`, `review_2.png`, `review_10.png`, `review_11.png`
- `outputs/overnight-qa/render/review_pairs_10.png`, `review_pairs_11.png`, `taunt_overlay.png`
- `.godot/release-test.log`, `.godot/release-export.log`, `.godot/overnight-export-graphical.log`
- `.godot/overnight-render-complete.log`, `.godot/overnight-soak-fixed.log`

Use the supplied Godot console executable with `--headless --path . --scene
res://tests/qa/soak_runner.tscn` for the bounded soak. For render QA, use
`--path . --scene res://tests/qa/render_runner.tscn --rendering-method gl_compatibility
--audio-driver Dummy` **without** `--headless` (the headless renderer cannot
produce the GPU captures). `tools/summarize_render_qa.py` labels those captures.

The release gate is `tools/run_offline_release_checks.ps1`, with explicit
`-GodotExecutable` and `-PythonExecutable` paths. It runs source regeneration,
importer tests, Godot tests, lints, export and headless launch smoke. The full
regression scene runs in the project engine; this export template does not
allow command-line scene overrides inside the packaged executable.

No credits were bought or redeemed and no paid API fallback was used. The
hourly continuation is to be disabled after this handoff; manual findings are
the next input, not more unattended retesting.
