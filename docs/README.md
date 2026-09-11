# Project Documentation Map

Documentation is split by task so an agent does not need to load the entire
project history for routine work.

## Minimum context for development

Read only these first:

1. `../CLAUDE.md` for binding technical constraints.
2. `../HANDOFF.md` for the current playable state and next work.

## Load when relevant

- Player setup or controls: `../README.md` and `../OFFLINE_PLAYTEST.md`
- Character design or balance: `../data/characters/README.md`
- Character art pipeline: `../assets/characters/README.md`
- Build/release tooling: `../tools/README.md`
- Why an older implementation exists: `handoff/HISTORY.md`
- Old executable sizes and checksums: `handoff/RELEASES.md`
- Original two-fighter acceptance gate: `../PLAYTEST.md`

Keep current facts in `HANDOFF.md`. Put chronological narrative in
`handoff/HISTORY.md`, and do not copy the same detail into both files.
