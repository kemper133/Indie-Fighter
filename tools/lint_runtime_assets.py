"""Fail closed on runtime atlas geometry/import settings; never rewrites art."""
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
ATLASES = {
    "big_monster_stable_atlas.png": (192, 144, 13),
    "luchador_stable_atlas.png": (192, 144, 13),
    "nathan_black_runtime_atlas.png": (160, 112, 15),
    "kemper_runtime_atlas.png": (160, 112, 14),
}


def main():
    failures = []
    count = 0
    for name, (width, height, rows) in ATLASES.items():
        path = ROOT / "assets/characters" / name
        image = Image.open(path).convert("RGBA")
        if image.size != (4 * width, rows * height):
            failures.append(f"{name}: wrong dimensions {image.size}")
            continue
        if set(image.getchannel("A").get_flattened_data()) - {0, 255}:
            failures.append(f"{name}: partial alpha (pixel art requires binary transparency)")
        for row in range(rows):
            for cel in range(4):
                crop = image.crop((cel * width, row * height, (cel + 1) * width, (row + 1) * height))
                box = crop.getbbox()
                if box is None:
                    failures.append(f"{name} row {row} cel {cel}: empty")
                elif box[0] == 0 or box[2] == width or box[1] == 0:
                    failures.append(f"{name} row {row} cel {cel}: touches clipping-risk edge")
                count += 1
        metadata = path.with_suffix(".png.import").read_text(encoding="utf-8")
        for required in ("compress/mode=0", "mipmaps/generate=false", "process/size_limit=0"):
            if required not in metadata.splitlines():
                failures.append(f"{name}: missing lossless/unscaled import setting {required}")
    config = (ROOT / "project.godot").read_text(encoding="utf-8")
    if "textures/canvas_textures/default_texture_filter=0" not in config.splitlines():
        failures.append("Project default must remain nearest filtering")
    for failure in failures:
        print("FAIL:", failure)
    if failures:
        return 1
    print(f"PASS: {count} runtime cels, dimensions, padding, binary alpha, lossless imports, nearest filtering")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
