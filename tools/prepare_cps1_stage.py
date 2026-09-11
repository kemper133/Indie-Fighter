#!/usr/bin/env python3
"""Prepare one 384x224 CPS-1-style stage and the runtime layer contract."""

from __future__ import annotations

import argparse
from pathlib import Path

from PIL import Image


RAW_SIZE = (384, 224)
PALETTE_LIMIT = 128
PAR_X = 7
PAR_Y = 9


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("source", type=Path)
    parser.add_argument("destination", type=Path)
    args = parser.parse_args()

    source = Image.open(args.source).convert("RGB")
    raw = source.resize(RAW_SIZE, Image.Resampling.NEAREST)
    raw = raw.quantize(
        colors=PALETTE_LIMIT,
        method=Image.Quantize.MEDIANCUT,
        dither=Image.Dither.NONE,
    ).convert("RGB")

    args.destination.mkdir(parents=True, exist_ok=True)
    stage_path = args.destination / "stage.png"
    preview_path = args.destination / "preview_4x3.png"
    sky_path = args.destination / "sky.png"
    midground_path = args.destination / "midground.png"
    floor_path = args.destination / "floor.png"

    raw.save(stage_path, optimize=False)
    raw.resize(
        (RAW_SIZE[0] * PAR_X, RAW_SIZE[1] * PAR_Y),
        Image.Resampling.NEAREST,
    ).save(preview_path, optimize=False)

    sky = raw.crop((0, 0, 384, 128))
    midground_frame = raw.crop((0, 96, 384, 168))
    floor = raw.crop((0, 160, 384, 224))
    midground = Image.new("RGB", (384 * 4, 72))
    for frame in range(4):
        midground.paste(midground_frame, (frame * 384, 0))

    sky.save(sky_path, optimize=False)
    midground.save(midground_path, optimize=False)
    floor.save(floor_path, optimize=False)

    reconstructed = Image.new("RGB", RAW_SIZE)
    reconstructed.paste(sky, (0, 0))
    reconstructed.paste(midground_frame, (0, 96))
    reconstructed.paste(floor, (0, 160))
    if list(reconstructed.getdata()) != list(raw.getdata()):
        raise RuntimeError("Runtime layers do not reconstruct the prepared stage")

    colors = len(set(raw.getdata()))
    print(f"stage={stage_path} size={raw.size} colors={colors}")
    print(f"preview={preview_path} size={(RAW_SIZE[0] * PAR_X, RAW_SIZE[1] * PAR_Y)}")
    print(f"sky={sky_path} size={sky.size}")
    print(f"midground={midground_path} size={midground.size}")
    print(f"floor={floor_path} size={floor.size}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
