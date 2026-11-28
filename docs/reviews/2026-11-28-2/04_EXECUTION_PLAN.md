# 04 — Execution plan, second pass 2026-11-28

Gate on every commit (CLAUDE.md): `KA0S_KIT_CLIENT=forever lua tests/run.lua` 0 failed, `~/.claude/dev-copilot/bin/ka0s-bounded luacheck .` 0/0, `python3 -m pytest -q tools/seeds` green. Never edit `libs/` or `tests/_kit/`. No staging, committing, pushing or version bump without the owner's instruction. Work on a branch (`fix/2026-11-28-review-2`), never on `master`.

## Milestones

### M0 — owner decisions (checkpoint before any code)

- D-1: **C-6.** Should test mode refuse with the window off, or stay tooltip-only? (F-008)
- D-2: **anti-patterns #107.** Should the tooltip's text-size feature get a `## Documented deviations` row, or go upstream as a standard change? (flagged in F-002 / T2)
- **Done when:** both answered. D-2 does not block C-2, which adds no new deviation.

### M1 — perf record (T1)

| Task | Role | Implements | Files |
|---|---|---|---|
| M1.1 | test-author | F-001 (test first: parent kept by the `P.Note` stand-in) | `tests/test_perf.lua` |
| M1.2 | lua-refactorer | C-1: `NS.PerfParent`, `within`, load-time upvalues, `host.perf` plain field | `core/PerfSetup.lua`, `core/VerdictSetup.lua`, `modules/ItemSearchTip.lua`, `modules/ItemSearchWindow.lua`, `ItemSearch.toc` (comment) |
| M1.3 | docs | C-1's write-up, inventory and badge 485 → 486 | `docs/performance.md`, `docs/test-cases.md` (regenerated), `README.md` |

**Done when:** the gate is green and the new case is red against the pre-change host `Note` (checked once by reverting M1.2 locally).

### M2 — fonts (T2)

| Task | Role | Implements | Files |
|---|---|---|---|
| M2.1 | test-author | F-002 (test first: a font-object change reaches every line after a clear) | `tests/test_item_search_tip.lua` |
| M2.2 | lua-refactorer | C-2: role font objects, `SetFontObject`-only restore | `modules/ItemSearchTipFonts.lua` |
| M2.3 | docs | inventory and badge +1, the module header's PUT BACK paragraph | `docs/test-cases.md`, `README.md`, `modules/ItemSearchTipFonts.lua` (header) |

**Checkpoint:** in-client smoke C-2 (`03_SMOKE_TESTS.md`) before M3. The fix rests on a client rule the kit models but the client has not been asked about directly.

### M3 — evidence and text (T3)

| Task | Role | Implements | Files |
|---|---|---|---|
| M3.1 | test-author | C-3 | `tests/perf.lua`, `docs/performance.md` |
| M3.2 | docs | C-4, C-5 | `docs/testing.md`, `core/VerdictSetup.lua` (header) |

### M4 — test mode (T4), only if D-1 says refuse

| Task | Role | Implements | Files |
|---|---|---|---|
| M4.1 | test-author | F-008 case | `tests/test_test_mode.lua` |
| M4.2 | ux-cleanup | C-6 | `core/ItemSearch.lua` |
| M4.3 | docs | inventory and badge +1 | `docs/test-cases.md`, `README.md` |

### M5 — upstream (U-1 / F-003), cross-repo handoff

- **Handoff:** LibKa0s. Release the Feed work with `DIAG_MINOR = 14` in `LibKa0s/DebugLogDiagnostics.lua` (and whatever per-major minors the release carries). Then Loot History re-vendors that tag.
- **This repo's exit criterion:** one commit, `Re-vendor LibKa0s vX.Y.Z`. That commit holds a whole-folder copy of `libs/LibKa0s/` (icons subset kept) and `tests/_kit/`, plus the moved CLAUDE.md provenance line, with `test_vendor_sync` green. No other file edits are folded in.
- **Done when:** that commit exists and the cross-addon class-3 diff against Loot History shows no same-minor and different-bytes file.

## Critical path and concurrency map

- `modules/ItemSearchTip.lua` is touched by **M1.2** only (C-2 lives in `ItemSearchTipFonts.lua`). M1 and M2 are **parallelizable** apart from the shared inventory files.
- `docs/test-cases.md` and `README.md` are touched by M1.3, M2.3 and M4.3. **These must serialize**: regenerate the inventory after the last code change of each milestone, never by hand.
- `core/VerdictSetup.lua` is touched by M1.2 (code) and M3.2 (header comment). **Serialize** M3.2 after M1.2.
- `docs/performance.md` is touched by M1.3 and M3.1. **Serialize** M3.1 after M1.3.
- `tests/perf.lua` (M3.1) is disjoint from all others and **parallelizable**, but its numbers are taken after M2 so the write-up states post-C-2 figures.
- M5 is independent of M1–M4 and waits on LibKa0s.

## Checkpoints

1. After M0, the owner's answers.
2. After M1, read one `/is perf` report (smoke C-1) before trusting the new notes.
3. After M2, smoke C-2 in the client.
4. Before M5's re-vendor, the LibKa0s tag exists and its CHANGELOG names `DIAG_MINOR` 14.

## Commit strategy (one per task, after the gate)

- `M1.1 Perf: a test that a verdict bucket's parent is observed (review-2 F-001)`
- `M1.2 Perf: declare and observe the verdict buckets' nesting; load-time upvalues (review-2 F-001, F-004)`
- `M1.3 Docs: performance.md nesting; inventory 486`
- `M2.1 Tip fonts: a test that a font-object change reaches every line (review-2 F-002)`
- `M2.2 Tip fonts: size through role font objects, restore with SetFontObject only (review-2 F-002)`
- `M2.3 Docs: inventory 487; TipFonts header`
- `M3.1 Perf scenarios: the warm hover on the tooltip double, with its fill-only baseline (review-2 F-005)`
- `M3.2 Docs: testing.md vendor-sync text; VerdictSetup lifecycle comment (review-2 F-006, F-007)`
- `M4.x Test mode: refuse with the window, on every surface (review-2 F-008)`
- `Re-vendor LibKa0s vX.Y.Z (review-2 F-003)`
