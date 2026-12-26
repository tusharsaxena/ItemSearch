# Analysis — 20261226-120630

- **Addon:** SearchMaster 2.1.0 → 3.0.0 (release run; 2.1.0 shipped as Ka0s Item Search)
- **Verdict:** green
- **Commit:** 370eb26 (master)
- **Previous run:** 20261217-221938 (the 2.1.0 release run)

## Headline

This is the 3.0.0 release run. All four suites pass on a clean tree, no function is above CCN 15, and there are no blind or crashed files ([`manifest.json`](manifest.json)), so all six release-gate conditions hold. Search Master is Forever-only (the roster's Clients value): `tests/client_pin.lua` pins every run to the Forever profile (clients-§9), so there is no second profile to run. The perf suite now checks frame budgets, 82 of 82 within.

A first `--release 3.0.0` run at ba2c3a0 (20261226-111839, set aside unrecorded) failed two suites. Complexity warned on 21 functions: 18 in addon modules (the worst `NPC.LiveDrops` at CCN 32, `NPC.Related` 26, `onUnit` 25, `NPC.StaticFacts` 24 and the creature index `tick` 24) and 3 in the addon's own tests. Perf failed one budget on wall time alone, `npcIndexStep` at 11.8 of 10 ms, with the machine's eight slots busy. 370eb26 split every one of the 21 into named local helpers with no behavior change, keeping the item tooltip's line paint flat so `itemHoverFirstIdle` stays under its byte ceiling. This run measured that tree, and `npcIndexStep` is within.

## Suites

| Suite | Status | Result | Artifact | Moved since 20261217-221938 |
|---|---|---|---|---|
| lint | pass (gates the run and the commit) | 0 warnings / 0 errors in 156 files | [`lint.txt`](lint.txt) | 111 → 156 files |
| tests | pass (gates the run and the commit) | 982 passed, 1 skipped, 0 failed, 983 total | [`tests.txt`](tests.txt) · [`test-cases.md`](test-cases.md) | 594 → 983 cases |
| perf | pass (recorded; gates the tag, not the commit) | 17 scenarios, budgets 82/82 | [`perf.txt`](perf.txt) · [`perf.json`](perf.json) | 7 → 17 scenarios; frame budgets new (none at the previous run) |
| complexity | pass (recorded; gates the tag, not the commit) | see below | [`complexity.txt`](complexity.txt) | NLOC 22732 → 38925, functions 3067 → 5029; avg CCN 2.6 → 2.7, max 15 → 15 |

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

Every suite is a clean pass.

## What moved

This is the biggest release since the addon began: 163 commits since 2.1.0, among them NPC search (#10), the window redesign, the rename to Search Master and the Still need, common turn-in and In your log work (#15, #16, #17).

- **lint:** still 0/0; 45 more files in scope (111 → 156), most of them the NPC search modules and their suites.
- **tests:** 594 → 983 cases ([`test-cases.md`](test-cases.md)): the creature model, tooltip and window views, the search tabs and lazy tabs, the badge passes, the stepped indexes and loads, the Wowhead link, Still need, common turn-ins, In your log, toys, the rename and the schema v2 → v6 upgrade test (releasing-§2.B10).
- **perf:** 10 new scenarios for the creature indexes, the creature tooltip and the creature window views. Of the 7 carried over, the window render doubled its API calls (4 → 8, 6 → 10) and grew 1656 → 2553 bytes with the verdict box and the column grammar (IR-IS-W3, W5), and the item tooltip grew 25588 → 29914 bytes cold and 8523 → 10697 warm with the line roles and heading gaps (IR-IS-T5, FU-IS-HEADGAP*). Each sits inside its frame budget. `tooltipFillOnly` and `itemSearchTipAsk` are unchanged. New this run: 82 frame-budget checks (performance-§13) over the first open and its loads, the search tabs, item and creature shows and tabs, the history, the tooltips cold, warm and after the idle recipe build, and the settings pages; all within.
- **complexity:** max CCN stays 15 and the warnings stay 0, after 370eb26 (see the headline).

## Complexity watch list

### Functions `lizard` warned on

| Function | CCN | Location | Disposition |
|---|---|---|---|

None.

### Files by `layout-§1` band

Three files are new to the band: `modules/ItemSearchVerdict.lua` (959 → 1087, newly crossed) and two files new since 2.1.0, `modules/NPCSearchModel.lua` (1217) and `tests/test_npc_search_tip.lua` (1288). Two triggers fired. `modules/ItemSearchModel.lua` went 1198 → 1307, past its 1250, and `modules/ItemSearchTip.lua` went 1305 → 1452, past its 1400. `modules/ItemSearchWindow.lua` (1436) still owes the right-pane split the 2.1.0 run said was due before this release. Each has its disposition in `RESULTS.md`.

## Preview and simulation data

- **Answer:** Refreshed
- **Asked:** 2026-12-26, by `/dev-copilot:bump-version` (the owner delegated the answer to the run lead)
- **Files reviewed:** test-mode data: `modules/TestMode.lua`, `modules/TestModeCreatures.lua`; suites: `tests/test_test_mode.lua`, `tests/test_npc_test_mode.lua`. There is no simulator: Search Master has test mode (canned items, creatures and quests) and no Sim mode.
- **Commits since the previous release touching them:** 15 (against 115 that touched `core/`, `modules/` or `settings/`; `<since>` is the `2.1.0-release` tag)
- **Note:** Refreshed by the test and sim re-look of 2026-12-26 (`docs/test-sim/2026-12-26/`): `e06b1f5` (TS3-1 to TS3-6: test mode draws In your log's objectives, a ready quest, the common turn-ins and Still need, and offers no Wowhead link on canned creatures and quests) and `d2605ed` (TS3-4: the sample toy carries ForeverDB's quality and class).

## Showcase

Showcase: captured at 2b36208 (2026-12-25), 3 UI commits since

Re-run /dev-copilot:wow-screenshot-showcase to refresh the screenshots.

## Actions

1. `modules/ItemSearchWindow.lua`: the right-pane split, owed since the 2.1.0 run, before the next feature lands in it.
2. `modules/ItemSearchTip.lua` and `modules/ItemSearchModel.lua`: their triggers fired; peel the line paint and the quest relations next.
3. `tests/test_item_search_tip.lua` and `tests/test_item_search_window.lua`: third release run in the band, owed a split or a tracked deviation ID (anti-pattern #53).
4. B11 was waived by the owner for this release: an in-game capture with item and creature hovers is owed (`docs/pre-release-checklist/2026-12-26/02_OWED.md`).
