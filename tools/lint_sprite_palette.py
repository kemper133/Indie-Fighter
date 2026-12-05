#!/usr/bin/env python3
"""
lint_sprite_palette.py — flag any sprite PNG exceeding CLAUDE.md's 15-color
(plus transparency) budget per character.

Pure Python + Pillow, no Godot binary needed (same reasoning as
lint_no_native_physics.py: this needs to run in plain CI/dev shells, not
just inside the editor). There's no real sprite art in the repo yet — this
exists so the very first character sheet that gets imported has a check
waiting for it, per CLAUDE.md: "Flag any imported sprite sheet that exceeds
[15 colors]."

Scans assets/characters/ for .png files (recursively) and counts distinct RGBA colors
after treating any pixel with alpha == 0 as pure transparency (transparency
itself doesn't count against the 15-color budget, regardless of what RGB
value a fully-transparent pixel happens to carry, since that's frequently
undefined/garbage in exported sheets).

Usage: python3 tools/lint_sprite_palette.py [--limit 15] [path ...]
Exit code 0 = every sheet found is within budget (including "no PNGs found",
which is not a failure — there's no art yet). Exit code 1 = at least one
sheet exceeds the limit.
"""
import argparse
import subprocess
import sys
from pathlib import Path

try:
    from PIL import Image
except ImportError:
    print(
        "lint_sprite_palette.py requires Pillow (pip install Pillow --break-system-packages). "
        "Not installed — skipping (not a failure, since there's no way to check without it).",
        file=sys.stderr,
    )
    sys.exit(0)

REPO_ROOT = Path(__file__).resolve().parent.parent
DEFAULT_SCAN_ROOT = REPO_ROOT / "assets" / "characters"


def godot_ignored(path: Path) -> bool:
    """Source/reference art under .gdignore is not a runtime sprite sheet."""
    for parent in path.parents:
        if (parent / '.gdignore').is_file():
            return True
        if parent == REPO_ROOT:
            break
    return False


def count_colors(path: Path) -> int:
    with Image.open(path) as img:
        img = img.convert("RGBA")
        colors = set()
        pixels = img.get_flattened_data() if hasattr(img, "get_flattened_data") else img.getdata()
        for r, g, b, a in pixels:
            if a == 0:
                continue  # fully transparent: doesn't count toward the budget
            colors.add((r, g, b, a))
        return len(colors)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--limit", type=int, default=15, help="max colors per sheet (default 15, per CLAUDE.md)")
    parser.add_argument(
        "--tracked-only",
        action="store_true",
        help="check only files tracked by Git (useful while unrelated art is being drafted)",
    )
    parser.add_argument("paths", nargs="*", default=[str(DEFAULT_SCAN_ROOT)], help="files or directories to scan")
    args = parser.parse_args()

    pngs: list[Path] = []
    for raw in args.paths:
        p = Path(raw)
        if p.is_dir():
            pngs.extend(png for png in sorted(p.rglob("*.png")) if not godot_ignored(png))
        elif p.is_file() and p.suffix.lower() == ".png":
            pngs.append(p)

    if args.tracked_only:
        result = subprocess.run(
            ["git", "-C", str(REPO_ROOT), "ls-files", "--", "*.png"],
            check=True,
            capture_output=True,
            text=True,
        )
        tracked = {(REPO_ROOT / line).resolve() for line in result.stdout.splitlines()}
        pngs = [png for png in pngs if png.resolve() in tracked]

    if not pngs:
        print(f"PASS: no .png sprite sheets found under {args.paths} (no art yet).")
        return 0

    failures = []
    for png in pngs:
        n = count_colors(png)
        rel = png.relative_to(REPO_ROOT) if REPO_ROOT in png.parents else png
        status = "OK" if n <= args.limit else "OVER LIMIT"
        print(f"{status:11} {n:4} colors  {rel}")
        if n > args.limit:
            failures.append((rel, n))

    if failures:
        print(f"\nFAIL: {len(failures)} sheet(s) exceed the {args.limit}-color budget (CLAUDE.md rendering constraints).")
        return 1

    print(f"\nPASS: all {len(pngs)} sheet(s) within the {args.limit}-color budget.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
