# 05 — Final summary (written as if `03_SMOKE_TESTS.md` passed), second pass 2026-11-28

## Headline

This second review of Ka0s Item Search (HEAD `a08a514`) re-measured everything from scratch, and every suite was green. The review-and-fix cycle makes the perf report honest about which costs contain which: the verdict engine's gear rebuild and judge run inside the tooltip and window brackets, and the record now observes and labels that. The tooltip's text sizes go through font objects of Item Search's own, so they no longer pin the game's tooltip font strings against later font changes. The offline perf scenario now measures the paint path the tooltip polish added. Test mode refuses alongside the window when the window is off. Three stale texts are corrected. One cross-addon hazard, a LibKa0s file minor shipped with two payloads (Item Search vs Loot History), is handed to LibKa0s and closes with a re-vendor.

## Counts

`Critical fixed: 0, High fixed: 0, Medium fixed: 2, Low fixed: 5`

- **Deferred:** F-003 (Medium, `[upstream]`). It waits on a LibKa0s tag with `DIAG_MINOR` 14 and Loot History's re-vendor, and closes with this repo's re-vendor commit (M5).
- F-008 is counted as fixed on the assumption the owner chose "refuse" (D-1). If not, it moves to deferred.

## Changes by theme

### T1. The perf record says what nests in what

- **What changed:** the verdict's `gear.rebuild` and `evaluate` buckets declare `within = "tooltipBlock"`. Every note they make carries the bracket actually open (`tooltipBlock`, `windowRender`, or top level). Both brackets read `NS.Perf` through load-time upvalues, and the verdict host's gate is a plain field.
- **Why it mattered:** a `/is perf` report printed nested totals as disjoint, so a reader could count the verdict's time twice. performance-§2 and performance-§3 require the upvalue gate and observed nesting.
- **Findings:** F-001, F-004. **Changes:** C-1, C-7.
- **Files:** `core/PerfSetup.lua`, `core/VerdictSetup.lua`, `modules/ItemSearchTip.lua`, `modules/ItemSearchWindow.lua`, `ItemSearch.toc`, `tests/test_perf.lua`, `docs/performance.md`.

### T2. Tooltip text sizes without pinned fonts

- **What changed:** the block sizes its lines by handing them Item Search's label, heading and body font objects. Clearing puts each line's own font object back. No game string is ever given an explicit font.
- **Why it mattered:** the old restore used `SetFont`. Under the client rule the code relies on, that left every resized line stuck at the old font for the session, so a tooltip addon's later font change missed those lines.
- **Findings:** F-002. **Changes:** C-2.
- **Files:** `modules/ItemSearchTipFonts.lua`, `tests/test_item_search_tip.lua`.

### T3. Evidence and docs match the code

- **What changed:** the offline warm-hover scenario runs on the suites' tooltip double, with a fill-only baseline. `docs/testing.md` no longer describes vendor sync as skipped with pre-release counts. The verdict seam's header describes the lazy stand-up.
- **Why it mattered:** the recorded 1368 B warm hover never ran the paint path, and two texts described a past state of the code.
- **Findings:** F-005, F-006, F-007. **Changes:** C-3, C-4, C-5.
- **Files:** `tests/perf.lua`, `docs/performance.md`, `docs/testing.md`, `core/VerdictSetup.lua`.

### T4. Test mode follows the window's refusal

- **What changed:** with the window switched off, `/is test`, the launcher's *Test mode* entry and the Master-controls box each print the window's refusal and leave test mode off.
- **Why it mattered:** one click used to print "switched off" and turn test mode on.
- **Findings:** F-008. **Changes:** C-6.
- **Files:** `core/ItemSearch.lua`, `tests/test_test_mode.lua`.

## API / behavior changes

- Test mode no longer starts while the Item Search window is switched off (all three surfaces).
- `/is perf` reports show `gear.rebuild` and `evaluate` nested under `tooltipBlock`, with observed-parent notes.
- New global font objects: `ItemSearchTipLabelFont`, `ItemSearchTipHeadingFont`, `ItemSearchTipBodyFont` (from `CreateFont`). Final names are set in C-2.
- No slash verbs, settings keys or defaults change. No locale keys are added: the refusal reuses "Item Search's window is switched off."

## Saved-variable / migration notes

None. No schema change, and the perf ring's record shape is the library's.

## Deprecated-API migrations

None.

## Performance impact

To be filled from records, never estimated: the post-C-3 `tests/perf.lua` run (`itemSearchTipWarm` − `tooltipFillOnly`, within one run) and the C-1 smoke capture's `tooltipBlock` and `evaluate` bucket figures, frozen under `docs/perf-analysis/<stamp>/`.

## Test and complexity movement

- Pass count **485 → 488** (C-1 +1, C-2 +1, C-6 +1; 1 skip unchanged). `docs/test-cases.md` and the README `[tests]` badge move in each change's own commit.
- Complexity: no watch-list entry is expected to move. `modules/ItemSearchTipFonts.lua` stays small, and the next release's sighted run confirms it. `RESULTS.md` is regenerated at release, not here.

## Known follow-ups

- F-003 / U-1: LibKa0s Feed release with `DIAG_MINOR` 14, then re-vendors here and in Loot History.
- D-2: the owner's call on a `## Documented deviations` row for the tooltip's text-size feature against anti-patterns #107, or an upstream standard change.
- The `tooltipBlock` capture ItemSearch#5 owes is taken in smoke C-1. Keep it as a frozen `docs/perf-analysis/` bundle.

## Verification evidence

- `03_SMOKE_TESTS.md` with its sign-off table filled.
- Commit range: `fix/2026-11-28-review-2` (M1–M4), plus the separate re-vendor commit (M5).

## Suggested PR description

```
Review-2 fixes (docs/reviews/2026-11-28-2)

- Perf: the verdict's gear.rebuild and evaluate buckets declare their nesting and note the
  bracket they ran in (tooltipBlock, windowRender or top level); both brackets gate through
  load-time upvalues (F-001, F-004; performance-§2, §3).
- Tooltip fonts: the block sizes lines through its own font objects and restores with
  SetFontObject only, so the game's tooltip strings are never pinned (F-002).
- Perf scenarios: the warm hover runs on the suites' tooltip double with a fill-only baseline (F-005).
- Test mode refuses with the window switched off, on every surface (F-008).
- Docs: testing.md vendor-sync text, the verdict seam's lifecycle comment (F-006, F-007).

Tests 485 -> 488; docs/test-cases.md and the README badge moved with each change.
Upstream (not in this PR): F-003, LibKa0s DIAG_MINOR 14, then a re-vendor commit.
```
