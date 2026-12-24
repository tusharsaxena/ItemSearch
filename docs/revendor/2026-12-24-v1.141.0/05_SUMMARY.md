# Summary: LibKa0s v1.140.1 -> v1.141.0

- **Source:** LibKa0s `feat/2026-12-24-is-toys` at `93ce128f` (release commit `e26471e9`; no tag yet).
  The only minor that moved is ForeverDB 10 -> 11, with the new secondary ForeverDBSpots.lua.
- **Declarations:** icons all and forever yes kept; the prune removed the 362 callout sound files.
- **Blocker:** the library-absent stand-in's missing `IsToy`, fixed in the re-vendor commit.
- **Adopted:** `IsToy`, by IS-TOY-2. **Declined:** none.
- **Gate:** `KA0S_KIT_CLIENT=forever lua tests/run.lua` 966 passed, 0 failed, 3 skipped (969; two
  skips are the vendor-sync cases waiting for the v1.141.0 tag), the same with `--jobs auto`;
  `luacheck .` 0 / 0 in 156 files; `tests/perf.lua` exit 0; the 1500-line cap holds.
