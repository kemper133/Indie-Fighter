#!/usr/bin/env python3
"""
Repo-hygiene lint: fails if any Godot scene declares a native-physics node
type that CLAUDE.md rule #2 forbids from driving gameplay state.

Runs against plain .tscn text, no Godot binary required, so it can run in
any CI or pre-commit hook.

Usage: python3 tools/lint_no_native_physics.py
"""
import re
import sys
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent

# Node types that unambiguously perform native physics simulation/response.
# There is no legitimate gameplay use for these in this project per CLAUDE.md.
HARD_BAN = {
    "RigidBody2D", "RigidBody3D",
    "CharacterBody2D", "CharacterBody3D",
    "KinematicBody2D", "KinematicBody3D",  # legacy Godot 3 names, in case of copy-paste
    "StaticBody2D", "StaticBody3D",
    "AnimatableBody2D", "AnimatableBody3D",
    "VehicleBody2D", "VehicleBody3D",
    "SoftBody3D",
    "PhysicalBone2D", "PhysicalBone3D",
}

# Node types that use the physics server for queries (overlap/collision
# detection) but occasionally have a legitimate non-gameplay use (e.g. a
# UI hover trigger). Flagged as a warning, not a hard failure.
WARN = {"Area2D", "Area3D"}

NODE_LINE_RE = re.compile(r'^\[node\b.*\btype="([A-Za-z0-9_]+)"', re.MULTILINE)

EXCLUDE_DIRS = {".git", ".godot", "addons"}


def find_scene_files():
    for path in REPO_ROOT.rglob("*.tscn"):
        if any(part in EXCLUDE_DIRS for part in path.parts):
            continue
        yield path


def main() -> int:
    hard_hits = []  # (path, node_type)
    warn_hits = []

    for scene_path in find_scene_files():
        text = scene_path.read_text(encoding="utf-8", errors="replace")
        for match in NODE_LINE_RE.finditer(text):
            node_type = match.group(1)
            rel = scene_path.relative_to(REPO_ROOT)
            if node_type in HARD_BAN:
                hard_hits.append((rel, node_type))
            elif node_type in WARN:
                warn_hits.append((rel, node_type))

    if warn_hits:
        print("WARNING: physics-server query nodes found (verify non-gameplay use):")
        for rel, node_type in warn_hits:
            print(f"  {rel}: {node_type}")

    if hard_hits:
        print("FAIL: native-physics nodes found (forbidden by CLAUDE.md rule #2):")
        for rel, node_type in hard_hits:
            print(f"  {rel}: {node_type}")
        return 1

    print("PASS: no native-physics nodes found in any .tscn file.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
