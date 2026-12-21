# Candidates: LibKa0s v1.136.0 -> v1.137.0

Sources: the tag's `CHANGELOG.md` v1.137.0 block and the new `docs/api/` documents for each moved major.
This run (Ka0sAddonsCommonTasks `docs/2026-12-19-PERF_LOADS_WINDOWS/`) pre-decides the adoptions:
the perf, load and window surfaces are adopted in PL-R-ItemSearch, per that bundle's `01_AUDIT.md`
section 5 (Item Search) and section 6 (X-n / S-n).

## A. Delivered on the copy (no host change)

- The icon browser's search box is now `W.SearchBox` with one clear mark and the debounce
  (IconBrowserSources 2, IconBrowser 6): Item Search's Section icons browser gets it as is.
- `Skin:Repaint` replays only shown frames (Skin 20), and a host `SetScript("OnShow")` no longer drops
  the deferred paint.
- `RefreshAllPanels` / `RefreshScalars` skip hidden pages (Options 42, stated; no code change).
- The skin picker's list builds when opened (OptionsSkinPicker 15, OptionsSkinPickerQueue 4).
- Settings-page fonts load a frame later (OptionsScroll 14, OptionsMedia 6).
- ForeverDB 8's `vendorInfo` limit read from `vlim` (LibKa0s#146), and the creature index refill
  (ForeverDBCreatures 2).
- The diagnostics header names Stepper, and prints ForeverDB's `LoadLine()` once a host asked
  (DebugLogDiagnostics 18).
- The scorer kept for `Gear.SCORER_TTL` on one snapshot (VerdictGear 4, VerdictScore 3).

## B. Host change required (candidates)

| # | Surface | Evidence | Files it would touch | Blast radius |
|---|---|---|---|---|
| B1 | `W.SearchBox` clear mark (`clear = true`) replacing any own clear control; debounce in place of a host timer | CHANGELOG v1.137.0, WidgetsSearchBox 1; `docs/api/Widgets/version-34.4.7.19.3.8.8.9.7.2.3.1.1.1.1.1-docs.md` | `core/WidgetsSetup.lua`, `modules/ItemSearchWindow.lua` | replaces host code |
| B2 | ForeverDB `ScheduleLoad` (idle after login, shared) and `RequestLoad` for hover/key/window | `docs/api/ForeverDB/version-8.2.1-docs.md:125-127, 229-246` | `core/ForeverDBSetup.lua`, `modules/ItemSearch.lua`, settings | replaces the addon's own first-use load path |
| B3 | `D:OpenTimer` / `D.TimingSection` / `D:WatchLongFrames` (DebugLogTiming 1) | `docs/api/DebugLog/version-26.18.2.6.1-docs.md` line 30 | `core/DebugTiming.lua`, `core/DebugLogSetup.lua` | replaces the addon's own timing module, in part |
| B4 | `stepReports = true` and `D:CancelReport()` in standDown (DebugLog 26) | same doc, line 74 | `core/DebugLogSetup.lua`, `core/ItemSearch.lua` | additive |
| B5 | `W.VirtualList` for row lists (WidgetsVirtualList 1) and `W.LoadingState` (WidgetsLoading 1) | CHANGELOG v1.137.0 (X-6) | window modules | replaces host row pools |
| B6 | Options `keep = true` / `O.ViewSwitch`, and `fontPreload = "idle"` | CHANGELOG v1.137.0 (X-1, X-7, S-2) | `settings/` | additive |
| B7 | The kit's `perf_budget.lua` helpers: a budget scenario per window in `tests/perf.lua` | CHANGELOG v1.137.0; `testkit/perf_budget.lua` | `tests/perf.lua` | additive (tests) |

## C. Whole-module adoption

| # | Major | Evidence | Note |
|---|---|---|---|
| C1 | `LibKa0s-Stepper-1.0` (`Stepper.WhenIdle` / `RunIdle`, stepped work <= 5 ms a step) | CHANGELOG v1.137.0 (LibKa0s#149) | additive; Item Search already steps its badges and index builds with its own steppers |

No recorded decline of any of these in the addon's issue store or `docs/`.
