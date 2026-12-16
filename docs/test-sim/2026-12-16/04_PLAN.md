# Test and sim mode re-look 2026-12-16: plan

Phase 2b of `/dev-copilot:wow-test-sim-mode-data`. Files 01 to 03 are frozen from the approval below; only the
ledger at the end of this file moves.

## Approval

**Decision: approve TS-1 to TS-3.** The owner's request for this run ("update test/sim mode data (we'll be
releasing changes soon) for all addons that support it") is read in `03_FIX_LIST.md` as approving every row that
closes a gap on a feature changed since `2.0.0-release`, and the run lead launched this execution on those rows:

| Row | Priority | Feature | Fix kind |
|---|---|---|---|
| TS-1 | P3 | FF-2, the window fade | suite case (test mode's edges through the live fade) and a new smoke row, WINDOW-24 |
| TS-2 | P3 | R8B-GRIP, the locked grip | suite case (test mode expanding a folded, locked window keeps no grip) and a smoke step |
| TS-3 | P3 | FF-2, R8B-GRIP | docs: the TestMode.lua header, `docs/testing.md`, `docs/smoke-tests.md`, `docs/test-cases.md`, the README badge |

Claude's calls in `03_FIX_LIST.md` stand: no data change (the canned set stays at twelve items, `TMODE.FIRST`
Linen Cloth), cases rather than a state word for the edges, no simulator (owner ruling R7).

## Rows left for later

- **TS-4 (a quest ready to turn in):** deferred. The quest states predate `2.0.0-release` and did not change.
- **TS-5 (the gear and collectible parts of the verdict):** deferred, carried from 2026-12-09 TS-8 for the same
  reason it was then.

## Claude's calls made while executing

- **Characterization, seen red by mutation.** TS-1 and TS-2 pin today's behavior, so neither can go red by taking
  data away. TS-1 was run against a scratch copy of the tree (never the repo) with `openedForTest` reading the
  frame (`not NS.Window.Frame():IsShown()`) rather than the logical state, and it failed there; the repo's code
  was not touched to see it.
- **TS-2 seen red by mutation** the same way: in the scratch copy, `ISW.ShowTestSet` calling
  `frame.resizeGrip:Show()` after `ShowItem` failed the new case.
- **`live` passes the mock.** `tests/test_item_search_fade.lua`'s `live` helper now hands `fn` the kit mock as a
  third argument, so the combat edge fires `PLAYER_REGEN_DISABLED` through the event path; the existing callers
  take two arguments and are unchanged.
- **TS-2's smoke step is a new row, WINDOW-25, not step (5) of WINDOW-23.** `03_FIX_LIST.md` assumed WINDOW-23's
  Result was blank, but `66535e6` (R9-SMOKE) marked it *pass (owner-marked 2026-12-16)* after the fix list's
  evidence was read. Adding a step would clear that sign-off (a changed signed-off row owes a new one), so the
  step stands as its own row and WINDOW-23 keeps its pass.

## Result

(Filled in by TS2-3.)

## Ledger

| Row | Status | Commit |
|---|---|---|
| TS-1 | done | bfe9215 |
| TS-2 | done | this commit |
| TS-3 | pending | |
