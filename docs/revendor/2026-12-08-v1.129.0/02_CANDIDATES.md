# 02 — Candidates: LibKa0s v1.124.1 -> v1.129.0

Sources: `git -C ../LibKa0s log --oneline v1.124.1..v1.129.0`, the CHANGELOG blocks `## v1.125.0` to
`## v1.129.0` at the tag (each block's *What a consumer owes*), and the per-major API documents for the moved
majors this addon consumes (01_DELTA.md, 3e). The run's item register pre-decides the mandated ones
(Ka0sAddonsCommonTasks `docs/2026-12-08-COLLECTION_SWEEP/01_SPEC.md` §6); the rest are the lead's call under the
run's standing rule: adopt a clear win (retires host code or a deviation, no behavior regression, testable
headless), decline the rest into the run's register, never a GitHub issue.

## A. Delivered by the re-vendor alone (not offered)

- **TooltipBlock minor 2** (`docs/api/TooltipBlock/version-2-docs.md`, LIB-IS-43): `block:LineFont` reads each
  font once. Measured here in IS-43 (`docs/performance.md`).
- **ForeverDB minor 5 and 6** (`docs/api/ForeverDB/version-5-docs.md`, `version-6-docs.md`): Full-aware source
  reads; `Available()` refuses in combat with `"combat"`, which Item Search never reaches (it defers the load).
  Settles IS-37.
- **Core minor 21, WidgetsDragHandle 19** (LKA-25): secret-safe size readers.
- **Kit revision 69 to 72**: the fixture rows, `mock_recipes.lua`, `flushNotes`, the cheaper `M.__fire`.

## B. Host change required (candidates)

| # | Candidate | Evidence | Touches | Blast radius | Recommendation |
|---|---|---|---|---|---|
| B1 | Options row `tooltip` as `fun(): string?` on `waypoints` (ISS-LK133) | CHANGELOG v1.129.0 *Function tooltips*; Options doc *Function tooltips* | `settings/ItemSearchRows.lua`, `locales/enUS.lua`, two row tests | additive | **mandated, adopt** |
| B2 | `O.TextRow(..., { gapBelow = true })` under Section order's help (ISS-LK127) | CHANGELOG v1.129.0 *A note's gap below it*; `inputs/issue-LK-127.md` Tier A | `settings/ItemSearchPage.lua` | additive (8 px) | **mandated, adopt** |
| B3 | Slash descriptor `isPerfHeld` (LIB-ABT-6) | CHANGELOG v1.129.0 *The perf-hold refusal*; `LibKa0s/Slash.lua` descriptor doc, `isPerfHeld` | `settings/Slash.lua` | fixes a live gap: `/is lock` wrote under the perf hold | **adopt** (clear win) |
| B4 | Function tooltip on `fullDB` and `auction.*` | `inputs/issue-LK-133.md` adopters table | `settings/ItemSearchRows.lua` | additive | decline (design's ruling: the rows are disabled when the words would change) |
| B5 | `O.SkinNoticeArm` (LIB-PCS-25) | CHANGELOG v1.129.0 *The skin notice's combat retry* | none: no `NOTICE_RETRY` here | n/a | decline (not applicable) |
| B6 | `O.Section{ gapAbove }` | CHANGELOG v1.129.0 *A note's gap below it* | none: no hand-set `lastGroup` | n/a | decline (no site) |
| B7 | `lib.CreateMediaPicker` (LIB-LKST-17) | CHANGELOG v1.129.0 *A public media picker* | none | n/a | decline (no host picker) |
| B8 | `Core.PixelStop`, Footer `pixelStopAt` (#132) | CHANGELOG v1.129.0 *The pixel watch stops where the host says* | `core/WidgetsSetup.lua` | additive | decline (no non-owned ancestor) |
| B9 | `place.width` (#131) | CHANGELOG v1.129.0 *The width a placed handle takes* | none: no drag-placed handle | n/a | decline (not applicable) |
| B10 | WidgetsHeader `btn:SetTint` | CHANGELOG v1.126.0 *A header mark's rest tint* | `modules/ItemSearchGrid.lua` | additive | decline (the badge already carries the state) |
| B11 | DebugLog `unchangedSuffix` (LIB-CM-17) | CHANGELOG v1.129.0 *The change gate counts what it held back* | none: no `DebugChanged` caller | n/a | decline |
| B12 | `Skin.Escape` (LIB-TC-35) | CHANGELOG v1.129.0 *A color token's inline escape* | none | n/a | decline (not applicable) |
| B13 | Kit `M.__hooks` / `M.__fireHooks` | CHANGELOG v1.129.0 *Test kit* | `tests/wow_mock_search.lua` | test-only | decline (the suites need a chaining hook) |
| B14 | Kit `afterSuite` | CHANGELOG v1.128.0 *The kit's per-suite hook* | `tests/run.lua` | test-only | decline (nothing to release per suite) |

Not candidates: the Sim (`onShown`, `close = false`), IconBrowser (`fileIdOnly`, `onPickerOpen`), Feed (strata,
glow, count edge, icon style) and Callout changes sit under majors this addon does not consume (3e).

## C. Whole-module adoption

| # | Major | Evidence | Touches | Blast radius | Recommendation |
|---|---|---|---|---|---|
| C1 | `LibKa0s-Recipes-1.0` (v1.127.0; Recipes minor 2 at the tag) | `docs/api/Recipes/version-2.1.1-docs.md`; `inputs/issue-IS-8.md` | new `core/RecipesSetup.lua`; the model, learner, diagnostics; deletes the local table, nodes, generator and seed gate | **replaces host code** (about 1,100 lines and the pytest gate) | **mandated, adopt** (IS-46 + ISS-IS8) |
| C2 | `LibKa0s-Export-1.0` (v1.129.0) | `docs/api/Export/version-1.1-docs.md` | the window | additive, new capability | decline (nothing to retire) |
