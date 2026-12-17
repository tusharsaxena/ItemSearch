# Analysis — 20261217-221938

- **Addon:** Ka0s Item Search 2.0.0 → 2.1.0 (release run, `--release 2.1.0`; the manifest's `addonVersion` is 2.0.0 because the run gates the bump before any file changes)
- **Verdict:** green
- **Commit:** cb5be58 (feat/2026-12-17-release-2.1.0), clean tree
- **Previous run:** 20261210-233442 (the 2.0.0 release run, at 4257667)

## Headline

Green under the Forever kit profile, the only profile this Forever-only addon runs
([`manifest.json`](manifest.json)). This is the 2.1.0 release record, and it passes all six release
gates: lint, tests, perf and complexity at pass, 0 functions above CCN 15, `blindFiles` 0 and
`crashedFiles` 0. Since 2.0.0 the suite grew by 41 cases (four new suite files: the fold, the grip lock,
the fade and the section icons), and the hover bytes rose with IS-9's quest lines, still under the
ceilings `f24a55c` set. One thing to act on: `modules/ItemSearchWindow.lua` grew to 1357 lines, past the
1250 that its disposition set as the trigger to split the right pane (see Actions).

The first gate run on 2026-12-17 (`20261217-214542`, the same commit) was refused as part of the
collection-wide release, which stopped because 15 of the 21 addons failed the gate. That run passed
every gate here, so this repo has no REL-FIX commits. Its record is in Ka0sAddonsCommonTasks
`docs/2026-12-17-RELEASE_2_1_0/inputs/gate-run-1-refused/ItemSearch/`. This run is the re-run, and it is
the release bundle.

## Suites

Every row links its artifact, so a reader can get from a figure to the evidence in one click. A
skipped suite links nothing — there is no artifact — and says what was not measured.

| Suite | Status | Result | Artifact | Moved since 20261210-233442 |
|---|---|---|---|---|
| lint | pass | 0 warnings / 0 errors in 111 files | [`lint.txt`](lint.txt) | 105 → 111 files |
| tests | pass | 593 passed, 1 skipped, 0 failed, 594 total | [`tests.txt`](tests.txt) · [`test-cases.md`](test-cases.md) | 553 → 594 cases; skips still 1 |
| perf | pass | 7 scenarios | [`perf.txt`](perf.txt) · [`perf.json`](perf.json) | hover bytes up (COLD +2616.2, WARM +1264.0); window repaint and the rest unchanged |
| complexity | pass | see below | [`complexity.txt`](complexity.txt) | NLOC +1321, functions +152; avg NLOC 6.7 → 6.8, avg CCN and max CCN unchanged |

**Complexity is reported in full**, because a single figure cannot be compared across a change in
size. Every value is from [`manifest.json`](manifest.json)'s `suites.complexity` and the footer of
[`complexity.txt`](complexity.txt):

| Metric | Value |
|---|---|
| Total NLOC | 22732 |
| Functions | 3067 |
| Avg NLOC / function | 6.8 |
| Avg CCN | 2.6 |
| Max CCN | 15 |
| Avg tokens / function | 68.1 |
| Warnings (CCN > 15) | 0 |
| Warning rate (`Fun Rt` / `nloc Rt`) | 0.00 / 0.00 |
| Files in the 1000–1500 band | 5 |
| Files over the 1500 cap | 0 |
| Blind files (parity mismatch) | 0 |
| Crashed files (lizard raised) | 0 |

The run is sighted (`blindFiles` 0) and nothing crashed (`crashedFiles` 0).

**tests:** the one skip is the kit's diagnostics-contract case for an addon that opts out of the
report turning logging on ([`tests.txt`](tests.txt)). This addon keeps the default, so the case does
not apply. The skip predates this run. It counts in neither the passed figure nor the failed one.

**Profile:** the bundle ran under `KA0S_KIT_CLIENT=forever` (clients-§6, clients-§9). No Retail run was
made, because the addon load-gates Retail out and has no Retail path to test.

## What moved

- **lint:** still 0 warnings and 0 errors, over 105 → 111 files (the new suites and
  `modules/ItemSearchHeadIcons.lua` among them); the `.luacheckrc` exclusions did not change.
- **tests:** 553 → 594 cases (+41), 552 → 593 passed ([`test-cases.md`](test-cases.md)):
  - new files: `test_item_search_fold` 10 (the window's minimize), `test_item_search_grip_lock` 8
    (a locked window's grip), `test_item_search_fade` 7 (the window fade) and
    `test_item_search_head_icons` 6 (IS-7's section icons);
  - grown: `test_test_mode` 20 → 25 (the TS and TS2 canned states), `test_item_search` 38 → 40,
    `test_item_search_tip` 41 → 43 (IS-9's quest relations) and `test_database` 4 → 5 (schema v2).
- **perf:** the same 7 scenarios. Bytes per iteration: `itemSearchTipCold` 22971.7 → 25587.9 and
  `itemSearchTipWarm` 7259.3 → 8523.3, both from IS-9's Reward from line, now drawn by default and
  copied live on each hover (`f24a55c` measured the cause and raised the ceilings to COLD 25612 and
  WARM 8548). `windowRenderOff` 1656.2, `windowRenderOn` 1656.9, `tooltipFillOnly` 544.7,
  `itemSearchTipAsk` 0.6 and `settingsRead` 0 did not move ([`perf.txt`](perf.txt)). Timings are
  orientation only.
- **complexity:** NLOC 21411 → 22732 and functions 2915 → 3067, from the fold, the fade, IS-7, IS-9 and
  their suites. Avg NLOC 6.7 → 6.8, avg tokens 67.6 → 68.1, avg CCN 2.6 held. Max CCN 15 and 0
  warnings, as before. The band holds the same 5 files, all larger: `modules/ItemSearchModel.lua`
  1117 → 1198, `modules/ItemSearchTip.lua` 1291 → 1305, `modules/ItemSearchWindow.lua` 1156 → 1357,
  `tests/test_item_search_tip.lua` 1194 → 1271 and `tests/test_item_search_window.lua` 1249 → 1250.

## Complexity watch list

### Functions `lizard` warned on

| Function | CCN | Location | Disposition |
|---|---|---|---|

None. A release run cannot have one: the gate it passed is zero functions above CCN 15.

### Files by `layout-§1` band

| Band | File | LOC | Disposition |
|---|---|---|---|
| 1000–1500 (on notice) | `modules/ItemSearchModel.lua` | 1198 | accepted (carried forward); split by concern if it reaches 1250. Second release run in the band |
| 1000–1500 (on notice) | `modules/ItemSearchTip.lua` | 1305 | peeled (carried forward); split by concern if it reaches 1400. Second release run in the band |
| 1000–1500 (on notice) | `modules/ItemSearchWindow.lua` | 1357 | **trigger fired**: past the 1250 set to split the right pane (the fold, the fade, the folded marker, the grip lock). The split is owed. Second release run in the band |
| 1000–1500 (on notice) | `tests/test_item_search_tip.lua` | 1271 | accepted (carried forward); split by concern if it reaches 1400. Second release run in the band |
| 1000–1500 (on notice) | `tests/test_item_search_window.lua` | 1250 | accepted (carried forward): case count, not tangle. Second release run in the band |

The full dispositions are in [`../RESULTS.md`](../RESULTS.md). Nothing newly crossed at this run: the
runner's carried cell called `tests/test_item_search_tip.lua` "newly crossed", but it was in the band
at 1194 at the 2.0.0 release run, and the cell now says so. No **Accepted** entry has reached three
consecutive release runs: the 0.1.0 release record (`20261128-003221`) had no file in the band, so
every entry is at two (2.0.0, 2.1.0).

## Preview and simulation data

- **Answer:** Refreshed
- **Asked:** 2026-12-17, by `/dev-copilot:bump-version` (owner answer given in conversation, for all 21 addons)
- **Files reviewed:** test-mode data `modules/TestMode.lua`; suite `tests/test_test_mode.lua`. No
  simulator: no file name matches `sim` and no file loads `LibKa0s-Sim-1.0`. No placeholder table
  outside `tests/`. Dropped as a false match: `media/screenshots/showcase/social-preview.png` (a
  showcase image).
- **Commits since `2.0.0-release` touching them:** 9, against 16 that touched `core/`, `modules/` or
  `settings/`
- **Note:** refreshed twice in this release. The 2026-12-14 test-sim pass (`docs/test-sim/2026-12-14/`)
  added the canned states for IS-9 and IS-7 (TS-1 `4012dfc`, TS-2 `7641658`, TS-3 `b4c06f2`, TS-4
  `5416ac1`, TS-6 `6168c7f`). The TS2 pass of the 2026-12-16 pre-release run (`docs/test-sim/2026-12-16/`,
  merged 2026-12-17) covered the fade and the grip lock: `19962d5` (TS2-0, the re-look), `bfe9215`
  (TS2-1, test mode's edges through the live window fade), `437a949` (TS2-2, test mode expanding a
  folded, locked window keeps no grip) and `8a454d2` (TS2-3, docs and `modules/TestMode.lua`).

## Showcase

Showcase: captured at bef26b4 (2026-12-12), 17 UI commits since

Re-run /dev-copilot:wow-screenshot-showcase to refresh the screenshots.

## Actions

1. `modules/ItemSearchWindow.lua` (1357): its split trigger (1250) fired in this release. Peel the
   right pane into its own file before the next release. New here.
2. Hover bytes sit just under the ceilings `f24a55c` set in `tests/perf.lua` (COLD 25612, WARM 8548,
   per `docs/performance.md`): 25587.9 / 8523.3 at this run, a margin of about 24 bytes each. Any
   further tooltip line will cross them. No action now; recorded so the next run sees the margin.
3. `tests/test_item_search_window.lua` (1250) still has no split trigger in its disposition, as earlier
   runs noted.
