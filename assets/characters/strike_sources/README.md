# Intact strike sources

These original four-pose generated strips are retained for reproducible import,
not loaded by the game. `.gdignore` excludes this directory from Godot.

Run `python tools/build_stable_strike_atlases.py` from the repository root.
Use `--check` for a non-writing byte-for-byte regeneration check, and optionally
`--preview outputs/sprite-repair` for review sheets and scaling measurements.
Requires Pillow.

The importer separates the four complete connected source figures even where
their horizontal extents overlap. It rejects any unexpected extra component
instead of removing it. It calibrates one scale per source sequence to a 95px
upright reference (frame 0, except Luchador's dropkick uses frame 1), retains
the source ground line/airborne offsets, and packs into 192x144 cells. It fails
if a figure does not fit. The existing per-character 15-colour palette is reused.
Idle through hit-reaction artwork is copied without resizing from the legacy
atlas. Runtime drawing stays 1:1; no gameplay state or hitboxes change.

Original generation IDs (prefix of the original `exec-*.png` filename):

| Move | Big Monster | Luchador |
| --- | --- | --- |
| LP | b20f7e1e | b6de252d |
| MP | 45e7b72f | 746364d1 |
| HP | 01684f98 | 609d99ac |
| LK | acd2477e | a7ee0ef3 |
| MK | 5faf95fa | b65fbeed |
| HK | 0ffacd9a | 172921ff |
| Special | 4e3d3398 | 1e640ade |

The old `prepare_character_animation_atlas.gd`, `expand_attack_animation_atlas.gd`
and `repair_wrapped_attack_cels.py` are legacy tools, not the rebuild path for
these two runtime atlases. Their per-pose fitting/component deletion can
reintroduce the shrinkage or missing-limb defects.
