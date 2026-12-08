# 05 — Final summary (written as if `03_SMOKE_TESTS.md` passed)

## Headline

This cycle makes Item Search's tooltip tell the truth about the item actually hovered, and keep telling it when other Ka0s addons share the session. The verdict badge and the Auctionator price now judge the hovered item's own link rather than a base link rebuilt from its id. Item Search now notices ForeverDB_Full whoever loads it (Ka0s TradeCraft's Recipe tree, for one) and stops mixing base and Full data in one session. A raising teardown step can no longer leave a disabled addon still listening. The vendored LibKa0s moves to the release the rest of the collection is moving to, so Item Search no longer runs a ForeverDB its suite never tested.

## Counts

Critical fixed: 0, High fixed: 0, Medium fixed: 4 (F-001, F-002, F-003, F-004), Low fixed: 3 (F-005, F-006, F-008).

Deferred:
- **F-007** waits on LibKa0s (U-02) and the in-client `tooltipBlock` capture.
- **F-009** test split is scheduled with the next tooltip feature.
- **F-006** lands only if TomTom's `AddWaypoint` really returns nothing on a declined point.

## Changes by theme

### T1. Judge what is hovered (F-001; C-01)

- **What changed:** The post call passes the hovered link to the verdict. The engine and Auctionator read it, and the memo keys on it.
- **Why it mattered:** Variants of one item id were all judged as the base item.
- **Files:** `modules/ItemSearchTip.lua`, `modules/ItemSearchVerdict.lua`, `core/CompatSearch.lua`, `tests/test_item_search_verdict.lua`, `tests/test_item_search_tip_block.lua`.

### T2. Notice ForeverDB_Full (F-002; C-02)

- **What changed:** An `ADDON_LOADED` row, a stand-up check and a post-load check run the existing Full reset once when Full is in, without ever loading it.
- **Why it mattered:** Another addon's Full load left Item Search's caches on base data for the rest of the session.
- **Files:** `modules/ItemSearch.lua`, `tests/test_item_search_prices.lua`.

### T3. Isolated teardown (F-004; C-03)

- **What changed:** Each stand-down and stand-up step runs under `pcall`. The core unregistration always runs, and the first error is raised afterwards.
- **Why it mattered:** The latch records "down" before the host runs, so one raise stranded a live addon behind a down latch.
- **Files:** `core/ItemSearch.lua`, `tests/test_disabled.lua`.

### T4. Small corrections (F-005, F-006, F-008; C-04, C-05, C-06)

- **What changed:** The OnEnable comment is corrected. A declined TomTom pin is no longer announced as set. The diagnostics report the price store's size against its cap and the learned-recipe count.
- **Files:** `core/ItemSearch.lua`, `core/CompatSearch.lua`, `modules/Diagnostics.lua`, tests as listed in `02_PROPOSED_CHANGES.md`.

### T5. Re-vendor (F-003; U-01)

- **What changed:** `libs/LibKa0s/` and `tests/_kit/` were re-vendored from LibKa0s v1.128.0 or later, with its `docs/revendor/` bundle.
- **Files:** `libs/LibKa0s/**`, `tests/_kit/**`, `CLAUDE.md`, `docs/testing.md`, `docs/revendor/<date>-v1.128.0/`.
- **Adoption:** any declined adoption (for example `LibKa0s-Recipes-1.0` against the local recipe table) is recorded in the owner's adoption-declines collation in the documentation, not as an issue.

## API / behavior changes

- No slash verb, setting, binding or SavedVariables key changes.
- New game-event registration: `ADDON_LOADED` (stood down with every other row).
- The badge's answer for a variant item can now differ from the base item's.

## Saved-variable / migration notes

None. No schema change, and `NS.SCHEMA_VERSION` stays 1.

## Deprecated-API migrations

None.

## Performance impact

Omitted: no perf-tagged change landed in this repo (F-007 is upstream and deferred).

## Test and complexity movement

The pass count goes from 521 to 527 if C-01, C-02, C-03 and C-05 all land, plus whatever the re-vendor's kit adds or removes. `docs/test-cases.md` and the README badge move in each commit that moves the count. No watch-list entry is expected to move: max CCN is 15 with 0 warnings today, to be confirmed at the next release's regeneration.

## Known follow-ups

- F-007 / U-02: the LibKa0s TooltipBlock `LineFont` trim, then a re-vendor and an in-client `tooltipBlock` capture.
- F-009 / C-07: split `tests/test_item_search_tip.lua` before it reaches 1500 lines.
- The window's verdict panel stays id-based, because no variant is in hand there. Record that under known limitations.

## Verification evidence

- `docs/reviews/2026-12-08/03_SMOKE_TESTS.md`, sign-off table filled.
- The commit range on `feat/2026-12-08-collection-sweep` (to be filled in).

## Suggested commit message / PR description

```
Item Search: judge the hovered item, notice ForeverDB_Full from any addon, isolate teardown

- F-001: the verdict badge and the Auctionator price read the hovered link
  (data.hyperlink, secret-guarded) instead of a base link rebuilt from the id;
  the memo keys on the judged link.
- F-002: an ADDON_LOADED row and a stand-up check run the Full reset when
  another addon loads ForeverDB_Full; nothing is ever loaded by it.
- F-003: re-vendor LibKa0s v1.128.0 (ForeverDB minor 5), matching TradeCraft
  and Loot History.
- F-004: stand-down and stand-up steps run under pcall; core unregistration
  always runs; the first error is raised after.
- F-005/F-006/F-008: OnEnable comment, TomTom decline, diagnostics counts.

Review: docs/reviews/2026-12-08/
```
