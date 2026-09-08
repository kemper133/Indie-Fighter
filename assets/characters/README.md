# Placeholder character sprite strips

Each PNG is a four-frame, 256×96 idle strip laid out as four 64×96 cells.
Source concepts were created with Codex's built-in image generation on
2026-09-08, then processed by `tools/prepare_sprite_strip.gd` to:

- crop and fit every generated cel independently;
- use nearest-neighbor scaling;
- replace partial alpha with binary transparency; and
- enforce no more than 15 opaque colors per strip, with no pure black.

These are generated placeholder assets, not final production sprites. Replace
them non-destructively when authored animation sheets are available, preserving
the frame-cell contract or updating the renderer and this documentation.

The shared generation brief requested an original early-1990s arcade-style
four-frame full-body idle strip, a consistent baseline and costume, transparent
separation, hard block shading, crisp pixel clusters, no pure-black outlines,
and no text or watermark. Archetype-specific subject descriptions came from
`data/characters/README.md`. The rival-antagonist art deliberately uses no real
nationality, flag, insignia, or political symbol.
