# Placeholder character sprite strips

The original archetype PNGs are four-frame, 256×96 idle strips laid out as four
64×96 cells. Big Monster and Luchador now use 768×1872 `*_stable_atlas.png`
runtime atlases (192×144 cells) with 13 rows in this order: idle, walk, jump, crouch, block, hit,
Light Punch, Medium Punch, Heavy Punch, Light Kick, Medium Kick, Heavy Kick,
and signature attack. Kemper uses a 640×1568 atlas with a fourteenth row for
Black Chain Lash. Nathan Black uses a 640×1680 atlas: row 13 preserves Mic
Check and row 14 holds his dedicated taunt. Earlier 256×768 and 256×864 atlases remain as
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

The legacy 64×96 Big Monster and Luchador sheets were post-processed with
`tools/repair_wrapped_attack_cels.py`. This is now superseded: folding overflow
back into a small cell and deleting disconnected components did not reliably
preserve anatomy, and the earlier per-pose fitting made wide attacks shrink.

The 2026-09-20 repair uses `tools/build_stable_strike_atlases.py` and the intact
original strips in `strike_sources/`. It separates complete figures before
packing (including figures whose horizontal extents overlap), uses one scale
per sequence, retains airborne offsets, and fails rather than shrinking or
clipping a pose that exceeds its cell. Non-attack cels retain their original
pixels and world-space placement. Character-select portraits crop out the new
padding. See `strike_sources/README.md` for provenance and rebuild commands.
Regression checks now cover cell-edge clearance and upright attack scale;
they no longer demand deletion of disconnected pixels to satisfy a test.

The 2026-09-09 Nathan Black/Kemper expansion was explicitly requested by the
user after the two-fighter milestone. Their approved 384×224 pose sheets are
preserved as source art. `tools/build_reference_character_runtime_atlas.py`
now packs those poses into 160×112 cells for Nathan and Kemper, retaining substantially
more source pixels while matching the roughly 95-pixel standing height of the
Big Monster and Luchador. The wider presentation cells do not alter simulation
positions, hurtboxes, hitboxes, or deterministic state. The tool quantizes each
fighter to one 15-colour palette. One scale factor, derived from each fighter's
standing reference pose, is applied to every base, strike, signature, secondary,
and taunt cel; the wider frame preserves extended limbs and weapons instead of
shrinking individual animations to fit. Nathan Black uses the magenta-gear sheet,
the authored reverse-STO Flatliner strip, and the microphone pose sheet. Kemper
uses the tattooed red-gear sheet and the authored
Chokeslam strip. The black-chain strip is preserved as runtime row 13 and is
bound separately to Black Chain Lash (quarter-circle back plus Medium Punch).
Nathan's Flatliner uses `nathan_black_flatliner_cps1_atlas.png`: four attacker
poses for the reach, reverse headlock, backward fall, and impact. The defender's
own hit-reaction art is paired by `scripts/rendering/nathan_flatliner_presentation.gd`.
The existing microphone animation is preserved separately as runtime row 13
and bound to Mic Check (quarter-circle back plus Medium Punch).

Nathan's taunt uses `nathan_black_taunt_cps1_atlas.png`: he turns to camera,
raises both arms, holds a front double-biceps pose, and relaxes. During the
middle 48 frames, `nathan_black_siiize_bubble.png` appears overhead with the
exact pixel-lettered text “SIIIIZE”. The taunt is bound to T for player 1, P
for player 2, and View/Back on each player's controller. It is a deterministic
72-frame state with no hitbox and no simulation effect beyond temporarily
locking Nathan in place.

Kemper's Chokeslam uses `kemper_chokeslam_cps1_atlas.png`: four authored
attacker poses (throat catch, lift, upright apex, and impact) are fitted into
the runtime atlas special row. The defender remains upright beneath Kemper's
gripping hand during the catch and lift, then turns a quarter rotation and lands
flat on their back at impact. `scripts/rendering/kemper_chokeslam_presentation.gd`
keeps the defender's own hit-reaction sprite visible and choreographs it around
Kemper after the signature hit connects. This is deliberately rendering-only:
the deterministic simulation still resolves the move through its existing
integer frame data, with no animation callback or native-physics dependency.
The limited reference poses are deliberately reused across some normal rows,
so these are functional playtest atlases rather than final bespoke animation.

The 2026-09-21 overnight QA pass also replaced the reference importer's equal
quarter cuts with complete-figure extraction. Intact fists/boots had crossed
those cuts in the preserved CPS-1 sheets. Every opaque source pixel is retained
once, including small disconnected details assigned to their nearest figure.
The wider 160px cells preserve the existing uniform scale. `--check` verifies
exact regeneration without rewriting assets; `tools/test_sprite_importers.py`
covers cross-boundary fists, pixel preservation, scale and overflow rejection.
Paired effects now keep victims at full scale and calculate floor contact from
their opaque silhouette rather than padded cell dimensions.
