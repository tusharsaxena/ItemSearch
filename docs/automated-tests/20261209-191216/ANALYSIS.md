# Analysis — 20261209-191216

- **Addon:** Ka0s Item Search 0.1.0
- **Verdict:** green
- **Commit:** 1efb0ef (feat/2026-12-09-addon-polish)
- **Previous run:** 20261128-015157

## Headline

Green under the Forever kit profile, the only profile this Forever-only addon runs
([`manifest.json`](manifest.json)). Lint is 0/0 over 105 files, and 549 of 550 cases pass with 1
declared skip. The run measured 1efb0ef, 119 commits after the previous record's da73c74. Two things
are owed a look. The diagnostics report's `search` is the first function above CCN 15 in this
addon's record (CCN 21). The tooltip hover allocates more per iteration: 22971.7 bytes cold where
the previous run measured 17113.3, and 7259.3 warm where it measured 6088.6
([`perf.txt`](perf.txt)). Neither gates this run or a commit. Both gate the tag.

## Suites

Every row links its artifact, so a reader can get from a figure to the evidence in one click. A
skipped suite links nothing — there is no artifact — and says what was not measured.

| Suite | Status | Result | Artifact | Moved since 20261128-015157 |
|---|---|---|---|---|
| lint | pass | 0 warnings / 0 errors in 105 files | [`lint.txt`](lint.txt) | scope 99 → 105 files; still 0/0 |
| tests | pass | 549 passed, 1 skipped, 0 failed, 550 total | [`tests.txt`](tests.txt) · [`test-cases.md`](test-cases.md) | 448 → 550 cases; skips 3 → 1 |
| perf | pass | 7 scenarios | [`perf.txt`](perf.txt) · [`perf.json`](perf.json) | 5 → 7 scenarios; hover allocation up (see What moved) |
| complexity | pass | see below | [`complexity.txt`](complexity.txt) | 0 → 1 warning; max CCN 15 → 21 |

**Complexity is reported in full**, because a single figure cannot be compared across a change in
size. Every value is from [`manifest.json`](manifest.json)'s `suites.complexity` and the footer of
[`complexity.txt`](complexity.txt):

| Metric | Value |
|---|---|
| Total NLOC | 21309 |
| Functions | 2895 |
| Avg NLOC / function | 6.7 |
| Avg CCN | 2.6 |
| Max CCN | 21 |
| Avg tokens / function | 67.7 |
| Warnings (CCN > 15) | 1 |
| Warning rate (`Fun Rt` / `nloc Rt`) | 0.00 / 0.00 |
| Files in the 1000–1500 band | 5 |
| Files over the 1500 cap | 0 |
| Blind files (parity mismatch) | 0 |
| Crashed files (lizard raised) | 0 |

The run is sighted (`blindFiles` 0) and nothing crashed (`crashedFiles` 0), so the one warning is a
measurement. It is a regression, not a function measured for the first time. The previous run
measured the same function as `search@53-69` at CCN 12. It now spans lines 53–77 at CCN 21, after
IS-44 added the price-store and learned-recipe counts and IS-46 added the recipes line. Its decisions
are guards and defaults (`type(x) == "table" and … or …`) on each store it reads. The control flow
is not tangled. The fix is one small reader per report line.

**tests:** the one skip is the kit's diagnostics-contract case for an addon that opts out of the
report turning logging on ([`tests.txt`](tests.txt), line 492). This addon keeps the default, so the
case does not apply, and the case above it holds the default. The skip predates this run. It counts in
neither the passed figure nor the failed one, and at the release gate it is NOT EVALUATED.

**Profile:** the bundle ran under `KA0S_KIT_CLIENT=forever` (clients-§6, clients-§9). No Retail run was
made, because the addon load-gates Retail out and has no Retail path to test.

## What moved

- **lint:** still 0 warnings and 0 errors. Its scope grew from 99 to 105 files. The six
  `.luacheckrc` exclusions did not change (`libs/`, `docs/audits/`, `docs/reviews/`,
  `docs/revendor/`, `_dev/`, `tests/_kit/`).
- **tests:** 448 → 550 cases, and 445 → 549 passed. Seven new suite files: `test_locale` (5),
  `test_recipes_seam` (6), `test_item_search_tip_fonts` (7), `test_item_search_tip_block` (10),
  `test_item_search_badge` (5), `test_item_search_header_marks` (6) and `test_toc_paths` (2). The
  biggest growth in existing suites is `test_test_mode` 5 → 20 (the 2026-12-09 test-sim work),
  `test_item_search_settings` 14 → 22 and `test_item_search_tip` 33 → 41. `test_recipe_reagents` (5)
  is gone: the recipe table moved to LibKa0s-Recipes-1.0 (ItemSearch#8), and `test_recipes_seam`
  covers the seam that reads it now. `test_tip_marks` went 4 → 3. Skips went 3 → 1, because
  `test_vendor_sync`'s two payload cases now compare against the tagged library rather than skipping.
  All of these figures are from [`test-cases.md`](test-cases.md).
- **perf:** two new scenarios, `tooltipFillOnly` (8.73 µs, 544.7 bytes per iteration) and
  `itemSearchTipAsk` (33.90 µs, 768.6 bytes). The window repaint allocates less: 2720.8 → 1656.2
  bytes and 6 → 4 api calls with the window off, 2720.9 → 1656.9 bytes and 8 → 6 api calls with it
  on. `settingsRead` still allocates 0 bytes. The hover allocates more. `itemSearchTipCold` went
  17113.3 → 22971.7 bytes per iteration (+34%) and `itemSearchTipWarm` 6088.6 → 7259.3 (+19%). Its
  times rose too, 0.15352 → 0.48051 ms cold and 0.06504 → 0.33659 ms warm, but the runner calls
  timings orientation-only, never compared across runs ([`perf.txt`](perf.txt)). The bytes are the
  machine-independent signal. The range covers the tooltip block's port onto
  LibKa0s-TooltipBlock-1.0 (62d3e2f), the hovered-link badge (af70fee) and the recipes seam
  (36cb853). This run cannot say which of them added the allocation.
- **complexity:** NLOC 19840 → 21309 (+7%) and functions 2588 → 2895 (+12%). The average function
  shrank from 7.0 to 6.7 NLOC and from 97.0 to 67.7 tokens. Average CCN held at 2.6, so the addon
  grew without getting denser. Max CCN went 15 → 21, and the warning count 0 → 1, both from
  `search`. The band still holds 5 files, with two swaps. `core/RecipeReagentsForever.lua` (1025)
  left the repo with the recipe table, and `tests/test_item_search_tip.lua` (1194) crossed in.
  `modules/ItemSearchTip.lua` fell 1390 → 1281 after the badge pill was peeled out.
  `tests/test_item_search_window.lua` grew 1087 → 1249. `modules/ItemSearchWindow.lua` grew
  1119 → 1156 and `modules/ItemSearchModel.lua` 1106 → 1117, both under their 1250 triggers.
- **record:** the runner noted that the newest bundle before this one measured a tree 119 commits
  behind HEAD. This run closes that gap. Both earlier bundles carry an `ANALYSIS.md`.

## Complexity watch list

### Functions `lizard` warned on

| Function | CCN | Location | Disposition |
|---|---|---|---|
| `search` | 21 | `modules/Diagnostics.lua` | **Peel next** — newly crossed (CCN 12 → 21 since `20261128-015157`, via IS-44 and IS-46); dense guarding and defaulting (`type(x) == "table" and … or`), not tangled flow: give each report line (ForeverDB, recipes, prices, learned, key) its own reader |

### Files by `layout-§1` band

| Band | File | LOC | Disposition |
|---|---|---|---|
| 1000–1500 (on notice) | `modules/ItemSearchModel.lua` | 1117 | accepted — the pure model as it moved from Drop Watcher; split by concern if it reaches 1250 |
| 1000–1500 (on notice) | `modules/ItemSearchTip.lua` | 1281 | peeled — the badge pill moved to `modules/ItemSearchTipBadge.lua` (1281 lines here since); split by concern if it reaches 1400 |
| 1000–1500 (on notice) | `modules/ItemSearchWindow.lua` | 1156 | accepted — the window's frame edge as it moved; split the right pane if it reaches 1250 |
| 1000–1500 (on notice) | `tests/test_item_search_tip.lua` | 1194 | newly crossed — accepted: case count, not tangle; split by concern (badge, block, ask) if it reaches 1400 |
| 1000–1500 (on notice) | `tests/test_item_search_window.lua` | 1249 | accepted — case count, not tangle |

No **Accepted** entry has reached three consecutive release runs. One release run is on record,
`20261128-003221`, so the shelf-life rule (automated-tests-§4, anti-pattern #53) does not bind yet.

## Actions

1. `modules/Diagnostics.lua` `search` (CCN 21): give each report line its own small reader, with the
   output unchanged. It must be done before the tag, since the release gate wants zero functions above
   CCN 15. This is new here, filed as side finding IS-SD-5.
2. `modules/ItemSearchTip.lua` and its hover path: find what added about 5.9 KB per cold hover and
   1.2 KB per warm hover since da73c74, then cut it or record why it stays. The window off/on
   scenarios are a comparison: they dropped about 1 KB over the same range. This is new here, filed as
   side finding IS-SD-6.
3. `tests/test_item_search_window.lua` (1249): it sits one line under the 1250 its neighbors use as a
   split trigger, but its own disposition names none. The next disposition change should give it one.
   This is new here.
