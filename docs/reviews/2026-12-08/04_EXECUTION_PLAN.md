# 04 — Execution plan (2026-12-08 review)

Branch: work lands on `feat/2026-12-08-collection-sweep`, the branch already in use (versioning-git). Nothing is committed, merged or pushed without the owner's go-ahead.

## Milestones

### M1: Re-vendor (U-01, F-003)

Done when Item Search vendors LibKa0s v1.128.0 or later, the class-2 loop prints one line for the consumers re-vendored so far, and the suite is green with `docs/test-cases.md` and the README badge moved.

| Task | Role | Implements | Files |
|---|---|---|---|
| M1-T1 | revendor (`/dev-copilot:wow-revendor-libka0s`) | U-01 / F-003 | `libs/LibKa0s/**`, `tests/_kit/**`, `CLAUDE.md`, `docs/testing.md`, `docs/revendor/<date>-v1.128.0/`, `docs/test-cases.md`, `README.md` |

**Checkpoint A:** the owner reviews the re-vendor's adoption decisions (Recipes in particular). Any decline goes into the adoption-declines collation, not an issue.

### M2: Local fixes (C-01, C-02, C-03)

Done when the three changes and their 5 new cases are green, the inventory and badge are moved, and lint is 0/0.

| Task | Role | Implements | Files |
|---|---|---|---|
| M2-T1 | lua-fixer | C-02 / F-002 | `modules/ItemSearch.lua`, `tests/test_item_search_prices.lua` |
| M2-T2 | lua-fixer | C-01 / F-001 | `modules/ItemSearchTip.lua`, `modules/ItemSearchVerdict.lua`, `core/CompatSearch.lua`, `tests/test_item_search_verdict.lua`, `tests/test_item_search_tip_block.lua` |
| M2-T3 | lua-fixer | C-03 / F-004 | `core/ItemSearch.lua`, `tests/test_disabled.lua` |
| M2-T4 | test-author | inventory | `docs/test-cases.md`, `README.md` (after T1–T3) |

**Checkpoint B:** run the C-01 and C-02 smoke tests in client.

### M3: Small corrections (C-04, C-05, C-06)

| Task | Role | Implements | Files |
|---|---|---|---|
| M3-T1 | ux-cleanup | C-04 / F-005 | `core/ItemSearch.lua` |
| M3-T2 | lua-fixer | C-05 / F-006 (after verifying TomTom) | `core/CompatSearch.lua`, a TomTom double case |
| M3-T3 | lua-fixer | C-06 / F-008 | `modules/Diagnostics.lua`, `tests/test_item_search_prices.lua` |

### M4: Upstream (U-02, F-007): cross-repo handoff

Done when LibKa0s ships a TooltipBlock minor that trims `LineFont`, and a **re-vendor commit** here takes it (exit criterion). The in-client `tooltipBlock` capture is recorded afterwards.

### M5 (optional): C-07 test split

Do it with the next tooltip feature.

## Concurrency map

- M2-T3 and M3-T1 both touch `core/ItemSearch.lua`, so **serialize** them (T3 first).
- M2-T2 and M3-T2 both touch `core/CompatSearch.lua`, so **serialize** them.
- M2-T1 and M3-T3 both touch `tests/test_item_search_prices.lua`, so **serialize** them.
- M2-T4 follows T1–T3, and every task that adds a case regenerates the inventory last.
- M1 precedes M2: the re-vendor moves `tests/_kit/` and the ForeverDB fake that C-02's cases use.
- **Parallelizable:** M2-T1 ∥ M2-T2 ∥ M2-T3 (disjoint files).

## Commit strategy

1. `RV128-IS: Re-vendor LibKa0s v1.128.0` (M1)
2. `fix: notice ForeverDB_Full loaded by another addon (F-002)`
3. `fix: judge the hovered link, not the base item (F-001)`
4. `fix: isolate stand-down steps so one raise cannot strand the addon half-alive (F-004)`
5. `docs/tests: regenerate test-cases.md, badge 521 -> 527` (or folded into 2–4, each moving its own count)
6. `chore: OnEnable comment, TomTom decline, diagnostics counts (F-005, F-006, F-008)`

The count arithmetic depends on what lands: C-01 +2, C-02 +2, C-03 +1, C-05 +1. All four give 521 → 527. Each commit moves `docs/test-cases.md` and the badge by its own cases (testing-§7).
