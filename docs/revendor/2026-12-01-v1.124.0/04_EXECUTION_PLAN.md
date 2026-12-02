# 04 — Execution plan

Milestone M2 of Ka0sAddonsCommonTasks `docs/2026-12-01-REVENDOR_LIBKA0S_V1_124/`. Three items in this repo, one
sequential chain on the run branch `feat/2026-12-01-revendor-libka0s-v1-124`, each its own commit (`<ID>: <what>`),
characterization tests first.

1. **RV124A-IS: clear-win adoptions** (`pixelsize`, `placeor-followgrowth`, `hidefor`, `lockmark-setart`).
   - Characterization: the existing body, chrome, fallback, growth and separator cases stay as they are; the new cases
     first assert what is drawn today (each item control's tooltip shows and goes on leave, the lock mark's texture
     follows the lock).
   - New behaviour: both rules remembered as one `PlaceOr` call; an item tooltip followed by `FollowGrowth` for its
     hovered owner, and left alone once hidden; a leave of an item control, a table row, a chrome control or the arrow
     leaves another frame's tooltip up, the window's close does not; test mode's off leaves another frame's tooltip
     up; the lock mark's `GetArt` names its face; the separator's pixel is `Core.PixelSize`.
   - Adoption: `modules/RowTooltip.lua` (PlaceOr, FollowGrowth, `RT.HideFor`; the follow machinery goes),
     `modules/Chrome.lua`, `modules/ItemSearchGrid.lua`, `modules/ItemSearchWaypoint.lua`, `modules/TestMode.lua`,
     `modules/ItemSearchWindow.lua` (`SetArt`), `modules/ItemSearchTip.lua` (`PixelSize`).
   - Docs: this bundle's 02-05, `docs/test-cases.md`, the README test badge, the smoke checks WINDOW-6 and IS-28.
2. **HB-IS: header mark badges** (`headermarks-badge`, option A). The section headers' Filter, Sort and Reset marks
   become a `W.HeaderButtons` strip with the library's spacing, `SetBadge` and `SetShownState`; `ISG.Mark`,
   `paintMark` and `ISG.SetBadge` go, with the own-call deviation. Characterization first on the marks drawn today.
3. **TB-IS: TooltipBlock full port** (`tooltipblock`). `TB.HookType('Item', ...)` replaces `HookItemTooltips`; the TB
   readers replace the Compat reads (including `modules/ItemSearchKey.lua`'s shown-item read); `NewBlock` supplies
   `Guard`, `Mark`, `Separator`, `LineFont` / `RestoreFonts` and `Hang`. Characterization first on rows, rule, fonts
   and refill survival; the suites switch to the block's `RuleOf`, `Held` and `Hung`; perf ceilings re-measured.

Gate at each commit: `KA0S_KIT_CLIENT=forever lua tests/run.lua` through `ka0s-bounded` (0 failed),
`ka0s-bounded luacheck .` 0/0, `python3 -m pytest -q tools/seeds`, every Lua file outside `libs/` at 1500 lines or
fewer; `tests/perf.lua` recorded.
