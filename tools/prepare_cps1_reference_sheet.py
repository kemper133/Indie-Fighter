#!/usr/bin/env python3
"""Normalize a generated reference sheet to the project's CPS-1 constraints."""

from __future__ import annotations

import argparse
from collections import deque
from pathlib import Path

from PIL import Image


RAW_SIZE = (384, 224)
PALETTE_LIMIT = 15
PAR_X = 7
PAR_Y = 9


def _background_mask(image: Image.Image, preserve_enclosed_whites: bool = False) -> bytearray:
    """Flood-fill the bright neutral checkerboard without erasing enclosed whites."""
    rgb = image.convert("RGB")
    width, height = rgb.size
    pixels = list(rgb.getdata())
    candidates = bytearray(width * height)
    for index, (red, green, blue) in enumerate(pixels):
        chroma = max(red, green, blue) - min(red, green, blue)
        if chroma <= 14 and min(red, green, blue) >= 168:
            candidates[index] = 1

    background = bytearray(width * height)
    queue: deque[int] = deque()

    def seed(index: int) -> None:
        if candidates[index] and not background[index]:
            background[index] = 1
            queue.append(index)

    for x in range(width):
        seed(x)
        seed((height - 1) * width + x)
    for y in range(height):
        seed(y * width)
        seed(y * width + width - 1)

    while queue:
        index = queue.popleft()
        x = index % width
        y = index // width
        for nx, ny in (
            (x - 1, y - 1), (x, y - 1), (x + 1, y - 1),
            (x - 1, y),                     (x + 1, y),
            (x - 1, y + 1), (x, y + 1), (x + 1, y + 1),
        ):
            if 0 <= nx < width and 0 <= ny < height:
                neighbour = ny * width + nx
                if candidates[neighbour] and not background[neighbour]:
                    background[neighbour] = 1
                    queue.append(neighbour)

    # A closed chain loop can surround checkerboard pixels and prevent the
    # border flood from reaching them. Remove only large enclosed neutral
    # components; small enclosed whites are costume details such as wrist tape.
    if not preserve_enclosed_whites:
        enclosed_seen = bytearray(width * height)
        minimum_island_area = max(512, width * height // 1600)
        for start in range(width * height):
            if not candidates[start] or background[start] or enclosed_seen[start]:
                continue
            component: list[int] = []
            enclosed_seen[start] = 1
            queue.append(start)
            while queue:
                index = queue.popleft()
                component.append(index)
                x = index % width
                y = index // width
                for nx, ny in (
                    (x - 1, y - 1), (x, y - 1), (x + 1, y - 1),
                    (x - 1, y),                     (x + 1, y),
                    (x - 1, y + 1), (x, y + 1), (x + 1, y + 1),
                ):
                    if 0 <= nx < width and 0 <= ny < height:
                        neighbour = ny * width + nx
                        if (
                            candidates[neighbour]
                            and not background[neighbour]
                            and not enclosed_seen[neighbour]
                        ):
                            enclosed_seen[neighbour] = 1
                            queue.append(neighbour)
            if len(component) >= minimum_island_area:
                for index in component:
                    background[index] = 1
    return background


def _extract_subjects(image: Image.Image, preserve_enclosed_whites: bool = False) -> Image.Image:
    rgba = image.convert("RGBA")
    mask = _background_mask(rgba, preserve_enclosed_whites)
    output = []
    for index, (red, green, blue, alpha) in enumerate(rgba.getdata()):
        output.append(
            (0, 0, 0, 0)
            if alpha == 0 or mask[index]
            else (red, green, blue, 255)
        )
    rgba.putdata(output)
    return rgba


def _fit_to_display_canvas(image: Image.Image) -> Image.Image:
    """Pad to 4:3 before encoding the 384x224 non-square-pixel raster."""
    width, height = image.size
    target_height = max(height, round(width * 3 / 4))
    target_width = max(width, round(height * 4 / 3))
    canvas = Image.new("RGBA", (target_width, target_height), (0, 0, 0, 0))
    canvas.alpha_composite(image, ((target_width - width) // 2, (target_height - height) // 2))
    return canvas


def _remove_tiny_opaque_components(image: Image.Image, minimum_area: int = 6) -> Image.Image:
    rgba = image.convert("RGBA")
    width, height = rgba.size
    pixels = list(rgba.getdata())
    seen = bytearray(width * height)
    for start in range(width * height):
        if seen[start] or pixels[start][3] == 0:
            continue
        component: list[int] = []
        queue: deque[int] = deque([start])
        seen[start] = 1
        while queue:
            index = queue.popleft()
            component.append(index)
            x = index % width
            y = index // width
            for nx, ny in (
                (x - 1, y - 1), (x, y - 1), (x + 1, y - 1),
                (x - 1, y),                     (x + 1, y),
                (x - 1, y + 1), (x, y + 1), (x + 1, y + 1),
            ):
                if 0 <= nx < width and 0 <= ny < height:
                    neighbour = ny * width + nx
                    if not seen[neighbour] and pixels[neighbour][3] != 0:
                        seen[neighbour] = 1
                        queue.append(neighbour)
        if len(component) < minimum_area:
            for index in component:
                pixels[index] = (0, 0, 0, 0)
    rgba.putdata(pixels)
    return rgba


def _quantize_visible(image: Image.Image) -> tuple[Image.Image, list[tuple[int, int, int]]]:
    rgba = image.convert("RGBA")
    visible = [(red, green, blue) for red, green, blue, alpha in rgba.getdata() if alpha]
    if not visible:
        raise ValueError("No opaque sprite pixels remained after background extraction")

    sample = Image.new("RGB", (len(visible), 1))
    sample.putdata(visible)
    quantized = sample.quantize(
        colors=PALETTE_LIMIT,
        method=Image.Quantize.MEDIANCUT,
        dither=Image.Dither.NONE,
    )
    raw_palette = quantized.getpalette() or []
    used_indices = sorted(set(quantized.getdata()))
    palette = []
    for index in used_indices:
        color = tuple(raw_palette[index * 3:index * 3 + 3])
        if color == (0, 0, 0):
            color = (4, 4, 4)
        palette.append(color)

    def nearest(color: tuple[int, int, int]) -> tuple[int, int, int]:
        red, green, blue = color
        return min(
            palette,
            key=lambda item: (
                (red - item[0]) ** 2 +
                (green - item[1]) ** 2 +
                (blue - item[2]) ** 2
            ),
        )

    output = []
    for red, green, blue, alpha in rgba.getdata():
        if alpha == 0:
            output.append((0, 0, 0, 0))
        else:
            mapped = nearest((red, green, blue))
            output.append((*mapped, 255))
    rgba.putdata(output)
    return rgba, palette


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("source", type=Path)
    parser.add_argument("raw_output", type=Path)
    parser.add_argument("preview_output", type=Path)
    parser.add_argument("--showcase-output", type=Path)
    parser.add_argument("--preserve-enclosed-whites", action="store_true")
    args = parser.parse_args()

    source = Image.open(args.source)
    subjects = _extract_subjects(source, args.preserve_enclosed_whites)
    display_canvas = _fit_to_display_canvas(subjects)
    raw = display_canvas.resize(RAW_SIZE, Image.Resampling.NEAREST)
    raw = _remove_tiny_opaque_components(raw)
    raw, palette = _quantize_visible(raw)

    args.raw_output.parent.mkdir(parents=True, exist_ok=True)
    raw.save(args.raw_output, optimize=False)

    preview = raw.resize(
        (RAW_SIZE[0] * PAR_X, RAW_SIZE[1] * PAR_Y),
        Image.Resampling.NEAREST,
    )
    preview.save(args.preview_output, optimize=False)

    if args.showcase_output:
        checker = Image.new("RGBA", preview.size, (246, 246, 246, 255))
        checker_size = 72
        for y in range(0, checker.height, checker_size):
            for x in range(0, checker.width, checker_size):
                if (x // checker_size + y // checker_size) % 2:
                    checker.paste(
                        (218, 218, 220, 255),
                        (x, y, min(x + checker_size, checker.width), min(y + checker_size, checker.height)),
                    )
        checker.alpha_composite(preview)
        args.showcase_output.parent.mkdir(parents=True, exist_ok=True)
        checker.convert("RGB").save(args.showcase_output, optimize=False)

    opaque_colors = {
        pixel for pixel in raw.getdata() if pixel[3] != 0
    }
    alpha_values = {pixel[3] for pixel in raw.getdata()}
    print(f"raw={args.raw_output} size={raw.size}")
    print(f"preview={args.preview_output} size={preview.size}")
    if args.showcase_output:
        print(f"showcase={args.showcase_output} size={preview.size}")
    print(f"opaque_colors={len(opaque_colors)} alpha_values={sorted(alpha_values)}")
    print("palette=" + ",".join("#%02X%02X%02X" % color for color in palette))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
