#!/usr/bin/env python3
"""Build a runtime atlas with optional secondary-special and taunt rows."""

from __future__ import annotations

import argparse
from collections import deque
from pathlib import Path

from PIL import Image


DEFAULT_FRAME_SIZE = (64, 96)
FRAME_COUNT = 4
BASE_ANIMATION_COUNT = 13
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


def _sheet_cels(sheet: Image.Image, columns: int, rows: int) -> list[Image.Image]:
    """Separate complete figures before packing; quarters can cut through fists.

    Every opaque source pixel is assigned exactly once. Small disconnected
    pixel clusters (diagonal details, props) go to the nearest complete figure,
    never to the next mathematical cell and never to a deletion filter.
    """
    output = []
    for row in range(rows):
        band = sheet.crop((0, row*sheet.height//rows, sheet.width, (row+1)*sheet.height//rows))
        remaining = {(x,y) for y in range(band.height) for x in range(band.width)
                     if band.getpixel((x,y))[3]}
        source_count = len(remaining)
        components = []
        while remaining:
            seed = min(remaining, key=lambda p: (p[1],p[0]))
            remaining.remove(seed)
            queue = deque([seed])
            component = [seed]
            while queue:
                x,y = queue.pop()
                for dx,dy in ((-1,-1),(0,-1),(1,-1),(-1,0),(1,0),(-1,1),(0,1),(1,1)):
                    point = (x+dx,y+dy)
                    if point in remaining:
                        remaining.remove(point)
                        queue.append(point)
                        component.append(point)
            components.append(component)
        components.sort(key=len, reverse=True)
        if len(components) < columns or len(components[columns-1]) < 100:
            raise ValueError(f'Cannot identify {columns} full figures in source row {row}')
        figures = components[:columns]
        figures.sort(key=lambda points: min(x for x,y in points))
        # Use only the principal figures for distance calculations so assigning
        # one fragment cannot change the owner of another.
        anchors = [list(points) for points in figures]
        for fragment in components[columns:]:
            owner = min(range(columns), key=lambda i: min(
                (x-fx)**2+(y-fy)**2 for x,y in anchors[i] for fx,fy in fragment))
            figures[owner].extend(fragment)
        assert sum(map(len,figures)) == source_count
        for points in figures:
            left,top = min(x for x,y in points), min(y for x,y in points)
            right,bottom = max(x for x,y in points)+1, max(y for x,y in points)+1
            cel = Image.new('RGBA',(right-left,bottom-top))
            for x,y in points:
                cel.putpixel((x-left,y-top),band.getpixel((x,y)))
            output.append(cel)
    return output


def _fit(
    cel: Image.Image,
    frame_size: tuple[int, int],
    content_size: tuple[int, int],
    fixed_scale: float | None = None,
) -> Image.Image:
    scale = fixed_scale
    if scale is None:
        scale = min(content_size[0] / cel.width, content_size[1] / cel.height)
    size = (max(1, round(cel.width * scale)), max(1, round(cel.height * scale)))
    if size[0] > frame_size[0] or size[1] > frame_size[1]:
        raise ValueError(
            f"Scaled cel {size} does not fit frame {frame_size}; widen the frame "
            "rather than changing this character's animation scale"
        )
    resized = cel.resize(size, Image.Resampling.NEAREST)
    frame = Image.new("RGBA", frame_size, (0, 0, 0, 0))
    frame.alpha_composite(
        resized,
        ((frame_size[0] - size[0]) // 2, frame_size[1] - size[1]),
    )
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


def build(
    base_path: Path,
    special_path: Path,
    output_path: Path,
    secondary_special_path: Path | None = None,
    taunt_path: Path | None = None,
    frame_size: tuple[int, int] = DEFAULT_FRAME_SIZE,
    content_size: tuple[int, int] | None = None,
    reference_height: int | None = None,
    check: bool = False,
) -> None:
    if content_size is None:
        content_size = frame_size
    if min(*frame_size, *content_size) <= 0:
        raise ValueError("Frame and content dimensions must be positive")
    if content_size[0] > frame_size[0] or content_size[1] > frame_size[1]:
        raise ValueError("Content dimensions must fit inside the runtime frame")
    base = Image.open(base_path).convert("RGBA")
    special = Image.open(special_path).convert("RGBA")
    base_cels = _sheet_cels(base, 4, 2)
    fixed_scale = None
    if reference_height is not None:
        fixed_scale = reference_height / base_cels[0].height
    poses = [
        _fit(cel, frame_size, content_size, fixed_scale) for cel in base_cels
    ]
    special_poses = [
        _fit(cel, frame_size, content_size, fixed_scale)
        for cel in _sheet_cels(special, 4, 1)
    ]
    secondary_special_poses = None
    if secondary_special_path is not None:
        secondary_special = Image.open(secondary_special_path).convert("RGBA")
        secondary_special_poses = [
            _fit(
                cel,
                frame_size,
                content_size,
                fixed_scale,
            )
            for cel in _sheet_cels(secondary_special, 4, 1)
        ]
    taunt_poses = None
    if taunt_path is not None:
        if secondary_special_poses is None:
            raise ValueError("A taunt row requires a secondary-special row to preserve row 14")
        taunt = Image.open(taunt_path).convert("RGBA")
        taunt_poses = [
            _fit(
                cel,
                frame_size,
                content_size,
                fixed_scale,
            )
            for cel in _sheet_cels(taunt, 4, 1)
        ]

    # Source pose indices: neutral/guards/crouch, punches, kick, hit reaction.
    rows = [
        [0, 1, 0, 2], [0, 1, 0, 1], [0, 6, 6, 0], [3, 3, 3, 3],
        [2, 2, 3, 2], [0, 7, 7, 0], [0, 4, 4, 0], [0, 4, 5, 0],
        [0, 5, 5, 0], [0, 6, 6, 0], [0, 6, 6, 0], [0, 6, 6, 0],
    ]
    animation_count = (
        BASE_ANIMATION_COUNT
        + int(secondary_special_poses is not None)
        + int(taunt_poses is not None)
    )
    atlas = Image.new(
        "RGBA",
        (frame_size[0] * FRAME_COUNT, frame_size[1] * animation_count),
        (0, 0, 0, 0),
    )
    for row_index, pose_indices in enumerate(rows):
        for frame_index, pose_index in enumerate(pose_indices):
            atlas.alpha_composite(
                poses[pose_index],
                (frame_index * frame_size[0], row_index * frame_size[1]),
            )
    for frame_index, frame in enumerate(special_poses):
        atlas.alpha_composite(frame, (frame_index * frame_size[0], 12 * frame_size[1]))
    if secondary_special_poses is not None:
        for frame_index, frame in enumerate(secondary_special_poses):
            atlas.alpha_composite(frame, (frame_index * frame_size[0], 13 * frame_size[1]))
    if taunt_poses is not None:
        for frame_index, frame in enumerate(taunt_poses):
            atlas.alpha_composite(frame, (frame_index * frame_size[0], 14 * frame_size[1]))

    atlas = _quantize_visible(atlas)
    if check:
        existing = Image.open(output_path).convert('RGBA')
        if existing.size != atlas.size or existing.tobytes() != atlas.tobytes():
            raise ValueError(f'Stale runtime atlas: {output_path}')
    else:
        output_path.parent.mkdir(parents=True, exist_ok=True)
        atlas.save(output_path, optimize=False)
    colors = {pixel[:3] for pixel in _pixels(atlas) if pixel[3]}
    print(f"{output_path}: {atlas.size}, {len(colors)} opaque colors")


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("base", type=Path)
    parser.add_argument("special", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument('--check', action='store_true', help='Verify regeneration without writing')
    parser.add_argument(
        "--secondary-special",
        type=Path,
        help="optional four-cel source appended as runtime row 13",
    )
    parser.add_argument(
        "--taunt",
        type=Path,
        help="optional four-cel taunt source appended as runtime row 14",
    )
    parser.add_argument("--frame-width", type=int, default=DEFAULT_FRAME_SIZE[0])
    parser.add_argument("--frame-height", type=int, default=DEFAULT_FRAME_SIZE[1])
    parser.add_argument(
        "--content-width",
        type=int,
        help="maximum opaque pose width inside each frame (defaults to frame width)",
    )
    parser.add_argument(
        "--content-height",
        type=int,
        help="maximum opaque pose height inside each frame (defaults to frame height)",
    )
    parser.add_argument(
        "--reference-height",
        type=int,
        help=(
            "scale every pose from every source by the same factor so base pose 0 "
            "has this height; prevents animation-to-animation size changes"
        ),
    )
    args = parser.parse_args()
    frame_size = (args.frame_width, args.frame_height)
    content_size = (
        args.content_width if args.content_width is not None else args.frame_width,
        args.content_height if args.content_height is not None else args.frame_height,
    )
    build(
        args.base,
        args.special,
        args.output,
        args.secondary_special,
        args.taunt,
        frame_size,
        content_size,
        args.reference_height,
        args.check,
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
