# Test and sim mode re-look, 2026-12-26: plan and ledger

Phase 2b. Files 01 to 03 are frozen from approval on; only the ledger below moves.

## Approval

The owner asked for the test and sim data of every roster addon to be regenerated and said "use your best
judgement for this, dont wait for my approval". The run lead recorded the go-ahead in Ka0sAddonsCommonTasks
`docs/2026-12-26-RELEASE/TEST_SIM_RULINGS.md`: Search Master takes **TS-1 to TS-6**, every recommendation yes.

## The open decisions, answered

1. **TS-4's collection stand-in (`TMODE.Collect`):** yes, for the creature block's Still need only. The window's
   verdict keeps asking the verdict engine, so the 2026-12-09 TS-8 deferral stands as it was.
2. **TS-3:** the grouped repeatable moves to a new pelt pair (990216, 990217, "A Sack of Sample Pelts"); the
   donations are hidden as common turn-ins, which is what ItemSearch#15 does to real "A Donation of ..." quests.
3. **TS-5:** the header button hides on a canned creature or quest; the key and `/sm wowhead` print one line and
   open nothing. The guard sits in `WH.Show`, so every way in takes it.

## Claude's calls

- **In your log overflows at the default three rows.** Four canned quests are in your log (a ready one, two under
  way, one with a finished objective), so the default draws "and 1 more" and The Sample Tanner's Order's `8/8`
  sub-line shows from four rows up. That overflow is itself a state test mode could not draw before. The finished
  objective's green still shows at the default, on Top drops' "for The Sample Tanner's Order (in your log)" line.
  NS-TM-2 and the TS-1 case read both.
- **The Sample Tanner's Order has a second objective that is another creature's** (Broken Fang, 2/6), so a quest
  with one objective finished is plausibly not ready, and the case pins that an objective with no match here draws
  no line.
- **The toy is 1973, Orb of Deception** (evidence below), a world drop with no chance on Sample Shore Brigand. The
  pet (8485) is under the 0.1% floor and the recipe (2598) at 0.08%, dropped by 25 canned creatures, so it is a
  world-drop recipe (`C.ITEM_SEARCH.WORLD_DROPPERS` is 20).
- **Canned counts.** `R.ItemSourceCounts` answers Linen Cloth 250 and the pattern 25; every other canned item
  counts its canned creatures (3 at most). No other module reads the counts, so the item window does not change.

## The toy, verified

`ForeverDB.IsToy` (libs/LibKa0s/ForeverDB.lua, minor 11) answers true when ForeverDB's `toy` table lists the id.
Read from the installed ForeverDB 2026.12.25.328 (`_forever_/Interface/AddOns/ForeverDB/ForeverDB_5.lua`, the
`D.toy` block), the table lists 22 ids:

```
1973 5263 13379 17712 17716 18660 21540 22728 221315 269900 270868 270870 276236 276242 276896 279471
279519 280740 284164 286203 286573 288185
```

ForeverDB's item row for 1973 is `{"Orb of Deception",3,54,59,4,0,0,134334,...}`: quality 3, class 4 (armor, a trinket)
subclass 0, so its class cannot tell it is a toy, which is the case IS-TOY-2 exists for. The same
build's rows for the other two collectibles: 8485 `{"Cat Carrier (Bombay)",1,0,20,15,2,...}` (class 15 subclass 2,
a companion pet) and 2598 `{"Pattern: Red Linen Robe",2,0,10,9,2,...}` (class 9, a recipe). Only the ids, names,
qualities and classes are used; every source, chance and count in test mode stays invented. NS-TM-7 reads the three
in game, with their icons.

## Rows left for later

None of Search Master's rows. The carried deferrals stand as 03_FIX_LIST.md lists them (the window verdict's gear
and collectible parts, 2026-12-09 TS-8 / 2026-12-16 TS-5). The side findings stay reported and left alone.

## Ledger

| Row | What | Status | Commit |
|---|---|---|---|
| TS-1 | In your log's objective sub-lines and tones (`TMODE.Objectives`, 990214) | Done | TS3-1 + TS3-2 + TS3-3 + TS3-4 + TS3-5 + TS3-6 |
| TS-2 | A ready quest in In your log (990215) | Done | same commit |
| TS-3 | Common turn-ins (`R.ItemSourceCounts`, the pelt pair 990216/990217) | Done | same commit |
| TS-4 | Still need: pet, toy, world-drop recipe (`TMODE.Collect`, `R.IsToy`) | Done | same commit |
| TS-5 | No Wowhead link on a canned creature or quest (`WH.Canned`) | Done | same commit |
| TS-6 | Smoke rows and docs: NS-TM-2 rewritten (Result cleared), NS-TM-6, NS-TM-7, WH-10 added blank | Done | same commit |
