# Test and sim mode re-look 2026-12-14: coverage

The matrix for the focus area (the 2026-12-13 issue batch: IS-9, IS-7, MIN-IS), rows from `01_INVENTORY.md` 1.1,
columns from 1.2. One client, Forever. Marks as the command defines them: `T` test mode draws it (the canned
set), `P` a one-shot preview draws it, `K` only a headless case covers it, `M:<ID>` a smoke row checks it in
game, `—` not covered, `n/a` cannot apply. The unlock preview and every simulator column are `n/a` for every row
(no unlock preview; no simulator, R7), so they are left out of the tables.

A `K` or `M` next to a `T` is listed for completeness; the cell's coverage is the `T`. An `M` that runs on live
items only (IS-42, IS-44, IS-46) does not make a row visible in test mode.

## IS-9: the quest relation (tooltip and window)

| Row | State | Test mode (canned set) | Suites | Smoke |
|---|---|---|---|---|
| Q-1 | *Starts quest* line | T: Light Leather, 990204 | `K:test_test_mode:313` | M:IS-43 |
| Q-2 | *Drop for quest* line | T: Tough Jerky, 990206 | `K:test_test_mode:313` | M:IS-43 |
| Q-3 | *Used in quest* lines (one in your log, one too high) | T: Light Leather, 990202 and 990205 | `K:test_test_mode:313` | M:IS-43, M:WINDOW-8 |
| Q-4 | *Reward from* line | T: Light Leather, 990203 | `K:test_test_mode:313` | M:IS-43 |
| Q-5 | A quest tied twice: one line, the relation first in `IS.RELATIONS` | — | `K:test_item_search_tip:448`, `K:test_item_search:563` | — |
| Q-6 | Tooltip: a quest item tied to no quest reads *Quest item (quest unknown)* under Quests | — | `K:test_item_search_tip:467` | M:IS-44 (live only) |
| Q-7 | Window: the Quests tab's one unknown row, no mark, status or giver; its hover | — | — | M:IS-44 (live only) |
| Q-8 | Window Role column per relation; sort by Role | T: Light Leather | `K:test_test_mode:313` | M:IS-43 |
| Q-9 | A quest row's hover names its Role | T: Light Leather | — | M:IS-43 |
| Q-10 | A relation line's giver and zone on the right; a *Reward from* or *Starts* row's minimum level | T: the canned givers through `R.Quest` | `K:test_item_search:584` | M:IS-42 (live) |
| Q-11 | A `done` relation line hidden under *Hide completed quests* (on by default), shown with it off | — (no canned quest is `done`) | `K:test_item_search_tip:625-650` | M:IS-42 (live, a turned-in quest) |
| Q-12 | Window: a `done` relation row with its *Completed* status, sorted last in its relation | — (no canned quest is `done`) | `K:test_item_search_tabs:292` | — |
| Q-13 | The relation outranks the tier in the sort | T: Light Leather (starts, used, reward over log and todo) | `K:test_item_search:563` | M:IS-43 |
| Q-14 | The Quests section switch; the *Also* section gone (schema v2) | T: toggling Quests on the canned items | `K:test_database:34` | M:IS-45 |

**Under the matrix:** Q-5, Q-6, Q-11 and Q-12 are reached only by suites (`K`); Q-7 by nothing a player can see
before meeting it live. Q-6 and Q-7 are the owner's own ruling on IS-9 (the unknown line) and Q-11 is the
behavior IS-9 changed (*Hide completed quests* now applies to every relation line), so all four are focus gaps.

## IS-7: the section heading icons

| Row | State | Test mode (canned set) | Suites | Smoke |
|---|---|---|---|---|
| H-1 | Each tooltip heading starts with its shipped icon, cropped, at the heading's height | T: spread over items (Linen Cloth: Drops from, Crafting; Copper Ore: Gathered from; Mild Spices: Sold by; Light Leather: Quests, Skinned from) | `K:test_item_search_head_icons:40` | M:IS-46 (live) |
| H-2 | All six headings on one tooltip, and all six tabs' header icons on one window item | — (no canned item has all six sections) | — | — |
| H-3 | The window's section header above the table carries the shown tab's icon | T: any canned item, any tab it has | `K:test_item_search_head_icons:57` | M:IS-46 (live) |
| H-4 | A picked game icon on the next tooltip and the window header | T: whatever the profile holds, on the canned headings | `K:test_item_search_head_icons:57` | M:IS-47 (live) |
| H-5 | A picked glyph, whole and tinted by its color | T: as H-4 | `K:test_item_search_head_icons:80` | M:IS-47 (live) |
| H-6 | The icon follows the heading text size | T: as H-4 | `K:test_item_search_head_icons:40` | M:IS-46 |
| H-7 | The Quests heading's icon over the unknown-quest line | — (follows Q-6) | `K:test_item_search_tip:467` | M:IS-44 (live only) |
| H-8 | The icon browser stands down with the addon; refused in combat | n/a: a settings-panel surface, no placeholder data | `K:test_item_search_head_icons:134` | M:IS-48 |
| H-9 | The six shipped icons exist on WoW Forever | n/a: shipped constants, not test data (currency is IS-46's) | — | M:IS-46 |

**Under the matrix:** H-1 is covered, but only by hovering five items, while the sample tooltip test mode puts up
beside the window (Linen Cloth) shows two headings. A player who picks six icons and turns test mode on to judge
them cannot see them together (H-2). preview-mode's *Kept current*, Coverage, counts "a configurable look for a
display state (a color, texture or icon …) that neither the placeholder nor any scenario draws" as uncovered; each
icon *is* drawn, so H-2 is depth (P3), not a MUST gap.

## MIN-IS: the window folds to its title bar

| Row | State | Test mode (canned set) | Suites | Smoke |
|---|---|---|---|---|
| F-1 | The minimize mark folds to the title bar and expands back; the mark's face | T: the real window over the canned set | `K:test_item_search_fold:86` | M:WINDOW-10 |
| F-2 | Folded in test mode: the strip hides, the title reads *Item Search - Test mode* | T | `K:test_item_search_fold:224` | M:WINDOW-14 |
| F-3 | Expanded again in test mode: the strip back, the word gone | T | `K:test_item_search_fold:224` | M:WINDOW-14 |
| F-4 | Test mode off while folded: bare title, still folded | T | `K:test_item_search_fold:224` | M:WINDOW-14 |
| F-5 | Test mode turned on over a folded window: it expands on the canned set under the strip | T (drawn: `ShowTestSet` -> `ShowItem` -> `expand`) | — (`K:test_item_search_fold:190` covers ShowItem's expand outside test mode) | — |
| F-6 | The skin picker's preview entering test mode over a folded window | P (the same handler as F-5) | — | — |
| F-7 | The fold stored per profile; a profile without it opens expanded | n/a: the player's window state, not test data | `K:test_item_search_fold:116` | M:WINDOW-11 |
| F-8 | A fold keeps the saved size and point; the title bar stays put | n/a: as F-7 | `K:test_item_search_fold:142` | M:WINDOW-12 |
| F-9 | Showing an item or searching expands it | n/a: as F-7 | `K:test_item_search_fold:190` | M:WINDOW-13 |
| F-10 | Folds and expands in combat | n/a: test mode cannot run in combat | `K:test_item_search_fold:205` | M:WINDOW-13 |
| F-11 | The sample tooltip test mode put up beside the window, while the window folds | T (it stays up; see `03_FIX_LIST.md`, side findings) | — | — |

**Under the matrix:** F-5 and F-6 are drawn but pinned by nothing: a change that stopped `ShowTestSet` expanding
would leave test mode on over a folded window, showing the mode word in the title and none of the canned set.
That is compliant with the marker rule and still a broken preview, so it is worth one case and one smoke step.

## Event-driven features in the focus with no scenario step

| Feature | Step that would exercise it | Why there is none |
|---|---|---|
| A quest turned in hides its relation line (Q-11) | n/a | No simulator (R7). The canned `done` state (TS-2) shows the result statically. |
| A section icon picked (H-4, H-5) | n/a | The pick is the player's own write; test mode draws it at once. |
| The minimize mark clicked (F-1 to F-4) | n/a | The fold is the player's own click on the real window. |

## Totals (focus rows)

| | Rows | T / P | K only | — | n/a |
|---|---|---|---|---|---|
| IS-9 (Q) | 14 | 9 | 4 (Q-5, Q-6, Q-11, Q-12) | 1 (Q-7) | 0 |
| IS-7 (H) | 9 | 5 | 1 (H-7) | 1 (H-2) | 2 |
| MIN-IS (F) | 11 | 7 (F-6 is P) | 0 | 0 | 4 |
| **All, Forever** | **34** | **21** | **5** | **2** | **6** |

After the approved fixes in `03_FIX_LIST.md`, every `K`-only and `—` row above moves to `T` with a test-mode case
and a smoke row, and F-5 and F-6 gain a case and a smoke step: 28 `T`/`P`, 0 `K` only, 0 `—`, 6 `n/a`.

## The standards check (v2.132.0)

Each rule cited, never restated.

| Rule | Where | Verdict |
|---|---|---|
| preview-mode, the test mode bullet: its own mode, session only, ended by combat, refused in it, the Master-controls row (options-ui-§15) | `core/ItemSearch.lua:92-128`, `settings/General.lua:52, 98-99`, `core/State.lua:9` | Compliant (unchanged since 2026-12-09) |
| preview-mode, *A test mode MUST say so on the display*; *Where the strip sits*, in a window under the title bar | `modules/ItemSearchWindow.lua:402-405` (`TestStrip`, `dock = "title"`) | Compliant |
| preview-mode, *A minimized window keeps a marker* (the mode word in the title bar while the strip is hidden); anti-pattern #97 | `modules/ItemSearchWindow.lua:1025-1046` (`paintTitle`, from `b995bac`) | Compliant; `K:test_item_search_fold:224`, `M:WINDOW-14` |
| preview-mode, *One marker per mode on screen* (no title word while the strip shows) | `paintTitle`: the word only when folded or with no strip | Compliant |
| standalone-windows, *The minimize mark* (every titled window folds to its header; the title bar never player-hideable) | `modules/ItemSearchWindow.lua:700-775` | Compliant; the fold is the window's, test mode adds nothing to it |
| preview-mode, the tooltip block as a non-window display: the test-data line is its marker | `modules/ItemSearchTip.lua:930` (`o.test`) | Compliant; IS-9 and IS-7 add lines and icons under the same block, which keeps its line |
| preview-mode, *MUST NOT hand an invented game-content id to the client* | Canned quest ids are answered by `TMODE.QuestState` before the client (`modules/ItemSearch.lua:361-362`); invented creature ids only by the canned reader and `R.Spots` | Compliant today. **Binding on the fixes:** every quest id TS-1, TS-2 and TS-4 add must be in `QUEST_STATE`, or `questState` falls through to `C_QuestLog` with an invented id; every new item id must be a real Forever id |
| preview-mode, *SHOULD feed the preview through the same render path* | `IS.Reader()` switches to the canned reader (`modules/ItemSearch.lua:105`); the relation and icon paths are the live ones | Compliant |
| preview-mode, the launcher entry and the skin picker drive the same switch (launcher-§2, skinning-§10) | `core/LauncherSetup.lua:58`, `core/SkinSetup.lua:226-229` | Compliant |
| preview-mode, *The in-game simulator* (MAY), the *Sim mode* checkbox (anti-pattern #112), the step panel on every start (anti-pattern #126) | none | n/a: no simulator (R7, `docs/scope.md:34`) |
| preview-mode, *Sample characters* rules 1 to 6 (anti-pattern #128) | none | n/a: no named sample person. Non-person content (*What the rules name*): every canned creature and vendor `Sample …` (`K:test_test_mode:108`); the fixes' new ones follow |
| preview-mode, *Kept current at every release*: Coverage | this matrix | Q-5, Q-6, Q-7, Q-11, Q-12, H-2, H-7 not drawn by the placeholder; the next release answer is *Refreshed* once TS-1 to TS-5 land, else *Deferred* |
| preview-mode, *Kept current*: Currency | `01_INVENTORY.md` 1.4 | Current for the canned set; the new ids (221314, 818) checked per 1.4, 221314 by a smoke step |
| preview-mode, *Kept current*: Fidelity | `R.RewardFrom` and `R.StartsQuest` rows carry no `minLevel` or `givers`; IS-9's per-quest memo reads them from `R.Quest`, which has both | Compliant: every field a renderer reads is answered; nothing in the set feeds a field no renderer reads |
| localization | The relation labels and *Quest item (quest unknown)* are `L` keys (`locales/enUS.lua:169, 397, 429, 491, 595`); canned names stay data | Compliant; the fixes add data names only, no new label |
| savedvariables | The canned set is session only; `window.minimized` is written by the player's own fold, in or out of test mode, and is the real window's state | Compliant |
| testing-§12 (a test that cannot fail), testing-§13 (characterization first), testing-§5 (the inventory and badge) | the fix rows' named cases | Each fix names its `-- red under:` |
| documentation-§3, the Documentation map registers `docs/test-sim/` once | `docs/ARCHITECTURE.md:256-260` | Compliant |
| automated-tests-§5, `## Preview and simulation data` at release | `docs/automated-tests/20261210-233442/ANALYSIS.md:97` | Present for the last release; the next bump asks again, and this bundle is its evidence |
