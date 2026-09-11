# PPW Pursuit Pro Wrestling stage

This playable stage is based on the supplied PPW training-facility references:
the central yellow-rope ring, black drapes and signage, industrial roof,
merchandise walls, entrance curtain, ladder, belts, flight cases, and open
mat-covered training floor.

The production background is authored at the CPS-1-style 384x224 internal
raster and intended for 4:3 display with a 7:9 pixel aspect ratio. The runtime
files follow the project stage contract:

- `sky.png` — static 384x128 roof and rear-wall layer;
- `midground.png` — four 384x72 ring-and-equipment frames; and
- `floor.png` — static 384x64 fighting surface.

`stage.png` is the reconstructed raw background. `preview_4x3.png` applies the
non-square-pixel correction for visual review. The current four midground
frames are identical, leaving the stage animation-ready without introducing
motion not present in the references.

PPW replaces Warehouse Ring in `StageLibrary.ALL_IDS`, making PPW the one active
wrestling-themed location while preserving the three non-wrestling stages and
the user's requested varied arcade-fighter rotation.
