# Candidates: LibKa0s v1.138.0 -> v1.139.0

Sources: `git -C ../LibKa0s log --oneline v1.138.0..v1.139.0` (9 commits), the tag's `CHANGELOG.md`
v1.139.0 block and the moved majors' API documents. The blockers in `01_DELTA.md` 3g are in none of these
classes.

## A. Delivered on the re-vendor alone

- **A tooltip's role fonts survive another addon's show** (FU-LK-TIPFONT: TooltipBlock 5,
  TooltipBlockRoles 2): the creature tooltip's header and section headings keep their size under
  EllesmereUI's tooltip skin (the owner's report, Ka0sAddonsCommonTasks
  `docs/2026-12-22-IR_FOLLOWUPS/FU_ADDENDUM_TIPFONT.md`).
- **The band never redraws inside its own pass** (FU-LK-VB: WidgetsVirtualBand 2): Item Search draws no
  band itself; it reaches any library surface built on one.

## B. Host change required

| # | Candidate | Evidence | Touches | Blast radius |
|---|---|---|---|---|
| B1 | Pool extensions: kinds, heights, headings, host widgets, stepped first build (FU-LK-POOL) | CHANGELOG v1.139.0 *The pooled reorder list takes kinds...*; Widgets 35.4.9...2.2 docs | `settings/ItemSearchPage.lua:123` | additive |
| B2 | `W.RowBox` / `W.ReleaseRowBox` (WidgetsReorder 9) | the same | none today | additive |
| B3 | `O.KeepOwn` / `O.KeepDefer` on kept settings bodies (FU-LK-KEEP) | CHANGELOG *A kept tab body carries the host's own objects*; Options ...6.3 docs | `settings/ItemSearchPage.lua` | additive |

## C. Whole-module adoption

| # | Candidate | Note |
|---|---|---|
| C1 | ExportWindow 4 / ExportChat 1 (FU-LK-163) | Item Search exports nothing |
