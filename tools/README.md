# tools/

Repo-hygiene scripts. These are plain Python (no Godot binary required) so
they can run in CI or a pre-commit hook without installing the engine.

- `lint_no_native_physics.py` — scans every `.tscn` file for node types that
  CLAUDE.md rule #2 forbids (`RigidBody2D`, `CharacterBody2D`, etc). Run it
  with `python3 tools/lint_no_native_physics.py` — exits non-zero if a
  hard-banned node type is found anywhere in the project.
- `lint_sprite_palette.py` — scans `assets/characters/**/*.png` for sheets exceeding
  CLAUDE.md's 15-color-per-character budget. Requires Pillow
  (`pip install Pillow --break-system-packages`); skips (exit 0) rather than
  failing if Pillow isn't installed, since that's an environment gap, not a
  palette violation. The ten current placeholder strips all pass.
  Pass `--tracked-only` for release validation so unrelated uncommitted art
  drafts in the shared workspace cannot alter an otherwise reproducible build.
- `prepare_sprite_strip.gd` and `prepare_stage_layer.gd` — Godot-based,
  deterministic normalization tools for generated placeholder art. These need
  the Godot executable and are not part of the plain-Python hygiene checks.
- `expand_attack_animation_atlas.gd` — expands an eight-row fighter atlas to
  separate punch/kick families, or expands that nine-row result to six distinct
  normal-attack rows. It detects transparent pose gutters, preserves complete
  anatomy, retains non-attack/special rows, and reapplies the shared 15-colour
  palette budget.
- `install_windows_export_template.py` — installs only the official Godot 4.7.2
  Windows x86-64 release template using ZIP index and HTTP range requests. This
  avoids downloading the full 1.28 GB all-platform template archive.
- `run_offline_release_checks.ps1` — the authoritative Windows release gate.
  Given Godot and Python executable paths, it runs the GDScript suite, both
  repository lints, release export, and a controlled three-second launch smoke,
  then prints build size and SHA-256. It first initializes Godot's import/class
  cache so the same command works from a clean checkout. Its `finally` block
  closes only the exact playtest process it started, preventing an orphan
  without touching a user's separately launched game.

Headless GDScript tests live under `tests/desync/`. Run the complete suite
from the repository root with:

```sh
godot --headless --path . --scene res://tests/desync/test_runner.tscn --quit-after 600
```

The scene-based runner is intentional: it initializes the same project
autoloads used by the game before exercising integration tests. The iteration
limit is a safety net so a parse error in the runner cannot leave a headless
process running indefinitely.
