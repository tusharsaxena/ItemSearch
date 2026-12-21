# Candidates: LibKa0s v1.137.0 -> v1.138.0

Sources: `git -C ../LibKa0s log --oneline v1.137.0..v1.138.0` (22 commits), the tag's `CHANGELOG.md`
v1.138.0 block ("To adopt" under each section) and the `Since` markers in the moved majors' API
documents. The blockers in `01_DELTA.md` 3g are in none of these classes.

## A. Delivered on the re-vendor alone

- **The header title is bounded** (#140: WidgetsHeader 8, SkinPaintTitle 1): the window's title stays
  centred while it fits, otherwise slides left and ends in an ellipsis. Item Search bounds no title itself.
- **`S.IconBorder` defaults to 0.08** (SkinPaintControls 22) and every library crop reads `ICON_CROP`
  (the icon browser, the icon chooser, id lists): the library-drawn icons Item Search shows.
- **`FullStatus()` answers `"failed"`** (ForeverDB 9): `IS.TryFull` already treats anything but
  `"available"` as not loading (`modules/ItemSearch.lua:395-397`).
- **Kept bodies on every switch, above-the-fold first** (#160: Options 43, OptionsTabbed 5, OptionsFlow 5,
  OptionsScroll 15, OptionsNav 8): the settings pages' first visits draw in steps without a host change.
- **The kit, revision 81**: the diagnostics contract drains a stepped report.

## B. Host change required

| # | Candidate | Evidence | Touches | Blast radius |
|---|---|---|---|---|
| B1 | Icon crop API: `Core.CropIcon` / `Core.SetIcon` / `W.IconText` / `Core.IconFloor` (R10, R11) | CHANGELOG v1.138.0 *The icon crop at 0.08*; `docs/api/Core/version-22.3.1-docs.md` | `modules/ItemSearchTipBadge.lua:208` and every hand-written crop or `\|T` markup of game icon art | replaces host crops |
| B2 | TooltipBlock roles, several rules, heading band (#142, R16) | `docs/api/TooltipBlock/version-4.1-docs.md` | `modules/ItemSearchTip.lua`, `modules/NPCSearchTip.lua`, `modules/ItemSearchTipFonts.lua` | replaces host fonts and tones |
| B3 | Shared waypoint adapter, provider row, chat line, migration (#141, R14) | `docs/api/WaypointArrow/version-5.3.1-docs.md` | `modules/ItemSearchWaypoint.lua`, `settings/ItemSearchArrowRows.lua` | replaces the host's TomTom adapter |
| B4 | `WithdrawLoad(host)` (#155) | `docs/api/ForeverDB/version-9.3.2-docs.md` (ForeverDBLoad 2) | `modules/ItemSearch.lua` stand-down | additive |
| B5 | `IndexReady("itemNames")`: "Indexing..." and search again (#156) | `docs/api/ForeverDB/version-9.3.2-docs.md` | `modules/ItemSearchWindowSearch.lua`, `modules/ItemSearch.lua` (`IS.WarmNames`) | additive, retires the warm |
| B6 | `ItemSources(id, { kinds })` and `ItemSourceCounts(id)` (#157) | `docs/api/ForeverDB/version-10.3.2-docs.md` | the window's tabs (lazy tabs, counts first) | replaces whole-answer reads |
| B7 | `W.ReorderPool` and `IsDragging()` (#161, R17) | `docs/api/Widgets/version-35.4.8.19.3.8.9.9.8.2.3.1.1.1.1.1.1.1-docs.md` | `settings/ItemSearchPage.lua:125` (the section order list) | replaces a library widget call |
| B8 | `O.KeepProbe` / `O.ViewSwitch` / `keepKey` on the settings pages (#160 check, R17) | Options 43 document, "To adopt" | `settings/Pages.lua`, `settings/ItemSearchPage.lua` | additive |
| B9 | Stepped diagnostics, `stepReports = true` (#154) | `docs/api/DebugLog/` 27.19 | `core/DebugLogSetup.lua` | additive |
| B10 | `R.StartIndexing` / `R.IndexReady` (#158) | `docs/api/Recipes/version-3.2.1-docs.md` | `core/RecipesSetup.lua` callers | additive |

## C. Whole-module adoption

| # | Candidate | Note |
|---|---|---|
| C1 | `W.VirtualBand` (#162) | the bundle names Drop Watcher and Character Ledger only |
| C2 | Export job / ExportWindow (#159) | Item Search exports nothing |
