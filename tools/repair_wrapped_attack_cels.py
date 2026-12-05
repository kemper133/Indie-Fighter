#!/usr/bin/env python3
"""Repair limbs split across adjacent cells in the legacy 64x96 atlases.

Some generated forward strikes were wider than their runtime cell.  Their
leading fist landed at the left edge of the following recovery cel, producing
an apparent screen-wrap.  This tool rejoins the spill to the strike, refits the
complete pose, and removes significant disconnected generation fragments.
"""

from __future__ import annotations

import argparse
from collections import deque
from pathlib import Path

from PIL import Image


FRAME_WIDTH = 64
FRAME_HEIGHT = 96
FRAME_COUNT = 4
FIRST_ATTACK_ROW = 6
LAST_ATTACK_ROW = 12
FRAGMENT_PIXEL_LIMIT = 3


def _components(image: Image.Image) -> list[list[tuple[int, int]]]:
    alpha = image.getchannel("A")
    remaining = {
        (x, y)
        for y in range(image.height)
        for x in range(image.width)
        if alpha.getpixel((x, y)) > 0
    }
    result: list[list[tuple[int, int]]] = []
    while remaining:
        seed = remaining.pop()
        queue = deque([seed])
        component = [seed]
        while queue:
            x, y = queue.popleft()
            for neighbour in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
                if neighbour in remaining:
                    remaining.remove(neighbour)
                    queue.append(neighbour)
                    component.append(neighbour)
        result.append(component)
    return sorted(result, key=len, reverse=True)


def _component_image(source: Image.Image, component: list[tuple[int, int]]) -> Image.Image:
    result = Image.new("RGBA", source.size, (0, 0, 0, 0))
    source_pixels = source.load()
    result_pixels = result.load()
    for x, y in component:
        result_pixels[x, y] = source_pixels[x, y]
    return result


def _largest_component_only(frame: Image.Image) -> Image.Image:
    components = _components(frame)
    if not components:
        return frame
    # Single-pixel palette flecks are harmless, but no authored character limb
    # or prop in these legacy rows is meant to float away from the silhouette.
    significant = [component for component in components if len(component) > FRAGMENT_PIXEL_LIMIT]
    if len(significant) <= 1:
        return frame
    return _component_image(frame, significant[0])


def _cell(atlas: Image.Image, row: int, frame: int) -> Image.Image:
    return atlas.crop(
        (
            frame * FRAME_WIDTH,
            row * FRAME_HEIGHT,
            (frame + 1) * FRAME_WIDTH,
            (row + 1) * FRAME_HEIGHT,
        )
    )


def _put_cell(atlas: Image.Image, row: int, frame: int, cell: Image.Image) -> None:
    atlas.paste(cell, (frame * FRAME_WIDTH, row * FRAME_HEIGHT))


def _rejoin_right_spill(atlas: Image.Image, row: int, strike_frame: int = 2) -> bool:
    recovery_frame = strike_frame + 1
    strike = _cell(atlas, row, strike_frame)
    recovery = _cell(atlas, row, recovery_frame)
    components = _components(recovery)
    if len(components) < 2:
        return False

    body = components[0]
    spills = [component for component in components[1:] if len(component) > FRAGMENT_PIXEL_LIMIT]
    if not spills:
        return False

    repaired_strike = strike.copy()
    for spill in spills:
        spill_image = _component_image(recovery, spill)
        bounds = spill_image.getchannel("A").getbbox()
        if bounds is None:
            continue
        spill_image = spill_image.crop(bounds)
        # Fold only the overflow back inside the leading edge.  Refitting the
        # whole fighter would make the active punch visibly shrink for one cel.
        repaired_strike.alpha_composite(
            spill_image,
            (FRAME_WIDTH - spill_image.width - 1, bounds[1]),
        )

    _put_cell(atlas, row, strike_frame, repaired_strike)
    _put_cell(atlas, row, recovery_frame, _component_image(recovery, body))
    return True


def repair(path: Path, wrapped_rows: list[int]) -> None:
    atlas = Image.open(path).convert("RGBA")
    expected_width = FRAME_WIDTH * FRAME_COUNT
    if atlas.width != expected_width or atlas.height % FRAME_HEIGHT:
        raise ValueError(f"{path} is not a {expected_width}-wide, 96px-row atlas")

    repaired_rows = [row for row in wrapped_rows if _rejoin_right_spill(atlas, row)]
    for row in range(FIRST_ATTACK_ROW, min(LAST_ATTACK_ROW + 1, atlas.height // FRAME_HEIGHT)):
        for frame in range(FRAME_COUNT):
            _put_cell(atlas, row, frame, _largest_component_only(_cell(atlas, row, frame)))

    atlas.save(path, optimize=False)
    print(f"{path}: repaired wrapped rows {repaired_rows}; removed detached attack fragments")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("atlas", type=Path)
    parser.add_argument("--wrapped-row", type=int, action="append", default=[])
    args = parser.parse_args()
    repair(args.atlas, args.wrapped_row)


if __name__ == "__main__":
    main()
