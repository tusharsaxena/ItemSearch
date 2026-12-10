# Analysis — 20261210-233442

- **Addon:** Ka0s Item Search 0.1.0 → 2.0.0 (release run, `--release 2.0.0`)
- **Verdict:** green
- **Commit:** 4257667 (feat/2026-12-10-release-2.0.0)
- **Previous run:** 20261210-023109

## Headline

Green under the Forever kit profile, the only profile this Forever-only addon runs
([`manifest.json`](manifest.json)). This is the 2.0.0 release record, and it passes all six release
gates: lint, tests, perf and complexity at pass, 0 functions above CCN 15, `blindFiles` 0 and
`crashedFiles` 0. Since the previous run one perf case was added and `modules/ItemSearchTip.lua` grew by
10 lines. Perf timings rose on a loaded host while bytes held. Nothing blocks the tag.

## Suites

Every row links its artifact, so a reader can get from a figure to the evidence in one click. A
skipped suite links nothing — there is no artifact — and says what was not measured.

| Suite | Status | Result | Artifact | Moved since 20261210-023109 |
|---|---|---|---|---|
| lint | pass | 0 warnings / 0 errors in 105 files | [`lint.txt`](lint.txt) | unchanged |
| tests | pass | 552 passed, 1 skipped, 0 failed, 553 total | [`tests.txt`](tests.txt) · [`test-cases.md`](test-cases.md) | 552 → 553 cases; skips still 1 |
| perf | pass | 7 scenarios | [`perf.txt`](perf.txt) · [`perf.json`](perf.json) | hover bytes unchanged; window repaint −1.7 / −1.9 bytes; timings up on a loaded host |
| complexity | pass | see below | [`complexity.txt`](complexity.txt) | NLOC +23, functions +4; averages and max CCN unchanged |

**Complexity is reported in full**, because a single figure cannot be compared across a change in
size. Every value is from [`manifest.json`](manifest.json)'s `suites.complexity` and the footer of
[`complexity.txt`](complexity.txt):

| Metric | Value |
|---|---|
| Total NLOC | 21411 |
| Functions | 2915 |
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

The run is sighted (`blindFiles` 0) and nothing crashed (`crashedFiles` 0).

**tests:** the one skip is the kit's diagnostics-contract case for an addon that opts out of the
report turning logging on ([`tests.txt`](tests.txt), line 495). This addon keeps the default, so the
case does not apply. The skip predates this run. It counts in neither the passed figure nor the
failed one, and at the release gate it is NOT EVALUATED, not failed.

**Profile:** the bundle ran under `KA0S_KIT_CLIENT=forever` (clients-§6, clients-§9). No Retail run was
made, because the addon load-gates Retail out and has no Retail path to test.

## What moved

- **lint:** still 0 warnings and 0 errors over 105 files; the `.luacheckrc` exclusions did not change.
- **tests:** 552 → 553 cases, 551 → 552 passed. The new case is `test_perf` 5 → 6, "perf: tooltipBlock
  names the bracket the hover ran in, false at top level and windowRender inside the window", from
  PF-IS-01 ([`test-cases.md`](test-cases.md)).
- **perf:** the same 7 scenarios. Bytes per iteration: `itemSearchTipCold` 22971.7, `itemSearchTipWarm`
  7259.3, `tooltipFillOnly` 544.7 and `itemSearchTipAsk` 0.6 (unchanged), `windowRenderOff`
  1657.9 → 1656.2 and `windowRenderOn` 1658.8 → 1656.9, `settingsRead` still 0 ([`perf.txt`](perf.txt)).
  Milliseconds per iteration rose by about 1.7× in six of seven scenarios (for example
  `itemSearchTipCold` 0.28564 → 0.49890), and `tooltipFillOnly` held at 0.0064. The run waited for a
  slot while all eight bounded slots were busy, and the bytes did not move, so this reads as host load
  rather than code. Timings are orientation only.
- **complexity:** NLOC 21388 → 21411 and functions 2911 → 2915, from PF-IS-01's bracket note and its
  case. Averages held (6.7 NLOC, 2.6 CCN, 67.6 tokens). Max CCN 15 and 0 warnings, as before. The band
  still holds the same 5 files; `modules/ItemSearchTip.lua` went 1281 → 1291 and the other four kept their
  line counts.

## Complexity watch list

### Functions `lizard` warned on

| Function | CCN | Location | Disposition |
|---|---|---|---|

None.

### Files by `layout-§1` band

| Band | File | LOC | Disposition |
|---|---|---|---|
| 1000–1500 (on notice) | `modules/ItemSearchModel.lua` | 1117 | accepted — the pure model as it moved from Drop Watcher; split by concern if it reaches 1250 |
| 1000–1500 (on notice) | `modules/ItemSearchTip.lua` | 1291 | peeled — the badge pill moved to `modules/ItemSearchTipBadge.lua`; 1281 → 1291 from PF-IS-01's bracket note; split by concern if it reaches 1400 |
| 1000–1500 (on notice) | `modules/ItemSearchWindow.lua` | 1156 | accepted — the window's frame edge as it moved; split the right pane if it reaches 1250 |
| 1000–1500 (on notice) | `tests/test_item_search_tip.lua` | 1194 | accepted — case count, not tangle; split by concern (badge, block, ask) if it reaches 1400 |
| 1000–1500 (on notice) | `tests/test_item_search_window.lua` | 1249 | accepted — case count, not tangle |

Nothing newly crossed at this run. No **Accepted** entry has reached three consecutive release runs:
this is the second release record, after `20261128-003221`.

## Preview and simulation data

- **Answer:** Refreshed
- **Asked:** 2026-12-10, by `/dev-copilot:bump-version` (owner answer given in conversation)
- **Files reviewed:** test-mode data `modules/TestMode.lua`; suite `tests/test_test_mode.lua`. No
  simulator: no file name matches `sim` and no file loads `LibKa0s-Sim-1.0`. No placeholder table
  outside `tests/`.
- **Commits since the previous release touching them:** 15 (no tag exists; counted from the scaffold
  commit 58e7d55, which set 0.1.0). For scale, 65 commits since 58e7d55 touched `core/`, `modules/` or
  `settings/`.
- **Note:** refreshed by the 2026-12-09 test and sim mode pass (`docs/test-sim/2026-12-09/`). Its fix
  commits on the discovered files: aba7762 (TS-1: test mode holds its canned items, so the verdict panel
  shows), b782165 (TS-2 to TS-7, TS-9, TS-13: the canned set draws every word, tab, kind and role) and
  87d693d (LG: Reset all settings ending test mode is pinned).

## Actions

1. `tests/test_item_search_window.lua` (1249) still has no split trigger in its disposition, as earlier
   runs noted.
2. Hover bytes sit under the ceilings IS-SD-6 set in `tests/perf.lua` (COLD 22996, WARM 7284, ASK 24,
   per `docs/performance.md`): 22971.7 / 7259.3 / 0.6 at this run. No action; recorded so the next run
   can see the margin held.
