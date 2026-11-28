# 04 — Execution plan: Ka0s Item Search (review 2026-11-28)

The change IDs are `02_PROPOSED_CHANGES.md`'s and the finding IDs are `01_FINDINGS.md`'s. Every milestone ends on the green gate: `KA0S_KIT_CLIENT=forever lua tests/run.lua` (0 failed), `ka0s-bounded luacheck .` (0/0) and `python3 -m pytest -q tools/seeds`. Per CLAUDE.md, nothing is staged, committed or pushed, and the version is not bumped, without the owner's explicit instruction.

## M1: Correctness (F-001)

| Task | Role | Implements | Files |
|---|---|---|---|
| M1-T1 | test-author | C-1's new red case first (it is red today) | `tests/test_test_mode.lua` |
| M1-T2 | lua-fixer | C-1, the unconditional `STAND_DOWN` step | `modules/TestMode.lua` |
| M1-T3 | owner | rule on the toggle-with-window-off line (C-1's owner call) | `core/ItemSearch.lua` (only if the ruling changes it) |

**Done when:** the new case is green, the suite is +1 case, and `docs/test-cases.md` and the README badge are regenerated in the same commit.

## M2: Test evidence (F-002, F-009)

| Task | Role | Implements | Files |
|---|---|---|---|
| M2-T1 | test-author | C-2, the ForeverDB and Verdict parity cases | `tests/test_surface_parity.lua`, `tests/run.lua` (`Kit.setSurfaceSource`) |
| M2-T2 | test-author | C-8, the step-6 write assertion | `tests/test_disabled.lua` |

**Done when:** +2 cases, all green. A red parity case is fixed in the stub, never in the test. The inventory and badge move in the same commit.

## M3: Hygiene (F-005, F-006, F-007, F-008)

| Task | Role | Implements | Files |
|---|---|---|---|
| M3-T1 | ux-cleanup | C-4, names and comments | `modules/ItemSearchTip.lua`, `modules/ItemSearchVerdict.lua`, `tests/test_item_search_verdict.lua`, `settings/ItemSearchPage.lua`, `tests/test_item_search_settings.lua` |
| M3-T2 | lua-refactorer | C-5, drop `ItemVerdict` from the stub (after M2-T1) | `core/VerdictSetup.lua` |
| M3-T3 | lua-refactorer | C-6, `IS.PeekState` | `modules/ItemSearch.lua`, `modules/Diagnostics.lua` |
| M3-T4 | lua-fixer | C-7, the window timers fenced at close (optional +1 case) | `modules/ItemSearchWindow.lua`, `tests/test_disabled.lua` |

**Done when:** the gate is green and `grep -n 'dw\.tipRule\|dwSection' modules settings` prints nothing.

## M4: Perf (F-003)

| Task | Role | Implements | Files |
|---|---|---|---|
| M4-T1 | test-author | characterization case pinning `IST.Lines` for a fixed triple | `tests/test_item_search_tip.lua` |
| M4-T2 | perf-engineer | C-3, Options filled in place and the lines kept per hover key | `modules/ItemSearchTip.lua` |

**Done when:** `tests/perf.lua`'s `itemSearchTipWarm` bytes per iteration are measurably lower than the **6088.6** recorded today, in one run, and smoke S-3 is captured. If C-3 adds lines, peel the badge pill (RESULTS.md's disposition) in this milestone.

## M5: Upstream, cross-repo handoff (F-004 / U-1)

| Task | Role | Implements | Repo |
|---|---|---|---|
| M5-T1 | library maintainer | re-number the second-merging v1.119.0 branch to v1.120.0, `DIAG_MINOR` 14, both majors listed | **LibKa0s** |
| M5-T2 | revendor | whole-folder re-vendor of the released tag, plus the `CLAUDE.md` provenance line | ItemSearch (and DropWatcher, LootHistory, each in its own repo) |

**Done when:** this repo has a `Re-vendor LibKa0s v1.120.0` commit, `test_vendor_sync`'s two cases **run** (no longer skip) and pass, and smoke S-4 passes. No task in M1–M4 touches `libs/` or `tests/_kit/`.

## Critical path and concurrency map

- **`tests/test_disabled.lua`:** touched by M2-T2 and M3-T4, so these **serialize** (M2-T2 first).
- **`modules/ItemSearchTip.lua`:** touched by M3-T1 and M4-T2, so these **serialize** (M3-T1 first; it is comment-only and rebases trivially).
- **`core/VerdictSetup.lua` / `tests/test_surface_parity.lua`:** M3-T2 depends on M2-T1.
- **`docs/test-cases.md` and README badge:** every task that moves the count (M1-T1, M2-T1, the optional M3-T4 case) regenerates them. **Serialize** the count-moving commits.
- **Parallelizable:** M1-T2 ∥ M3-T3 ∥ M3-T1 (disjoint files). M5-T1 runs in LibKa0s in parallel with everything here.

## Checkpoints

1. After M1: the owner rules on C-1's toggle line before M1-T3 lands anything.
2. After M2: review whether any stub needed a member added. That would be a live latent crash closed, and worth a line in the release notes.
3. Before M4: confirm smoke S-3's premise (the rebuild rate) in the client. If the post call does not re-enter several times a second, descope C-3's lines memo and keep only the Options change.
4. Before M5-T2: the LibKa0s tag exists and its release record is green.

## Commit strategy (one commit per task, messages in the repo's `IS-<task>:` style)

- `IS-R1: test mode's stand-down empties the canned cache whatever was on screen (F-001)`. Includes the new case, `docs/test-cases.md` and the badge.
- `IS-R2: parity for the ForeverDB and Verdict stand-ins; step 6 asserts no writes (F-002, F-009)`
- `IS-R3: Drop Watcher leftovers in names and comments; the unused kernel stub member (F-005, F-006)`
- `IS-R4: diagnostics peeks the state; the window's timers end with it (F-007, F-008)`
- `IS-R5: a warm tooltip rebuild reuses its options and lines (F-003)`
- `IS-R6: Re-vendor LibKa0s v1.120.0 (F-004)`
