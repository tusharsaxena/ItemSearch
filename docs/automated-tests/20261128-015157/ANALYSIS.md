# Analysis — 20261128-015157

- **Addon:** Ka0s Item Search 0.1.0
- **Verdict:** green
- **Commit:** da73c74 (feat/2026-11-27-itemsearch-split)
- **Previous run:** 20261128-003221

## Headline

The first record over Item Search's port from Ka0s Drop Watcher (plan task C3, DropWatcher#19) is
green on all four suites under the Forever kit profile: lint 0/0 over 99 files, 445 of 448 cases
passed with three skips, five offline perf scenarios, and no function above CCN 15. The case count
moved from 132 to 448 with the port; the scope is the whole feature. One thing to act on before the
tag, and it is not this addon's to fix: the two vendor-sync payload skips lift only once LibKa0s
v1.119.0 is tagged (plan task G1). Not a release record.

## Suites

| Suite | Status | Result | Artifact | Moved since 20261128-003221 |
|---|---|---|---|---|
| lint | pass | 0 warnings / 0 errors in 99 files | [`lint.txt`](lint.txt) | files 43 → 99 |
| tests | pass | 445 passed, 3 skipped, 0 failed, 448 total | [`tests.txt`](tests.txt) · [`test-cases.md`](test-cases.md) | total 132 → 448, passed 129 → 445, skips 3 → 3 |
| perf | pass | 5 scenarios | [`perf.txt`](perf.txt) · [`perf.json`](perf.json) | 3 → 5 scenarios |
| complexity | pass | see below | [`complexity.txt`](complexity.txt) | NLOC 2688 → 19840 |

| Metric | Value |
|---|---|
| Total NLOC | 19840 |
| Functions | 2588 |
| Avg NLOC / function | 7.0 |
| Avg CCN | 2.6 |
| Max CCN | 15 (`Compat.ChordText`, `core/CompatSearch.lua`; also `Compat.MerchantItems` and `dropRow`, `modules/ItemSearchCells.lua`) |
| Avg tokens / function | 97.0 |
| Warnings (CCN > 15) | 0 |
| Warning rate (`Fun Rt` / `nloc Rt`) | 0.00 / 0.00 |
| Files in the 1000–1500 band | 5 |
| Files over the 1500 cap | 0 |
| Blind files (parity mismatch) | 0 |
| Crashed files (lizard raised) | 0 |

The three skips are unchanged from the previous run: the kit's diagnostics-contract case for an
addon that opts out of the report turning logging on (this addon keeps the default), and
`test_vendor_sync`'s two payload cases, a declared skip until LibKa0s v1.119.0 is tagged (its probe
reads the tagged `Core.lua`). A skip is not a pass at the release gate.

An earlier run of this tree (not committed) measured four functions above CCN 15 that came over from
Drop Watcher, whose own last record predates them: `IST.Paint`, the verdict's `judge`,
`RT.FlushOverlaps` and the window suite's tooltip sweep. Commit da73c74 split each, behavior
unchanged (the hover's `itemSearchTipWarm` stayed 6088.6 bytes), and this run is the one recorded.
The three functions now at 15 are a modifier-order loop (`ChordText`, R11's Ctrl, Alt, Shift order),
a merchant slot reader with its secret guards and legacy rung, and a drop row's cells: guards and
defaults, not tangle.

## What moved

- **lint:** still 0/0; its scope grew from 43 to 99 files with the port (the exclusions are unchanged).
- **tests:** 132 → 448 cases: the Item Search suites moved from Drop Watcher (each on a fresh instance,
  `tests/loader.lua`), the cases cut to what Item Search draws, Drop Watcher's migration and
  Retail-inert cases dropped; new here: R11's key and hint, Review Focus 1 (`test_no_foreverdb`) and 3,
  the Comparison page, test mode (`test_test_mode`). The three skips did not move.
- **perf:** `windowRender` now measures the whole Item Search window's repaint (2720.8 bytes, 6 api
  calls off; 2720.9 and 8 on), where the scaffold's body line measured near nothing; `settingsRead` is
  unchanged at 0 bytes. New: `itemSearchTipCold` 17113.3 bytes and `itemSearchTipWarm` 6088.6 bytes an
  iteration, the hover Drop Watcher measured at 17248 and 6144 under its 17500 and 6500 ceilings.
- **complexity:** NLOC 2688 → 19840 and functions 493 → 2588 with the port; the average CCN rose
  1.9 → 2.6 and the average function 4.2 → 7.0 NLOC (the feature is denser than the scaffold's setup
  files); max CCN 12 → 15, at the limit and not over it.

## Complexity watch list

### Functions `lizard` warned on

| Function | CCN | Location | Disposition |
|---|---|---|---|

None.

### Files by `layout-§1` band

| Band | File | LOC | Disposition |
|---|---|---|---|
| 1000–1500 (on notice) | `core/RecipeReagentsForever.lua` | 1025 | accepted — generated data the TOC loads; its generator packs rows (`recipes.WRAP`) to stay under the cap |
| 1000–1500 (on notice) | `modules/ItemSearchModel.lua` | 1106 | accepted — the pure model as it moved from Drop Watcher; split by concern if it reaches 1250 |
| 1000–1500 (on notice) | `modules/ItemSearchTip.lua` | 1390 | peel next — the badge pill (makeFill .. the badge's draw) is a module of its own before the next feature lands here |
| 1000–1500 (on notice) | `modules/ItemSearchWindow.lua` | 1119 | accepted — the window's frame edge as it moved; split the right pane if it reaches 1250 |
| 1000–1500 (on notice) | `tests/test_item_search_window.lua` | 1087 | accepted — case count, not tangle |

## Actions

1. `tests/test_vendor_sync.lua`: re-run once LibKa0s v1.119.0 is tagged (plan task G1) so the two
   payload cases compare instead of skipping; the release gate needs them. Tracked by the plan's G1.
2. `modules/ItemSearchTip.lua` (1390 lines): move the badge pill into a module of its own before it
   grows; new here.
