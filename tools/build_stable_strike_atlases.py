#!/usr/bin/env python3
"""Pack intact source poses at one scale per sequence, never fit each pose.

Requires Pillow. Original PNGs live in assets/characters/strike_sources and are
excluded from Godot import/export. Runtime cells are 192x144, feet at y=144.
No largest-component cleanup is ever applied to the downsampled artwork.
"""
from __future__ import annotations

import argparse
from collections import deque
import json
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / 'assets/characters'
SOURCES = ASSETS / 'strike_sources'
CELL = (192, 144)
ROWS = ('lp', 'mp', 'hp', 'lk', 'mk', 'hk', 'special')
# Source calibration is anatomical height, not the largest extent of a pose.
# Luchador's dropkick starts crouched; calibrate against its upright second cel.
REFERENCE_FRAME = {('luchador', 'special'): 1}


def pixels_of(image: Image.Image):
    return image.get_flattened_data() if hasattr(image, 'get_flattened_data') else image.getdata()


def components(image: Image.Image) -> list[list[tuple[int, int]]]:
    alpha = image.getchannel('A').tobytes()
    width, height = image.size
    remaining = bytearray(value >= 128 for value in alpha)
    result = []
    for seed in range(len(remaining)):
        if not remaining[seed]:
            continue
        remaining[seed] = 0
        queue = deque([seed])
        pixels = []
        while queue:
            index = queue.pop()
            x, y = index % width, index // width
            pixels.append((x, y))
            for nx, ny in ((x-1,y), (x+1,y), (x,y-1), (x,y+1)):
                if 0 <= nx < width and 0 <= ny < height:
                    adjacent = ny * width + nx
                    if remaining[adjacent]:
                        remaining[adjacent] = 0
                        queue.append(adjacent)
        result.append(pixels)
    return result


def extract_poses(source: Image.Image) -> list[tuple[Image.Image, tuple[int, int, int, int]]]:
    groups = components(source)
    # These reviewed sources contain exactly four connected figures. Fail on
    # extra components rather than silently discard a detached hand or boot.
    if len(groups) != 4:
        raise ValueError(f'Expected four complete source figures, found {len(groups)}')
    groups.sort(key=lambda group: min(x for x, _ in group))
    poses = []
    for group in groups:
        left, top = min(x for x, _ in group), min(y for _, y in group)
        right, bottom = max(x for x, _ in group)+1, max(y for _, y in group)+1
        pose = Image.new('RGBA', (right-left, bottom-top))
        pixels, original = pose.load(), source.load()
        for x, y in group:
            pixels[x-left, y-top] = (*original[x, y][:3], 255)
        poses.append((pose, (left, top, right, bottom)))
    return poses


def recolor(pose: Image.Image, palette: list[tuple[int, int, int]]) -> Image.Image:
    lookup = {}
    output = []
    for r, g, b, a in pixels_of(pose):
        if not a:
            output.append((0, 0, 0, 0))
            continue
        rgb = (r, g, b)
        if rgb not in lookup:
            lookup[rgb] = min(palette, key=lambda c: sum((c[i]-rgb[i])**2 for i in range(3)))
        output.append((*lookup[rgb], 255))
    result = Image.new('RGBA', pose.size)
    result.putdata(output)
    return result


def build(character: str) -> tuple[Image.Image, list[dict]]:
    legacy = Image.open(ASSETS / f'{character}_six_normal_atlas.png').convert('RGBA')
    palette = sorted({pixel[:3] for pixel in pixels_of(legacy) if pixel[3]})
    assert len(palette) <= 15
    atlas = Image.new('RGBA', (CELL[0]*4, CELL[1]*13))
    # Preserve idle/walk/jump/crouch/block/hit pixel-for-pixel and at the same
    # world-space position. Wider cells add padding, not visual scaling.
    for row in range(6):
        for frame in range(4):
            cel = legacy.crop((frame*64,row*96,(frame+1)*64,(row+1)*96))
            atlas.paste(cel, (frame*CELL[0]+(CELL[0]-64)//2, row*CELL[1]+CELL[1]-96))
    report = []
    for row, move in enumerate(ROWS, 6):
        source = Image.open(SOURCES / f'{character}_{move}.png').convert('RGBA')
        poses = extract_poses(source)
        reference = REFERENCE_FRAME.get((character, move), 0)
        scale = 95 / poses[reference][0].height
        baseline = max(bounds[3] for _, bounds in poses)
        for frame, (pose, bounds) in enumerate(poses):
            size = (round(pose.width*scale), round(pose.height*scale))
            scaled = recolor(pose.resize(size, Image.Resampling.NEAREST), palette)
            # Keep the source's common ground line, including airborne poses.
            x = (CELL[0]-size[0])//2
            y = CELL[1]-round((baseline-bounds[1])*scale)
            if x < 2 or y < 2 or x+size[0] > CELL[0]-2 or y+size[1] > CELL[1]:
                raise ValueError(f'{character}/{move}/{frame}: cell too small; expand it, never refit')
            atlas.paste(scaled, (frame*CELL[0]+x, row*CELL[1]+y))
            packed = atlas.crop((frame*CELL[0]+x,row*CELL[1]+y,frame*CELL[0]+x+size[0],row*CELL[1]+y+size[1]))
            assert packed.tobytes() == scaled.tobytes(), 'Packing clipped source pixels'
            report.append(dict(character=character, move=move, frame=frame,
                               source_bounds=bounds, scale=scale, size=size, origin=(x,y)))
    return atlas, report


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--check', action='store_true', help='Verify committed atlases match the sources; do not write')
    parser.add_argument('--preview', type=Path, help='Optional contact-sheet QA output directory')
    args = parser.parse_args()
    report = []
    for character in ('big_monster', 'luchador'):
        atlas, metrics = build(character)
        target = ASSETS / f'{character}_stable_atlas.png'
        if args.check:
            actual = Image.open(target).convert('RGBA')
            assert actual.size == atlas.size and actual.tobytes() == atlas.tobytes(), f'Stale atlas: {target}'
        else:
            atlas.save(target)
        if args.preview:
            args.preview.mkdir(parents=True, exist_ok=True)
            preview = Image.new('RGB', (CELL[0]*4, (CELL[1]+20)*7), '#253044')
            draw = ImageDraw.Draw(preview)
            for row, move in enumerate(ROWS):
                strip = atlas.crop((0,(row+6)*CELL[1],atlas.width,(row+7)*CELL[1]))
                preview.paste(strip, (0,row*(CELL[1]+20)+20), strip)
                draw.text((4,row*(CELL[1]+20)+3),move.upper(),fill='white')
                for frame in range(4):
                    draw.line((frame*CELL[0],row*(CELL[1]+20)+20,frame*CELL[0],(row+1)*(CELL[1]+20)),fill='#506080')
            preview.save(args.preview / f'{character}_strike_review.png')
        report.extend(metrics)
        print(f'PASS: {character}: 28 complete strike cels, uniform sequence scaling, <=15 colours, no cell clipping')
    if args.preview:
        (args.preview / 'strike_metrics.json').write_text(json.dumps(report, indent=2)+'\n')


if __name__ == '__main__':
    main()
