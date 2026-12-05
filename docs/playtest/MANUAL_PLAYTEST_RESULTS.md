# Indie Fighter Manual Playtest Results

Copy this file for each full pass. Suggested filename:
`results-YYYY-MM-DD-tester-name.md`.

## Session information

| Field | Value |
| --- | --- |
| Date/time | |
| Tester A | |
| Tester B | |
| Windows version | |
| GPU/display | |
| Keyboard model/layout | |
| Controller/fightstick model(s) | |
| Build version | 0.8.0 |
| Executable bytes | 111,684,032 |
| SHA-256 | `4EB51F3D96D6AFE21B6E5E3B6ACCF2D0390374136D00EACC90ACC74491DEDD64` |
| Windowed/fullscreen | |
| Session duration | |

## Script results

| Test ID | Status | Duration | Defect IDs | Notes |
| --- | --- | ---: | --- | --- |
| M-01 Clean launch | | | | |
| M-02 Options/display | | | | |
| M-03 Command lists | | | | |
| M-04 Mode routing | | | | |
| M-05 Input mapping | | | | |
| M-06 Movement/guarding | | | | |
| M-07 Ground normals | | | | |
| M-08 Monster armor | | | | |
| M-09 Luchador air offense | | | | |
| M-10 Nathan/Kemper presentation | | | | |
| M-11 Kemper full kit | | | | |
| M-12 Paired signatures | | | | |
| M-13 Stage readability | | | | |
| M-14 CPU difficulty | | | | |
| M-15 Match/navigation flow | | | | |
| M-16 Developer mode | | | | |
| M-17 Stability soak | | | | |

## Ground-normal coverage

Enter PASS/FAIL and defect ID where needed.

| Fighter | LP | MP | HP | LK | MK | HK | Both facings checked |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Big Monster | | | | | | | |
| Luchador | | | | | | | |
| Nathan Black | | | | | | | |
| Kemper | | | | | | | |

## Special and character-mechanic coverage

| Fighter | Signature | Secondary | Right-facing | Left-facing | Block/whiff | Notes/defects |
| --- | --- | --- | --- | --- | --- | --- |
| Big Monster | Avalanche Lariat | Chain-Line Smash | | | | |
| Luchador | Cometa Rana | Sol Dropkick | | | | |
| Nathan Black | Flatliner | Mic Check | | | | |
| Kemper | Chokeslam | Black Chain Lash | | | | |

| Mechanic | Status | Notes/defects |
| --- | --- | --- |
| Monster Colossus Hammer armor | | |
| Monster Earthshaker Kick armor | | |
| Monster Avalanche Lariat armor | | |
| Luchador six air normals | | |
| Luchador two air specials | | |
| Nathan 72-frame SIIIIZE taunt | | |

## Kemper focused results

| Check | Status | Notes/defects |
| --- | --- | --- |
| Six normals and guard heights | | |
| Movement, durability, and pressure feel | | |
| Black Chain Lash close/mid/tip/whiff | | |
| Black Chain Lash both facings | | |
| Black Chain Lash block/interruption | | |
| Chokeslam range and startup | | |
| Chokeslam four-victim alignment | | |
| Chokeslam both facings | | |
| Chokeslam block/interruption/whiff | | |
| Corner behavior | | |
| Easy CPU Kemper | | |
| Normal CPU Kemper | | |
| Hard CPU Kemper | | |
| Complete set as Kemper | | |
| Complete set against Kemper | | |

## Paired-signature matrix

Each cell should contain `R PASS / L PASS` or the relevant defect IDs.

| Attacker/move | Big Monster victim | Luchador victim | Nathan victim | Kemper victim |
| --- | --- | --- | --- | --- |
| Nathan / Flatliner | | | | |
| Kemper / Chokeslam | | | | |

| Negative case | Flatliner | Chokeslam | Notes/defects |
| --- | --- | --- | --- |
| Blocked contact does not choreograph | | | |
| Startup interruption does not choreograph | | | |
| Whiff does not choreograph | | | |

## Stage readability

Rate 1–5. File a defect for every rating below 3.

| Stage | Monster/Luchador | Nathan/Kemper | Monster/Kemper | Luchador/Nathan | Layer/floor issues |
| --- | ---: | ---: | ---: | ---: | --- |
| PPW Pursuit Pro Wrestling | | | | | |
| Neon Backstreet | | | | | |
| Azure Ruins | | | | | |
| Sunlit Harbor | | | | | |

## CPU observations

| Level | Set result | Reaction/guarding | Attack cadence | Jump/special use | Defects |
| --- | --- | --- | --- | --- | --- |
| Easy | | | | | |
| Normal | | | | | |
| Hard | | | | | |

## Developer-mode coverage

| Check | Status | Notes/defects |
| --- | --- | --- |
| Hidden from ordinary title flow | | |
| Direct `-- --dev-test` launch | | |
| P1 live roster switching | | |
| Opponent live roster switching | | |
| Static opponent remains neutral | | |
| Easy/Normal/Hard switching | | |
| Four-stage switching | | |
| Infinite timer | | |
| Repeated health wrapping | | |
| Non-modal command reference | | |
| Command fighter-page switching | | |
| Pause/resume interaction | | |
| Exit removes developer overlay | | |

## Defect record

Duplicate this section for each defect.

### DEF-___ — Short title

| Field | Detail |
| --- | --- |
| Severity | S1 / S2 / S3 / S4 |
| Test ID and step | |
| Mode/stage | |
| P1/opponent | |
| Sides/facing | |
| Input devices | |
| Exact inputs | |
| State/posture | |
| Reproduction rate | |
| Expected | |
| Actual | |
| Evidence path/link | |
| Workaround | |

## Subjective evaluation

Score 1–5 and add a short reason.

| Question | Score | Reason |
| --- | ---: | --- |
| Combat readability | | |
| Input responsiveness | | |
| Big Monster power/clarity | | |
| Luchador mobility/clarity | | |
| Nathan identity/clarity | | |
| Kemper identity/clarity | | |
| Flatliner presentation | | |
| Chokeslam presentation | | |
| CPU enjoyment | | |
| Stage readability | | |
| Menu and HUD readability | | |
| Overall fun | | |

Best-feeling fighter and why:

Worst-feeling fighter and why:

Clearest stage and why:

Least-clear stage and why:

Three highest-priority improvements:

1.
2.
3.

## Final recommendation

- [ ] Accept
- [ ] Accept with known issues
- [ ] Reject

Reason:

Open S1/S2 defects:

Tester sign-off:
