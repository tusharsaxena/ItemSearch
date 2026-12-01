# 03 — Decisions

No interview, by the run's design: the owner ruled upfront on 2026-12-01 and the lead settled the rest
(Ka0sAddonsCommonTasks `docs/2026-12-01-REVENDOR_LIBKA0S_V1_124/00_PLAN.md`, *Owner rulings*). Declines are recorded
here and in the run's `plan-data/declined.tsv`; no GitHub issue is filed (owner rulings of 2026-11-06 and 2026-12-01).

| Candidate | Decision | Source | Reason |
|---|---|---|---|
| `pixelsize` | **adopt** (RV124A-IS) | *Clear-win adoptions*: both discovery passes rated it adopt, so the lead adopts it | The same pixel through the public reader; the private `__PixelSize` read retires |
| `placeor-followgrowth` | **adopt** (RV124A-IS) | *Clear-win adoptions* | The wrapper LK-124A promoted from this addon: placement unchanged, the host's growth-follow machinery retires |
| `hidefor` | **adopt** (RV124A-IS) | *Clear-win adoptions* | A leave no longer hides a tooltip another frame took; the hand-written owner check retires |
| `lockmark-setart` | **adopt** (RV124A-IS) | *Clear-win adoptions* | The mark's public face swap replaces a write into the library's texture |
| `headermarks-badge` | **adopt** (HB-IS) | Owner ruling, *Header mark badges*: adopt in ItemSearch; the lead's detail ruling picks option A, the library `W.HeaderButtons` strip with its spacing and `SetBadge` / `SetShownState` | The collection's standard strip; `ISG.Mark`, `paintMark`, `ISG.SetBadge` and the own-call deviation retire. The look changes as the candidate says |
| `tooltipblock` | **adopt** (TB-IS) | Owner ruling, *TooltipBlock*: full port, ItemSearch and LootHistory only | Characterization first on what the tooltip draws; `TB.HookType`, the TB readers and `NewBlock`; the host machinery retires rather than being wrapped; perf ceilings re-measured |
| `showlines` | **decline** | Owner ruling: not among the owner's chosen adoptions (`plan-data/declined.tsv`: "owner ruling 2026-12-01 (not chosen)") | About 15 lines saved against a title-wrap change on Chrome tooltips and a token mapping on every line |

## Notes on the adoptions

- **The library-absent arm.** The vendored Tooltip is minor 2 and Core's pixel is CorePixel minor 2, and LibStub keeps
  the highest minor, so whenever the library is loaded the new surfaces are there. Feature detection guards only the
  library-absent install (DEGRADED-1): `RowTooltip`'s `tipLib()` now asks for `PlaceOr`, `FollowGrowth` and `HideFor`,
  and without them the host's attach-above and the client's `IsOwned` stand in; `onePixel` answers 1; the lock mark
  keeps its texture write when the mark has no `SetArt`.
- **The seam stays.** `modules/RowTooltip.lua` stays the addon's one seam onto LibKa0s-Tooltip-1.0. `RT.PlaceChrome`,
  `RT.PlaceOrFallback` and `RT.PlaceItemTip` keep their names and callers and now call `PlaceOr` and `FollowGrowth`;
  the seam gains `RT.HideFor(tip, owner)`, whose nil owner is the window's unconditional close.
- **Ownership in the harness.** The host mocks (`tests/wow_mock_search.lua`, `tests/mock_tooltip_data.lua`) gained the
  client's `GetOwner` / `IsOwned`, which the library asks first; before, the kit's stub answered the frame itself.
- **pixelsize and TB-IS.** `onePixel` is the separator's pixel. TB-IS ports the separator to the block's `Separator`,
  which reads `Core.PixelSize` itself, so `onePixel` is expected to go there.
- **No candidate skipped on verification.** All four clear wins did what the discovery said on the current tree.

## Notes on TB-IS (the TooltipBlock port)

- **Adopted from the major:** `TB.HookType('Item', ...)` with `UnhookType` on the stand-down (the addon had no
  stand-down path for its post call before); the reads `TB.ItemID`, `TB.Writable`, `TB.IsComparison`,
  `TB.ShownItemID` (the key, per tooltip of `IK.TOOLTIPS`, so a pinned chat link still never counts), `TB.LeftLine`
  and `TB.RightLine`; one `NewBlock{ name = 'ItemSearch' }` with `Guard` (perf bucket `tooltipBlock`), `Mark` /
  `Marked`, `Separator` (`is.tipRule`, `RULE_INSET`), `LineFont` (the clear's restore is the library's),
  `AppendRows` (one reused row a line, which also answers the line's index), `Hang` (the badge and each crafting
  column), `Repaint` (a skin switch) and `ReleaseAll` (the stand-down). The suites read `RuleOf`, `Held` and `Hung`.
- **Retired:** `Compat.HookItemTooltips`, `TooltipItemID`, `TooltipWritable`, `IsComparisonTooltip`,
  `ShownTooltipItemID`, `ShownItemTooltipItemID`, `TooltipLeftLine`, `TooltipRightLine`; the host's mark table, clear
  hooks, kept-record sweep, separator builder and its pixel read, the badge's and columns' kept records, the busy
  flag, and `ISTF.Apply`, `ISTF.Restore`, `ISTF.Held`, `ISTF.Repaint` with the role font objects. `IST.RuleOf`
  goes too: the suites read `IST.Block:RuleOf`.
- **The badge hangs as one frame.** `Hang` hangs one region, and the pill is nine (icon, text, seven fill pieces)
  anchored to each other. On the tooltip they now live on one frame of the tooltip's own (`st.frame`, one unit
  square, the text's right PAD inside its right), which the block hangs where the text's right edge hung before.
  The window's verdict panel builds its pill as before.
- **Kept on purpose:** `IST.RepaintFonts`. The library repaints a role font only from `LineFont`, so a size row's
  write (and a skin or profile change) draws the last line of each role again at its new size while its tooltip
  still shows the item it was drawn for; that repaints the role's one font object, so the shown lines follow at once
  (review F-002, smoke IS-25). It is the behaviour a characterization case pins, not a wrapper.
- **Skipped on verification:** `MinWidth` / `ResetWidth`. The block never sets the tooltip's width (the badge's and
  the columns' room is a texture escape in the line), so there is nothing bespoke to retire and nothing to adopt.
- **Perf:** bytes unchanged; a warm hover's time rose on the double, in the library's `LineFont` (`docs/performance.md`).
