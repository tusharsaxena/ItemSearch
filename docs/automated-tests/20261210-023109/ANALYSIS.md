# Analysis — 20261210-023109

- **Addon:** Ka0s Item Search 0.1.0
- **Verdict:** green
- **Commit:** 27c0aac (feat/2026-12-10-side-findings)
- **Previous run:** 20261209-220459

## Headline

Green under the Forever kit profile, the only profile this Forever-only addon runs
([`manifest.json`](manifest.json)). The run is labeled `side-findings`. It records the IS-SD-6 fix
and is not a `--release` record, since no version was bumped. All four suites pass, complexity has
0 warnings, max CCN 15, 0 blind files and 0 crashed files, so the release gate would still pass on
this bundle. One case was added. The pre-load hover (`itemSearchTipAsk`) fell from 768.6 to 0.6
bytes an iteration. The cold and warm hovers did not move, and they now carry byte ceilings in
`tests/perf.lua`, all three under them in this run. The single skip is NOT EVALUATED at the tag, as
before.

## Suites

Every row links its artifact, so a reader can get from a figure to the evidence in one click. A
skipped suite links nothing — there is no artifact — and says what was not measured.

| Suite | Status | Result | Artifact | Moved since 20261209-220459 |
|---|---|---|---|---|
| lint | pass | 0 warnings / 0 errors in 105 files | [`lint.txt`](lint.txt) | unchanged |
| tests | pass | 551 passed, 1 skipped, 0 failed, 552 total | [`tests.txt`](tests.txt) · [`test-cases.md`](test-cases.md) | 551 → 552 cases; skips still 1 |
| perf | pass | 7 scenarios | [`perf.txt`](perf.txt) · [`perf.json`](perf.json) | `itemSearchTipAsk` 768.6 → 0.6 bytes/iter; every other byte figure unchanged |
| complexity | pass | see below | [`complexity.txt`](complexity.txt) | NLOC +22, functions +2; averages and max unchanged |

**Complexity is reported in full**, because a single figure cannot be compared across a change in
size. Every value is from [`manifest.json`](manifest.json)'s `suites.complexity` and the footer of
[`complexity.txt`](complexity.txt):

| Metric | Value |
|---|---|
| Total NLOC | 21388 |
| Functions | 2911 |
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

The kit is revision 41 or later (both `blindFiles` and `crashedFiles` are present), so these
figures are sighted.

Every suite passed cleanly. The one skipped case
([`tests.txt`](tests.txt), "diagnostics contract: an addon that opts out lands the report and leaves
logging off") is the kit's declared skip for an addon that keeps the default
`Kit.diagnostics.enablesLogging`. It was there before this run and is not a regression.

## What moved

- **lint:** 0/0 over 105 files, as before.
- **tests:** 551 → 552 cases. The new one is "item search: before the load the state asks the
  adapter's Status() once a session, not once a hover (IS-SD-6)" in `tests/test_item_search.lua`.
  Failed is still 0 and skipped still 1.
- **perf:** `itemSearchTipAsk` went from 768.6 bytes an iteration in the previous run
  (`20261209-220459/perf.txt`) to 0.6 here ([`perf.txt`](perf.txt)). That is IS-SD-6's cut: before
  the load, `IS.State` read LibKa0s-ForeverDB-1.0's `Status()`, which builds a new table, on every
  hover just to read `present`. It now reads `present` once a session. `itemSearchTipCold` 22971.7,
  `itemSearchTipWarm` 7259.3, `tooltipFillOnly` 544.7, `windowRenderOff` 1657.9, `windowRenderOn`
  1658.8 and `settingsRead` 0.0 bytes an iteration did not move. Timings are not compared across runs.
  `tests/perf.lua` now holds three byte ceilings: `itemSearchTipCold` 22996, `itemSearchTipWarm` 7284
  and `itemSearchTipAsk` 24. A breach fails the perf suite, and none was breached here.
- **complexity:** NLOC 21366 → 21388 and functions 2909 → 2911 (the new test case and its wrapper).
  Avg NLOC 6.7, avg CCN 2.6, max CCN 15, avg tokens 67.6, 0 warnings and 5 band files did not move.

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

None of the five moved since the previous run, and the runner carried every disposition forward.
No entry is new.

## Actions

1. The cold hover's +672 bytes since the LibKa0s v1.129.0 re-vendor come from LibKa0s-ForeverDB-1.0
   minor 5's `ItemSources` (its `vendorInfo` and `origin` tables), and Item Search does not read
   either yet (side finding IS-SD-1). Trimming that is the library's job. The finding is recorded in
   `docs/performance.md` (IS-SD-6) and has not been filed as an issue. It is new here.
