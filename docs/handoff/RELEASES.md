# Offline Release History

These executables are ignored build artifacts, not source files. Checksums are
retained only for identifying an old local build. Use the current release script
to produce and verify a new executable after source changes.

| Version | Status | Bytes | SHA-256 |
| --- | --- | ---: | --- |
| 0.3.0 | Superseded | 110,685,984 | `ADEC7EC7066CE05CD1ED9AFAE8EF49F7DA3C71693773A5F4A648AF129E29DCF9` |
| 0.3.1 | Do not distribute; attack cels were truncated | 110,845,800 | `AE3EC84CF690B27AC6E394E922CF8B41715473FD7FD2B695F8FD16DF85983418` |
| 0.3.2 | Superseded | 110,887,840 | `3CEAA8F3FA644B1DA6E4277336CBA58A817117BBC097F0ADDC727EABD1D2C258` |
| 0.4.0 | Last verified two-fighter build | 110,933,912 | `1D97F3E4F76D881DC9848B399B2B0E27F7D5D94F6AEA8A10240C2D949B683BFA` |
| 0.5.0 | Superseded four-fighter build | 111,454,968 | `5BC0C223D9ED2A1D1EF96565A414D627CB3E950458DE765987B67E5E2BAECA40` |
| 0.6.0 | Superseded CPU Exhibition build | 111,670,776 | `A19BCE743B0D81ED56BDC6616ED9EB0208FA2CA56C36EDE845862620990EED2F` |
| 0.7.0 | Superseded signature-animation build | 111,673,080 | `CB16C63CF097F05BD3B915B586F4A6CB584FE65612315AC8B01B04D0E5984DC7` |
| 0.8.0 | Superseded hidden developer-sandbox build | 111,684,032 | `4EB51F3D96D6AFE21B6E5E3B6ACCF2D0390374136D00EACC90ACC74491DEDD64` |
| 0.8.0, sprite repair 2026-09-20 | Superseded by overnight QA build | 116,017,456 | `01D5668C79A3508F22AFEF7CA7A7234A072B87EC6A36D95EFC788397F371DBE7` |
| 0.8.0, overnight QA 2026-09-21 | Superseded by animation-review build | 116,040,896 | `69AEB4F0FC1D0A9369F928F3970425F874ECF1CA65A73B6CFF4601657AFCBA72` |
| 0.8.1, animation review 2026-09-21 | Superseded by independent-development build | 116,064,376 | `F55AB15671CD54EF8EAD767A0BEE69A4A85EF0F04458AD65FFF9C738EB459BF6` |
| 0.8.2, independent development 2026-09-21 | Superseded by replay-viewer build | 116,106,120 | `3FDBEF51835D0ABD06F9DEA2BF0409602097C9867ED5E4879DC4E2B5507B46F6` |
| 0.8.3, replay viewer 2026-09-21 | Superseded by training/controls build | 116,142,144 | `5B4000B53064C808541284C13056DE65834E2A9F641CB4DB8708B1C76D77DD22` |
| 0.8.4, training/controls 2026-09-21 | Superseded; preserved ZIP checkpoint | 116,181,544 | `6FDD3B659A4E5B922ECBBAE7A1E5C18AC183BA5E057A431C4BA8BBC834C0A1F6` |
| 0.8.5, menu input safety 2026-09-22 | Current local playtest; manual acceptance pending | 116,184,904 | `D0472F6D69B7B6A261A529D844744CC6C0B7F849EE9A893E74C2EC64C22E3F06` |

Version 0.8.0 preserves the ordinary player flow while adding an explicit
`--dev-test` launch path for the live developer sandbox. It supports immediate
fighter, opponent, stage, and Static/Easy/Normal/Hard CPU changes, looping
health, an infinite timer, and a non-modal compact command reference.

The 2026-09-20 sprite repair rebuilds Big Monster/Luchador's 56 strike cels
from intact original sources at a uniform per-sequence scale in wider cells.
The release gate passed 85 gameplay/session checks, source regeneration,
architecture/palette checks, export, and a headless launch smoke test. This is
not a claim of completed human playtesting. See
`docs/playtest/SPRITE_REPAIR_2026-09-20.md` for evidence and retest scope.

The overnight QA build additionally repairs Nathan/Kemper pose extraction,
paired-victim scale/floor contact, and DEMO mirror-match double-KO loops.
88 named gameplay/session checks and four importer tests pass; 96 seeded CPU
matches complete with 23040 frame-by-frame replay comparisons; 400 GPU captures
pass their checks. Both headless and graphical exported launch smoke checks
pass. Details: `docs/playtest/OVERNIGHT_QA_REPORT_2026-09-21.md`.

## Release gate

Version 0.8.5 fixes held menu-confirmation buttons triggering attacks on resume.
Full gate passed 120 named regressions, 38 graphical controls checks, every
existing bounded QA stage, three exported graphical smoke checks and portable
package verification. Snapshot schema remains 7. Details:
`docs/playtest/INPUT_BOUNDARY_REPORT_2026-09-22.md`.

Version 0.8.4 adds training dummy/reset controls, combat remapping, malformed
settings validation and clean audio shutdown. Full gate passed 117 named tests,
32 new graphical integration checks and all preceding bounded QA stages.
Source-fingerprinted manifest, exact exported smoke and portable ZIP verification
passed. Details: `docs/playtest/TRAINING_CONTROLS_REPORT_2026-09-21.md`.

Version 0.8.3 adds verified visual replay viewing through title-screen F10 and
fixes the stored-snapshot validation gap. No gameplay/schema change. The full
gate passed 108 named regressions (including 384 airborne cases), all preceding
bounded QA stages, 128 added CPU/recorder matches (370,103 frames / 56,003 replay
comparisons), and 1,932 graphical viewer checks (592 pixel comparisons and 90
scene lifecycles). Exported graphical pose-review and replay-load smoke passed.
Details: `docs/playtest/SECOND_DEVELOPMENT_REPORT_2026-09-21.md`.

Version 0.8.2 fixes armored-hit attack rewinds and incomplete stage background
coverage. It adds opt-in F12 captures, same-build replay diagnostics and local
focus/controller safety. The full bounded gate passed: 100 regressions, 270
input cases, 32,206 replay comparisons, 48 CPU matches, 51 session checks, the
400-capture sprite matrix, 64 review poses, 16 stage captures, 12 timer checks,
importer/regeneration/lint gates and exported smoke checks. Details:
`docs/playtest/DEVELOPMENT_REPORT_2026-09-21.md`. Run the complete gate with
`tools/run_development_checks.ps1` and the same executable parameters below.

Version 0.8.1 adds title-screen F11 / `--animation-review` entry to an isolated
pose viewer, retaining the existing combat renderer. All 91 named headless
tests, four importer tests, regeneration/lint/export gates and headless launch
passed. The combat GPU matrix passed 400 captures; the review integration pass
checked 64 paired poses, controls, navigation and read-only state. Exported
graphical review startup printed `ANIMATION REVIEW READY` and exited cleanly.
See `ANIMATION_REVIEW.md` and `docs/playtest/DEVELOPMENT_PROGRESS_2026-09-21.md`.

Run from the repository root:

```powershell
.\tools\run_offline_release_checks.ps1 -GodotExecutable '<godot-console.exe>' -PythonExecutable '<python.exe>'
```

The script initializes Godot imports/classes, runs the real autoload-backed test
scene, checks deterministic architecture, checks every tracked character PNG's
palette budget, exports the embedded-PCK Windows executable, launches that exact
binary for a controlled smoke test, and confirms its process terminates.
