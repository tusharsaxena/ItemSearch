# 02 — Candidates: LibKa0s v1.120.0 -> v1.124.0

Source: the collection run's read-only discovery (Ka0sAddonsCommonTasks
`docs/2026-12-01-REVENDOR_LIBKA0S_V1_124/inputs/discovery.json`, entry `ItemSearch`): one scan, then one skeptic that
refuted, corrected and added to it. The skeptic refuted none of the seven first-pass candidates and corrected four.
Every candidate below was re-checked against the tree after the re-vendor (RV124-IS). The re-vendor touched no
addon module, so the line numbers are the tree before RV124A-IS.

## Candidates

### `pixelsize` (CorePixel minor 2: `Core.PixelSize`) — both passes: adopt

- **Evidence.** `modules/ItemSearchTip.lua:938-945` (`onePixel` reads `core.__PixelSize` through LibStub), the header
  comment at `:33`. The only read of a library-internal member outside the tests.
- **Library.** `libs/LibKa0s/CorePixel.lua:54` (`lib.PixelSize`, dot or colon call) and `:63`
  (`lib.__PixelSize = lib.PixelSize`, the same function). LibKa0s `docs/api/Core/version-20.2-docs.md`; the v1.123.0
  CHANGELOG adoption hints (REL-01) name `modules/ItemSearchTip.lua:942`.
- **Change.** `onePixel` calls `core.PixelSize(tip, 1)` when it is a function, else 1; the comments follow.
- **Value.** Drops a private-member read. The value is identical. Once TB-IS lands, the block's `Separator` calls
  `Core.PixelSize` itself and `onePixel` goes entirely.

### `placeor-followgrowth` (Tooltip minor 2: `PlaceOr`, `FollowGrowth`) — both passes: adopt

- **Evidence.** `modules/RowTooltip.lua:193-197` (`attachAbove`), `:205-210` (`RT.PlaceChrome`), `:217-221`
  (`RT.PlaceOrFallback`), `:223-272` (the `follow` / `hooked` / `placing` tables, `owns`, `regrow`, `unfollow` and
  `RT.PlaceItemTip`). Callers: `modules/ItemSearchGrid.lua:75`, `modules/TestMode.lua:139` (`PlaceItemTip`);
  `modules/Chrome.lua:47-48`; `modules/ItemSearchWaypoint.lua:138`.
- **Library.** `libs/LibKa0s/Tooltip.lua:501-516` (`PlaceOr`: a function kind runs as `kind(tip, el)`, the call is
  remembered as one `PlaceOr` so `Replace` runs the whole chain, the fallback is the same attach-above), `:519-578`
  (`FollowGrowth`: hooks `OnSizeChanged` / `OnHide` once, one shared next-frame pass, `__regrow` checks shown,
  forbidden and ownership under a per-tooltip busy guard). The v1.123.0 CHANGELOG names "ItemSearch RowTooltip" as a
  source of this wrapper (LK-124A).
- **Change.** `RT.PlaceChrome` becomes `PlaceOr(tip, owner, "chrome")`, `RT.PlaceOrFallback` becomes
  `PlaceOr(tip, RT.RowOf(owner), RT.Place)` (`RT.Place` re-derives the same row), and `RT.PlaceItemTip` becomes that
  followed by `FollowGrowth(tip, owner)`, following the hovered owner. The `:223-262` machinery goes; the local
  `attachAbove` stays for the library-absent install only.
- **Value.** About 40 lines of duplicated growth-follow machinery and a module-level re-entry flag retire; placement
  results are unchanged. The library also stops following a tooltip that is no longer shown, which only tightens it.

### `hidefor` (Tooltip minor 2: `HideFor`) — both passes: adopt

- **Evidence.** The hand-written owner check at `modules/ItemSearchWaypoint.lua:141-143`. Unconditional hides on
  leave: `modules/Chrome.lua:75-77` (hooked at `:93`), `modules/ItemSearchGrid.lua:78-80` `ISG.HideTip` (the link
  overlay `:306`, the match row `:681`, the header `modules/ItemSearchWindow.lua:439`, the table row's hook `:335`),
  `modules/TestMode.lua:143-147` `hideSampleTip`.
- **Library.** `libs/LibKa0s/Tooltip.lua:582-588` (`HideFor`: `GameTooltip` when nil, forbidden-safe, ownership by
  `GetOwner` identity, else `IsOwned`).
- **Change.** Every leave hides the game tooltip only while the control left still owns it; the window's close
  (`modules/ItemSearchWindow.lua:613`) keeps its unconditional hide. Without the library, the client's `IsOwned`.
- **Value.** Leaving an Item Search control no longer hides a tooltip another frame or addon took in the meantime,
  and the one hand-copied owner check retires. User-visible.

### `lockmark-setart` (WidgetsHeader minor 3: `btn:SetArt`) — both passes: adopt

- **Evidence.** `modules/ItemSearchWindow.lua:620-627` (`applyLook` writes `lock.icon:SetTexture(NS.Icon(...))` into
  the library mark's own texture); the mark is built by `NS.Widgets.HeaderButtons` at `:302-310`.
- **Library.** `libs/LibKa0s/WidgetsHeader.lua:275-285` (`setArt`: `artOf(owner, icon)` = `Media.Icon(owner, icon)`,
  the same path as `NS.Icon` in `core/MediaSetup.lua:16-18`; records `__art`, refits the crop), `:315` (`GetArt`).
- **Change.** `lock:SetArt(locked and "lock" or "unlock")` when the mark has it, else the texture write.
- **Value.** Hygiene: the public face swap instead of a write into a library widget's region. The skeptic found no
  stale-repaint bug (nothing but `GetArt` reads `__art`).

### `headermarks-badge` (WidgetsHeader minor 3: badge, shown state, relayout) — first pass: owner

- **Evidence.** `modules/ItemSearchGrid.lua:7-15` (the header records the host-drawn badge as an own call), `:120-130`
  `paintMark`, `:135-158` `ISG.Mark`, `:160-165` `ISG.SetBadge`, `:177-189` marks laid right to left, `:205-226`
  `PaintHeader` repack.
- **Library.** `libs/LibKa0s/WidgetsHeader.lua:91` (SIZE 18, ART 12, PAD 6, GAP 6), `:93` (BADGE 16, BADGE_ART 10),
  `:260-267` `setBadge`, `:288-296` `setShownState`. LibKa0s `docs/api/Widgets/`.
- **Change.** Option A, the `W.HeaderButtons` strip (the library's spacing) with `SetBadge` / `SetShownState`; or
  Option B, one `W.HeaderButton` per mark keeping the host's spacing.
- **Value.** About 50-60 lines of host-built mark code and the documented own call retire. Changes the look (badged
  art 12 to 10 px, the library's badge colors, and under A the spacing).

### `tooltipblock` (new major LibKa0s-TooltipBlock-1.0) — first pass: owner

- **Evidence.** `core/CompatSearch.lua:350-360` `HookItemTooltips`, `:366-374` `TooltipItemID`, `:378-382`
  `TooltipWritable`, `:388-391` `IsComparisonTooltip`, `:545-567` the shown-item readers; use sites in
  `modules/ItemSearchTip.lua:1286-1301`, `:1345` and `modules/ItemSearchKey.lua:46`; the separator
  (`modules/ItemSearchTip.lua:936-1020`) and the fonts (`modules/ItemSearchTipFonts.lua`).
- **Library.** LibKa0s `docs/api/TooltipBlock/version-1-docs.md:83-149` (`HookType`, `ItemID`, `Writable`,
  `IsComparison`, `ShownItemID`, `NewBlock` with `Guard`, `Mark`, `Separator`, `LineFont` / `RestoreFonts`, `Hang`,
  and the `RuleOf` / `Held` / `Hung` diagnostics).
- **Change.** The full port, or a partial step (`HookType` and the five reads only).
- **Value.** The largest win of the span, several hundred lines; also a refactor of the hover hot path.

### `showlines` (Tooltip minor 2: `ShowLines`) — first pass: owner

- **Evidence.** `modules/Chrome.lua:50-73` (`addTipLine`, a title `SetText` without wrap), `modules/ItemSearchWaypoint.lua:124-139`.
- **Library.** `libs/LibKa0s/Tooltip.lua:600-663` (a string line defaults to `gtip.body`; the title always wraps).
- **Change.** `showTooltip` and the waypoint's `onEnter` become `Tip.ShowLines(...)` with every line token-mapped.
- **Value.** About 15 lines. The title would wrap where Chrome's does not today: a small look change.

## Blockers (fixed in RV124-IS)

- `tests/run.lua`: the kit suite `test_toc_paths` (kit revision 68).
- `tests/test_surface_parity.lua`: the five Options 39 icon chooser members, ignored.
