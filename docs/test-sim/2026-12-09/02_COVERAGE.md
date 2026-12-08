# Test and sim mode re-look 2026-12-09: coverage and standards check

Rows come from 01_INVENTORY section 1.1. There is one client column (Forever, `forever`).

Columns:
- **T**: test mode's canned set, or the sample tooltip it puts up.
- **P**: the skin picker's preview.
- **K**: the suites.
- **M**: the smoke rows.
- **Best**: the strongest mark the row has.

`U` (the unlock preview) and `S` (a scenario step) are `n/a` for every row. Unlocking draws no placeholder data,
and there is no simulator (R7), so neither column is drawn.

Marks follow the command's legend: `T`, `P`, `K:<file>:<line>`, `M:<ID>`, `—` (not covered), `n/a`.

## The Item Search window

| # | Row | T | P | K | M | Best |
|---|---|---|---|---|---|---|
| W-1 | Test strip, full width under the title bar | T | P | K:test_test_mode:30 | M:WINDOW-3 | T |
| W-2 | Title bar carries no mode word while the strip shows | T | P | K:test_test_mode:39 | — | T |
| W-3 | Title-bar marker *Item Search - Test mode* when no strip can be built (no Widgets library, `modules/ItemSearchWindow.lua:883`) | — | — | — | — | **—** |
| W-4 | Matches list, typical (four items) | T | P | K:test_test_mode:42 | M:WINDOW-3 | T |
| W-5 | Matches list full (5 rows) and overflowing (scroll) | — | — | — | — | **—** |
| W-6 | Match notes *Type two letters or more…* / *No item by that name.* | T (typed) | — | K:test_item_search_window:57 | — | T |
| W-7 | Match sort Best / Name / Item id | T | — | K | — | T |
| W-8 | Item qualities other than white, in the header and the Matches list | — | — | K | — | **—** |
| W-9 | A long item name in the header and the list | — | — | — | — | **—** |
| W-10 | An uncached item's `help` ring | — (by chance, on a cold client) | — | — | — | **—** |
| W-11 | Drops from: creature rows, chance bars, level colors | T | P | K:test_test_mode:44 | M:WINDOW-3 | T |
| W-12 | Drops from: the World drop row | T (`worldMinLevel` 5) | — | K | — | T |
| W-13 | Drops from: Rare, Rare Elite and Boss types (only Creature and Elite are canned) | — | — | K | — | **—** |
| W-14 | Drops from: a container row and the *Containers* filter | — | — | K | — | **—** |
| W-15 | Drops from: a non-gathering object row and the *Objects* filter | — | — | K | — | **—** |
| W-16 | Drops from: *Only my zone*, *Only my level band* | T | — | K | — | T |
| W-17 | Gathered from: a herb and a vein, with skill | T (Peacebloom, Copper Ore) | — | K:test_item_search_sources:220 | — | T |
| W-18 | Gathered from: a fishing node and the *Fishing* filter | — | — | K | — | **—** |
| W-19 | Gathered from: a skill above yours (red) or unknown (`?`) | — (both canned nodes need 1) | — | K:test_item_search_tabs:524 | — | K |
| W-20 | Sold by: a vendor for both sides, ForeverDB's price | T (Mild Spices) | — | K | — | T |
| W-21 | Sold by: a vendor only the other side can use (red Faction cell; *Only my faction* narrows) | — | — | K | — | **—** |
| W-22 | Sold by: a recorded price (*the one you saw there*) | — | — | K:test_item_search_prices | — | K |
| W-23 | Quests: a quest that needs the item, *can pick up* | T (Peacebloom) | — | K | — | T |
| W-24 | Quests: the *rewards it* and *starts it* roles | — (`RewardFrom` `{}`, `StartsQuest` nil, `modules/TestMode.lua:95-96`) | — | K | — | **—** |
| W-25 | Quests: *in your log*, *too high*, *completed*, and *Hide completed* | — (live quest state) | — | K | — | K |
| W-26 | Crafting: rows from the shipped table, *N / M*, filters, glyphs, skill parts | T (Linen Cloth's recipes) | — | K | M:IS-21 | T |
| W-27 | Skinned from tab | — (`SkinnedFrom` `{}`, `modules/TestMode.lua:97`) | — | K | — | **—** |
| W-28 | A row's map pin sets a waypoint (TomTom, or Item Search's arrow) | T (map 1429; currency unchecked, 01 §1.4) | — | K | M:IS-9 (live data) | T |
| W-29 | The verdict panel: *You have N*, the badge, *Why this word*, *How sure*, (?) | — (only when the character happens to hold a canned item, `modules/ItemSearchVerdictPanel.lua:339-340`) | — | K:test_item_search_panel:54-426 | M:IS-23 (live data) | K |
| W-30 | The verdict panel's scroll and its loading retry | — | — | K:test_item_search_panel:258, 312 | — | K |
| W-31 | Footer reads the canned reader's version | T | — | K | — | T |
| W-32 | Bars: color, class color, the skin's color | T | — | K | M:IS-26 | T |
| W-33 | Every skin the picker offers | — | P | K:test_skinsetup | M:INSTALL-3 | P |
| W-34 | Lock, scale, alpha | T | — | K | M:WINDOW-2 | T |
| W-35 | The window switched off: test mode refuses once | n/a (refusal) | — | K:test_test_mode:178 | — | K |

## The tooltip block

| # | Row | T | P | K | M | Best |
|---|---|---|---|---|---|---|
| B-1 | Label and the test-data line under it | T | P | K:test_test_mode:49, 139 | M:WINDOW-3, M:IS-20 | T |
| B-2 | The badge pill, word and score, as the playing character's state makes it | T | P | K | M:IS-24 | T |
| B-3 | Every badge word: Keep, Hold, Auction, Vendor, Toss | — (the words come from live client facts, 01 §1.2 A *Not canned*; IS-24's "`/is test` has them" overstates it) | — | K:test_item_search_verdict:130, 200, 210 | M:IS-24 | K |
| B-4 | Price reasons: `Vendor:` and `Auction:` lines | — (Vendor by chance; Auction needs Auctionator) | — | K:test_item_search_verdict:222, 434 | M:IS-23 | K |
| B-5 | Gear (upgrade +70, sidegrade +20) and new-collectible parts | — (no canned item is equippable or collectible) | — | K:test_item_search_verdict:97, 150 | M:IS-13 (live) | K |
| B-6 | Sections Drops from, Gathered from, Sold by, Quests, Crafting | T (each canned item, hovered in Matches) | — | K | M:IS-21 | T |
| B-7 | Section Skinned from | — | — | K | M:IS-21 (live) | **—** |
| B-8 | Section Also (rewarded by, starts) | — | — | K | M:IS-21 (live) | **—** |
| B-9 | The row cap and "and N more" | T (Linen Cloth's crafting rows) | — | K | M:IS-20 | T |
| B-10 | *Hide other faction's vendors*: the count of the rest | — | — | K | — | **—** |
| B-11 | Display rows: separator, hint, Shift only, section switches and order, recipe skill | T | — | K | — | T |
| B-12 | Text sizes (label, headings, body) | T | — | K | M:IS-22 | T |
| B-13 | The badge's look (size, flags, colors) | T | P | K | M:IS-24 | T |
| B-14 | *Comparison tooltips too* | — (needs an equippable item, as B-5) | — | K | — | **—** |
| B-15 | A hover in combat with a secret id | n/a (test mode ends in combat) | — | K:test_item_search_tip:831 (secrets) | — | K |

## The other surfaces

| # | Row | T | P | K | M | Best |
|---|---|---|---|---|---|---|
| A-1 | Item Search's arrow pointing at a canned spot, with its distance | T | — | K | — | T |
| L-1 | Launcher: status *Test mode: On*, the right-click entry | T | — | K:test_launcher:48-72 | M:PANEL-2 | T |
| C-1 | The refusals: stood down, in combat, window switched off | n/a | — | K:test_test_mode:178 | M:COMBAT-1 | K |
| C-2 | Combat ends test mode and takes down the window it opened | n/a | — | K:test_test_mode:121 | M:COMBAT-1 | K |
| D-1 | Diagnostics' `testMode=` state line | n/a | — | K:test_diagnostics | M:DIAG-1 | K |

## Totals (Forever)

| | Rows | T | P | K only | — | n/a |
|---|---|---|---|---|---|---|
| Window | 35 | 16 | 1 | 6 | 12 | 0 |
| Tooltip block | 15 | 7 | 0 | 4 | 4 | 0 |
| Other | 5 | 2 | 0 | 3 | 0 | 0 |
| **All** | **55** | **25** | **1** | **13** | **16** | **0** |

The `U` and `S` columns are `n/a` throughout (above). Of the 13 `K`-only rows, four are states test mode
cannot show by design: the refusals (C-1), the combat edge (C-2), a hover in combat (B-15) and the diagnostics
line (D-1). The other nine are things a player meets live and could see in test mode, if the canned set fed them.
Those nine are W-19, W-22, W-25, W-29, W-30, W-35, B-3, B-4 and B-5.

## Event-driven features with no scenario step

Item Search has no simulator (design ruling R7, `docs/scope.md:34`), so the *why not* is the same for each
row: there is no engine to step. Each is listed with the coverage it has instead.

| Feature | Covered by |
|---|---|
| ForeverDB loads on first use; the next hover shows the block | K:test_item_search:403; M:IS-* (live) |
| ForeverDB_Full loads on the window's first open; footer says Full | K:test_item_search_prices:267 |
| A merchant window's prices are recorded | K:test_item_search_prices |
| A profession window's recipes are learned | K (test_item_search_sources, test_item_search_round7) |
| A bag or bank change, a verdict event, a gear change, the auction house closing repaint the panel | K:test_item_search_panel:226, 369, 426 |
| An item's info arriving turns the ring into the icon; the panel retries | K:test_item_search_panel:312, 399 |

None of these is something a player positions or judges a display by, and R7 records the ruling. No row in
03_FIX_LIST asks for a simulator.

## 1.6 The standards check (v2.128.0)

| Rule | Where | Verdict |
|---|---|---|
| preview-mode: a positionable display ships a test mode, session-only, on until off, independent of the lock, ended by combat, refused in it, exposed as the Master-controls *Test mode* row | `core/ItemSearch.lua:92-128`, `core/State.lua:9`, `settings/General.lua:87-90` | Compliant |
| preview-mode: cleared by its own switch, combat or *Reset all settings*, never by re-locking | `core/ItemSearch.lua:92-128, 147-149`; the lock path never touches it | Compliant. What a reset leaves is not pinned (TS-13) |
| preview-mode: the marker. Text, localized, readable without hover, in every layout showing placeholder data | Window: the strip (`modules/ItemSearchWindow.lua:357-367`, `L[...]`). Tooltip, a display that is not a window: the inline line (`modules/ItemSearchTip.lua:795`, present whenever the block is) | Compliant. The window has no minimized or header-hidden layout. The no-strip fallback is untested (TS-9) |
| preview-mode, *Where the strip sits*: `TestStrip`, amber, docked by the library under the title bar; anti-pattern #118 | `dock = "title"`, `titleBar = bar`, `onOffset` moves the body (`modules/ItemSearchWindow.lua:345-367`); Widgets minor 32 vendored | Compliant |
| preview-mode, *One marker per mode on screen* | Title bare while the strip shows, mode word only without a strip (`:882-883`) | Compliant |
| anti-pattern #97: missing, hover-only or layout-hidden marker | as above | Not present |
| preview-mode: the launcher's *Test mode* entry drives the same handler, grayed while disabled (launcher-§2) | `core/LauncherSetup.lua:58-59` (through the `test` verb); `tests/test_disabled.lua:326` | Compliant |
| preview-mode / skinning-§10: the picker enters test mode through the same handler and puts it back | `core/SkinSetup.lua:224-230` | Compliant |
| preview-mode: same render path as live data | The canned reader stands in for ForeverDB's at `IS.Reader()`; every view reads through its usual path | Compliant |
| options-ui-§15: *Test mode* in Master controls; *Sim mode* only with a simulator | `settings/General.lua:42, 87-90`; no simulator | Compliant |
| slash-commands-§3, §7: the `test` verb in `COMMANDS`; refused while stood down by the one refusal helper | `settings/Slash.lua:43`; `core/ItemSearch.lua:93-94` | Compliant |
| preview-mode, *The in-game simulator* (MAY) and anti-patterns #112, #126 | No simulator (R7) | n/a |
| preview-mode, *Sample characters* rules 1 to 5 | No sample person (character, guild, pet) is drawn | n/a. The canned creatures follow the addon's own `Sample …` convention (ItemSearch#2) |
| preview-mode, *Sample characters* rule 6 and anti-pattern #128 (bound at the re-vendor of `LibKa0s v1.113.0`; vendored v1.129.0) | No named sample person, so no list of the addon's own | Compliant as written. The standard is silent on sample **creatures and vendors** (non-person NPCs). Its suite SHOULD, "no `Sample…`/`Mock…` person literal outside `tests/`", would match `modules/TestMode.lua:43-46` if implemented as a plain literal scan. Filed as a standard gap, not a finding |
| preview-mode, *Kept current*: Coverage | 1.3 above: 16 `—` rows, 9 avoidable `K`-only rows | Findings TS-1 to TS-7 |
| preview-mode, *Kept current*: Currency | Items and nodes checked against the Forever recipe table and node list; map 1429 not checkable offline | TS-10 (a smoke check) |
| preview-mode, *Kept current*: Fidelity | Every reader member the addon calls is answered (13 of 13); every field the model reads from an NPC, object, quest or source row is in the canned tables (`minLevel`, `maxLevel`, `faction`, `rank`, `subname`, `name`, `title`, `level`, `givers`, `chance`, `worldMinLevel`, `vendors`); no step (no simulator); the test-data line and the strip still drawn | Compliant |
| events-frames-taint-§11: nothing sent under test mode | Item Search sends no chat, whisper or addon message | n/a |
| localization: new labels through `L`, names never | The strip's text and the test-data line are `L[...]` (`locales/enUS.lua:498-500`); canned item, creature and quest names are data | Compliant |
| savedvariables: test-mode state session-only | `NS.State.testMode`; `tests/test_test_mode.lua:46` asserts nothing stored | Compliant |
| testing-§12: a test that cannot fail | The reader-shape cases (`tests/test_test_mode.lua:92, 108`) do not reach a renderer, but the window and tooltip cases do | Compliant, with depth gaps in TS-1 to TS-7 |
| automated-tests-§5 / preview-mode *Kept current*: the release answer | The only answer on record is the scaffold's *Current* (`docs/automated-tests/20261128-003221/ANALYSIS.md:69-77`), with a note the canned set has since outrun. No release has been tagged since | Nothing owed now. The next `/dev-copilot:bump-version` Step 1b answers it |
| documentation-§3: a repo-own frozen store is registered in the Documentation map | `docs/test-sim/` is new with this bundle | TS-12 |
