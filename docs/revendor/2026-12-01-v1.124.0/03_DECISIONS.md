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
