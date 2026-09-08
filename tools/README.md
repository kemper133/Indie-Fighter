# tools/

Repo-hygiene scripts. These are plain Python (no Godot binary required) so
they can run in CI or a pre-commit hook without installing the engine.

- `lint_no_native_physics.py` — scans every `.tscn` file for node types that
  CLAUDE.md rule #2 forbids (`RigidBody2D`, `CharacterBody2D`, etc). Run it
  with `python3 tools/lint_no_native_physics.py` — exits non-zero if a
  hard-banned node type is found anywhere in the project.
