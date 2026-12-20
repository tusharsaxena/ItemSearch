# Summary: LibKa0s v1.136.0 -> v1.137.0

- **Tag:** v1.136.0 -> v1.137.0 (a local tag, `19be9735`). The base is the CLAUDE.md provenance line.
  Six files new (Stepper, ForeverDBLoad, WidgetsSearchBox, WidgetsLoading, WidgetsVirtualList,
  DebugLogTiming), one new major (Stepper); 17 more files moved a minor (`01_DELTA.md` 3c). Kit 77 -> 78.
- **Step 0 and span:** this addon `ok`; no unrecorded tag, no span bundle, no base correction.
- **Delivered on the copy:** the icon browser's one clear mark and debounce, Skin repaint of shown frames
  only, hidden settings pages skipped by the refresh sweeps, the lazy skin picker list, ForeverDB 8's
  `vlim` vendor limit (`02_CANDIDATES.md` A).
- **Contract blockers, fixed in the re-vendor commit:** the DebugLog, ForeverDB and Options stand-ins
  gain the new members (surface parity); `test_foreverdb_loads` joins `tests/run.lua`;
  `tests/test_disabled.lua` fires the scheduler frame's `PLAYER_ENTERING_WORLD` as the client does; the
  `itemSearchTipCold` ceiling moves 26196 -> 26514 for ForeverDB 8's `vendorInfo` (+317, the library's;
  `docs/performance.md`).
- **Contract changes needing no edit:** the SearchBox debounce (no suite types and asserts at once) and
  Skin 20's shown-only repaint.
- **Icons:** `LibKa0s icons: all (icon browser).` kept; nothing pruned; the 362 sound files stay out (no
  sounds line). README credits unchanged (all three sets still ship).
- **Adopted here:** nothing. Every candidate is `adopt: PL-R-ItemSearch`. **Declined:** none. No issue
  filed.
- **Gates** (`KA0S_KIT_CLIENT=forever ka0s-bounded lua tests/run.lua`; `ka0s-bounded luacheck .`;
  `ka0s-bounded lua tests/perf.lua`): 806 passed, 0 failed, 1 skipped (807 total); luacheck 0/0 in
  142 files; perf exit 0.
