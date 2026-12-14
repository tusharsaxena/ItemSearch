# Test and sim mode re-look 2026-12-14: plan

Phase 2b of `/dev-copilot:wow-test-sim-mode-data`. Files 01 to 03 are frozen from the approval below; only the
ledger at the end of this file moves.

## Approval

**Decision: approve TS-1 to TS-6.** The owner's instruction for this run, as the run lead relayed it: "add test
mode/sim mode data for all the new features you added - e.g. in AbsorbTracker, should add sim mode data for the
new heal absorbs". `03_FIX_LIST.md` reads it as approving every row that closes a gap on a feature the
2026-12-13 issue batch added (IS-9, IS-7, MIN-IS), and the run lead launched this execution on those rows:

| Row | Priority | Feature | Fix kind |
|---|---|---|---|
| TS-1 | P2 | IS-9 | data: a twelfth canned item, Wanted Notice (221314), a quest item tied to no quest |
| TS-2 | P2 | IS-9 | data: a `todo` Used in quest and a `done` Reward from quest on Tigerseye (818) |
| TS-3 | P3 | IS-7 | data: Tigerseye gains Sold by and Skinned from, so it carries all six sections |
| TS-4 | P3 | IS-9 | data: Tough Jerky (117) is also the reward of the quest it drops for |
| TS-5 | P3 | MIN-IS | suite case: test mode turned on over a folded window expands it |
| TS-6 | P3 | all three | docs |

Claude's calls in `03_FIX_LIST.md` stand: no state word for `/is test`, `TMODE.FIRST` stays Linen Cloth, every new
creature named `Sample …` on an invented id, every new item a real Forever id with invented sources. Item Search
has no simulator (owner ruling R7), so the sim columns stay n/a and every fix is test-mode data, a case, a smoke
row or a doc line.

## Rows left for later

- **TS-7 (a quest ready to turn in):** deferred. The quest states predate the batch, and the owner's instruction
  covers the batch's features only.
- **TS-8 (the gear and collectible parts of the verdict):** carried over from 2026-12-09, deferred for the same
  reason it was then.

## Claude's calls made while executing

- **Characterization first.** TS-1 to TS-4 are additive: each case was run red against the canned set before the
  data landed. TS-5 pins today's behavior and passes before and after, as `03_FIX_LIST.md` says.
- **The Sample creature case grows with the set.** `test mode: every canned creature is plainly invented` lists
  each canned creature id; the new ones (990007, 990023) join it, so a new creature is checked for its `Sample`
  name too.
- **WINDOW-3 loses its sign-off in TS-1's commit,** with the count, and the pending-runs table says why, so the
  smoke file is never left claiming a signed-off row that no longer matches its text.
- **TS-2's open quest reads Drop for quest, not Used in quest.** `03_FIX_LIST.md` called it a *used in* quest,
  but Tigerseye drops from canned creatures, and IS-9 labels an objective a creature drops *Drop for quest*
  (`IS.QuestLinks`). The gap it closes is unchanged: one open line shown, the completed *Reward from* line hidden
  under *Hide completed quests*, and the window's *Completed* row. The canned quests are Stones for the Mason
  (990207, `todo`) and The Quarry Ledger (990208, `done`).
- **Tigerseye's badge word may move.** An open quest that needs it adds to the verdict's quest part. No case or
  smoke row pins Tigerseye's word; the five pinned words (WINDOW-7) do not move, and their case stays green.
- **TS-3's vendor price is 400 copper** at Sample Grocer (990011, both sides), so the Sold by row has a price and
  no faction case moves. The basilisk is Sample Crag Basilisk (990023, level 30 to 31, skinned at 20%).

## Ledger

| Row | Status | Commit |
|---|---|---|
| TS-1 | done | 4012dfc |
| TS-2 | done | 7641658 |
| TS-3 | done | b4c06f2 |
| TS-4 | done | 5416ac1 |
| TS-5 | done | this commit |
| TS-6 | pending | |
