# Summary: LibKa0s v1.139.1 -> v1.140.0

- **Tag:** v1.139.1 -> v1.140.0 (local tag, commit `2aebed8f`), base from the CLAUDE.md provenance line;
  kit revision 81 unchanged. Moved: Stepper 1 -> 2, ForeverDBCreatures 3 -> 4, ForeverDBLoad 2 -> 3,
  Recipes 3 -> 4. No cross-major skew, no span bundle, no base correction.
- **Declarations:** `LibKa0s icons: all (icon browser).` and `LibKa0s forever: yes.` kept. The prune
  removed the 362 callout sound files the copy brought back and no icon. No README credit change, no
  dead stub mirror.
- **Delivered free (class A):** nothing visible without a host.
- **Blockers:** none. No suite needed re-pinning; two perf ceilings (`isLoadFrame1`,
  `tipHoverLoadFrame`, +1,920 bytes each from the payload) re-measured in the re-vendor commit.
- **Adopted:** the announcer host, in its own commit `LN-AD-ItemSearch` (decided by the brief).
  **Declined:** none; no issue filed.
- **Gate (re-vendor commit):** `KA0S_KIT_CLIENT=forever lua tests/run.lua` 905 passed, 0 failed,
  1 skipped (906); `luacheck .` 0 warnings / 0 errors in 150 files; `tests/perf.lua` exit 0 (77 budget
  checks, 0 over, after the re-measure); the 1500-line cap holds (largest
  `tests/test_item_search_window.lua`, 1455).
