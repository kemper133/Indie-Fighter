# Offline Release History

These executables are ignored build artifacts, not source files. Checksums are
retained only for identifying an old local build. Use the current release script
to produce and verify a new executable after source changes.

| Version | Status | Bytes | SHA-256 |
| --- | --- | ---: | --- |
| 0.3.0 | Superseded | 110,685,984 | `ADEC7EC7066CE05CD1ED9AFAE8EF49F7DA3C71693773A5F4A648AF129E29DCF9` |
| 0.3.1 | Do not distribute; attack cels were truncated | 110,845,800 | `AE3EC84CF690B27AC6E394E922CF8B41715473FD7FD2B695F8FD16DF85983418` |
| 0.3.2 | Superseded | 110,887,840 | `3CEAA8F3FA644B1DA6E4277336CBA58A817117BBC097F0ADDC727EABD1D2C258` |
| 0.4.0 | Last verified two-fighter build | 110,933,912 | `1D97F3E4F76D881DC9848B399B2B0E27F7D5D94F6AEA8A10240C2D949B683BFA` |
| 0.5.0 | Current four-fighter build | 111,455,000 | `DE0CFFC53B6CF683E7BC0AC458F1D94F431885E219F801BA0D7872EB3D5EF718` |

Version 0.5.0 is the first verified build containing Nathan Black, Kemper, and
PPW Pursuit Pro Wrestling.

## Release gate

Run from the repository root:

```powershell
.\tools\run_offline_release_checks.ps1
```

The script initializes Godot imports/classes, runs the real autoload-backed test
scene, checks deterministic architecture, checks every tracked character PNG's
palette budget, exports the embedded-PCK Windows executable, launches that exact
binary for a controlled smoke test, and confirms its process terminates.
