# Analysis — 20261209-220459

- **Addon:** Ka0s Item Search 0.1.0
- **Verdict:** green
- **Commit:** 1c83666 (feat/2026-12-09-addon-polish)
- **Previous run:** 20261209-191216

## Headline

Green under the Forever kit profile, the only profile this Forever-only addon runs
([`manifest.json`](manifest.json)). This run was made to re-check the release gate (label
`release-gate`; not a `--release` record, since no version was bumped). All four suites pass and
complexity has 0 warnings, max CCN 15, 0 blind files and 0 crashed files, so the one blocker the
previous run named is gone: the diagnostics report's `search` (CCN 21) is split into one reader per
report line. One case was added and nothing else moved. The single skip is NOT EVALUATED at the
tag, as before.

## Suites

Every row links its artifact, so a reader can get from a figure to the evidence in one click. A
skipped suite links nothing — there is no artifact — and says what was not measured.

| Suite | Status | Result | Artifact | Moved since 20261209-191216 |
|---|---|---|---|---|
| lint | pass | 0 warnings / 0 errors in 105 files | [`lint.txt`](lint.txt) | unchanged |
| tests | pass | 550 passed, 1 skipped, 0 failed, 551 total | [`tests.txt`](tests.txt) · [`test-cases.md`](test-cases.md) | 550 → 551 cases; skips still 1 |
| perf | pass | 7 scenarios | [`perf.txt`](perf.txt) · [`perf.json`](perf.json) | hover bytes unchanged; window repaint +1.7 / +1.9 bytes |
| complexity | pass | see below | [`complexity.txt`](complexity.txt) | 1 → 0 warnings; max CCN 21 → 15 |

**Complexity is reported in full**, because a single figure cannot be compared across a change in
size. Every value is from [`manifest.json`](manifest.json)'s `suites.complexity` and the footer of
[`complexity.txt`](complexity.txt):

| Metric | Value |
|---|---|
| Total NLOC | 21366 |
| Functions | 2909 |
| Avg NLOC / function | 6.7 |
| Avg CCN | 2.6 |
| Max CCN | 15 |
| Avg tokens / function | 67.6 |
| Warnings (CCN > 15) | 0 |
| Warning rate (`Fun Rt` / `nloc Rt`) | 0.00 / 0.00 |
| Files in the 1000–1500 band | 5 |
| Files over the 1500 cap | 0 |
| Blind files (parity mismatch) | 0 |
| Crashed files (lizard raised) | 0 |

The run is sighted (`blindFiles` 0) and nothing crashed (`crashedFiles` 0). `search` is now
`search@95-100` at CCN 1, calling `foreverDBLines` (1), `recipesLine` (5), `storeLines` (9) and
`keyLine` (3), with `fullCost` (7) as a helper ([`complexity.txt`](complexity.txt), lines 307–312).

**tests:** the one skip is the kit's diagnostics-contract case for an addon that opts out of the
report turning logging on ([`tests.txt`](tests.txt), line 493). This addon keeps the default, so the
case does not apply. The skip predates this run. It counts in neither the passed figure nor the
failed one, and at the release gate it is NOT EVALUATED.

**Profile:** the bundle ran under `KA0S_KIT_CLIENT=forever` (clients-§6, clients-§9). No Retail run was
made, because the addon load-gates Retail out and has no Retail path to test.

## What moved

- **lint:** still 0 warnings and 0 errors over 105 files; the `.luacheckrc` exclusions did not change.
- **tests:** 550 → 551 cases, 549 → 550 passed. The new case is `test_diagnostics` 5 → 6
  ("the search section's lines, word for word, with every store present and with none"), a
  characterization case written and run green against the old `search` before the split, then kept
  green across it ([`test-cases.md`](test-cases.md)).
- **perf:** the same 7 scenarios. Bytes per iteration: `itemSearchTipCold` 22971.7 and
  `itemSearchTipWarm` 7259.3 (unchanged), `tooltipFillOnly` 544.7 and `itemSearchTipAsk` 768.6
  (unchanged), `windowRenderOff` 1656.2 → 1657.9 and `windowRenderOn` 1656.9 → 1658.8,
  `settingsRead` still 0 ([`perf.txt`](perf.txt)). Timings are orientation only. The hover allocation
  rise the previous run reported (side finding IS-SD-6) is still present at these figures. It came in
  before this changeset and no perf scenario carries a ceiling, so it does not block the tag.
- **complexity:** NLOC 21309 → 21366 and functions 2895 → 2909, from the split and the new case.
  Averages held (6.7 NLOC, 2.6 CCN), and average tokens went 67.7 → 67.6. Max CCN 21 → 15 and
  warnings 1 → 0. The band is unchanged: the same 5 files at the same line counts.

## Complexity watch list

### Functions `lizard` warned on

| Function | CCN | Location | Disposition |
|---|---|---|---|

None.

### Files by `layout-§1` band

| Band | File | LOC | Disposition |
|---|---|---|---|
| 1000–1500 (on notice) | `modules/ItemSearchModel.lua` | 1117 | accepted — the pure model as it moved from Drop Watcher; split by concern if it reaches 1250 |
| 1000–1500 (on notice) | `modules/ItemSearchTip.lua` | 1281 | peeled — the badge pill moved to `modules/ItemSearchTipBadge.lua` (1281 lines here since); split by concern if it reaches 1400 |
| 1000–1500 (on notice) | `modules/ItemSearchWindow.lua` | 1156 | accepted — the window's frame edge as it moved; split the right pane if it reaches 1250 |
| 1000–1500 (on notice) | `tests/test_item_search_tip.lua` | 1194 | newly crossed — accepted: case count, not tangle; split by concern (badge, block, ask) if it reaches 1400 |
| 1000–1500 (on notice) | `tests/test_item_search_window.lua` | 1249 | accepted — case count, not tangle |

No **Accepted** entry has reached three consecutive release runs; one release run is on record,
`20261128-003221`.

## Actions

1. Hover allocation (side finding IS-SD-6): `itemSearchTipCold` / `itemSearchTipWarm` still allocate
   22971.7 / 7259.3 bytes per iteration against 17113.3 / 6088.6 at `20261128-015157`. Bisect with
   `tests/perf.lua` over 62d3e2f, af70fee and 36cb853, then cut it or record why it stays in
   `docs/performance.md`. Not a tag blocker: perf passes and carries no ceiling.
2. `tests/test_item_search_window.lua` (1249) still has no split trigger in its disposition, as the
   previous run noted.
