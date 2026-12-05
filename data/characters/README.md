# Character Roster

The first ten non-canonical archetypes were supplied by the user during the 2026-09-08
Claude Cowork → Codex handoff. Their current implementation lives in
`scripts/simulation/combat/character_roster.gd` and deliberately uses coarse
programmer tuning until bespoke moves, sprites, and match mechanics exist.

The supplied reference image is visual direction only. It contains a complete
CRT-framed lineup rather than import-ready sprite sheets and has not been copied
into game assets or treated as compliant with the 15-color-per-character rule.

| Archetype | Intended identity | Current placeholder emphasis | Deferred mechanics |
|---|---|---|---|
| Big Monster | Enormous wrestler with overwhelming strength and a manager who often speaks for them | Highest health and body size; slow walk/jump and deliberately heavier attacks | Armor/poise and manager presentation |
| Cowardly Heel | Boastful villain who avoids fair confrontation | Fast, fragile, quick-starting attacks | Cheating, interference, and intentional disqualification |
| Luchador | Masked Mexican-tradition aerial and rapid-movement specialist | Fastest/highest jump, small body, quick attacks, and access to normals/specials while airborne | Further bespoke aerial maneuvers and culturally informed mask/art design |
| Pure Babyface | Rule-following traditional hero powered by perseverance and audience support | Durable all-rounder | Comeback and crowd-support systems |
| Foreign Menace | Antagonistic outsider claiming superiority over the host country | Tough, strong generalist | Must remain fictional and avoid attaching hostility to a real ethnicity or nationality |
| Wealthy Aristocrat | Upper-class villain who uses wealth to demean and insulate themselves | Lower health with moderate reach | Bodyguards and bribery systems |
| Supernatural Entity | Mystical/horror presence using intimidation and apparent unnatural powers | High health, slow movement, low gravity | Psychological and supernatural presentation mechanics |
| Anti-Hero | Authority-rejecting rule-breaker fighting for personal interests | Fast, damaging pressure profile | Crowd-reaction and narrative alignment systems |
| Technical Purist | Precision combat specialist with realistic footwork and disciplined striking | Precise, quick-starting strike baseline | Counter-strikes and advanced footwork |
| Cult Leader | Manipulator backed by devoted followers and cryptic psychological tactics | Longest reach with measured speed | Followers, interference, and pre-match psychological systems |

Nathan Black and Kemper were added by direct user request on 2026-09-09. Nathan
uses the approved magenta-gear reference and microphone poses; Kemper uses the
approved tattooed red-gear reference and chain poses.

## Signature commands

Notation is facing-relative: QCF is down, down-forward, forward; QCB is down,
down-back, back; DP is forward, down, down-forward. Charge commands require a
45-frame hold and allow up to 10 transition frames before completion.

| Archetype | Command | Signature | Placeholder gameplay expression |
|---|---|---|---|
| Big Monster | charge back → forward + HP | Avalanche Lariat | Slow, enormous, highest-damage advancing-range strike |
| Cowardly Heel | QCB + LK | Getaway Cheap Shot | Extremely fast low poke with large defensive pushback |
| Luchador | QCF + HK | Cometa Rana | Fast, long-active overhead aerial-style attack |
| Pure Babyface | DP + HP | Crowd-Riser Uppercut | Dependable vertical comeback strike |
| Foreign Menace | charge down → up + HP | Hostile Takeover | Durable, high-damage vertical power attack without a real-world national identity |
| Wealthy Aristocrat | QCB + HP | Golden Cane | Long-reaching overhead weapon-style strike |
| Supernatural Entity | QCF + HP | Grave Mist | Slow, lingering, exceptionally long-range pressure |
| Anti-Hero | DP + HK | Rebel Driver | Aggressive high-damage overhead reversal |
| Technical Purist | QCF + LP | Shoot Sweep | Fast low strike with unusually long hitstun |
| Cult Leader | QCB + MP | Mesmerizing Reach | Slow, lingering attack with the roster's longest reach |
| Nathan Black | QCF + MP | Flatliner | Blockable single-command finishing move; full impact sequence plays automatically on hit |
| Kemper | QCF + HP | Chokeslam | Blockable single-command power finish; full lift-and-slam sequence plays automatically on hit |

## Secondary special commands

| Archetype | Command | Special | Placeholder gameplay expression |
|---|---|---|---|
| Big Monster | QCF + MP | Chain-Line Smash | Heavy long-range chain strike |
| Cowardly Heel | QCF + MP | Loaded Glove | Fast concealed-weapon punch |
| Luchador | DP + MK | Sol Dropkick | Bright, rising overhead kick |
| Pure Babyface | QCF + MP | Justice Rush | Dependable forward pressure strike |
| Foreign Menace | QCB + MP | Iron Standard | Fictional staff swing with broad reach |
| Wealthy Aristocrat | QCF + MK | Dividend Sweep | Quick low complement to Golden Cane |
| Supernatural Entity | QCB + MP | Grave Lantern | Slow occult-lantern pressure strike |
| Anti-Hero | QCF + HP | Steel Chair | Slow, damaging overhead weapon strike |
| Technical Purist | DP + MP | Counter Elbow | Fast precision counter-strike |
| Cult Leader | QCF + HP | Ceremonial Staff | Longest-reaching weapon strike |
| Nathan Black | QCB + MP | Mic Check | Microphone-assisted mid strike with its own animation row |
| Kemper | QCB + MP | Black Chain Lash | Long-reaching chain strike with its own animation row |

The names are archetype labels, not final character names. Preserve that
distinction in menus, code comments, and future art briefs until the user defines
the actual roster identities.

Four profiles are available from the local character-select screen: Big
Monster, Luchador, Nathan Black, and Kemper. Big Monster and Luchador are the
initial P1/P2 cursor positions, not forced match choices. The other eight
archetype records remain data-only placeholders.

The first training-mode balance pass reduced the original stacked raw-stat gap:
Big Monster now has 1250 health versus Luchador's 1000. Monster still has a
clear durability, damage, reach, and body-size advantage, but Luchador walks
twice as fast, starts normals sooner, jumps higher, and may initiate attacks
while airborne. The subsequent playtest-kit pass replaced both fighters'
percentage-scaled shared normals with the independently authored tables below.
The current values are a reproducible prototype baseline, not a claim of final
competitive balance.

## Playtest normal attacks

| Button | Big Monster | Luchador ground | Luchador air | Nathan Black | Kemper |
|---|---|---|---|---|---|
| LP | Hammer Jab | Flash Palm | Flying Palm | Spotlight Jab | Tattooed Jab |
| MP | Boulder Hook | Masked Elbow | Diving Elbow | Showstopper Cross | Rib Breaker |
| HP | Colossus Hammer (armor) | Skyward Chop | Meteor Chop | Main Event Uppercut | Kemper Hammer |
| LK | Ankle Crusher | Toe Tap | Quick Knee | Stage Kick | Shin Rake |
| MK | Iron Boot | Spinning Kick | Crossbody Kick | Headliner Roundhouse | Redline Boot |
| HK | Earthshaker Kick (armor) | Enzuigiri | Skywheel Kick | Blackout Boot | Reckoning Kick |

Avalanche Lariat also has one hit of startup armor. Armor still takes damage
but consumes one hit without interrupting the attack; after it is consumed, or
after startup ends, ordinary hitstun applies. Air attacks retain fixed-point
jump momentum and gravity and use the standard attack/hitbox pipeline.

These specials are expressed through the current hitbox/state system. Seven of
the twenty specials have visible placeholder weapon/prop tells in combat. The
game's combat vocabulary is strike-based, using deterministic
startup/active/recovery and hitbox rules.

Character-associated weapons are valid special-move concepts under that same
rule. Golden Cane, Loaded Glove, Chain-Line Smash, Iron Standard, Grave Lantern,
Steel Chair, and Ceremonial Staff now establish that vocabulary.
Weapons must remain deterministic attacks, not inventory or physics systems.
Armor, attacker movement, projectiles, followers, managers, interference,
bribery, crowd reactions, and disqualification remain deferred.

Flatliner and Chokeslam use one initiating command. During startup they can be
interrupted, and their active contact can be blocked under the same rules as an
ordinary attack. On a successful unblocked hit, the attacker and victim play the
authored move sequence automatically; the defender is never asked for a second
input exchange. The current frame data provides the blockable contact, damage,
and recovery behavior. Authored four-pose attacker strips and rendering-only
victim choreography now provide the paired playback without feeding presentation
state back into deterministic combat.
