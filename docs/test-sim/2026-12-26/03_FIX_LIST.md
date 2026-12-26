# Test and sim mode re-look, 2026-12-26: fix list

Phase 2a, the proposal. Nothing here has been executed. Matrix rows refer to `02_COVERAGE.md`. One client: WoW
Forever. No simulator (R7), so every fix is canned data, a stand-in, a suite case, a smoke row or a doc line.

## Coverage now

NPC Search (#10) shipped with its own canned creatures and quests, and they still draw everything that existed on
2026-12-19: the label line, Quests, Top drops with world drops, Worth per kill, Sells, Trains, Skinned into, the
moth with nothing to say, the quest view. **The three issues that came after it are not drawable in test mode:**

- **#17, In your log**, draws its section and titles, but never an objective sub-line, a progress tone or a ready
  quest's `turn in` (N3-N6, N8), because the canned set answers no objectives and holds no `ready` quest;
- **#15, common turn-ins**, never hides anything, because the canned reader has no drop counts (N10-N12);
- **#16 with toys, Still need**, never shows, because no canned drop is a collectible and the collection judge is
  the live one (N14, N15).

And the **Wowhead link** offers an address naming an invented creature or quest id on a canned subject (W2).

24 rows: 13 drawn, 1 drawn in part, 9 K only, 1 wrong under test mode, 0 `—`. The baseline is green (977 passed, 0
failed, 1 skipped; luacheck 0/0).

## P1: wrong or unsafe

None. No marker is missing, no canned id reaches a client read, and no canned field is unread.

## P2: a player-visible gap

| ID | Gap | Cells | Fix kind | Files | Characterization test (red under) | Smoke | Effort |
|---|---|---|---|---|---|---|---|
| TS-1 | **In your log's objective sub-lines and tones (#17).** `NPC.Objectives` answers nil for every canned quest (`modules/NPCSearch.lua:308-310`), so the section shows titles only. | N3, N4, N5, N8 | **data** + a stand-in: `TMODE.Objectives(questID)` answering canned objective lists in `NS.Compat.QuestObjectives`' shape while test mode is on; `NPC.Objectives` asks it first, as `NPC.QuestState` asks `TMODE.QuestState`. The data: 990210 (kill) `4/20 Sample Gnoll Scout slain` (objProgress); 990211 (drop, Linen Cloth) `0/10` (objTodo); a new in-log drop quest **990214** on Ruined Pelt at `8/8`, finished (objDone), with a title the game does not use. Quest 990209 stays the "to pick up" row. | `modules/TestModeCreatures.lua` (`NPC_QUESTS`, `OBJECTIVES`' log side, `TMODE.Objectives`), `modules/TestMode.lua` (`QUESTS`, `QUEST_STATE` for 990214), `modules/NPCSearch.lua` (`NPC.Objectives`'s test branch), `tests/test_npc_test_mode.lua` | `test_npc_test_mode`, "[TS-1] In your log draws a kill, a loot and a finished objective under the canned quests, each in its tone". `W.ShowCreature(TM.FIRST_NPC)`; the sample tip holds `4/20 Sample Gnoll Scout slain`, `0/10 Linen Cloth (32%)` and `8/8 Ruined Pelt (45%)`, painted objProgress, objTodo and objDone; the Top drops row `for Scraps of Linen (in your log)` in objTodo's tone. Red under today's code: no sub-line (`NPC.Objectives` nil). The comment at `:134` goes. | NS-TM-2 rewritten (TS-6) | M |
| TS-2 | **A ready quest in In your log (#17; carries 2026-12-16's TS-4, now on a changed feature).** No canned quest is `ready`, so the green `?` and the `turn in` sub-line are never drawn, nor the ready quest's sort first in its tier. | N6 | **data**: a new canned quest **990215** related to Sample Gnoll Scout by a drop (Linen Cloth), `QUEST_STATE` `ready`, given and ended by Sample Grocer. | `modules/TestMode.lua`, `modules/TestModeCreatures.lua`, `tests/test_npc_test_mode.lua` | "[TS-2] a ready canned quest draws its green mark and its turn in line, first in In your log". Red under today's code: no `ready` state, so no `turn in`. | NS-TM-2 (TS-6) | S |
| TS-3 | **Common turn-ins (#15).** The canned reader has no `ItemSourceCounts`, so `NPC.CommonTurnIn` is always false in test mode (`modules/NPCSearch.lua:422-433`; `modules/NPCSearchModel.lua:448-459`). | N10, N11, N12 | **data**: `R.ItemSourceCounts(id)` on the canned reader, in the library's shape (`{ creatures = n, … }`): Linen Cloth `250` (at or over `C.ITEM_SEARCH.COMMON_DROPPERS`, 100), every other canned item under 20 (so 2598 in TS-4 is the one at 20-99). Effect: "A Donation of Sample Cloth" (990212, 990213, drop-only on Sample Gnoll Scout) is hidden by default and shows in the window's creature Quests tab behind its filter, marked common; 990211, 990214 and 990215 stay (in your log is never hidden). To keep a grouped `repeatable (N)` row on screen, add a repeatable pair **990216/990217** on Ruined Pelt (count under 100), given by the Grocer and the Trade Supplier. | `modules/TestMode.lua` (`R.ItemSourceCounts`, `QUESTS`), `modules/TestModeCreatures.lua` (`NPC_QUESTS`, `FLAG_LETTERS`), `tests/test_npc_test_mode.lua` | "[TS-3] the canned donations are common turn-ins: hidden from the tooltip, behind the window's filter, and Never hide brings one back". Default: the tip has no `A Donation of Sample Cloth`, has the pelt pair as one `repeatable (2)` row; the window's Quests tab lists the donations only with its filter on, marked common; `creatures.questShow = { [990212] = true }` brings 990212 back; `creatures.questHide = { [990209] = true }` hides Pelts for the Furrier. Red under today's code: the donations are listed (no counts). Churn: `test_npc_test_mode:139-140`'s donation check holds (0 rows), but its intent moves to the pelt pair. | **NS-TM-6** (new) | M |
| TS-4 | **Still need (#16, toys).** No canned drop is a recipe, pet, mount or toy, and `collect` asks the live verdict engine (`modules/NPCSearch.lua:374-396`), so the section never shows; nor does *Include world-drop recipes*. | N14, N15 | **data** + a stand-in. Creature-only canned items (named by the reader like the container, not listed as matches, so the twelve-item set and its cases do not move), as **Sample Shore Brigand**'s (990002) world drops: **8485** Cat Carrier (Bombay), a pet; a toy id chosen in Phase 2 by `ForeverDB.IsToy`; **2598** Pattern: Red Linen Robe at `ItemSourceCounts` 25 (a world-drop recipe). `TMODE.Collect(itemID)` answers "new for you" for those ids while test mode is on, and `collect` asks it before `ItemLoaded`, as `auctionFacts` asks `TMODE.ClientFacts`. Gnoll Scout is left alone, so #13's two world drops (NS-WD-7) do not move. | `modules/TestMode.lua` (the creature-only items, `TMODE.Collect`, the counts), `modules/TestModeCreatures.lua` (the reversed drops read them), `modules/NPCSearch.lua` (`collect`'s test branch), `tests/test_npc_test_mode.lua` | "[TS-4] Sample Shore Brigand's Still need lists the pet and the toy, and the world-drop recipe only with Include world-drop recipes". Red under today's code: no Still need heading. Plus: no canned collectible id reaches `C_Item` or a tooltip setter as a live read beyond the item's own link (the ids are real, so the hover is honest). | **NS-TM-7** (new): reads Cat Carrier (Bombay), the toy and Pattern: Red Linen Robe in game, with icons (currency) | M |
| TS-5 | **The Wowhead link on a canned creature or quest names an invented id** (the button, `modules/Wowhead.lua:385`; the key's `WH.Hovered`, `:301`; `/sm wowhead` with no argument, `:421`). Outside the letter of preview-mode's invented-id bullet (not a client read), inside its why: the link contradicts the row. | W2 | a test-mode guard: while test mode is on, a creature or quest id the canned reader names (`TMODE.Reader.NPC(id)` / `.Quest(id)`) gets no button, and the key and the slash print one line ("Sample Gnoll Scout is test data and has no Wowhead page") and open nothing. Canned items keep their real links. | `modules/Wowhead.lua`, `tests/test_wowhead.lua` | `test_wowhead`, "[TS-5] in test mode a canned creature or quest offers no Wowhead link; a canned item keeps its own". Red under today's code: `WH.Show("npc", 990001)` opens the window with `…npc=990001`. | **WH-10** (new) | S |

## P3: depth

| ID | Gap | Fix kind | Files | Smoke | Effort |
|---|---|---|---|---|---|
| TS-6 | **Smoke rows and docs follow.** NS-TM-2 describes the tooltip before #17 ("Gnoll Scouting Report and Scraps of Linen orange with 'in your log'") and names the "Item Search block"; it is rewritten for In your log's sub-lines, the ready quest and the pelt pair, so its 2026-12-25 Result is cleared. NS-TM-6 (TS-3), NS-TM-7 (TS-4) and WH-10 (TS-5) are added with blank Results. The headers' *WHAT IT COVERS* in both test-mode files, `docs/testing.md`'s `test_npc_test_mode` and `test_wowhead` rows, `docs/scope.md`'s test-mode line, the smoke index and *Pending sign-off*, `docs/test-cases.md` and the README badge (977 -> about 982) follow. | doc and smoke | `docs/smoke-tests.md`, `docs/testing.md`, `docs/scope.md`, `docs/test-cases.md`, `README.md`, the two module headers | NS-TM-2 (rewritten), NS-TM-6, NS-TM-7, WH-10 | S |

## Trade-offs, and the choice made

- **One data set against many states.** All states go into the existing canned set, on creatures the player clicks
  anyway; no state word. Gnoll Scout carries In your log and the common turn-ins (it is `FIRST_NPC`, the creature the
  smoke rows start on); Shore Brigand carries Still need, so #13's world-drop counts on Gnoll Scout stay put.
- **Stand-ins that shadow the client.** `TMODE.Objectives` and `TMODE.Collect` answer for canned ids only, while test
  mode is on, exactly as `TMODE.QuestState` and `TMODE.ClientFacts` already do. The 2026-12-09 TS-8 deferral ("a
  stand-in for the verdict engine's judge would shadow a library answer") is the counter-argument; the stand-in here
  answers only the creature block's "new for you" read for three canned ids and leaves the window's verdict alone,
  so the carried deferral stays as it was. Owner decision 1.
- **Matches overflow without noise.** The collectibles are creature-only items, so the matches list stays at twelve
  and `test_test_mode:404` (overflow and four qualities) and the badge cases do not move.
- **Determinism.** Static data, as today.
- **A scenario against a suite case.** No simulator; each row is a case plus a smoke row.
- **Test churn.** `test_npc_test_mode:134-140` (the comment and the donation check's intent), `:100` untouched,
  `test_test_mode` untouched. NS-TM-2 loses its sign-off.

## Side findings (reported, left alone)

- **Carried (2026-12-14):** the item sample tooltip stays up when the window folds (`onFold` hides the grid's tip only,
  `modules/ItemSearchWindow.lua:754-762`).
- **Carried (2026-12-16):** the sample tooltip does not fade (the library leaves tooltips out by design).
- **Many smoke rows still say "Item Search"** (105 lines in `docs/smoke-tests.md`), some of them the old name of the
  addon rather than the Items page. A doc-sync item after the rename, not a test-mode gap; TS-6 fixes NS-TM-2 only.

## Upstream items

None. The canned reader mimics `ForeverDB.ItemSourceCounts`' and `QuestObjectives`' shapes; the library needs no
change.

## Deferred carry-overs

- **2026-12-09 TS-8 / 2026-12-16 TS-5, the window verdict's gear and collectible parts:** the reason stands for the
  window's verdict; TS-4 touches only the creature block's Still need.
- **2026-12-16 TS-4, a ready quest:** taken up by TS-2, since #17 changed how `ready` draws.

## Open decisions (for the lead or the owner)

1. **TS-4's collection stand-in (`TMODE.Collect`)?** Recommended yes, for the creature block only; the alternative is
   to leave Still need K only and say so in the release answer.
2. **TS-3: move the grouped repeatable to a new pelt pair, or let the donations stay grouped and visible?** Recommended
   the pelt pair: real "A Donation of …" quests are exactly what #15 hides, so the canned data should show that.
3. **TS-5: hide the button, or keep it and print one line?** Recommended hide the button, and one line for the key and
   the slash (they have no button to hide).
