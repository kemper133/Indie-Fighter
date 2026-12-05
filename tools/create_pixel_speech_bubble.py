#!/usr/bin/env python3
"""Create Nathan Black's exact-text CPS-1-style taunt speech bubble."""

from pathlib import Path

from PIL import Image, ImageDraw


OUTPUT = Path("assets/characters/nathan_black_siiize_bubble.png")
PREVIEW = Path("assets/characters/nathan_black_siiize_bubble_preview_4x3.png")
RAW_SIZE = (96, 32)
PAR_SCALE = (7, 9)

GLYPHS = {
    "S": ("11111", "10000", "11111", "00001", "11111"),
    "I": ("11111", "00100", "00100", "00100", "11111"),
    "Z": ("11111", "00010", "00100", "01000", "11111"),
    "E": ("11111", "10000", "11110", "10000", "11111"),
}


def main() -> int:
    image = Image.new("RGBA", RAW_SIZE, (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    outline = (42, 26, 49, 255)
    fill = (255, 244, 214, 255)
    accent = (226, 41, 143, 255)

    # Deliberately square, stepped geometry: it remains crisp at 384x224.
    draw.polygon([(1, 1), (94, 1), (94, 24), (28, 24), (19, 31), (21, 24), (1, 24)], fill=outline)
    draw.rectangle((3, 3, 92, 21), fill=fill)
    draw.polygon([(21, 21), (26, 21), (20, 27)], fill=fill)
    draw.rectangle((4, 21, 91, 23), fill=accent)
    draw.polygon([(21, 23), (27, 23), (20, 29)], fill=accent)
    draw.line([(2, 2), (93, 2)], fill=(255, 255, 255, 255), width=1)

    text = "SIIIIZE"
    scale = 2
    spacing = 2
    text_width = len(text) * 5 * scale + (len(text) - 1) * spacing
    cursor_x = (RAW_SIZE[0] - text_width) // 2
    origin_y = 7
    for character in text:
        glyph = GLYPHS[character]
        for row, bits in enumerate(glyph):
            for column, bit in enumerate(bits):
                if bit == "1":
                    x = cursor_x + column * scale
                    y = origin_y + row * scale
                    draw.rectangle((x, y, x + scale - 1, y + scale - 1), fill=outline)
        cursor_x += 5 * scale + spacing

    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    image.save(OUTPUT, optimize=False)
    preview = image.resize(
        (RAW_SIZE[0] * PAR_SCALE[0], RAW_SIZE[1] * PAR_SCALE[1]),
        Image.Resampling.NEAREST,
    )
    preview.save(PREVIEW, optimize=False)
    print(f"{OUTPUT}: {image.size}, text={text}, colors=4+transparent")
    print(f"{PREVIEW}: {preview.size}, non-square-pixel preview")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
