#!/usr/bin/env python3
"""Build a 13-row runtime atlas from the approved 4x2 and special pose sheets."""

from __future__ import annotations

import argparse
from pathlib import Path

from PIL import Image


FRAME_SIZE = (64, 96)
FRAME_COUNT = 4
ANIMATION_COUNT = 13
PALETTE_LIMIT = 15


def _pixels(image: Image.Image):
    """Use Pillow's current flat-pixel API while retaining older compatibility."""
    if hasattr(image, "get_flattened_data"):
        return image.get_flattened_data()
    return image.getdata()


def _cell(sheet: Image.Image, column: int, row: int, columns: int, rows: int) -> Image.Image:
    width = sheet.width // columns
    height = sheet.height // rows
    cel = sheet.crop((column * width, row * height, (column + 1) * width, (row + 1) * height))
    bounds = cel.getbbox()
    if bounds is None:
        raise ValueError(f"Empty source cel at column {column}, row {row}")
    return cel.crop(bounds)


def _fit(cel: Image.Image) -> Image.Image:
    scale = min(FRAME_SIZE[0] / cel.width, FRAME_SIZE[1] / cel.height)
    size = (max(1, round(cel.width * scale)), max(1, round(cel.height * scale)))
    resized = cel.resize(size, Image.Resampling.NEAREST)
    frame = Image.new("RGBA", FRAME_SIZE, (0, 0, 0, 0))
    frame.alpha_composite(resized, ((FRAME_SIZE[0] - size[0]) // 2, FRAME_SIZE[1] - size[1]))
    return frame


def _quantize_visible(image: Image.Image) -> Image.Image:
    rgba = image.convert("RGBA")
    pixels = list(_pixels(rgba))
    visible = [(r, g, b) for r, g, b, alpha in pixels if alpha]
    sample = Image.new("RGB", (len(visible), 1))
    sample.putdata(visible)
    indexed = sample.quantize(colors=PALETTE_LIMIT, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
    raw_palette = indexed.getpalette() or []
    palette = [tuple(raw_palette[index * 3:index * 3 + 3]) for index in sorted(set(_pixels(indexed)))]

    def nearest(color: tuple[int, int, int]) -> tuple[int, int, int]:
        return min(palette, key=lambda item: sum((left - right) ** 2 for left, right in zip(color, item)))

    rgba.putdata([
        (*nearest((r, g, b)), 255) if alpha else (0, 0, 0, 0)
        for r, g, b, alpha in pixels
    ])
    return rgba


def build(base_path: Path, special_path: Path, output_path: Path) -> None:
    base = Image.open(base_path).convert("RGBA")
    special = Image.open(special_path).convert("RGBA")
    poses = [_fit(_cell(base, index % 4, index // 4, 4, 2)) for index in range(8)]
    special_poses = [_fit(_cell(special, index, 0, 4, 1)) for index in range(4)]

    # Source pose indices: neutral/guards/crouch, punches, kick, hit reaction.
    rows = [
        [0, 1, 0, 2], [0, 1, 0, 1], [0, 6, 6, 0], [3, 3, 3, 3],
        [2, 2, 3, 2], [0, 7, 7, 0], [0, 4, 4, 0], [0, 4, 5, 0],
        [0, 5, 5, 0], [0, 6, 6, 0], [0, 6, 6, 0], [0, 6, 6, 0],
    ]
    atlas = Image.new("RGBA", (FRAME_SIZE[0] * FRAME_COUNT, FRAME_SIZE[1] * ANIMATION_COUNT), (0, 0, 0, 0))
    for row_index, pose_indices in enumerate(rows):
        for frame_index, pose_index in enumerate(pose_indices):
            atlas.alpha_composite(poses[pose_index], (frame_index * FRAME_SIZE[0], row_index * FRAME_SIZE[1]))
    for frame_index, frame in enumerate(special_poses):
        atlas.alpha_composite(frame, (frame_index * FRAME_SIZE[0], 12 * FRAME_SIZE[1]))

    atlas = _quantize_visible(atlas)
    output_path.parent.mkdir(parents=True, exist_ok=True)
    atlas.save(output_path, optimize=False)
    colors = {pixel[:3] for pixel in _pixels(atlas) if pixel[3]}
    print(f"{output_path}: {atlas.size}, {len(colors)} opaque colors")


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("base", type=Path)
    parser.add_argument("special", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    build(args.base, args.special, args.output)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
