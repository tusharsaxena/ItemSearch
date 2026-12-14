# Decisions: LibKa0s v1.131.1 -> v1.132.0

No owner is present. The run's brief (Ka0sAddonsCommonTasks `docs/2026-12-13-ISSUE_BATCH/`, item RV-IS)
decides on the owner's behalf: adopt LibKa0s#138 where test or sim draws the player, fix this repo's open
LibKa0s#135 rows, and decide the rest. The run makes no GitHub writes, so a decline the command would
file as an issue is recorded here instead and listed in the run's report.

| # | Candidate | Decision | Source | Reason |
|---|---|---|---|---|
| B1 | Kit 75 `T.assertNoRealName` over test mode | **adopt** (RV-IS) | run brief, step 4 | nothing draws the player today; the guarded case keeps it so |
| B2 | OptionsTabs 19 `muted` | not offered | this bundle | no switched-off section in a tab strip here |
| B3 | WidgetsHeader 5 minimize mark and `W.Fold` | **not now** (recorded, no issue filed) | run brief | the window has no minimized state; the standalone-windows rule and HUD rollout are upstream follow-ups the lead files at M4 |
| B4 | WidgetsFramePick 1 | not offered | this bundle | Item Search anchors to no other frame |
| C1 | LibKa0s-Sim-1.0 | settled decline | `settings/General.lua:48` | no simulator; nothing changed the premise |

Class A items (Perf 19's client line, the Lock frame sentence, SkinEUI 5) are delivered, not offered. No
candidate was left unreached.

## LibKa0s#135 rows for this repo (the run brief, step 5)

| Row | State at the branch point | Done here |
|---|---|---|
| IS-SD-1 | partly fixed by SD-FIN-07 (`be8ab92`): the dead `docs/known-limitations.md` pointer was moved to ARCHITECTURE.md's Known Limitations, which carries no stock line, and the comment still said LibKa0s gives no stock | the comment says `vendorsOf` does not read ForeverDB's `vendorInfo` yet, and the pointer is dropped |
| IS-SD-2 | partly fixed by `be8ab92`: the comment points at ARCHITECTURE.md's Known Limitations, which had no reputation-discount line | the line is added to Known Limitations, so the pointer resolves |
| IS-SD-3 | partly fixed by `be8ab92`: the Drop Watcher paths were qualified as Drop Watcher's, not replaced by Item Search's readers | each comment names the Item Search or LibKa0s reader of its surface (`core/CompatSearch.lua`, `core/Compat.lua`, `libs/LibKa0s/VerdictReads.lua`, `modules/ItemSearchPrices.lua`, `tests/test_window.lua`), the window-decoration comment drops the toast and `DropWatcherItemSearchFrame` names the predicate never matches, the inspect surface says no reader inspects, and `Window.PlaceAbove` is dropped from `tests/test_row_tooltip.lua` |
