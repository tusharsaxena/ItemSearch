# Summary: LibKa0s v1.124.1 -> v1.129.0

- **Tag:** v1.124.1 -> v1.129.0. The base is the CLAUDE.md provenance line (3a), agreeing with the last payload
  commit `7df790a`. The per-file minors are in `01_DELTA.md` (3c): 47 files moved or are new, none behind the
  tag after the copy. Kit revision 68 -> 72, in the same commit.
- **Span bundle:** none owed (3h's listing is empty). **Base correction:** none (Step 0 agrees).
- **Diffs:** after the copy and before the prune, all four (`libs/LibKa0s` and `tests/_kit`, with and without
  `--strip-trailing-cr`) were empty against the tag.
- **Icons:** the `LibKa0s icons:` line kept as it was (28 names). The tag's `tools/prune-icons.lua` kept 33 icon
  files and removed 5,809 the copy brought in; sounds none (no `LibKa0s sounds:` line), 362 voice-pack files
  removed. No provenance split. **README credits:** unchanged (the same Open Iconic, Phosphor and Game-icons
  marks ship). **Dead stub mirrors:** none.
- **Free (class A):** TooltipBlock's one-read `LineFont` (warm hover WARM minus FILL ONLY about 0.24 -> 0.20 ms
  offline, IS-43); ForeverDB minor 6 in Item Search's own payload (IS-37) with Full-aware source reads; the
  secret-safe size readers; kit 69 to 72.
- **Contract blockers (3g):** none in behavior. Two parity cases went red on the copy and were fixed in the
  re-vendor commit `71210c6`: the library-absent Slash stub gained `PerfHeldLine` (Slash 24's new instance
  member), and the Options parity case lists `SkinNoticeArm` as a member no page file reaches.
- **Adopted:**
  - `71210c6` RV-ItemSearch + IS-37: the re-vendor.
  - `51cf877` IS-43: the warm hover re-measured (`docs/performance.md`).
  - `296e32d` the function tooltip on Waypoints (ISS-LK133); smoke IS-39.
  - `025e794` `gapBelow` under Section order's help (ISS-LK127); smoke IS-40.
  - `8a45acb`, `eee066f`, `36cb853`, `578572f`, `fd9be5b` IS-46 + ISS-IS8: `LibKa0s-Recipes-1.0` in place of the
    local recipe table, gathering nodes, generator and pytest seed gate; smoke IS-41.
  - `3977787` the Slash descriptor's `isPerfHeld` (LIB-ABT-6); smoke DIAG-3.
- **Declined (13 rows, no GitHub issue):** B4 (two rows), B5 to B14 and C2 of `02_CANDIDATES.md`, recorded in the
  run's `plan-data/declines/ItemSearch.md` for `DECLINES.md`.
- **Skipped or unreached:** none. The in-client `tooltipBlock` capture IS-43 asks for needs the game; it is an
  exception row in the run's `plan-data/exceptions/ItemSearch.tsv`.
- **Gates** (luacheck through `ka0s-bounded`; the suite as `KA0S_KIT_CLIENT=forever`):
  - `71210c6`: luacheck 0/0 in 106 files; 527 passed, 0 failed, 1 skipped (528); pytest 12 passed.
  - `51cf877`: the same.
  - `296e32d`: 530 passed (531); pytest 12. `025e794`: 531 passed (532); pytest 12.
  - `8a45acb`: 533 passed (534), luacheck 0/0 in 107 files. `eee066f`: 536 passed (537), 108 files.
  - `36cb853`: 539 passed (540). `578572f` (README badge only) was committed on `36cb853`'s green run without a
    fresh one; the next commit's gate covers it.
  - `fd9be5b`: 534 passed, 0 failed, 1 skipped (535), luacheck 0/0 in 105 files; no pytest gate any more.
  - `3977787`: 535 passed (536), luacheck 0/0 in 105 files.
  - No authored file over 1,500 lines at any gate.
