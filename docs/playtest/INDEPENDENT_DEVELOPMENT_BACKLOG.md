# Independent development backlog

Latest status: `ONGOING_DEVELOPMENT.md`. Training dummy/reset tools, saved combat
remapping and portable packaging were completed in 0.8.4. The 0.8.5 follow-up
repairs confirmed menu-button carry-over; see `INPUT_BOUNDARY_REPORT_2026-09-22.md`.
These extend the completed bounded slices below; they do not establish human
acceptance or authorize new roster/art/networking decisions.

Follow-on 0.8.3 work is tracked separately in `SECOND_DEVELOPMENT_PASS.md` and
`SECOND_DEVELOPMENT_REPORT_2026-09-21.md`: visual replay inspection, deeper air
combat coverage, recorder endurance and graphical scene-lifecycle checks.

User authorization: "keep working through all the development tasks" (2026-09-21).
Bounded implementation slices below follow the proposed backlog. No roster,
balance redesign, new art direction, online services or networking are implied.
Manual acceptance and actual physical-controller testing remain user tasks.
Preserve spreadsheets/manual notes. The completed overnight automation stays off.

| Slice | Status | Deliverable / acceptance |
| --- | --- | --- |
| 1. Animation review | Complete, 0.8.1 | F11 tool, playback/stepping, paired previews; 91 tests + GPU checks |
| 2. Real-input move coverage | Complete | 270 cases; direction/button sequences, contact/block/whiff, air/taunt recovery and signature interruptions |
| 3. Combat edge cases | Complete | Trades, double KO, armor, hitstop, both corners/all pairings; armor-rewind defect repaired |
| 4. Menu/session tests | Complete | 51 real-scene checks through title/options/select/match/pause/commands/restart/return routes |
| 5. Reproducible bug captures | Complete | Opt-in --record-qa / F12: bounded replay chunks, screenshot and readable metadata |
| 6. Deterministic replay | Complete | 32,206 compared frames; disk round-trip, first divergent frame/fields, mid-motion histories |
| 7. Visual checks | Complete | Existing 400-capture matrix + 64 review poses; static repeats; repaired stage gaps, 16 stage captures and 12 timer checks |
| 8. Performance | Complete | Local step timing and GPU frame/memory samples; not a minimum-spec or long-session claim |
| 9. Controller handling | Complete; physical pad check remains | Synthetic buttons/deadzone/player isolation; disconnect/focus pause without auto-resume |
| 10. CPU/balance measurements | Complete | 48 new seeded matches / 132,824 frames, no rebalancing or player-balance claims |
| 11. Asset pipeline | Complete | 220 runtime-cel/import checks, four importer tests, all four atlas regeneration gates |
| 12. Release tooling | Complete | One-command bounded gate, script-error checks, manifest/checksum, exported graphical smoke; final gate passed |
| 13. Diagnostics | Complete | Build/engine/schema/hash metadata and first-divergence fields; developer replay command |
| 14. Documentation | Complete | DEVELOPMENT_QA.md plus DEVELOPMENT_REPORT_2026-09-21.md, handoff, release checksum and human-check limits |

## Findings

- Confirmed armor bug: Big Monster's absorbed startup hit reset `state_frame`
  to zero. Fix retains attack progress; only real hit/block reactions reset the
  reaction frame. No snapshot fields/schema changed; deterministic behavior
  changes, so old build recordings must not be treated as current.
- Expanded 270-case matrix passed 32,206 replayed frame comparisons, including
  paired-special contact/block/whiff/interruption coverage for every opponent.
- Actual stage capture exposed transparent foreground cutouts below the old
  128px sky backing on Neon Backstreet, Azure Ruins and Sunlit Harbor. The opaque
  background now covers the full viewport; source art and foreground positions
  are unchanged. Before-fix test: 12/16 images had 1,750–6,623 uncovered pixels;
  after-fix: all 16 fully covered. GPU coverage check added to the release gate.

Completion here means the bounded deliverables above, not every conceivable
future feature in each category. Manual feel/art acceptance, actual controller
hotplug and long-session performance remain explicit human/hardware checks.
