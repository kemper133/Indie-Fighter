# Placeholder character sprite strips

The original archetype PNGs are four-frame, 256×96 idle strips laid out as four
64×96 cells. Big Monster and Luchador additionally have 256×1248 playtest
atlases with 13 rows in this order: idle, walk, jump, crouch, block, hit,
Light Punch, Medium Punch, Heavy Punch, Light Kick, Medium Kick, Heavy Kick,
and special attack. Their earlier 256×768 and 256×864 atlases remain as
non-runtime source history.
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
scenery, opponent, or paired-character pose. The Luchador signature source received one
targeted regeneration to remove detached-limb artifacts before atlas import.

The 2026-09-09 controller-playtest repair was completed by Codex after the user
reported that Xbox A/B/X/Y all appeared to perform the same kick and that the
Luchador lost part of a leg during it. The input bindings were already distinct;
the renderer had routed every normal to one shared row. Codex generated separate
punch and kick sources, regenerated the Luchador's damaged kick and special
cels with complete connected legs and boots, and built new nine-row atlases with
`tools/expand_attack_animation_atlas.gd`. The runtime now routes punch buttons
to row 6, kick buttons to row 7, and specials to row 8. The complete atlas is
again quantized to one 15-colour palette per fighter.

The first import of those sources incorrectly assumed each generated pose sat
inside an exact quarter of the wide image. The user's visual review correctly
identified that extended poses crossed those mathematical cuts, leaving limbs
or torsos outside the runtime cel. The corrected importer finds the widest
transparent gutter near each boundary, removes isolated generation speckles
from its crop calculation, and fits the complete pose. The 0.3.2 runtime sheets
were rebuilt with that corrected extraction; every attack cel now contains a
whole pose.

The 2026-09-09 version 0.4.0 animation-identity pass used the corrected importer
to expand each runtime sheet to six distinct normal rows. The existing clean
light-punch and light-kick strips remain; Codex's built-in image generation made
four additional profile-specific sources per fighter: Masked Elbow, Skyward
Chop, Spinning Kick, and Enzuigiri for Luchador; Boulder Hook, Colossus Hammer,
Iron Boot, and Earthshaker Kick for Big Monster. Prompts used the current atlas
as an identity/style reference and required four separated, complete full-body
poses, transparent gutters, connected anatomy, and no opponent.
The resulting 52 cels are quantized together to one 15-colour palette per
fighter. Runtime row choice is presentation-only and does not affect combat.

The 2026-09-09 Nathan Black/Kemper expansion was explicitly requested by the
user after the two-fighter milestone. Their approved 384×224 pose sheets are
preserved as source art. `tools/build_reference_character_runtime_atlas.py`
fits those poses into the same 256×1248 runtime contract and quantizes each
fighter to one 15-colour palette. Nathan Black uses the magenta-gear sheet and
microphone pose sheet; Kemper uses the tattooed red-gear and chain pose sheets.
Those special rows are temporary visual placeholders: Nathan's final signature
is the Flatliner and Kemper's is the Chokeslam, both requiring new paired
attacker/victim sequences.
The limited reference poses are deliberately reused across some normal rows,
so these are functional playtest atlases rather than final bespoke animation.
