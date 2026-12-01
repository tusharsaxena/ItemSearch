# Summary: LibKa0s v1.120.0 -> v1.124.0

- **Moved:** v1.120.0 (base, from the CLAUDE.md provenance line) to the tag v1.124.0 (`d77d4858`).
  Kit revision 67 -> 68. Per-file minors in `01_DELTA.md` (3c); no file is behind and none was removed
  upstream.
- **Copied:** both payloads whole from `git -C ../LibKa0s archive v1.124.0 LibKa0s testkit tools`, then
  pruned with the tag's own `tools/prune-icons.lua`, run from the repo root. The provenance line rolls to
  v1.124.0 in `CLAUDE.md`, `docs/ARCHITECTURE.md` and `docs/module-map.md`.
- **Both diffs after the copy:** `diff -r --strip-trailing-cr` of the extract's `testkit/` against
  `tests/_kit/` is empty. Against `libs/LibKa0s/` it lists only `Only in <extract>/LibKa0s/media/icons...`
  rows (the undeclared icons) and `Only in <extract>/LibKa0s/media: sounds` (no `LibKa0s sounds:` line, so
  no pack ships). No file differs in content.
- **Interrupted first attempt:** the item's first agent copied the payload but its prune stopped part way,
  leaving about 3,300 undeclared icons and the sound packs untracked on disk. The resumed item re-copied
  the missing media from the extract and ran the prune once over the whole catalog: icons kept the 28
  declared names (33 files with the set attribution files), sounds removed 362 files.
- **Icons:** the `LibKa0s icons:` line kept as it stands (28 names). No README credit changed.
- **Blockers fixed in the re-vendor commit** (`01_DELTA.md`, *Blockers*):
  1. `tests/run.lua` declares the kit suite `test_toc_paths` (kit revision 68).
  2. `tests/test_surface_parity.lua` ignores the five Options 39 icon chooser members (`IconChooser`,
     `IconChooserLease`, `IconChooserStandDown`, `IconChooserStandUp`, `IconChooserIsStoodDown`), which no
     page file reaches.
- **Span bundle:** `docs/revendor/2026-12-01-v1.119.0-v1.119.0/` back-fills v1.119.0, the tag vendored at
  birth by the scaffold `58e7d55`, which had no bundle of its own (Step 3h).
- **Gate:** `KA0S_KIT_CLIENT=forever ka0s-bounded lua tests/run.lua` 496 passed, 0 failed, 1 skipped
  (497 total; the skip is the kit's declared diagnostics opt-out case). `ka0s-bounded luacheck .` 0 warnings
  / 0 errors in 103 files. `python3 -m pytest -q tools/seeds` 12 passed. No Lua file outside `libs/` passes
  1,500 lines (largest `tests/test_item_search_tip.lua`, 1,367). `docs/test-cases.md` regenerated (Total
  496) and the README badge moved to 496/496.
- **Adoptions:** none in the re-vendor commit. Milestone M2 of the collection run adds `02_CANDIDATES.md`
  (seven candidates), `03_DECISIONS.md` (six adopted, one declined) and `04_EXECUTION_PLAN.md` (three items),
  landed with RV124A-IS.
  - **RV124A-IS** (the clear wins): `Core.PixelSize` for the separator's pixel (`pixelsize`); both tooltip rules
    through the library's `PlaceOr` and item tooltips kept placed by `FollowGrowth`, the host's growth-follow
    machinery retired (`placeor-followgrowth`); every leave hides the game tooltip only while the control left still
    owns it, through `RT.HideFor` on the library's `HideFor`, the window's close still unconditional (`hidefor`); the
    lock mark's face through its own `SetArt` (`lockmark-setart`). Seven new cases. Gate:
    `KA0S_KIT_CLIENT=forever ka0s-bounded lua tests/run.lua` 503 passed, 0 failed, 1 skipped (504 total);
    `ka0s-bounded luacheck .` 0 / 0 in 103 files; `python3 -m pytest -q tools/seeds` 12 passed; no Lua file outside
    `libs/` past 1,500 lines (largest `tests/test_item_search_tip.lua`, 1,382). `docs/test-cases.md` regenerated
    (Total 503), the README badge at 503/503. Smoke owed: WINDOW-6, IS-28.
  - **HB-IS** (header mark badges, option A) and **TB-IS** (TooltipBlock full port): the owner's rulings, next in
    the chain.
  - **Declined:** `showlines` (not chosen by the owner); no issue filed.
