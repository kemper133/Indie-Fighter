# Warehouse Ring placeholder stage

The stage follows the three-layer contract in `CLAUDE.md`:

1. `sky.png` — static 384×128 warehouse roof and banded dusk windows;
2. `midground.png` — four 384×72 cheering-crowd/rope frames; and
3. `floor.png` — static 384×64 ring canvas and apron.

Source concepts were created with Codex's built-in image generation on
2026-09-08 using an original early-1990s arcade pixel-art warehouse-wrestling
brief. `tools/prepare_stage_layer.gd` normalizes the generated sources using
nearest-neighbor resizing and binary alpha. These are replaceable development
assets with no logos, brands, flags, or readable text.
