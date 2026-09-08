# tools/

Repo-hygiene scripts. These are plain Python (no Godot binary required) so
they can run in CI or a pre-commit hook without installing the engine.

- `lint_no_native_physics.py` — scans every `.tscn` file for node types that
  CLAUDE.md rule #2 forbids (`RigidBody2D`, `CharacterBody2D`, etc). Run it
  with `python3 tools/lint_no_native_physics.py` — exits non-zero if a
  hard-banned node type is found anywhere in the project.
- `lint_sprite_palette.py` — scans `assets/**/*.png` for sheets exceeding
  CLAUDE.md's 15-color-per-character budget. Requires Pillow
  (`pip install Pillow --break-system-packages`); skips (exit 0) rather than
  failing if Pillow isn't installed, since that's an environment gap, not a
  palette violation. Passes trivially right now — there's no sprite art in
  the repo yet — but will start actually checking the moment one lands.

Headless GDScript tests live under `tests/desync/`. Run the complete suite
from the repository root with:

```sh
godot --headless --path . --scene res://tests/desync/test_runner.tscn --quit-after 600
```

The scene-based runner is intentional: it initializes the same project
autoloads used by the game before exercising integration tests. The iteration
limit is a safety net so a parse error in the runner cannot leave a headless
process running indefinitely.
