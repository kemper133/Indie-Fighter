# Menu-to-combat input safety — 2026-09-22

## Confirmed defect and repair

Controller A is both menu confirmation and the default light kick. Selecting
Resume while holding A previously captured `buttons == 8` on the next live
combat tick. A focused regression reproduced this in `.godot/resume-before.log`.

The verified 0.8.5 build filters attack/taunt buttons already held when resuming,
restarting, rematching or entering combat. Each blocked button becomes available
after release; a subsequent press works normally. Held movement is unaffected.
The filter is local input-source state, not deterministic combat state. Saved
replays contain the filtered input frames and do not consult current hardware.
Snapshot schema remains 7; move properties and balance are unchanged.

## Evidence

- Initial repaired headless run: 120 named tests passed, no script errors.
- Added regression for actual controller A menu confirmation, all 14 attack/taunt
  actions across both players, preserved movement/player isolation, deterministic
  replay, and release/repress occurring between capture ticks.
- All 38 real-scene graphical controls checks passed, including held A on Resume,
  a fresh A kick after release, and held A on Restart. User settings hashes
  remained unchanged. Clean title Quit and live-combat window close passed.
- Full rebuilt release gate passed: 120 headless tests, source regeneration,
  importer/palette/architecture checks, input matrix, 48 CPU measurements,
  128-match endurance, 51 session checks, 400 sprite captures, stage/pose checks,
  and 1,932 replay-viewer checks including 592 pixel comparisons and 90 lifecycles.
  All three exact exported graphical smoke checks passed. Source fingerprint
  remained unchanged throughout the gate.
- Verified executable: 116,184,904 bytes; SHA-256
  `D0472F6D69B7B6A261A529D844744CC6C0B7F849EE9A893E74C2EC64C22E3F06`.
- Verified package: `build/packages/IndieFighter-0.8.5.0-D0472F6D69B7.zip`;
  ZIP SHA-256 `5EEE91A326E0CCB8DFC3E33D0B2E5D87F89D361FB548A5AE1E7B58EE82F70FB6`.

## Preserved checkpoint

The preceding fully verified 0.8.4 package remains available:
`build/packages/IndieFighter-0.8.4.0-6FDD3B659A4E.zip`.
It contains the training/remapping features but predates this input repair.
ZIP SHA-256: `68B299C56347F1E8AB71D8B11E349A82FCA5A675D9F56385F62A5A6ACB78CAC6`.

Manual spreadsheets, tester notes and persisted user settings were not edited.
Physical-controller acceptance, animation readability and game feel still need
human review. No unattended automation, network publication or billing change.
