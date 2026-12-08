# Test and sim mode re-look 2026-12-09: fix list

Phase 2a of `/dev-copilot:wow-test-sim-mode-data`. Nothing here is executed until the owner approves it. Rows are
ranked by priority. Matrix cells refer to `02_COVERAGE.md`. The only client is Forever.

## P1: wrong or unsafe

None. No MUST finding sits on a preview surface:
- The strip and the tooltip's line mark every layout that draws canned data.
- Nothing canned is stored.
- Every refusal is in place.
- The canned reader answers every member the addon reads.
- Every item and node id was checked against the Forever data the library ships.

## P2: a player-visible gap

### TS-1. The verdict panel in test mode

- **Closes:** W-29, and W-30 through it.
- **Gap:** the panel shows only while the character holds the item shown (`modules/ItemSearchVerdictPanel.lua:339-340`
  reads `Compat.ItemCount`). On most characters, test mode never shows it, so the window's second region is
  unseen in the mode meant to show it. This holds for skinning too, since the picker's preview is test mode.
- **Fix kind:** state.
  - The canned set gains a held count for its own items, say `TMODE.HELD = { [2589] = 12, ... }` in
    `modules/TestMode.lua`.
  - The panel's count read answers it for a canned id while test mode is on, and otherwise asks
    `Compat.ItemCount`.
  - The breakdown and its words stay the verdict module's.
- **Files:** `modules/TestMode.lua`, `modules/ItemSearchVerdictPanel.lua`.
- **Pinned by:** `tests/test_test_mode.lua`, *test mode: the verdict panel shows for the first canned item with none
  held*. It asserts `W.Frame().verdict:IsShown()` and the *You have 12* note with `GetItemCount` answering 0.
  - `-- red under:` a panel that reads only the client's count.
- **Smoke:** WINDOW-3 gains the panel under Matches (its Result is blank, so no sign-off is lost).

### TS-2. Every badge word in test mode, the same on every character

- **Closes:** B-3, B-4 and B-2's determinism. It also corrects IS-24's "`/is test` has them".
- **Gap:**
  - The badge word comes from live client facts that test mode does not can (`modules/ItemSearchVerdict.lua:820-834`):
    the sell price, the bind type, Auctionator's price, the quest log and the profession ranks.
  - The four white trade goods therefore land on Hold or Vendor, by character.
  - Keep, Auction and Toss are not reachable without the right character and addons.
  - IS-24 (`docs/smoke-tests.md:185`, signed off 2026-11-28) tells the tester test mode has every word.
- **Fix kind:** data plus state.
  - The canned set carries the verdict's client facts for its items: `sellPrice`, `bindType`, an auction price,
    and a quest state for the canned quests.
  - The verdict's input gathering asks the canned set first for a canned id while test mode is on.
  - The set grows to one item per word:
    - **Keep:** a quest in your log needs it.
    - **Hold:** a quest you could pick up, which is Peacebloom today.
    - **Auction:** no vendor buys it, and a canned auction price.
    - **Vendor:** Mild Spices, cheap at three vendors (TS-5).
    - **Toss:** no vendor and no auction, at High confidence.
  - Every new item id is checked on Forever (the recipe table, or a smoke read).
- **Files:** `modules/TestMode.lua`, `modules/ItemSearchVerdict.lua` (input gathering only; `IS.Verdict` stays pure),
  possibly `modules/ItemSearch.lua` (`IS.Me`'s quest states).
- **Pinned by:** `tests/test_test_mode.lua`, *test mode: the canned set draws Keep, Hold, Auction, Vendor and Toss,
  whatever the character*.
  - It runs once with an empty quest log, no professions and no Auctionator, and once with each, and the five
    words must not move.
  - `-- red under:` a verdict that reads the live client for a canned item.
- **Smoke:** IS-24's step text stays true. Its Result is untouched, because its steps and expectation do not
  change and they become true. A new WINDOW row is added: *each canned item's badge reads its word*.
- **Trade-off:** this is the largest row, and it is what makes IS-24 and the skin picker's verdict colors
  checkable on any character. The cheaper alternative is TS-2b.
- **TS-2b (the alternative):** rewrite IS-24's parenthesis to name live items rather than test mode. That clears
  IS-24's sign-off, because its steps change, so it owes a new run. Recommended only if TS-2 is deferred.

### TS-3. The Skinned from tab and section

- **Closes:** W-27, B-7.
- **Gap:** `SkinnedFrom` always answers `{}` (`modules/TestMode.lua:97`), so neither the tab nor the section is ever
  drawn in test mode.
- **Fix kind:** data.
  - One canned item skinned from canned creatures: Light Leather 2318, which is in the Forever recipe table
    (45 references).
  - Two `Sample …` beasts with levels on either side of a typical character's Skinning, so the Skill column shows
    one red.
- **Files:** `modules/TestMode.lua`.
- **Pinned by:** *test mode: a canned item is skinned from canned creatures: the Skinned from tab and the tooltip's
  section*. `W.ShownTab()` is `skinned` after `W.ShowItem(2318)`, and the block's lines carry the *Skinned from*
  heading.
  - `-- red under:` `SkinnedFrom` answering `{}`.
- **Smoke:** a WINDOW row line, *Light Leather's Skinned from tab*.

### TS-4. The Quests tab's other roles, and the Also section

- **Closes:** W-24, B-8, and W-25's *too high*.
- **Gap:** `RewardFrom` answers `{}` and `StartsQuest` nil (`modules/TestMode.lua:95-96`), so the *rewards it* and
  *starts it* roles and the tooltip's *Also* section are never drawn. Every canned quest is low level, so *too high*
  is unseen too.
- **Fix kind:** data.
  - A canned quest rewarding one canned item.
  - A canned item that starts a canned quest.
  - One canned quest with a minimum level of 60, so it reads *too high* for every character under the cap.
- **Files:** `modules/TestMode.lua`.
- **Pinned by:** *test mode: the Quests tab shows a reward and a starts role, and the block an Also section*.
  - `-- red under:` `RewardFrom` `{}` or `StartsQuest` nil.
- **Smoke:** a WINDOW row line.

### TS-5. A vendor only the other faction can use

- **Closes:** W-21, B-10, and the easy-to-buy damper's line in the panel.
- **Gap:** the one canned vendor serves both sides (`faction = "AH"`, `modules/TestMode.lua:46`), so the red Faction
  cell, *Only my faction*'s narrowing, the tooltip's count of the rest and the easy-to-buy damper (three or more
  vendors) are never seen.
- **Fix kind:** data.
  - Two more `Sample …` vendors for Mild Spices, one Alliance-only and one Horde-only.
  - Whichever faction plays, one of them is the other side's.
- **Files:** `modules/TestMode.lua`.
- **Pinned by:** *test mode: Mild Spices has a vendor only the other side can use*. One row has `other`, and the
  default filter drops it.
  - `-- red under:` every canned vendor `AH`.
- **Smoke:** a WINDOW row line.

### TS-6. Every drop and gathering kind the tabs filter on

- **Closes:** W-13, W-14, W-15, W-18, and W-19's red skill.
- **Gap:** only Creature and Elite drops, a herb and a vein are canned.
  - Rare, Rare Elite and Boss are never drawn.
  - Neither are a container, a plain object or a fishing node.
  - The *Containers*, *Objects* and *Fishing* filters therefore have nothing to drop.
  - Both canned nodes need skill 1, so a red skill never shows.
- **Fix kind:** data.
  - Canned creatures at ranks 2, 3 and 4.
  - One container source (`items`).
  - One non-gathering object (a crate, which `IS.GatherKind` leaves a drop).
  - One fishing node (a *School of …* name, `modules/ItemSearchModel.lua:129`).
  - A vein with a high skill: *Mithril Deposit*, from `libs/LibKa0s/GatherNodes.lua`.
  - All of it spread over the existing items, so the set does not grow for it.
- **Files:** `modules/TestMode.lua`.
- **Pinned by:** *test mode: the canned drops and nodes hold every kind the tabs filter on*. Each filter key drops
  at least one row.
  - `-- red under:` a set with no row of that kind.
- **Smoke:** WINDOW-3's text gains the kinds.

### TS-7. The Matches list full and overflowing, and item variety

- **Closes:** W-5, W-8, W-9.
- **Gap:**
  - Four matches do not fill the list's five rows (`core/Constants.lua:171`), so neither full nor scrolling is
    seen.
  - All four items are white, so no quality color shows.
  - Every name is short.
- **Fix kind:** data. It mostly falls out of TS-2 to TS-4.
  - The set reaches 8 or more items, mixing gray, white, green and blue.
  - It includes one long-named item, chosen from the Forever recipe table.
  - The overflow is tuned to the default window height and font.
- **Files:** `modules/TestMode.lua`.
- **Pinned by:** *test mode: the canned matches overflow the list and span four qualities*. It asserts
  `#W.Matches().rows > PANEL.MIN_ROWS` and four distinct qualities.
  - `-- red under:` four white items.
- **Test churn:** `tests/test_test_mode.lua:42` (`#TM.ITEMS`, which is data-driven and holds),
  `:44` (`>= 3` rows, which holds) and `:99-100` (`SearchItems("cop")` answers 1, which re-pins if a second *cop…*
  item joins).

### TS-8. The gear and collectible parts of the verdict

- **Closes:** B-5, B-14.
- **Gap:** no canned item is equippable or collectible. The verdict's +70 and +20 gear parts, the new
  collectible's 100 and *Comparison tooltips too* are drawn only by live items.
- **Fix kind:** state. Test mode would need a stand-in for the verdict engine's judge (`NS.VerdictEngine:Judge`,
  `core/VerdictSetup.lua`) and for Pawn, plus a canned equippable item.
- **Recommendation:** **defer**.
  - The judge is LibKa0s-Verdict-1.0's, and a stand-in for it is the host shadowing a library answer.
  - The comparison tooltip is the client's own.
  - `K` covers both (`tests/test_item_search_verdict.lua:97, 150`), and `M:IS-13` covers both with live items.

## P3: depth

### TS-9. The title-bar marker when no strip can be built

- **Closes:** W-3.
- **Fix kind:** a suite-only case.
- **Pinned by:** *test mode: with no Widgets library the title carries the mode word*.
  - `NS.Widgets.TestStrip` answers nil (the `core/WidgetsSetup.lua:13` stand-in), and the title reads
    *Item Search - Test mode*.
  - `-- red under:` the fallback line at `modules/ItemSearchWindow.lua:883` dropped.
- **Files:** `tests/test_test_mode.lua`.

### TS-10. The canned spot's map on Forever

- **Closes:** W-28's currency.
- **Fix kind:** smoke. Map 1429 (`modules/TestMode.lua:73`) cannot be checked offline.
- WINDOW-3 gains a line (its Result is blank): *the Drops from rows' Zone reads Elwynn Forest, and a pin sets a
  waypoint there*.
- If the map is wrong on Forever, that becomes a P1 currency fix.

### TS-11. Docs that follow the data

- **Fix kind:** doc. The docs that change with TS-1 to TS-7:
  - `README.md` *Test mode and skins* ("four sample items").
  - WINDOW-3's text.
  - `docs/testing.md:46`.
  - `docs/data-flow.md:45`.
  - The header of `modules/TestMode.lua:2-23`.
  - `docs/test-cases.md` and the README badge, when the case count moves.

### TS-12. Register the store

- **Fix kind:** doc. `docs/ARCHITECTURE.md` -> `## Documentation map` names `docs/test-sim/` once, as a repo-own
  frozen store (documentation-§3).

### TS-13. What *Reset all settings* leaves test mode in

- **Fix kind:** a suite-only case.
- **Gap:** preview-mode lets a reset end test mode. Here the reset re-arms the first-run picker, whose preview is
  test mode (`tests/test_schema.lua:50-52`), so the state after a reset is unpinned.
- **Pinned by:** a case asserting the state after a reset, whichever the code does today, with its smoke line.
- **Recommendation:** optional.

## Side findings (reported, left alone)

- **The test-data line overclaims a little on real items.** While test mode is on, any hovered item reads the
  canned reader. A real bag item's block still lists its real Crafting rows, which come from the shipped recipe
  table, under *Test data: these sources are made up* (`modules/ItemSearchTip.lua:795`). This is a wording
  question, not a coverage gap.
- **The release answer on record is stale.** It is the scaffold's *Current*, saying the canned set "arrives with
  the port" (`docs/automated-tests/20261128-003221/ANALYSIS.md:76-77`). It is frozen, and the next
  `/dev-copilot:bump-version` Step 1b answers afresh.

## Upstream items

- **Standard (filed as a gap row, not a local change).** preview-mode's *Sample characters* rules cover people. They
  say nothing of sample **creatures, vendors, objects and quests**, which an item or loot addon's test mode has to
  draw. The suite SHOULD, "no `Sample…`/`Mock…` person literal outside `tests/`", cannot tell
  `Sample Gnoll Scout` from a person.
- **Library (contingent on that ruling).** If the owner rules that sample NPCs belong to the library, as people
  do, LibKa0s-Sim-1.0 has no sample-creature set to read today
  (`docs/api/Sim/version-7.3.12.5-docs.md`, *Sample characters*).

## Deferred carry-overs

None. This is the store's first bundle, and the only earlier answer (the scaffold's *Current*) deferred nothing.

## Open decisions for the owner

1. **TS-2:** take the full canned verdict inputs, one item per word (recommended), or only TS-2b's wording fix to
   IS-24, which clears its sign-off?
2. **TS-8:** defer (recommended), or build a test-mode stand-in for the verdict engine's judge?
3. **TS-13:** take (a cheap case) or skip (recommended: optional)?
4. **TS-1 to TS-7, TS-9 to TS-12:** take all (recommended).

Claude's own calls, stated so the owner can overturn them:
- No state words for `/is test`. One item per word is shown by clicking it in Matches, so no default view tries
  to show everything at once.
- The set's overflow is tuned to the default window size.
- Every new creature and vendor keeps the `Sample …` prefix pinned by ItemSearch#2.
- Every new item is a real Forever id, with its sources invented.
