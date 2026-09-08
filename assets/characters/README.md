# Placeholder character sprite strips

The original roster PNGs are four-frame, 256×96 idle strips laid out as four
64×96 cells. Big Monster and Luchador additionally have 256×768 prototype
atlases with eight rows in this order: idle, walk, jump, crouch, block, hit,
normal attack, and special attack.
Source concepts were created with Codex's built-in image generation on
2026-09-08, then processed by `tools/prepare_sprite_strip.gd` to:

- crop and fit every generated cel independently;
- use nearest-neighbor scaling;
- replace partial alpha with binary transparency; and
- enforce no more than 15 opaque colors per strip, with no pure black.

`tools/prepare_character_animation_atlas.gd` builds each prototype atlas from
the existing idle strip plus seven generated sources, then quantizes the whole
atlas together. This is important: all 32 runtime cels for one fighter share a
single 15-colour palette rather than independently satisfying the limit.

These are generated placeholder assets, not final production sprites. Replace
them non-destructively when authored animation sheets are available, preserving
the frame-cell contract or updating the renderer and this documentation.

The shared generation brief requested an original early-1990s arcade-style
four-frame full-body idle strip, a consistent baseline and costume, transparent
separation, hard block shading, crisp pixel clusters, no pure-black outlines,
and no text or watermark. Archetype-specific subject descriptions came from
`data/characters/README.md`. The rival-antagonist art deliberately uses no real
nationality, flag, insignia, or political symbol.

The 2026-09-08 vertical-slice prompt set used each fighter's existing idle
strip as an identity reference and requested separate four-cel walk, jump,
crouch, block, hit-reaction, normal-strike, and signature-strike sequences.
Every prompt required the same costume, colours, proportions, facing direction,
transparent background, complete anatomy, consistent baseline, and no text,
scenery, opponent, or grapple pose. The Luchador signature source received one
targeted regeneration to remove detached-limb artifacts before atlas import.
