# Strike sprite repair — 2026-09-20

Status: implemented and automated checks passed; user visual acceptance pending.
Existing workbook notes and manual results were not changed by this repair.

## Findings and changes

- **Shrinking:** the legacy importer fitted every pose independently into a
  64×96 cell. Extended strikes became shorter to fit the cell width. The new
  builder uses one calibrated scale across all four poses in each source strip.
- **Missing limb ends:** source figures crossed old crop boundaries (sometimes
  their horizontal extents overlap despite being separate figures). Subsequent
  fragment cleanup could delete real anatomy. The new builder isolates each
  complete source figure, rejects unexpected extra components, and never runs
  largest-component deletion on downsampled sprites.
- Big Monster/Luchador now use 192×144 cells, with 56 rebuilt strike cels.
  All six non-attack rows retain their original pixels and foot placement.
  Portraits retain their former framing. Nathan/Kemper's existing wider atlases
  are unchanged by this repair. No hitboxes, frame data, or simulation state changed.
- Source strips are preserved in `assets/characters/strike_sources/`, excluded
  from Godot import/export. Rebuild with `tools/build_stable_strike_atlases.py`.

## Evidence

- **85/85 Godot headless gameplay/session checks passed**, including the new
  upright-strike scale assertion and attack-cel top/side clearance guards.
  Log: `.godot/release-test.log`.
- Builder `--check`: both runtime atlases exactly reproduce from saved sources.
  All 56 packed poses match their complete resized source pixels; no packing crop.
- All four playable runtime textures match the PNG alpha and visible RGB pixels
  after Godot import. Log: `.godot/sprite-repair-textures.log`.
- Architecture lint passed; all tracked runtime character PNGs plus the two new
  atlases passed palette lint. Four playable fighters each use 15 opaque colours.
- Reviewed complete strike contact sheets:
  `outputs/sprite-repair/big_monster_strike_review.png` and
  `outputs/sprite-repair/luchador_strike_review.png`.
- Windows release export and headless launch smoke passed. The release template
  disallows command-line scene overrides, so the full regression scene ran in
  the project engine, not inside the exported executable.
- Fresh executable: `build/IndieFighter-Offline-Playtest.exe`, 116,017,456 bytes.
  SHA-256: `01D5668C79A3508F22AFEF7CA7A7234A072B87EC6A36D95EFC788397F371DBE7`.

## User retest

Close any older running copy and launch the freshly rebuilt executable. In
Training or DEV TEST, try all six normals plus the signature move for Big
Monster and Luchador, facing both directions. Look for constant body scale
through wind-up/extension/recovery, complete fists/boots, and sensible airborne
height. Overhead reaches, crouches, and horizontal dropkicks naturally change
silhouette height; they should not resize the entire figure to fit a cell.
Also check portraits and ordinary movement, and each fighter as the victim of
Nathan's Flatliner and Kemper's Chokeslam. Record any remaining visual defects
with fighter, move, facing direction, and preferably a screenshot.
