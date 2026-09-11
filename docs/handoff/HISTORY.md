# Implementation History

This is optional background for archaeology and handoffs. For current state and
next work, read `../../HANDOFF.md`. Git history is authoritative when exact
patch-level detail is needed.

## Foundation and deterministic combat

- Claude Cowork created the Godot project and Phase 0–3 foundation through
  commit `e2c590c`.
- Codex corrected Q16.16 rendering, separated hardware capture from deterministic
  input advancement, replaced the broken script-mode test entry point, and
  added snapshot/restore/resimulation coverage.
- Collision work added state-specific hurtboxes, deterministic pushbox
  separation, stage-edge transfer, and correct airborne hitstun recovery.
- Guard metadata introduced MID, LOW, and OVERHEAD rules. Input history then
  added deterministic press edges and charge-motion recognition.
- Character, round, stage, training-mode, and armor fields advanced the snapshot
  schema in deliberate steps. The current schema is version 6.

## Roster, menus, and rounds

- Ten wrestling archetype records were added as programmer data, initially with
  Big Monster versus Luchador as the playable matchup.
- Character select, named health UI, two specials per character, first-to-two
  rounds, timer judging, win markers, announcements, and match navigation were
  added without coupling presentation back into simulation.
- Training mode added deterministic quick reset plus presentation-only input,
  state, frame-data, and hitbox overlays.
- The title/options/pause shell added keyboard and controller menu actions. A
  later usability pass replaced fighting-game abbreviations in player-facing
  menu instructions and made the two-player READY requirement explicit.

## Combat direction and stage variety

- The user explicitly chose strike-first combat and rejected a grapple system.
  Grab-looking animations and character weapons are atomic hitbox attacks only.
- The original Warehouse Ring was joined by Neon Backstreet, bright Azure Ruins,
  and colourful daytime Sunlit Harbor. Random stage choice is seeded once per
  session and stored as deterministic match data.
- PPW Pursuit Pro Wrestling later replaced Warehouse Ring in the active rotation,
  keeping exactly one active wrestling venue.

## Art and animation

- The first art pass created 15-colour four-frame idle strips for all ten
  archetypes and a read-only sprite-library mapping.
- Big Monster and Luchador received state and attack atlases. Controller feedback
  exposed a shared attack-row routing bug and incomplete limb crops.
- Attack routing was separated by button family, then by all six normal buttons.
  Transparent-gutter detection replaced equal-width slicing so extended limbs
  cannot be cut at arbitrary quarter boundaries. Automated coverage rejects
  visibly incomplete attack cels.
- The current Big Monster and Luchador atlases contain 13 rows and 52 cels:
  idle, walk, jump, crouch, block, hit, six normals, and special.

## Nathan Black, Kemper, and PPW

The user explicitly expanded the playable roster beyond the completed
two-fighter milestone. Codex mapped the approved magenta microphone sheets to
Nathan Black and the tattooed red chain sheets to Kemper. Both received profiles,
six named normals, two deterministic specials, full 13-row runtime atlases, and
2×2 selector slots. `tools/build_reference_character_runtime_atlas.py` makes
the conversion reproducible. Their weapon moves use normal hitboxes and add no
grapple or weapon subsystem.

The PPW assets were normalized into the standard layered stage format and made
the sole active wrestling background. Character IDs were appended, no serialized
field changed, and schema version 6 remained compatible.

## Test-count milestones

The gameplay/session suite grew from 14 checks at the first Codex handoff to 66
after Nathan Black and Kemper. Notable coverage includes replay hashes, motion
inputs, guard height, character selection, round lifecycle, training reset,
armor, Xbox face-button routing, per-normal animation selection, complete-pose
image coverage, four-fighter roster profiles, and active-stage policy.
