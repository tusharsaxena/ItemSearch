# Test and sim mode re-look, 2026-12-26: coverage

Rows from `01_INVENTORY.md` 1.1, the features new since `2.1.0-release`. The item-side matrices of
`docs/test-sim/2026-12-09`, `2026-12-14` and `2026-12-16` stand as their fixes left them.

Sources: **T** test mode (the canned set, the window and the sample tooltips), **K** a headless case, **M** a smoke
row. No simulator (R7), no unlock preview. One client: WoW Forever.

## The creature block and the window's creature views

| # | Row | T | K | M |
|---|---|---|---|---|
| N1 | The creature block's label line (level, rank, spawns) | T (Gnoll Scout, Ridge Prowler rare, Quarry Overseer rare elite) | `test_npc_test_mode:143` | NS-TM-2, NS-TM-3 |
| N2 | In your log: the section and each quest's title line, in-log tone | T (990210, 990211) | `test_npc_test_mode:135` | NS-TM-2 (**reads the pre-#17 layout**, "orange with 'in your log'") |
| N3 | **In your log: a loot objective sub-line `X/Y <item> (chance%)`** | **—** (`NPC.Objectives` answers nil for canned quests) | `K:test_npc_search_inlog` (live objectives) | **—** |
| N4 | **In your log: a kill objective sub-line `X/Y <creature> slain`** | **—** | K (live) | **—** |
| N5 | **In your log: the three progress tones, objTodo 0/Y, objProgress X/Y, objDone Y/Y** | **—** | K (live) | **—** |
| N6 | **In your log: a ready quest, its green `?` and its `turn in` sub-line** | **—** (no canned `ready`; TS-4 of 2026-12-16 carried) | K | **—** |
| N7 | In your log: a quest it only gives or takes, the muted `starts here` / `ends here` sub-line | T (Sample Grocer ends 990210 and gives 990211) | K | — (NS-TM-3 does not read it) |
| N8 | **A Top drops row for an in-log quest, `for <quest> (in your log)` in that objective's progress tone** | partial: the line shows (T), **the tone never moves** (no objective) | `test_npc_test_mode:136` (the text) | NS-TM-2 (text) |
| N9 | Quests: to pick up, too low, done; grouped repeatables `repeatable (N)` | T (990209, the donations) | `test_npc_test_mode:139-140` | NS-TM-2 |
| N10 | **Common turn-ins hidden by default (Hide common turn-in quests)** | **—** (no `ItemSourceCounts` on the canned reader) | K (`test_npc_search_common`, live counts) | **—** |
| N11 | **The window's creature Quests tab: the hidden quests behind its filter, marked common** | **—** | K | **—** |
| N12 | **Always hide / Never hide quest lists over the rule** | **—** (canned ids could be typed, but nothing is hidden to override) | K | **—** |
| N13 | Top drops, the order word, World drops filter | T (#13) | `test_npc_test_mode:100` | NS-WD-7 |
| N14 | **Still need: a companion pet, a mount, a recipe or a toy you lack, past the shown drops** | **—** (no canned collectible; no collection stand-in) | K (`test_npc_search_need`, live judge) | **—** |
| N15 | **Still need: a world-drop recipe only with Include world-drop recipes** | **—** (needs counts and a collectible) | K | **—** |
| N16 | Worth per kill, its two parts, the Auction rule | T | `test_npc_test_mode:194` | NS-TM-2 |
| N17 | Sells N with limited stock; Trains N; Skinned into with the skill | T | `test_npc_test_mode:143` | NS-TM-3 |
| N18 | A creature with nothing to say: no block, no tab | T (Wandering Moth) | `test_npc_test_mode:157` | NS-TM-3 |
| N19 | The quest view: start and end, objectives, rewards | T | `test_npc_test_mode:72` | NS-TM-4 |
| N20 | The sample's end: item subject, test mode off, stand-down | T | `test_npc_test_mode:169` | NS-TM-5 |

## The window and its companions

| # | Row | T | K | M |
|---|---|---|---|---|
| W1 | Verdict box for every item and the selected NPC drop row; the 60/40 pane | T | `test_npc_test_mode:194`, window cases | IR rows |
| W2 | **The Wowhead button, key and `/sm wowhead` on a canned creature or quest** | **wrong: an address naming an invented id** (`modules/Wowhead.lua:301, 385, 421`) | **—** | **—** |
| W3 | The Wowhead button on a canned item (a real id) | T | `test_wowhead` | WH rows |
| W4 | The Search Master label and `/sm` after the rename | T | `test_npc_test_mode:131`, `test_slash` | SMR rows |

## Totals (WoW Forever)

| Best mark | Rows |
|---|---|
| T | 13 (N1, N2, N7, N9, N13, N16-N20, W1, W3, W4) |
| T, partial | 1 (N8) |
| K only | 9 (N3-N6, N10-N12, N14, N15) |
| wrong under T | 1 (W2) |
| `—` | 0 |
| `n/a` | 0 |

## Event-driven features with no scenario step

No simulator (R7). The new event-driven features are a kill or loot moving an in-log objective (#17's live progress)
and an uncached Still need candidate arriving and refreshing the open tooltip (#16, THE FEW). Neither can be a
step without a simulator; both stay K (`test_npc_search_inlog`, `test_npc_search_uncached`). Test mode can still draw the **states** those events
produce (N3-N6, N14), which is what TS-1 to TS-3 propose.

## The standards check (v2.142.0)

| Rule | Status |
|---|---|
| preview-mode, *Preview / test mode* (switch, three surfaces, session-only, combat, Reset all settings) | Compliant (`test_test_mode:125, 441, 462`). |
| preview-mode, *A test mode MUST say so on the display* | Compliant: the window's strip, the fold's marker, the item and creature sample tooltips' test-data line (`test_npc_test_mode:132`). |
| preview-mode, *MUST NOT hand an invented game-content id to the client* | Compliant for client reads: canned creatures and quests are answered by the canned reader and the sample tooltip is built by hand (`showCreatureTip`). **W2 is outside the letter** (a Wowhead address is not a client read or action) **but inside its why**: the link contradicts the row it describes. Graded P2. |
| preview-mode, *Sample characters* / *What the rules name* | Compliant: no person drawn; invented creatures, quests and trainer spells carry `Sample` or a title the game does not use. New canned content in the fixes must follow the same pattern. |
| preview-mode, *Kept current at every release*: **coverage** | **Not met for #15, #16 (with toys) and #17**: each adds display states the canned set cannot draw (N3-N6, N10-N12, N14-N15). |
| currency | The canned item ids are current; NPC Search's content is invented. The fixes' new ids (8485, 2598, a toy) were checked against the installed ForeverDB (01 1.4) and owe a smoke row that reads them in game. |
| fidelity | Every canned field is still read; no removed option. Two documented shortfalls in code comments (`modules/NPCSearchModel.lua:448-459`, `tests/test_npc_test_mode.lua:134`) are the coverage gaps above, not fidelity breaks. **NS-TM-2's expectation describes the tooltip before #17** and the block as "Item Search", a smoke row that no longer reads the screen (TS-5). |
| testing (*a test that cannot fail*) | The NPC test-mode cases assert text presence; none would go red if In your log lost its sub-lines, because there are none to lose. |
