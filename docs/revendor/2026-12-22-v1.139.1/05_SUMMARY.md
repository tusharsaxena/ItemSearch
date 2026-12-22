# Summary: LibKa0s v1.139.0 -> v1.139.1

- **Tag:** v1.139.0 -> v1.139.1 (local tag, commit `b3686ebf`), base from the CLAUDE.md provenance line;
  kit revision 81 unchanged. One file moved: WidgetsSearchBox 1 -> 2. No cross-major skew, no span
  bundle, no base correction.
- **Declarations:** `LibKa0s icons: all (icon browser).` and `LibKa0s forever: yes.` kept. The prune
  removed the 362 callout sound files the copy brought back and no icon. No README credit change, no
  dead stub mirror.
- **Delivered free (class A):** the search box's re-fire loop is gone (FU-LK-SBLOOP): Item Search's
  type-ahead runs without Enter, and the caret blinks. In-game smoke on Forever owed.
- **Blockers:** none (3g: every host `SetText` site applies its own search).
- **Adopted / declined:** none; no issue filed.
- **Gate:** `KA0S_KIT_CLIENT=forever lua tests/run.lua` 871 passed, 0 failed, 1 skipped (872);
  `luacheck .` 0 warnings / 0 errors in 147 files; `tests/perf.lua` exit 0 (71 budget checks, 0 over);
  the 1500-line cap holds (largest `tests/test_item_search_window.lua`, 1455).
