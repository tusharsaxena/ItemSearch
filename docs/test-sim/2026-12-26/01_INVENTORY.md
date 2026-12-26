# Test and sim mode re-look, 2026-12-26: inventory

Phase 1 of `/dev-copilot:wow-test-sim-mode-data` (dev-copilot 2.37.0), on `feat/2026-12-26-release`, ahead of the
release of every addon (the owner, 2026-12-26: "regenerate test/sim mode data for all addons in the roster").
Read-only on addon code.

- **Standard:** v2.142.0 (2026-12-26), the sibling `WowAddonStandards` checkout, clean and equal to `origin/master`
  (10ff37b). `preview-mode` read whole (test mode, the marker, *MUST NOT hand an invented game-content id to the
  client*, *Sample characters* and *What the rules name*, *Kept current at every release*).
- **Vendored library:** LibKa0s v1.142.0 (root `CLAUDE.md:51`). No simulator (owner ruling R7), so the Sim major's host
  contract does not bind.
- **Clients:** `forever` (`roster_clients.py`): one column, WoW Forever.
- **Base:** `docs/test-sim/2026-12-16/` (executed 2026-12-17, TS-1..TS-3 Done; TS-4 and TS-5 Deferred). Its inventory,
  and those of `2026-12-09` and `2026-12-14`, stand for the item side. **No re-look has seen what came after it:**
  NPC Search (ItemSearch#10, merged 2026-12-19, with its canned creatures), the IS redesign (2026-12-22), #13, #15,
  #16, #17, the toys, the Wowhead link window and the rename to Search Master. This re-look covers
  `git log 2.1.0-release..HEAD` (c898b99..) on `core/`, `modules/`, `settings/`.

## 1.1 What the addon draws that is new since `2.1.0-release`

| Feature (commit) | Surface | What test mode draws today |
|---|---|---|
| **NPC Search, ItemSearch#10** (bb92f0a, NS-IS-05/06) | the creature tooltip block, the window's Creatures and Quests groups, a creature's Drops / Quests / Sells / Trains / Skinned into / Where / Related tabs, the quest view | **Drawn.** `modules/TestModeCreatures.lua`: 15 canned creatures (990001-990041), 13 canned quests (990201-990213), the sample creature tooltip beside the window (`TMODE.OnSubject`). Pinned by `tests/test_npc_test_mode.lua` (9 cases), NS-TM-1..5 (owner-passed 2026-12-25). |
| World drops hidden by default, ItemSearch#13 (IS13-4, ee54db2) | Drops tab filter, Show world drops | **Drawn.** Sample Gnoll Scout's two world drops (Small Glimmering Shard under 0.1%, Greater Shadow Protection Potion with no chance). |
| IS redesign: verdict box for every item and the selected NPC drop row (IR-IS-W3, 970fb23); left pane 60/40 (FU-IS-PANE, dd6d77b) | the window | **Drawn** on the canned set (`test_npc_test_mode` *every canned drop's Value and its Verdict badge agree*). |
| **Common turn-in quests hidden; Always hide / Never hide lists**, ItemSearch#15 (dc611ff, 64d7e8e, cd0a823) | the creature tooltip's Quests, the window's creature Quests tab (hidden quests behind its filter) | **Not drawn.** `NPC.CommonTurnIn` answers false without `me.dropCount`, and the canned reader has no `ItemSourceCounts`, so `dropCount` answers nil (`modules/NPCSearch.lua:422-433`; the model says so, `modules/NPCSearchModel.lua:448-459`: "test mode's reader has no counts"). No canned quest is ever hidden, so the default-hidden state, the window filter that brings them back and the two quest lists cannot be seen in test mode. |
| **Still need**, ItemSearch#16 (869d2cd, 9826e10, 5fd8bd7) and toys (IS-TOY-2, 6ed1f17) | the creature tooltip's Still need section; *Include world-drop recipes* (`creatures.stillNeedWorld`) | **Not drawn.** Still need lists recipes, companion pets, mounts and toys you lack past the shown drops (`NPC.StillNeed`, `modules/NPCSearchModel.lua:831-842`). Every canned drop is a trade good, a consumable or junk (`modules/TestMode.lua:57-70`), and `collect` asks the real verdict engine (`modules/NPCSearch.lua:374-396`), so no canned row can ever be "new for you". The world-drop recipe gate (20 or more droppers) also needs `ItemSourceCounts`. |
| **In your log**, ItemSearch#17 (e410a62) | the creature tooltip's first section: per quest a title line, then one objective sub-line per objective this creature answers (loot `3/10 Okra (48%)`, kill `4/20 … slain`), each in its progress tone (objTodo, objProgress, objDone); a ready quest's green `?` and its `turn in` sub-line; a muted relation sub-line (`starts here`, `ends here`) | **Title lines only.** Two canned quests are `log` (990210 kill, 990211 drop; `modules/TestMode.lua:181-185`), so the section and its titles show. But `NPC.Objectives` answers nil for every canned quest (`modules/NPCSearch.lua:308-310`), so no objective sub-line, no progress tone and no drop chance in a sub-line is ever drawn, and **no canned quest is `ready`** (TS-4 of 2026-12-16, Deferred then as an older state; #17 now draws `ready` its own way). `tests/test_npc_test_mode.lua:134` records the shortfall in a comment: "the canned set reads no quest objectives, so the relation alone under it". |
| Worth per kill matches the Keep or Sell verdict (FU-IS-WORTH, 599a184) | creature tooltip, Worth per kill | **Drawn** (Gnoll Scout's money and drops; `test_npc_test_mode:194`). |
| **The Wowhead link window** (5a4f416, FU-IS-WHBOX; the key, the subject header's button, `/sm wowhead`) | a small window of its own | **Names invented ids.** `WH.PaintButton` (`modules/Wowhead.lua:385`) shows the button for every subject, the key's `WH.Hovered` (`:301`) reads canned rows, and `/sm wowhead` with no argument links what the window shows (`:421`). None checks test mode, so on Sample Gnoll Scout or Gnoll Scouting Report it offers `…npc=990001` or `…quest=990210`, an address on Wowhead that names nothing (or something else). Items are real ids, so their links are right. |
| Sections drag list, Contents tab (0616e4a); the creature tooltip's icon, gap and edge polish (FU-IS-*) | settings canvas; the tooltip's look | Settings canvas, or drawn on the sample tooltip through the same render path. |
| Rename to Search Master (SMR-01..09) | strings, slash `/sm` | Drawn: the sample block's label reads "Search Master" (`test_npc_test_mode:131`). |

## 1.2 Inventory of test and sim data

- **A. Test mode.** `/sm test` (`settings/Slash.lua:47`), the Master-controls row, the launcher entry
  (`core/LauncherSetup.lua:58-59`) and the skin picker (`core/SkinSetup.lua:205-208`), all onto
  `NS.ToggleTestMode` (`core/SearchMaster.lua:92-127`): refused stood down, in combat and with the window switched
  off; ended by combat, the stand-down and *Reset all settings*. The read path: `IS.Reader()` answers
  `NS.TestMode.Reader` and `IS.State()` "loaded" while it is on (`modules/ItemSearch.lua:120-140`). Data sets:
  - **The canned items** (`modules/TestMode.lua:57-70`): 12 real item ids in four qualities, a container (4632),
    invented sources, `HELD`, `CLIENT` facts, `QUEST_STATE`, `SOURCES`, `QUESTS_FOR`, `REWARD_FROM`, `STARTS`,
    `SKINNED`, `PRICES`, one spot on map 1429.
  - **The canned creatures and quests** (`modules/TestMode.lua:108-185`, `modules/TestModeCreatures.lua:46-101`):
    services, rares, money, a limited stock, a trainer's three invented spells, per-creature quests with relations,
    repeatable flags, enders, objectives and rewards (the quest view's), reversed drops, skins and stock.
  - **Stand-ins for the client while on, canned ids only:** `TMODE.Held`, `TMODE.QuestState`, `TMODE.ClientFacts`
    (`modules/TestMode.lua:302-332`), consulted by `NPC.QuestState` (`modules/NPCSearch.lua:287-297`), `NPC.Objectives`
    (answers nil, `:308-310`), `auctionFacts` (`:331-340`) and the auction rule (`:359`). There is no stand-in for
    the collection judge (`collect`, `:374`) or for drop counts (`dropCount`, `:422`).
  - Deterministic and static; session-only (the per-item cache emptied on each edge).
- **B. The unlock preview.** None (the window has an explicit test mode).
- **C. The simulator.** None (R7).
- **D. One-shot previews.** The item sample tooltip (`showSampleTip`), the creature sample tooltip
  (`TMODE.OnSubject`), the skin picker's test-mode entry.
- **E. Sample people.** None: no player name is drawn (`test_test_mode` *never draws the player's real name or
  realm*). Invented non-person content is named `Sample …` (creatures, the trainer's spells, "A Donation of Sample
  Cloth"), as preview-mode's *What the rules name* advises; `test_test_mode:111` pins it.
- **F. Suites.** `tests/test_test_mode.lua` (25 cases), `tests/test_npc_test_mode.lua` (9), and the test-mode cases in
  `test_item_search_fade`, `test_item_search_grip_lock`, `test_item_search_fold`, `test_item_search_tip`,
  `test_window`, `test_slash`, `test_launcher`, `test_skinsetup`, `test_tooltip_placement`, `test_row_tooltip`.
- **G. Smoke rows.** WINDOW-1..25, NS-TM-1..5 (owner-passed 2026-12-25), NS-WD-* (test mode's two world drops).
- **H. Docs.** `modules/TestMode.lua` and `modules/TestModeCreatures.lua` headers (*WHAT IT COVERS*),
  `docs/testing.md`, `docs/scope.md`, `docs/smoke-tests.md`.

## 1.4 The client split

Forever only. Currency of the canned game content: the 12 item ids and the container stood at WINDOW-15 and the
2026-12-14 checks; NPC Search added no real id (every creature, quest and trainer spell is invented, 990001 on).
Map 1429 is unchanged. Candidate ids for the fixes, checked against the installed ForeverDB's item table on
2026-12-26: **8485** Cat Carrier (Bombay), a companion pet; **2598** Pattern: Red Linen Robe, Tailoring 25. A toy
id is left to Phase 2, chosen by `ForeverDB.IsToy` and pinned by a case and a smoke row.

## 1.5 Secret values and combat

Forever has no secret values. Test mode ends at combat start (pinned by `test_test_mode:125` and WINDOW-24). No new
combat path entered a mode.

## 1.7 The baseline

| Gate | Result |
|---|---|
| `ka0s-bounded luacheck .` | 0 warnings / 0 errors in 156 files |
| `KA0S_KIT_CLIENT=forever ka0s-bounded lua tests/run.lua` | 977 passed, 0 failed, 1 skipped |

Green.
