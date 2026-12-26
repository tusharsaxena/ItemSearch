# Analysis — 20261226-134324

- **Addon:** SearchMaster 3.0.0 → 2.2.0 (release run; this morning's 3.0.0 release re-versioned)
- **Verdict:** green
- **Commit:** 1dc579f (master)
- **Previous run:** 20261226-120630 (the 3.0.0 release run)

## Headline

This is the 2.2.0 release run. The owner ruled that every addon ships as 2.2.0, so this morning's 3.0.0
release is re-versioned: 2.2.0 is a minor step from the 2.1.0 that shipped as Ka0s Item Search. Nothing
but the 3.0.0 version strings and the pre-release record changed since the previous run. All four suites
pass on a clean tree, no function is above CCN 15, and there are no blind or crashed files
([`manifest.json`](manifest.json)), so all six release-gate conditions hold on the first run. Search
Master is Forever-only (the roster's Clients value): `tests/client_pin.lua` pins every run to the Forever
profile (clients-§9), so there is no second profile to run. Frame budgets hold 82 of 82.

## Suites

| Suite | Status | Result | Artifact | Moved since 20261226-120630 |
|---|---|---|---|---|
| lint | pass (gates the run and the commit) | 0 warnings / 0 errors in 156 files | [`lint.txt`](lint.txt) | unchanged |
| tests | pass (gates the run and the commit) | 982 passed, 1 skipped, 0 failed, 983 total | [`tests.txt`](tests.txt) · [`test-cases.md`](test-cases.md) | unchanged (983) |
| perf | pass (recorded; gates the tag, not the commit) | 17 scenarios, budgets 82/82 | [`perf.txt`](perf.txt) · [`perf.json`](perf.json) | same scenarios and checks; figures within noise |
| complexity | pass (recorded; gates the tag, not the commit) | see below | [`complexity.txt`](complexity.txt) | unchanged |

| Metric | Value |
|---|---|
| Total NLOC | 38925 |
| Functions | 5029 |
| Avg NLOC / function | 7.2 |
| Avg CCN | 2.7 |
| Max CCN | 15 |
| Warnings (CCN > 15) | 0 |
| Warning rate (`Fun Rt` / `nloc Rt`) | 0.00 / 0.00 |
| Files in the 1000–1500 band | 8 |
| Files over the 1500 cap | 0 |
| Blind files (parity mismatch) | 0 |
| Crashed files (lizard raised) | 0 |

Every suite is a clean pass. The one skip is the standing one the previous run carried.

## What moved

- **lint:** nothing; 0/0 in 156 files both times.
- **tests:** nothing; 983 cases, 0 failed.
- **perf:** the same 17 scenarios and 82 budget checks. `api/iter` is identical in every scenario.
  `bytes/iter` moved by well under 1% in a few creature scenarios (`npcTipCold` 12800.8 → 12810.4,
  `npcWindowShowMany` 511233.9 → 511130.2, `npcWindowShowWorld` 173409.4 → 173536.1), allocation noise
  on an unchanged tree. `ms/iter` moved within noise in both directions; the largest, `npcWindowShowWorldAll`
  18.89 → 25.11, ran with the machine's bounded slots shared with other runs. The tightest budgets by ms
  share: `itemShowColdMany` 21.238 of 32, `npcIndexStep` 6.436 of 10, `recipeIndexStep` 5.754 of 10,
  `npcHoverIconsFirst` 17.162 of 32; none over.
- **complexity:** nothing; NLOC 38925, 5029 functions, Max CCN 15, the same eight band files at the same
  lengths.

## Complexity watch list

### Functions `lizard` warned on

| Function | CCN | Location | Disposition |
|---|---|---|---|

None.

### Files by `layout-§1` band

The same eight files at the same lengths as the 3.0.0 run: `modules/ItemSearchModel.lua` (1307),
`modules/ItemSearchTip.lua` (1452), `modules/ItemSearchVerdict.lua` (1087), `modules/ItemSearchWindow.lua`
(1436), `modules/NPCSearchModel.lua` (1217), `tests/test_item_search_tip.lua` (1286),
`tests/test_item_search_window.lua` (1455) and `tests/test_npc_search_tip.lua` (1288). This run is the
3.0.0 release again under a new number, not a further release, so no shelf-life count advances; each
disposition in `RESULTS.md` is carried with a line saying so.

## Preview and simulation data

- **Answer:** Refreshed
- **Asked:** 2026-12-26, by `/dev-copilot:bump-version` (carried from the 3.0.0 release run
  `20261226-120630`, whose answer the run lead gave on the owner's behalf; nothing it covers changed
  since)
- **Files reviewed:** test-mode data: `modules/TestMode.lua`, `modules/TestModeCreatures.lua`; suites:
  `tests/test_test_mode.lua`, `tests/test_npc_test_mode.lua`. There is no simulator: Search Master has
  test mode (canned items, creatures and quests) and no Sim mode.
- **Commits since the previous release touching them:** 15 (`<since>` is the `2.1.0-release` tag). The
  two commits since the previous run (`6840a4e` Release 3.0.0, `1dc579f` the pre-release record) touch
  none of them.
- **Note:** Refreshed by the test and sim re-look of 2026-12-26 (`docs/test-sim/2026-12-26/`): `e06b1f5`
  (TS3-1 to TS3-6) and `d2605ed` (TS3-4).

## Showcase

Showcase: captured at 2b36208 (2026-12-25), 5 commits touching `core/`, `modules/` or `settings/` since
(the previous run's count plus `370eb26`'s helper splits and `6840a4e`, which changed only the version
constant)

Re-run /dev-copilot:wow-screenshot-showcase to refresh the screenshots.

## Actions

1. `modules/ItemSearchWindow.lua`: the right-pane split, owed since the 2.1.0 run, before the next
   feature lands in it.
2. `modules/ItemSearchTip.lua` and `modules/ItemSearchModel.lua`: their triggers fired; peel the line
   paint and the quest relations next.
3. `tests/test_item_search_tip.lua` and `tests/test_item_search_window.lua`: owed a split or a tracked
   deviation ID (anti-pattern #53).
4. B11 was waived by the owner for this release: an in-game capture with item and creature hovers is
   owed (`docs/pre-release-checklist/2026-12-26/02_OWED.md`).
