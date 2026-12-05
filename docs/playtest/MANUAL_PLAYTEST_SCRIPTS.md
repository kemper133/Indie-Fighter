# Indie Fighter 0.8.0 Manual Playtest Scripts

This is the authoritative manual test runbook for the four-fighter Windows
playtest. Follow the steps in order for a release-acceptance pass. Individual
scripts may also be rerun after a focused fix, but record which prerequisites
were skipped.

The normal player experience and the hidden developer sandbox are tested
separately. Never use the developer sandbox to mark a normal menu, round-flow,
or player-facing command-list test as passed.

## 1. Build under test

- Version: **0.8.0**
- Executable: `build/IndieFighter-Offline-Playtest.exe`
- Expected size: **111,684,032 bytes**
- Expected SHA-256:
  `4EB51F3D96D6AFE21B6E5E3B6ACCF2D0390374136D00EACC90ACC74491DEDD64`
- Internal combat viewport: **384×224**, stretched to 4:3
- Playable roster: Big Monster, Luchador, Nathan Black, Kemper
- Active stages: PPW Pursuit Pro Wrestling, Neon Backstreet, Azure Ruins,
  Sunlit Harbor

Verify the file before testing:

```powershell
Get-Item .\build\IndieFighter-Offline-Playtest.exe |
    Select-Object Name, Length, LastWriteTime
Get-FileHash -Algorithm SHA256 .\build\IndieFighter-Offline-Playtest.exe
```

If either size or hash differs, record the actual values and stop the release
acceptance pass until the build owner identifies the artifact.

## 2. Test equipment and roles

Run the complete pass with:

- Windows PC and keyboard.
- One XInput-compatible controller or fightstick.
- Two controllers if available; if not, use keyboard for the second player.
- Headphones or speakers, even though authored audio remains limited.
- A screen-recording tool for animation, collision, or visual defects.

Use these roles when two people are available:

- **Tester A / P1:** executes the steps and owns the results sheet.
- **Tester B / P2:** follows defensive, interruption, and local-versus prompts.
- Swap roles for at least one complete Local Versus set.

## 3. Result and defect rules

Mark every case as one of:

- **PASS:** every expected result occurred.
- **FAIL:** at least one expected result did not occur.
- **BLOCKED:** the case could not be completed because of another defect or
  unavailable equipment.
- **NOT RUN:** intentionally omitted; include the reason.

Defect severity:

- **S1 — Blocker:** crash, hang, data loss, cannot start or finish testing.
- **S2 — Major:** broken combat rule, incorrect character/stage, unusable
  control path, persistent severe visual obstruction, or deterministic flow
  appears compromised.
- **S3 — Moderate:** reproducible animation, collision, UI, or balance problem
  with a workaround.
- **S4 — Minor:** cosmetic issue, wording issue, or small polish defect.

For every failure record:

1. Test ID and step number.
2. Build version and SHA-256.
3. Input device(s).
4. Mode, stage, P1 fighter, opponent, and CPU level if applicable.
5. Which side each fighter occupied and which direction the attacker faced.
6. Exact inputs and whether either fighter was jumping, crouching, blocking,
   attacking, in hitstun, or in blockstun.
7. Expected and actual result.
8. Reproduction rate, such as `3/3`.
9. Screenshot or short video for visual/collision defects.

## 4. Control reference

| Action | P1 keyboard | P2 keyboard | Xbox/XInput |
| --- | --- | --- | --- |
| Movement | Arrow keys | W/A/S/D | D-pad or left stick |
| Light Punch | Z | U | X |
| Medium Punch | X | I | Y |
| Heavy Punch | C | O | RB |
| Light Kick | V | J | A |
| Medium Kick | B | K | B |
| Heavy Kick | N | L | LB |
| Taunt | T | P | View/Back |
| Pause | Escape | Escape | Start |

Motion notation is relative to the direction the fighter faces:

- **QCF:** down, down-forward, forward.
- **QCB:** down, down-back, back.
- **DP:** forward, down, down-forward.
- **Charge back → forward:** hold away from the opponent for about 45 frames,
  then press toward plus the attack button.

## Script M-01 — Clean launch and player-facing isolation

**Objective:** Confirm the ordinary build launches normally and the developer
mode is not exposed to players.

**Setup:** Close all running copies. Disconnect the second controller.

**Steps:**

1. Launch `build/IndieFighter-Offline-Playtest.exe` without arguments.
2. Wait ten seconds without pressing a key.
3. Inspect every title-menu item.
4. Move from the first item to the last and wrap in both directions.
5. Open and close Command List and Options.
6. Return to the title screen.

**Expected:**

- No crash, debug console, script-error window, or missing texture appears.
- The title shows version 0.8.0.
- The visible choices are 1P Exhibition, Local Versus, Training, Command List,
  Options, and Quit.
- No developer-test item, F-key hint, or developer overlay is visible.
- Arrow keys and Enter work; Escape returns from submenus.

## Script M-02 — Options persistence and display behavior

**Objective:** Verify settings remain usable and persist between launches.

**Steps:**

1. Open Options from the title screen.
2. Set master volume to 3 and toggle fullscreen.
3. Return to the title screen, reopen Options, and confirm both values remain.
4. Exit the game normally, relaunch it, and inspect Options again.
5. Restore the preferred volume and display mode for the rest of the pass.
6. Resize the window to wide and tall shapes if windowed resizing is available.

**Expected:**

- Each input changes only one option once.
- Saved values survive submenu changes and application restart.
- Menus and combat retain a centered 4:3 presentation without stretching
  fighters wider or narrower.
- Text remains sharp and inside the visible frame.

## Script M-03 — Player-facing command lists

**Objective:** Confirm command information is correct for all four fighters.

**Steps:**

1. Open Command List from the title screen.
2. Page through Big Monster, Luchador, Nathan Black, and Kemper.
3. Compare the displayed normal-button labels with section 4.
4. Confirm these special commands:
   - Big Monster: Avalanche Lariat — charge back → forward + HP; Chain-Line
     Smash — QCF + MP.
   - Luchador: Cometa Rana — QCF + HK; Sol Dropkick — DP + MK.
   - Nathan Black: Flatliner — QCF + MP; Mic Check — QCB + MP.
   - Kemper: Chokeslam — QCF + HP; Black Chain Lash — QCB + MP.
5. Start a match with two different fighters, pause, and open Command List.
6. Confirm only the current fighters are shown and paging works.
7. Close Command List and resume.

**Expected:**

- Names, motions, and buttons match this script.
- Keyboard labels appear when using keyboard; Xbox labels appear for an
  assigned controller.
- The title command list closes to the title; the paused command list closes
  back to pause and does not accidentally resume or attack.

## Script M-04 — Character selection and mode routing

**Objective:** Verify all player-facing paths start the intended match.

**Steps:**

1. Choose Local Versus.
2. Move both cursors across all four portraits, including wraparound.
3. Confirm P1 and P2 must both show READY before combat starts.
4. Cancel one ready state and verify the match does not start.
5. Return to title, choose Training, select a different pairing, and start.
6. Confirm Training has an infinite timer and the training-data panel.
7. Return to title, choose 1P Exhibition, choose P1 with left/right and the CPU
   fighter with up/down, cycle the CPU level, and start.

**Expected:**

- Big Monster, Luchador, Nathan Black, and Kemper can occupy either side.
- Portrait, name, and selected fighter agree when combat begins.
- Local Versus requires two confirmations; Exhibition requires only P1.
- The chosen mode and CPU difficulty reach combat correctly.

## Script M-05 — Keyboard and controller input mapping

**Objective:** Confirm every gameplay button maps to one distinct action.

**Setup:** Use Training with a static second player. Run once with P1 keyboard
and once with controller 1. Repeat P2 keyboard controls if a second tester is
available.

**Steps:**

1. Tap each direction individually and observe the live input display.
2. Tap LP, MP, HP, LK, MK, and HK separately, returning to idle each time.
3. Hold each attack button through recovery; confirm it attacks only once.
4. Release and press again; confirm a new attack begins.
5. Press LP+LK and confirm Training resets positions and health once.
6. With P1, press MP+MK to toggle hitboxes twice.
7. Pause and resume with keyboard Escape, then controller Start.

**Expected:**

- The live input display matches the physical input.
- Six buttons produce six named normals and distinct animation rows.
- Held attacks do not repeat.
- Training shortcuts are edge-triggered and do not loop while held.
- Controller face buttons follow X/Y punches and A/B kicks, with RB/LB heavy.

## Script M-06 — Universal movement, collision, and guarding

**Objective:** Validate shared fighting rules before character-specific tests.

**Steps:**

1. Walk both fighters toward each other until their bodies meet.
2. Continue holding toward; confirm they do not overlap or pass through.
3. Push one fighter against each stage edge and approach with the other.
4. Jump over the opponent and confirm both fighters turn to face each other.
5. Hold away while standing and block LP and MP.
6. Hold down-away and block LK, MK, and HK.
7. Try to block a low while standing, then an overhead while crouching.
8. Attack or jump while holding away and allow the opponent to hit you.

**Expected:**

- Grounded pushboxes separate fighters and transfer displacement at edges.
- Airborne fighters can cross over; facing updates after the crossover.
- Mid attacks can be guarded; lows require crouching guard; overheads require
  standing guard.
- Attacking or jumping does not grant a block merely because away is held.
- Block sparks are blue; unblocked hit sparks are yellow/white; impact shake is
  brief and does not permanently move the stage.

## Script M-07 — Four-fighter normal-move pass

**Objective:** Check animation, reach, collision, and move identity for all 24
ground normals.

**Setup:** Training. Toggle hitboxes on. Test each fighter as P1 against a
stationary P2.

**For each fighter and each of LP, MP, HP, LK, MK, HK:**

1. Use the move at point-blank range and record its displayed name.
2. Repeat at the visible tip of its range.
3. Record whether the hitbox appears during the active frames only.
4. Confirm the sprite does not clip into a neighboring animation cel, lose a
   limb, show a detached fragment, or visibly connect while the hitbox misses.
5. Hold the correct guard, then the deliberately incorrect guard.
6. Perform the move once while facing right and once while facing left.

**Expected names:**

| Button | Big Monster | Luchador | Nathan Black | Kemper |
| --- | --- | --- | --- | --- |
| LP | Hammer Jab | Flash Palm | Spotlight Jab | Tattooed Jab |
| MP | Boulder Hook | Masked Elbow | Showstopper Cross | Rib Breaker |
| HP | Colossus Hammer | Skyward Chop | Main Event Uppercut | Kemper Hammer |
| LK | Ankle Crusher | Toe Tap | Stage Kick | Shin Rake |
| MK | Iron Boot | Spinning Kick | Headliner Roundhouse | Redline Boot |
| HK | Earthshaker Kick | Enzuigiri | Blackout Boot | Reckoning Kick |

Record one result row per fighter in the results sheet and file individual
defects for move-specific failures.

## Script M-08 — Big Monster armor and identity

**Objective:** Verify one-hit startup armor is functional and readable.

**Setup:** Training, Big Monster versus Luchador. Use hitbox display.

**Steps:**

1. Start Colossus Hammer and have Luchador hit Monster once during startup.
2. Confirm Monster takes damage but continues the attack.
3. Repeat, landing a second hit during the same startup where timing permits.
4. Confirm the second hit interrupts normally after armor is consumed.
5. Repeat steps 1–3 with Earthshaker Kick.
6. Hold away for roughly one second, then press toward+HP to perform Avalanche
   Lariat; repeat its one-hit armor test.
7. Perform Chain-Line Smash with QCF+MP at near and maximum range.

**Expected:**

- The training panel reports remaining armor during armored startup.
- Armor prevents only the first interruption and never prevents damage.
- Armor does not remain after startup or carry into a different move.
- Monster feels slower and heavier than Luchador, with visibly larger reach.

## Script M-09 — Luchador airborne offense

**Objective:** Confirm every normal and both specials work in the air without
breaking jump motion.

**Steps:**

1. Jump vertically and perform each of LP, MP, HP, LK, MK, and HK on separate
   jumps.
2. Repeat during forward and backward jumps.
3. Perform Cometa Rana with QCF+HK on the ground and during a jump.
4. Perform Sol Dropkick with DP+MK on the ground and during a jump.
5. Attack early and late in the jump arc.
6. Let P2 hit Luchador while airborne, then wait for landing.

**Expected:**

- Every air normal has its own named move and animation.
- Horizontal momentum and gravity continue through airborne attacks.
- No attack freezes Luchador in the air or leaves them floating after hitstun.
- Landing returns to a valid grounded state.

## Script M-10 — Nathan and Kemper secondary presentation

**Objective:** Verify the newly separated prop moves and Nathan's taunt.

**Steps:**

1. As Nathan, perform Mic Check with QCB+MP facing both directions.
2. Confirm the microphone is part of the animation and no duplicate generic
   prop is drawn over it.
3. Press Taunt. Confirm Nathan turns to camera, raises both arms, holds the flex,
   shows the exact text `SIIIIZE`, and returns to idle.
4. During the taunt, attempt to walk and attack.
5. Have P2 hit Nathan during the taunt.
6. As Kemper, perform Black Chain Lash with QCB+MP facing both directions.

**Expected:**

- Mic Check and Black Chain Lash use distinct secondary-special rows.
- Nathan's taunt lasts about 72 frames, has no hitbox or gameplay benefit, and
  locks movement/attacks until completion unless hit.
- Being hit interrupts Nathan normally.
- The chain and microphone remain attached to their intended poses without
  mirrored placement errors.

## Script M-11 — Kemper full-kit and pressure identity

**Objective:** Verify Kemper's complete playable kit reads as a durable,
hard-hitting pressure brawler rather than a slower copy of another fighter.

**Setup:** Training first, then Developer Test Mode against Static, Easy,
Normal, and Hard opponents. Test Kemper as both P1 and P2 where possible.

**Steps:**

1. Perform Tattooed Jab, Rib Breaker, Kemper Hammer, Shin Rake, Redline Boot,
   and Reckoning Kick at point-blank and maximum visible range.
2. Repeat every normal facing left and facing right.
3. Confirm HP behaves as an overhead and LK, MK, and HK behave as lows by
   testing correct and incorrect guards.
4. Walk Kemper from edge to edge, jump forward/backward/vertically, crouch,
   block, take a hit, and recover. Compare his pace with Nathan and Luchador.
5. Perform Black Chain Lash with QCB+MP at close, mid, maximum, and just-outside
   range while facing both directions.
6. Confirm the chain follows the intended hand/arm pose, reaches in the facing
   direction, has no duplicate generic chain drawn over it, and disappears when
   the move ends.
7. Whiff Black Chain Lash, have it blocked, and have Kemper interrupted during
   startup. Confirm each returns to ordinary combat flow.
8. Perform Chokeslam with QCF+HP at close, maximum, and just-outside range.
9. Land Chokeslam on each playable victim and verify throat catch, upright lift,
   upright apex, back-first impact, floor contact, and recovery.
10. Block Chokeslam, interrupt it during startup, and whiff it. Confirm the
    paired victim choreography never begins in these three cases.
11. Put Kemper against the stage edge and repeat both specials toward and away
    from the corner.
12. In Developer Test Mode, select Kemper as the opponent and observe at least
    two minutes each on Easy, Normal, and Hard. Record normal, chain, Chokeslam,
    guarding, jumping, and spacing frequency.
13. Play one complete Local Versus set as Kemper and one against Kemper, swapping
    players between sets.

**Expected:**

- Every normal has the name, animation, reach, guard height, and recovery
  expected by the shared move-data rules.
- Kemper's slower movement and 1150 health create a tougher pressure identity
  without making him feel unresponsive or impossible to escape.
- Black Chain Lash reads as a separate long-reaching secondary special and
  never reuses the Chokeslam animation.
- Chokeslam begins paired choreography only after an unblocked hit and mirrors
  correctly on both sides.
- Kemper never floats, sinks through the floor, loses body parts at cel edges,
  traps either fighter in hitstun, or keeps a chain visible after recovery.
- CPU Kemper can approach and land attacks on all three levels, with clearly
  increasing reaction, defence, pressure, and special use.

Record separate defects for move mechanics, animation alignment, balance feel,
and CPU behavior so one category can be fixed without hiding another.

## Script M-12 — Flatliner and Chokeslam choreography matrix

**Objective:** Verify paired attacker/victim presentation for every playable
victim and both facing directions.

**Setup:** Use Developer Test Mode with a Static opponent. Turn on the compact
command reference if helpful. For each row below, run the move once facing right
and once facing left. Jump over the opponent to reverse sides.

| Attacker | Move | Victims to test |
| --- | --- | --- |
| Nathan Black | Flatliner, QCF+MP | Big Monster, Luchador, Nathan, Kemper |
| Kemper | Chokeslam, QCF+HP | Big Monster, Luchador, Nathan, Kemper |

**For each of the 16 combinations:**

1. Select the attacker with F2/F3 and victim with F4/F5.
2. Stand just inside range and land the move unblocked.
3. Observe the catch, intermediate pose(s), fall/lift, and impact.
4. Repeat from the opposite side.
5. Record clipping, gaps between hand/head/body contact, incorrect rotation,
   feet floating at the catch, body passing through the floor, missing victim,
   wrong facing, or a premature return to ordinary hitstun.

**Expected:**

- The attacker plays four authored poses in order.
- The victim remains visible using their own hit-reaction art.
- Flatliner reads as reach → reverse headlock → backward fall → face-first
  impact.
- Chokeslam reads as throat catch → upright lift → upright apex → back-first
  mat impact.
- Mirroring changes direction without changing sequence order or floor contact.
- The simulation remains a single ordinary strike; there is no second input
  exchange after the hit lands.

Then perform these negative cases for both moves:

1. Have the victim block the active contact.
2. Have the victim interrupt the attacker during startup.
3. Whiff from outside range.

**Expected:** The paired sequence plays only after an unblocked hit. A block,
startup interruption, or whiff uses ordinary combat reactions and never snaps
the victim into the choreography.

## Script M-13 — Stage readability matrix

**Objective:** Check sprite/background contrast, floor contact, and stage-layer
behavior everywhere.

**Setup:** Developer Test Mode, Static opponent. Use F7/F8 to rotate stages.

For each stage, test these pairings:

- Big Monster vs Luchador
- Nathan Black vs Kemper
- Big Monster vs Kemper
- Luchador vs Nathan Black

On every pairing:

1. Stand each fighter at the left edge, center, and right edge.
2. Walk, crouch, jump, block, take a hit, and perform one special each.
3. Observe silhouettes against sky, animated midground, floor, HUD, hit sparks,
   and the developer command panel.
4. Confirm the floor does not move and the midground cycles without flashing or
   showing seams.

**Expected:**

- Fighters remain readable without blending into the background.
- Feet meet the fighting surface consistently.
- The stage uses a static sky, animated midground, and fighting-floor layer.
- The compact command panel remains legible without pausing gameplay.
- PPW is the only active wrestling venue.

Rate contrast for every tested pairing from 1–5, where 1 is unreadable and 5 is
immediately clear. Any score below 3 is a failure requiring a screenshot.

## Script M-14 — Exhibition CPU difficulty

**Objective:** Confirm Easy, Normal, and Hard change behavior without changing
fighter stats.

**Setup:** Use the same P1/CPU pairing for all three levels. Play at least one
complete first-to-two set per level.

**Steps:**

1. On Easy, observe approach speed, time before attacking, guard frequency,
   jumping, and special use.
2. Repeat on Normal and Hard with the same matchup.
3. Use overheads, lows, jumps, retreats, and repeated pressure on every level.
4. Pause and resume during each set.
5. At match-over, rematch once and confirm the difficulty is preserved.
6. Return to character select and start a different CPU fighter.

**Expected:**

- All levels approach, attack, and can eventually land a hit.
- Normal reacts sooner and guards/attacks more reliably than Easy.
- Hard reacts sooner and uses stronger defence, spacing, and specials more often
  than Normal.
- Difficulty changes behavior only; health and character frame data do not
  change.
- The CPU label and difficulty are correct on the HUD.

## Script M-15 — Round, match, pause, and navigation flow

**Objective:** Verify a complete player-facing match lifecycle.

**Steps:**

1. Start Local Versus and let the intro complete without input.
2. Play until one fighter wins a round by KO.
3. Confirm the next round starts with restored health and positions.
4. Let a round reach time-up and confirm the fighter with the larger remaining
   health proportion wins, accounting for different maximum health.
5. Finish the first-to-two set.
6. At match-over, test rematch.
7. Finish another set and test return to character select.
8. Start another match, pause, then test Restart Match.
9. Pause again and test Title Screen.

**Expected:**

- Intro, FIGHT, KO/TIME UP, round wins, and match winner are readable.
- Match-over inputs do not trigger ordinary attacks.
- Rematch keeps fighters, stage-mode behavior, and Exhibition difficulty where
  applicable, while resetting round state.
- Restart, character select, and title routes reach the intended destination.

## Script M-16 — Hidden Developer Test Mode

**Objective:** Verify every developer-only function and confirm it does not
pause or leak into normal play.

**Setup:** Close the ordinary build. Launch:

```powershell
& .\build\IndieFighter-Offline-Playtest.exe -- --dev-test
```

**Steps:**

1. Confirm combat opens directly without title or character select.
2. Wait at least two minutes and confirm the timer remains `--`.
3. Press F1 twice and confirm only the developer status panel toggles.
4. Press F2/F3 through the entire P1 roster in both directions.
5. Press F4/F5 through the entire opponent roster in both directions.
6. During an attack, swap the attacker; during hitstun, swap the victim.
7. Press F6 through Static, Easy, Normal, Hard, and back to Static.
8. On Static, wait 30 seconds and confirm the opponent produces no movement,
   guard, jump, or attack input.
9. On every CPU level, wait until the opponent approaches and attacks.
10. Press F7/F8 through every active stage in both directions.
11. Press F9 to display commands, then keep moving and attacking.
12. Press F10 and confirm the panel changes between P1 and opponent commands.
13. Repeatedly reduce each fighter's health through zero at least three times.
14. Pause and resume while the command panel is visible.
15. Exit to title and confirm the developer overlay disappears.

**Expected:**

- All changes occur immediately without scene reload, freeze, or invalid state.
- A swapped fighter appears at the same horizontal location, neutral, with full
  health and the correct sprite/name/moves.
- Static is completely neutral; Easy/Normal/Hard use their normal CPU profiles.
- Stage art and stage name change together.
- The compact command reference never disables simulation or fight input.
- Damage crossing zero wraps into a fresh bar with overflow preserved; it never
  triggers KO, round-over, or match-over.
- Normal title/menu flow contains no developer entry or F-key hints.

## Script M-17 — Stability soak

**Objective:** Detect state corruption, input sticking, memory symptoms, or
presentation failures that appear only after repeated transitions.

**Steps:**

1. Run Developer Test Mode for 20 minutes.
2. Every minute, change one fighter, CPU mode, or stage.
3. Keep the command reference visible for five continuous minutes while fighting.
4. Wrap each health bar at least ten times.
5. Pause/resume ten times.
6. Return to title and complete one Exhibition set and one Training session.

**Expected:**

- No crash, hang, accumulating slowdown, missing sprite, stuck input, invalid
  health value, frozen CPU, permanent camera offset, or incorrect stage appears.
- Ordinary modes behave normally after leaving the developer sandbox.

## 5. Release acceptance gate

The manual pass is acceptable only when:

- Scripts M-01 through M-17 have a recorded status.
- No S1 or S2 defect remains open.
- All 24 ground normals have been exercised.
- All eight current playable-fighter specials have been exercised facing both
  directions.
- All 16 Flatliner/Chokeslam victim-and-facing combinations pass or have filed
  defects.
- Every active stage has a recorded contrast rating for the four required
  pairings.
- Easy, Normal, and Hard each complete at least one set.
- Developer Static, live switching, health wrapping, and non-modal commands pass.
- The tester records an overall recommendation: **Accept**, **Accept with known
  issues**, or **Reject**.

Use `MANUAL_PLAYTEST_RESULTS.md` beside this document to record the run.
