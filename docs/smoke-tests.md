# Smoke tests — Ka0s Search Master

The in-client checks the headless suite cannot make, run on **WoW Forever** (the only client the
addon ships on). Run them after a clean `/reload`, with debug logging off unless a check says to turn
it on. Record each result on its check's `Result:` line (the date, the client version and build, and
pass or what you saw); an agent never marks one passed. IDs are stable: a new check takes the next
free number in its theme, and a retired number is never reused.

## Index

| ID range | Theme | What it covers |
|---|---|---|
| INSTALL-1..3 | Install | Load on Forever, absent on Retail, the first-run skin picker |
| SLASH-1..2 | Slash | `/sm` and `/searchmaster`, help, the bare command |
| WINDOW-1..25 | Window | Toggle, drag and lock, test mode, the key binding, the title-bar marks' tooltips, the lock mark's face, test mode's badge words, test mode's tabs and kinds, test mode never naming the player, the fold to the title bar, the folded window's test-mode word, test mode's unknown-quest item, completed quest and six-section item, the window's fade in and out, its reversal, 0 s and the fade off, the folded marker on the library fold, the locked window's hidden grip, test mode through the fade, test mode expanding a folded locked window |
| IS-1..73 | Item Search | The tooltip block and badge, the Search Master key, the window's search, tabs, pins, bars and verdict panel, ForeverDB and ForeverDB_Full, recorded prices, Auctionator, the profession window, the gathering nodes, the Keep or Sell page; the shared waypoint list and Chat only, the withdrawn load and a failed Full, the pooled section order list, kept settings bodies, the 0.08 icon crop; a Skyborne character's race-limited quests (FU-IS-RACEBIT) |
| NS-TIP-1..33 | NPC Search tooltip | The creature block on unit tooltips (ItemSearch#10): its label facts and sections, the in-log quests and drops, the badge glyphs, the first-hover load and index build, the gates and modifier, never on players or pets, the refill, combat and the stand-down; the game's quest marks (R1): ready to turn in, too low, completed; the verbs and progress (R2, R3); item icons (R4), their edge neutral and the name in its quality color (FU-IS-EDGE); worth per kill at the vendor price or the auction net the verdict picks (R5, C4); a gap after each item icon (F1), measured (FU-IS-GAP2); no dot before Quests or Worth per kill rows (FU-IS-NODOT) nor any "and N more" (FU-IS-MOREBULLET); the same small gap above and below every section heading (FU-IS-HEADGAP, FU-IS-HEADGAP2); the creature block spaced like the item block, no line between its sections (FU-IS-HEADGAP3); no stutter on the first tooltips (FU-IS-STUT1); a Skyborne character's race-limited quests (FU-IS-RACEBIT) |
| NS-WIN-1..27 | NPC Search window | The window as one browser (ItemSearch#10): the grouped search (Items, Creatures, Quests), the group folds and sorts, the creature and quest panes, back and forward, the cross-links from an item's creature sources, the Search Master key over a creature; the creature's header (con color, worth, Nearest spawn) and its tabs, their sorts and filters, the Drops tab's columns and its Value hover (R8), the one column grammar of every creature and quest tab (R9), the quest view, row clicks through the history; the worth and per kill at the vendor price or the auction net the verdict picks (R5, C4); the worth kept in view at the 900 px minimum, the Drops Item header's words, a search the index finished while the window was closed (IR-IS-REV) |
| NS-SET-1..9 | NPC Search settings and slash | The Creatures page (ItemSearch#10): its tabs and rows, the switches, Show it and dimming, the top drops order and the sections, the quest switches, what the search finds, the Drops table's start order, `/sm npc`; the Sections drag list with a checkbox a row and its order (FU-IS-SECTLIST) |
| NS-TM-1..7 | NPC Search test mode | Test mode's canned creatures and quests (ItemSearch#10): the canned groups, the creature sample tooltip, every state, the quest view, the sample's end, the common turn-ins, Still need |
| NS-DIAG-1..2 | NPC Search diagnostics and perf | The report's creatures section and the creature index builds' cost (ItemSearch#10); a creature hover's cost in a perf capture |
| NS-PERF-1..22 | NPC Search hitches | The stepped creature index build (NS-FIX-3): the Search Master key over a creature right after `/reload`, the first creature hover after `/reload`, the Drops tab gaining ForeverDB_Full's rows; the window's creature badges (NS-FIX-8): no freeze over a creature with hundreds of drops, an instant reopen, no hitches once a second after, a light creature hover; the virtual rows and the badges in view (NS-FIX-9): no frame-rate drop after the open, a fast scroll, the Badge sort's fill, every tab's rows, no stray index step and the long frame's heap figure; the uncached badges (NS-FIX-10): no Hold the tooltip contradicts over 7431 and 7444 without a hover, nothing asked once the window is closed; no item load per drop on a first creature hover (FU-IS-FLOOD) |
| NS-SN-1..9 | NPC Search Still need | Still need on the creature tooltip (ItemSearch#16): world-drop recipes left out by default and back with Include world-drop recipes in Still need, recipes, pets and mounts only, an uncached recipe filled in without a second hover, no item flood, combat and no loop; toys (IS-TOY-2): a toy you lack listed, one you have not, and whether the verdict engine recognizes a toy on WoW Forever |
| NS-CT-1..8 | NPC Search common turn-ins | The common turn-in quests left out of the creature tooltip's Quests (ItemSearch#15): the rule over a cloth dropper, its switch, a quest in your log, the Always hide and Never hide lists and their precedence, the window's Common turn-ins filter, a creature's own turn-ins kept, Top drops and Worth per kill unchanged, ForeverDB_Full coming in |
| WH-1..10 | Wowhead link | The Wowhead key (Ctrl-Alt-W) over a bag item, a creature and a quest, the window's Wowhead button, `/sm wowhead`, Ctrl+C and a paste into a browser, Escape and Close, a rebind, the window's look, no link for test mode's canned creatures and quests |
| PANEL-1..4 | Panel | The landing page, General's tabs, the Minimap button row, Reset all settings ending test mode, General's Window tab |
| PROFILE-1 | Profile | A profile switch re-applies the window |
| STATE-1 | State | Disable and enable |
| COMBAT-1..2 | Combat | Combat ends test mode; the panel refuses in combat; Reset all settings refused in combat |
| DIAG-1..7 | Diagnostics | The report, the perf workflow, feature verbs during a capture, the capture's client line, the debug console's fold, the debug console's fade, the load-time indexing lines in chat |
| DEGRADED-1 | Degraded | A library-absent install |
| LOC-1 | Non-English client | What the addon reads that a translation could break |
| SMR-1..10 | Rename to Search Master | The rename from Ka0s Item Search (ItemSearch#11): the AddOns list and icon, `/sm` and `/searchmaster` with `/is` and `/itemsearch` gone, the launcher logo, the settings pages and landing logo, the key bindings and their defaults, fresh saved data, the names in the window, tooltip, chat, debug console and perf window, the old keys carried over |

## Before you start

- A WoW Forever client (1.60.x) with only Ka0s Search Master enabled, on a character whose
  `SearchMasterDB` is deleted (a fresh install), unless a check says otherwise. The IS checks also
  need the ForeverDB addon installed and enabled; IS-9, IS-10 and IS-13 name the extra addons they
  need (ForeverDB_Full, TomTom, Auctionator, Pawn).
- For INSTALL-2, a Retail client with the same addon folder installed.

## Install

- **INSTALL-1. Loads on Forever.** Log in on Forever and open the AddOns list → Ka0s Search Master is
  listed with its logo; no Lua error at login. Result: ruled passed (owner, 2026-12-26), covered by the rename smoke SMR-1..10
- **INSTALL-2. Absent on Retail.** On a Retail client open the AddOns list → Ka0s Search Master is
  **not listed** (the `ExcludeLoadGameType: standard` gate, clients-§9). Failure: it is listed, or
  listed as out of date. Result: ruled passed (owner, 2026-12-26), covered by the rename smoke SMR-1..10
- **INSTALL-3. First-run skin picker.** On a fresh profile the skin picker opens once, the Search
  Master window behind it in test mode; it defaults to WoW Forever. Apply or close it → it does not
  open again on that profile. Result: ruled passed (owner, 2026-12-26), covered by the rename smoke SMR-1..10

## Slash

- **SLASH-1. Help.** `/sm help` and `/searchmaster help` → the same command list, headed by the version;
  `/sm version` prints it. Result: ruled passed (owner, 2026-12-26), covered by the rename smoke SMR-1..10
- **SLASH-2. Bare command.** `/sm` with nothing after it → the settings panel opens on the landing
  page. Result: ruled passed (owner, 2026-12-26), covered by the rename smoke SMR-1..10

## Window

- **WINDOW-1. Toggle.** `/sm toggle` → the window titled Search Master opens empty with "Type an
  item's name or id on the left." and the search box focused; Escape hides it, and so does its close
  mark. Result: ruled passed (owner, 2026-12-26), covered by the rename smoke SMR-1..10
- **WINDOW-2. Drag and lock.** Drag the window, `/reload`, `/sm show` → it reopens where it was
  dropped. Click its lock mark → the mark turns to the lock, the window no longer drags, and
  `/sm get locked` says true. Result: ruled passed (owner, 2026-12-26), covered by the rename smoke SMR-1..10
- **WINDOW-3. Test mode.** With ForeverDB disabled in the AddOns list, `/sm test` → the window opens
  with an amber band under the title bar, twelve sample items in Matches (the list scrolls; gray,
  white, green and blue names, Greater Shadow Protection Potion the longest; Linen Cloth first, shown with
  its Drops from tab of invented creatures, each named "Sample ...", the Zone reading Elwynn Forest),
  the verdict panel under Matches headed *You have 12*, and Linen Cloth's game tooltip beside the window with
  the Item Search block under it, its second line *Test data: these sources are made up*; click a Drops
  from row's pin → a waypoint is set in Elwynn Forest; hover an item
  in your bags → its block carries the same line; `/sm test` again → band, window and tooltip gone, and the window
  reopens empty. Result: pass (owner-marked 2026-12-16)
- **WINDOW-4. Key binding.** Options → Keybindings → Ka0s Search Master lists *Toggle Search Master
  window*, with no key, and *Search Master* (IS-2); bind one to the first → it toggles the window. The
  same rows are on General → Keybindings. Result: ruled passed (owner, 2026-12-26), covered by the rename smoke SMR-1..10
- **WINDOW-5. Title-bar tooltips.** Move the window to each screen edge in turn and hover the lock,
  settings and close marks → each tooltip opens attached and centered above its mark (below it only
  where the top edge leaves no room), never on the cursor. Result:
- **WINDOW-6. The lock mark's face (RV124A-IS).** `/sm unlock` → the lock mark at the top right shows
  the open padlock. Click it → the closed padlock, at the same size and color as the settings and close
  marks beside it; click again → the open padlock. Switch the skin (General → Skin) with the window
  open → the mark keeps the padlock of the lock's state. Result: ruled passed (owner, 2026-12-26), covered by the rename smoke SMR-1..10
- **WINDOW-7. Test mode's badge words (TS-2).** On any character, `/sm test`, then click each match in
  turn → the verdict panel's badge reads Keep for Light Leather, Hold for Tough Jerky, Auction for
  Greater Shadow Protection Potion, Vendor for Ruined Pelt and Toss for Broken Fang. Each item's icon and
  name draw, never a blank icon. Repeat on a character with professions and Auctionator loaded → the
  same five words. Result: pass (owner-marked 2026-12-10)
- **WINDOW-8. Test mode's tabs and kinds (TS-3 to TS-6).** `/sm test`, then: Light Leather → its
  Skinned from tab lists two Sample beasts, the Ridge Bear's Skill in red on a low skinner; its Quests
  tab shows *In your log*, *Requires level 60* (under level 60), a reward row and a starts row. Mild
  Spices → Sold by lists three Sample vendors, and *Only my faction* off shows the other side's one with
  a red Faction cell. Tigerseye → Drops from shows a Rare and a Rare Elite, and Gathered from shows a
  Mithril Deposit at 175, red for a low miner. Small Glimmering Shard → Drops from shows the Ornate
  Bronze Lockbox (Container) and a Sample Supply Crate (Object), and Gathered from shows Floating
  Wreckage under Fishing. Broken Fang → Drops from shows a Boss. Result: pass (owner-marked 2026-12-10)
  *Note 2026-12-19 (IS13-R):* since ItemSearch#13 test mode's Sample Gnoll Scout drops Small Glimmering
  Shard (at `<0.1%`) and Greater Shadow Protection Potion (no chance), its two world drops, so the shard's
  Drops from tab now lists Sample Gnoll Scout too, beside the lockbox and the crate, and the potion's
  lists it with a `?` chance. The result above was recorded before that change.
  *Note 2026-12-22 (IR-IS-W5, R9):* Light Leather's Quests tab now reads Quest (its mark before the
  title), Role, Level, Giver, For you and the pin; under level 60 its For you cell says *from level 60*
  where it said *Requires level 60*, and the Min column is gone. The result above was recorded before
  that change; IS-62 checks the new columns.
- **WINDOW-9. Test mode never names you (RV-IS, LibKa0s#138).** `/sm test` → nothing in the window,
  its strip or the sample tooltip beside it shows your character's name or realm (the canned set has no
  player row). Result: pass (owner-marked 2026-12-16)
- **WINDOW-10. The minimize mark folds the window (MIN-IS).** `/sm search linen` and pick Linen Cloth.
  The title bar reads lock, minimize, settings, close from the left. Click minimize → the window folds to
  its title bar where it stands (the title bar does not move; the search, the panes, the footer and the
  corner grip are gone, the width is unchanged) and the mark shows expand; hover it → *Expand window*.
  Click it → the window comes back at the size it had, on the same item and tab, and the mark shows
  minimize again. Result: pass (owner-marked 2026-12-16)
- **WINDOW-11. The fold is stored (MIN-IS).** Fold the window, `/reload`, `/sm toggle` → it opens folded.
  `/sm diagnostics` → the state line reads `minimized=true`. Switch to a profile that never folded (or a
  new one) → the window is expanded at that profile's size. Change any window setting (Master scale) while
  folded → it stays folded. Result: pass (owner-marked 2026-12-16)
- **WINDOW-12. A fold keeps the saved size and spot (MIN-IS).** Resize the window from its corner and
  drag it somewhere off center, fold it, `/reload`, `/sm toggle`, expand it → the same size and the same
  title-bar spot. Fold it, drag it by its title bar, expand it → it hangs from where you dropped the title
  bar. Result: pass (owner-marked 2026-12-16)
- **WINDOW-13. What expands a folded window (MIN-IS).** Fold the window. Press the Item Search key over
  an item in your bags → the window expands on that item. Fold it, type `/sm search blade` → it expands
  with the matches. Fold it during combat → it folds and expands with no error line (no secure
  children). Result: pass (owner-marked 2026-12-16)
- **WINDOW-14. A folded window keeps test mode's marker (IS-M6REV, preview-mode).** Open the window
  (`/sm toggle`), turn test mode on (`/sm test`) → the amber strip under the title bar and the title
  reads *Item Search* alone. Click minimize → the strip goes with the body and the title bar reads
  *Item Search* followed by an amber *Test mode* (the fold's marker since FF-3). Expand → the strip is back and the word gone. Fold again and turn test mode off → the title reads *Item Search* and the
  window stays folded; expand → no strip. With test mode off, fold the window, then `/sm test` → the window
  expands on the sample items (Linen Cloth shown) under the strip, the title *Item Search* alone (TS-5,
  docs/test-sim/2026-12-14). Turn test mode off, fold the window again and type `/sm skin` → the picker's preview
  expands it the same way; close the picker. Result: pass (owner-marked 2026-12-16)
- **WINDOW-15. Test mode's quest item tied to no quest (TS-1, docs/test-sim/2026-12-14; IS-9).** `/sm test`,
  click Wanted Notice in Matches → its icon and name draw (never a blank icon or *Item 221314*); its Quests
  tab has one row, *Quest item (quest unknown)*, with no mark, status or giver. Hover the header's icon → the
  tooltip's block has Drops from (Sample Forge Sentry), then a Quests heading with its icon and one muted
  line, *Quest item (quest unknown)*. Result: pass (owner-marked 2026-12-16)
- **WINDOW-16. Test mode's completed quest (TS-2, docs/test-sim/2026-12-14; IS-9).** `/sm test`, click
  Tigerseye and hover the header's icon → the tooltip's Quests section has one *Drop for quest:* line, Stones for
  the Mason, and no *Reward from* line. Settings → Item Search → *Hide completed quests* off, hover again → a
  *Reward from:* line, The Quarry Ledger, shows last with the completed check mark. The window's Quests tab lists
  both, The Quarry Ledger's Status reading *Completed*. Turn the setting back on. Result: pass (owner-marked 2026-12-16)
- **WINDOW-17. Test mode's six heading icons on one item (TS-3, docs/test-sim/2026-12-14; IS-7).** Settings →
  Item Search → pick a game icon for one section and a tinted glyph for another. `/sm test`, click Tigerseye and
  hover the header's icon → the block has six headings, Drops from, Gathered from, Sold by (Sample Grocer),
  Quests, Crafting and Skinned from (Sample Crag Basilisk), each with its icon, the two picks among them and the
  glyph in its color. Click through the window's six tabs → each section header carries the same icon as its
  heading. Reset both icons after. Result: pass (owner-marked 2026-12-16)
- **WINDOW-18. The window fades in and out (FF-2, LibKa0s#98).** With General → Window at its defaults
  (on, 0.2 s, 0.2 s), `/sm toggle` → the window fades in over about a fifth of a second, never popping in
  at full strength; `/sm toggle` again → it fades out, then is gone. Set Master opacity to 50% and toggle
  it open → the fade-in ends at half opacity, not full and not lower. Put Master opacity back. Result: pass (owner-marked 2026-12-16)
- **WINDOW-19. A second press reverses the fade-out (FF-2, C5).** Set Fade-out duration to 1 s. Open the
  window, then press the Show window key (or `/sm toggle`) twice quickly → the window starts fading out,
  then fades back in from where it was without vanishing or flashing. One press after that closes it.
  Put Fade-out back to 0.2 s. Result: pass (owner-marked 2026-12-16)
- **WINDOW-20. 0 s is no fade (FF-2, C1).** Set Fade-in duration to 0 → `/sm toggle` shows the window at
  once. Set Fade-out duration to 0 → `/sm toggle` hides it at once. Put both back to 0.2 s. Result: pass (owner-marked 2026-12-16)
- **WINDOW-21. The fade off (FF-2).** Untick Fade windows and displays → the window opens and closes at
  once, and Escape still closes it at once. Ctrl-Alt-S over an item opens the window at once too. Tick it
  again. Result: pass (owner-marked 2026-12-16)
- **WINDOW-22. The folded marker is the library fold's (FF-3, LibKa0s v1.134.0 WidgetsHeader 6).** Open the
  window, `/sm test`, click minimize → the title bar shows *Item Search*, then *Test mode* a little to its
  right in the same font, in the amber of the test strip, clear of the lock, minimize, settings and close
  marks; the strip is hidden. `/sm skin`, pick another skin and Apply while it is folded → the word takes
  that skin's test-strip color. Expand → the word goes and the strip is back. `/reload` with the window
  folded and test mode off, then `/sm test` → it expands on the sample items (WINDOW-14). Result: pass (owner-marked 2026-12-16)
- **WINDOW-23. A locked window hides its resize grip (R8B-GRIP, LibKa0s v1.135.0 Core 22).** Open the
  window unlocked → the corner grip shows at the footer's bottom right and resizes it. (1) Click the lock
  mark → the grip is gone and pressing and dragging that corner does not resize the window. Click the lock mark again → the grip is back and resizes.
  Repeat with `/sm lock` and `/sm unlock`, and with Lock frame on the General page. (2) Lock it, click
  minimize, then expand → still no grip. Unlock → the grip. (3) Lock it, close the window (Escape), open it
  with Ctrl-Alt-S → no grip. Unlock → the grip. (4) Hover Lock frame on the General page → its tooltip reads
  *Stop the frame being dragged or resized.* Result: pass (owner-marked 2026-12-16)
- **WINDOW-24. Test mode opens and closes through the fade (FF-2, docs/test-sim/2026-12-16 TS-1).** On General →
  Window set Fade-out duration to 1 s. With the window closed, `/sm test` → the window fades in on Linen Cloth
  under the amber test strip. `/sm test` → the strip and the sample items are gone at once and the empty window
  fades out over a second; no sample item is ever on screen without the strip. `/sm test` twice quickly → the
  fade-out reverses and the sample items come back under the strip. With test mode on, enter combat → the window
  fades out, no error line. Put Fade-out back to 0.2 s. (The sample tooltip is left out of the fade by the
  library's design: it goes up and down at once.) Result: pass (owner-marked 2026-12-17)
- **WINDOW-25. Test mode expands a folded, locked window with no grip (R8B-GRIP, docs/test-sim/2026-12-16 TS-2).**
  Open the window, lock it (the lock mark), click minimize → folded to its title bar. `/sm test` → it expands on
  the sample items under the amber strip with no corner grip, and pressing and dragging that corner does not
  resize it. `/sm test` to turn test mode off, then unlock → the grip is back and resizes. Result: pass (owner-marked 2026-12-17)

## Item Search

- **IS-1. The block on every item tooltip.** `/reload`, hover any item once (that hover loads
  ForeverDB and shows no block), then hover an item with drop sources (a cloth, an ore) in your bags → under the game's lines: a thin dim-gold line, the
  label line *Item Search*, its text larger than the block's other lines (14, headings 12, the rest 11), with the badge on
  its right, centered on the label (a pill: an icon, Keep / Hold / Auction / Vendor / Toss and a
  score), up to two reason lines, then Drops from, Gathered from, Sold by,
  Quests, Crafting, Skinned from, each at most three rows and "and N more", and last the hint
  *Ctrl-Alt-S: open in Item Search*. No Drop Watcher wording anywhere. Result: pass (owner sign-off 2026-11-28, ItemSearch#5)
- **IS-2. The Item Search key (R11).** On a fresh character, Options → Keybindings → Ka0s Item Search →
  *Item Search* shows Ctrl-Alt-S. Hover an item and press it → the window opens on that item; press it
  with nothing hovered → the window toggles. Bind Ctrl-Alt-S to something else on a second fresh
  character before logging in → Item Search leaves it, the Item Search row shows no key and the
  tooltip has no hint line; bind Ctrl-Alt-Shift-F to it → the hint reads *Ctrl-Alt-Shift-F: open in
  Item Search*. Clear the key and `/reload` → it is not put back. Result: pass (owner sign-off 2026-11-28, ItemSearch#5)
- **IS-3. The settings switches.** Settings → Item Search → Item tooltip: untick Add Item Search to
  item tooltips → no block; tick Only while holding Shift → the block only with Shift held as the
  tooltip opens; untick Separator line, Show the badge, Show the key hint in turn → each part goes.
  Result: pass (owner sign-off 2026-11-28, ItemSearch#5)
- **IS-4. Nothing at login; the first use loads it, and a first use in combat waits (clients-§11).**
  With no other ForeverDB consumer enabled, `/reload` and wait a minute without hovering an item or
  opening the window → `/run print(C_AddOns.IsAddOnLoaded("ForeverDB"))` prints false. Hover an
  item → no block and no Lua error or `ADDON_ACTION_BLOCKED`; the same command now prints true; hover
  it again → the block. `/reload`, then `/sm toggle` before any hover → the window opens with
  ForeverDB's facts at once (one short hitch). `/reload`, enter combat and hover an item → no load
  until the combat ends, then the next hover has the block. Result: pass (owner sign-off 2026-11-28, ItemSearch#5)
- **IS-5. Without ForeverDB.** Disable ForeverDB and `/reload` → no block on any tooltip; `/sm toggle`
  → the footer says ForeverDB is not installed, a name search says why it has no match, an item id
  still shows its Crafting tab from the shipped recipe table; no Lua error. Result: pass (owner sign-off 2026-11-28, ItemSearch#5)
- **IS-6. Name and id search.** `/sm search linen` → the matches list Linen Cloth and its kin; Enter
  shows the first; `/sm search 2589` shows Linen Cloth at once. Sort the matches by Name and Item id.
  Result: pass (owner sign-off 2026-11-28, ItemSearch#5)
- **IS-7. The tabs.** Show Heavy Leather (or any item with drops, vendors and recipes) → a tab per
  section with its count; each tab's columns sort on a click, Filter and Sort menus open from the
  section header, Reset puts them back; the Crafting tab's My professions chip switches its view.
  In the Quests tab, a quest in your log with its objectives done (not turned in) reads *Ready to
  turn in* and sorts before the rest of your log. **Probe** (`Compat.QuestReady`'s rungs):
  `/dump C_QuestLog and C_QuestLog.ReadyForTurnIn, C_QuestLog and C_QuestLog.IsComplete, GetQuestLogTitle`
  and record which exist and which one answers true for a finished quest. Result: pass (owner sign-off 2026-11-28, ItemSearch#5)
- **IS-8. Resize and position.** Drag the corner grip → the tables reflow, the minimum is 760 x 440;
  `/reload` → the size and position are kept; Reset position (General) centers it. Result: pass (owner sign-off 2026-11-28, ItemSearch#5)
- **IS-9. Waypoints.** With TomTom loaded, click a row's map pin → TomTom's arrow points at the spot
  and chat names TomTom; with TomTom disabled (or Waypoints set to Item Search's arrow) → Item
  Search's own arrow appears and its right-click menu opens the arrow's settings. Result: pass (owner sign-off 2026-11-28, ItemSearch#5)
- **IS-10. ForeverDB_Full.** With ForeverDB_Full installed, open the window → the footer adds Full
  after a moment (it loads once, out of combat); Load ForeverDB (Full) set to Never → it never loads.
  Result: pass (owner sign-off 2026-11-28, ItemSearch#5)
- **IS-11. Recorded vendor prices.** Open a vendor that sells an item, close it, search the item →
  Sold by shows that vendor's price with "Seen here"; Record vendor prices off → nothing recorded.
  Result: pass (owner sign-off 2026-11-28, ItemSearch#5)
- **IS-12. The verdict panel.** Show an item you hold in your bags → under Matches the badge and its
  breakdown, "You have N"; the (?) explains the score; equip something better for that slot → the
  panel works it out again. Result: pass (owner sign-off 2026-11-28, ItemSearch#5)
- **IS-13. Auctionator and Pawn.** With Auctionator loaded and a scan done, hover a sellable item →
  the badge says Auction or Vendor by the comparison; without it every sale says Vendor. With Pawn
  loaded, a gear item's badge counts its upgrade once Pawn has scored it. Result: pass (owner sign-off 2026-11-28, ItemSearch#5)
- **IS-14. The profession window.** Open a profession window (out of combat) → its recipes the shipped
  table lacks are learned (`/sm debug on` shows the SEARCH line); a reagent of one then lists it in
  Crafting. Result: pass (owner sign-off 2026-11-28, ItemSearch#5)
- **IS-15. The Keep or Sell page.** Settings → Keep or Sell → Scoring, Weights and Unwanted types tabs;
  import a Pawn scale on Weights → chat names the import; mark an item type unwanted → a matching gear
  item's badge drops its upgrade part. Result: pass (owner sign-off 2026-11-28, ItemSearch#5)
- **IS-16. The gathering nodes.** Hover Copper Ore and Peacebloom → Gathered from names Mining 1 and
  Herbalism 1; on the live nodes the "Requires ... N" lines match the curated values (since
  ItemSearch#8, LibKa0s-Recipes-1.0's `GatherNodes.lua`) for a sample of five nodes. Result: pass (owner sign-off 2026-11-28, ItemSearch#5)
- **IS-17. Skins.** `/sm skin`, pick each skin in turn → the window, its tabs and the badge follow;
  Ignore fonts keeps the game's faces. Result: pass (owner sign-off 2026-11-28, ItemSearch#5)
- **IS-18. Stand-down.** `/sm disable` with the window open and the arrow shown → both go, the tooltip
  block stops, the key refuses on one line; `/sm enable` brings the block back. Result: pass (owner sign-off 2026-11-28, ItemSearch#5)
- **IS-19. The label's size goes back on the next tooltip.** The label is drawn on a font string the
  client reuses for the same line number of every later tooltip, so the clear puts its size back.
  Hover a short item tooltip with a block (a cloth) and note the label's line, then at once hover,
  in turn: a long item tooltip (a piece of armor with stats, so a game line sits where the label
  was), a spell on your action bar, and a unit (a player or a creature) → none of their game lines
  is drawn larger, and the armor's own label line is the only large one. Untick Settings → Item
  Search → Item tooltip → Add Item Search to item tooltips and hover the cloth again → no block and
  every line at the tooltip's size (an item with no block is not always a gray one: a gray item can
  still have Drops from or Sold by rows). Tick it again. Result: pass (owner sign-off 2026-11-28, ItemSearch#5)
- **IS-20. The held tooltip's lines cache (ItemSearch#4).** A refill of a held item's tooltip paints
  the lines it kept; a change to anything they read builds them again
  (`modules/ItemSearchTipCache.lua`). Hover a bag item with a block (a cloth) and keep the cursor
  still for ten seconds → the block stays as it was: no flicker, no doubled or missing line, the
  separator and the badge in place, the label still at its own size. With the cursor still on it,
  `/sm set tooltip.rows 1`, then move off and back onto the same item → each section shows one row
  and "and N more"; `/sm set tooltip.rows 3` and hover it again → three. `/sm test`, close the window
  it opens, hover the item → its block carries *Test data: these sources are made up*; `/sm test`
  again and hover it → that line is gone and the block is the item's own again. With Auctionator,
  hover a sellable item, run a scan that prices it, close the auction house and hover it again → the
  badge and its price line follow the new price. **Probe**: during a `/sm perf`
  capture (DIAG-2), hold the item for ten seconds and finish the capture → record the `tooltipBlock` bucket's calls and
  time per call, the refill rate the cache was built for. Result: pass (owner sign-off 2026-11-28, ItemSearch#5)
- **IS-21. A bullet on every section's rows.** Hover an item with several sections (Heavy Leather, or
  a cloth with drops and vendors) → every row of Drops from, Gathered from, Sold by, Quests, Crafting,
  Skinned from and Also starts with the same muted gold `·` the badge's reasons use; each "and N more"
  line is indented with no `·` (FU-IS-ITEMMORE, the owner 2026-12-23); the section headings carry none;
  a quest's `!` / `?` mark and a recipe's glyph come after the bullet. Result:
- **IS-22. The block's text sizes.** With the defaults, hover a cloth → the label is the largest line
  (14), the headings 12, the rows, reasons and key hint 1 point smaller than the item's own lines above
  the block (11), which keep the game's size. Settings → Item Search → Item tooltip → Text size: set
  Item Search label 18, Section headings 8, Rows and reasons 16, hover again → each role follows,
  every line in the tooltip's own face; the Crafting rows' skill levels stay in their columns. Then hover
  a long armor tooltip, a spell and a unit → none of their lines is drawn at any of those sizes (IS-19's
  check for all three). Put the three back to 14, 12 and 11. Result: pass (owner sign-off 2026-11-28, ItemSearch#5)
- **IS-23. The split price lines.** With Auctionator loaded and a scan done, hover a sellable item a
  vendor buys → under the badge two reason lines, `Vendor: <price>` then `Auction: ~<price>`, with no
  mention of the cut, the deposit or which is larger; an item no vendor buys shows only the Auction line;
  without Auctionator only the Vendor line. Show the same item in the window → the verdict panel has the
  same Vendor and Auction rows (Auctionator's own last price on the Auction row's tooltip) and How
  sure's money line says nothing of the cut and deposit. Result: pass (owner sign-off 2026-11-28, ItemSearch#5)
- **IS-24. The badge's font flags and colors.** Hover items that draw each verdict (Keep, Hold, Auction,
  Vendor, Toss; `/sm test` has them) → the badge's word and score are drawn without an outline (the
  default) and readable on every pill. Settings → Item Search → Badge → Look: Font flags None, Outline, Thick outline in turn →
  the text follows and the pill widens with the thicker outline, the word never clipped; Font size 16 →
  the pill grows taller and the tooltip makes room for it. Untick Use the skin's colors → the per-verdict
  text and background swatches undim; give Vendor a white text and a red background → the Vendor pill
  in the tooltip and in the window's verdict panel both draw it; tick it again → the skin's colors come
  back. `/sm skin` to another skin with Use the skin's colors on → the badge follows it. Reset the
  Badge rows. Result: pass (owner sign-off 2026-11-28, ItemSearch#5)
- **IS-25. A client font change still reaches the lines the block sized (review F-002).** The block
  draws its lines through three font objects of its own and, on a clear, points each line back at the
  font object it came in, never giving it a font of its own (LibKa0s-TooltipBlock-1.0's LineFont since
  TB-IS; the roles and sizes in `modules/ItemSearchTipFonts.lua`). Hover
  a cloth and a piece of armor in turn so the block's lines have been resized, then move off. Change
  the client's tooltip text: Interface (or System) options' UI scale, or an addon or `/console` setting
  that changes the game's tooltip font size, then hover a spell, a unit and a long armor tooltip →
  every line follows the new size, none is stuck at the old one (the lines the block wrote before
  included). With a block shown, set Settings → Items → Item tooltip → Text size → Rows and
  reasons to 16 → the shown rows grow at once, with no new hover. Put it back to 11. Throughout, the
  block's lines keep the drop shadow the client's lines above them have (T10, F1), and any
  right-hand text on a resized line (a price or a count) still sits flush right. Result:
- **IS-26. The bars' class color (IS-18).** On a hunter, Settings → Items → Search Master window →
  Bars: Use class color sits beside Bar color, Use the skin's color on the next line, none dimmed. Show
  an item with drops (Linen Cloth) → the DROPS FROM bars are the skin's accent (the defaults). Tick Use
  class color → the bars turn hunter green at once or on the next paint; untick Use the skin's color →
  still green. Give Bar color a red at half opacity → the bars stay green but are drawn at half
  opacity; untick Use class color → red at half opacity; tick Use the skin's color → the skin's accent,
  still at half opacity. Reset the Bars rows. Result: ruled passed (owner, 2026-12-26), covered by the rename smoke SMR-1..10
- **IS-27. The arrow's settings follow the Waypoints choice (options-ui-§22).** Settings → Item
  Search → Waypoints, without TomTom loaded: Waypoints Automatic → Arrow look, Arrow text and
  Arrow position show, live, with Reset position. Pick TomTom → the three blocks and Reset position
  disappear at once, Map pins (Waypoint pins, then Waypoints) stays. Pick Item Search's arrow → they come back,
  live. With TomTom loaded and Waypoints Automatic → the blocks show, dimmed. Result: pass (owner-marked 2026-12-10)
- **IS-28. Item tooltips grow in place and a leave hides only Search Master's own tooltip (RV124A-IS).**
  Open Search Master on an item whose recipe makes something you have never seen, select Crafting and
  hover its Makes cell → the item's tooltip opens beside the window, level with the row, and stays
  there as the client fills it ("Retrieving item information" first): it never ends up over the window
  or at the screen's top right. Hover a match row, a table row, the header's icon and name, the Clear
  button and a section mark in turn → each tooltip opens where it did before (beside the window, or
  attached above a control) and goes when the pointer leaves. Set a waypoint with a pin and hover
  Search Master's arrow → its tooltip opens beside it and goes on leave. Close the window with an item
  tooltip open → it goes too. With `/sm test` on, move the pointer over a bag item before `/sm test`
  again → turning test mode off leaves the bag item's tooltip up. No Lua error throughout. Result: ruled passed (owner, 2026-12-26), covered by the rename smoke SMR-1..10
- **IS-29. The section headers' marks are the library's strip (HB-IS).** Show Linen Cloth and select
  Drops → the DROPS FROM header's marks read Filter · Sort at its right edge, spaced as the title
  bar's lock · settings · close are (6 px in from the edge, 6 px apart), the "sorted: …" note just
  left of the funnel; no Reset. Untick a source kind in the Filter menu → the funnel sits on a filled
  square in the skin's accent, drawn in the window's background color and a little smaller than the
  plain marks; Reset appears at the right and Filter, Sort and the note move left with no gap. Hover
  each mark → it lights in the skin's link color (the badged square lights instead), and its
  tooltip opens attached above it with its rows and hints, as before. Switch the skin (`/sm skin`,
  then another skin) with the filter still narrowing → the square follows the new skin's accent and
  stays. Click Reset → the square goes, Reset hides and the marks close up to the edge again. The
  Matches header's Sort mark sits at the same 6 px inset. No Lua error throughout. Result:
- **IS-30. Bags and bank on the library's block (TB-IS).** The block's separator, line fonts, badge,
  crafting columns, mark, clear and re-entry guard are LibKa0s-TooltipBlock-1.0's now. Hover a cloth
  (Linen Cloth) and a weapon in your bags, then the same at the bank → the block reads as before: the
  thin line under the item's own lines, the "Item Search" label at its size with the badge flush at
  the tooltip's right edge, the rows a point smaller with their bullets, and on the cloth the Crafting
  rows' professions lined up in their own right-hand column. The item's own lines above the block keep
  their size and face. Hold the pointer still on each for five seconds (the client refills the tooltip
  several times a second) → no blink of the line, the badge or the columns, no second fainter line, the
  badge never drifts. Move straight to an item with no block (a gray vendor item) → the line, the badge
  and the columns are gone from it, nothing left over. With Pawn loaded, hover a weapon → no Lua error
  and no freeze (Pawn's scan tooltip inside the block, R5-DW-00). Result:
- **IS-31. Links in chat (TB-IS).** Shift-click Linen Cloth into chat and click the link → the pinned
  chat tooltip carries the whole block (line, label, badge, Crafting columns). Click a link to an item
  with no block → the pinned tooltip shows no line, badge or column from the last one. With a cloth link
  pinned, `/sm skin` and pick another skin → the thin line takes the new skin's tooltip rule color at
  once. Settings → Items → Item tooltip → Text size → Rows and reasons to 16 with the link pinned
  → its rows grow at once; put it back to 11. Result:
- **IS-32. Comparison tooltips (TB-IS).** Hover an equippable item you could wear, so the comparison
  tooltips open beside it → by default only the hovered item carries the block, the comparison
  tooltips none. Settings → Items → Item tooltip: tick Comparison tooltips → hover again → each
  comparison tooltip has its own block (line, label, rows), each line in place, no line or badge
  borrowed from the hovered tooltip; move off and on a few times → nothing doubles. Untick it again.
  Result:
- **IS-33. A refill on an item the client has not cached (TB-IS).** After `/reload`, hover or link an
  item you have not seen this session (a chat link from another player, or `/sm search` a rare drop and
  hover its row) → the tooltip first reads "Retrieving item information", then fills; the block shows
  once on that fill (one line, one label, one badge, which may move from Hold to its verdict as the
  item's info arrives), never twice, and the line sits under the item's own lines with no gap and no
  second line. Result:
- **IS-34. A stand-down takes the block down at once (TB-IS).** Pin a cloth link from chat so its block
  shows, then `/sm disable` → its thin line, badge and profession column go at once and its text drops
  back to the client's size (the words themselves stay until the tooltip is shown again); hover any bag
  item → no block. `/sm enable` → hover the cloth → the block is back. No Lua error. Result:
- **IS-35. Text sizes across two tooltips (TB-IS review).** Click a Linen Cloth link in chat so its
  tooltip stays pinned, then hover the same cloth in your bags and move off it. Settings → Items
  → Item tooltip → Text size → Search Master label to 16 → the pinned tooltip's label grows at once.
  Now hover a weapon in your bags and move off, then set Section headings to 13 → the pinned
  tooltip's headings grow; hover a few unrelated items with no block (a gray vendor item, a quest
  item) → their lines read at the client's own size, none at 13. Put both sizes back (14 and 12).
  No Lua error. Result:
- **IS-36. ForeverDB_Full loaded by another addon (IS-38).** With ForeverDB_Full and Ka0s TradeCraft
  installed, set Load ForeverDB (Full) to Never, `/reload` and `/sm debug on`. Hover an item so
  ForeverDB loads, then open TradeCraft's Recipe tree (it loads Full) → the console (`/sm debug`)
  shows one `[SEARCH]` line "ForeverDB_Full already loaded by another addon", and a vendor's Sold by
  row that read "No known spawn" before now shows its map spot. No Lua error. Result:
- **IS-37. A suffixed item's badge (IS-39).** On WoW Forever, hover an item whose name carries a
  random suffix ("... of the Bear") or an upgraded item level, with Auctionator loaded and a scan of
  that variant → the badge's Auction price is that variant's, not the plain item's, and the gear part
  judges its own stats. Note in the result whether the client produces such links at all (the
  question docs/known-limitations.md leaves open). No Lua error. Result:
- **IS-38. A shift-click that opens chat leaves the edit box untainted (audit IS-28,
  events-frames-taint-§10).** On WoW Forever, with chat closed (no edit box open), open the window on
  Linen Cloth and shift-click a row → the chat edit box opens with the link (Search Master opened it
  through `ChatFrameUtil.OpenChat` or `ChatFrame_OpenChat`, `core/Compat.lua`'s `LinkInChat`). Clear
  the box, type `/target player` in it and press Enter → you target yourself, with no
  `ADDON_ACTION_BLOCKED` or `ADDON_ACTION_FORBIDDEN` naming Ka0s Search Master (`/console
  taintLog 1` beforehand shows any in `Logs/taint.log`). Repeat in combat (a training dummy):
  shift-click a row with chat closed, then `/target player` in that box. Note in the result whether
  either run was blocked. No Lua error. Result:
- **IS-39. Waypoints names who draws now (LibKa0s#133).** Settings → Item Search → Waypoints, with
  TomTom loaded and Waypoints Automatic: hover Waypoints → its tooltip says "Now: TomTom." just before
  its closing "Needs Waypoint pins." Pick Item Search's arrow and hover again → "Now: Item Search's
  arrow." Disable TomTom, `/reload`, pick TomTom and hover → "Now: Item Search's arrow." (TomTom is not
  loaded, so the arrow draws). No Lua error.
  Result: pass (owner-marked 2026-12-10)
- **IS-40. Section order's help clears the list (LibKa0s#127).** Settings → Item Search → Contents →
  Section order: the line "The order the tooltip writes its sections in. Drag a section by its handle to
  move it." sits a row gap (8 px) above the first drag row, the same gap a setting row keeps under its
  line, not touching it. Drag a section and use Defaults → the gap holds after each repaint. Result: pass (owner-marked 2026-12-10)
- **IS-41. The recipe table is LibKa0s's (ItemSearch#8).** `/sm diagnostics` → the report's recipes line
  reads `recipes: build=1.60.1.71139 count=2494`. Show Heavy Leather and select Crafting → its recipe
  rows are there as before (IS-7); open a profession window → the learner still adds a recipe the table
  lacks (IS-14); hover Copper Ore and Peacebloom → Gathered from names Mining 1 and Herbalism 1 (IS-16).
  No Lua error. Result: ruled passed (owner, 2026-12-26), covered by the rename smoke SMR-1..10
- **IS-42. Each quest line says how the item ties to it (IS-9, ItemSearch#9).** With the defaults,
  link and hover these (or search each id in the window and hover its header icon): Hoof of
  Lakota'mani (5099) → a Quests section with `<mark> Starts quest: Lakota'mani (22)`; Hetaera's
  Beaten Head (10599) → `Drop for quest: The Name of the Beast (58)`; Thorium Bar (12359) → several
  `Used in quest:` lines, then "and N more"; Berylline Pads (4197) → two `Reward from:` lines (The
  Crone of the Kraul, A Vengeful Fate). Each line keeps the game's `!`/`?` mark before the label, the
  label is muted and the title in its level's color, the giver and zone on the right; no "Also"
  heading anywhere. Turn in (or have turned in) one of the quests → with Hide completed quests on its
  line is gone. Failure: a line with no label, a quest listed twice, an "Also" section, or a Lua
  error. Result: pass (owner-marked 2026-12-16)
- **IS-43. The window's Quests tab names the same relation (IS-9).** Show Hoof of Lakota'mani,
  Thorium Bar and Berylline Pads in the window and select Quests → the Role column reads Starts
  quest, Used in quest and Reward from, matching the tooltip; sort by Role → Starts, Drop for, Used
  in, Reward from. Turn test mode on, show Light Leather → Starts quest, Used in quest (twice) and
  Reward from; Tough Jerky → one Drop for quest row for Rations for the Watch and no Reward from row, though
  the quest also rewards it (TS-4, docs/test-sim/2026-12-14: one line per quest); its tooltip block names the
  quest once too. Hover a row → its tooltip's Role line says the same.
  Result: pass (owner-marked 2026-12-16)
- **IS-44. A quest item ForeverDB links to no quest (IS-9, the owner's ruling).** Link and hover
  Wanted Notice (221314) → under Drops from (Anvilrage Patrol), a Quests section with one muted line,
  "Quest item (quest unknown)"; in the window its Quests tab has that one row, no mark or status, and
  its tooltip says ForeverDB ties the item to no quest. Failure: no Quests section (the issue's
  screenshot), or a made-up quest. Result: pass (owner-marked 2026-12-16)
- **IS-45. The old "Reward from / starts quest" switch folded into Quests (IS-9, schema v2).**
  Settings → Item Search → Contents → Sections shown lists six switches (no "Reward from / starts
  quest") and Section order six rows. A profile that had the old switch on keeps Quests on after the
  update; Defaults puts the six back in their order. No Lua error on login. Result: pass (owner-marked 2026-12-16)
- **IS-46. Every section heading carries its shipped icon (IS-7, ItemSearch#7).** With the
  defaults, hover an item with several sections (Thorium Bar, Linen Cloth) → each heading starts with
  a small game icon at the heading's own height, its border cropped: Drops from a skull, Gathered from
  the herbalism flower, Sold by a coin, Quests a note, Crafting the blacksmith's hammer, Skinned from a
  wolf pelt. Show the item in the window → the section header above the table carries the same icon
  for the tab shown. Raise Section headings (Item tooltip → Text size) to 18 → the icon grows with the
  text. Failure: a green question-mark box (an icon WoW Forever lacks), a heading with no icon, or a
  Lua error. Result: pass (owner-marked 2026-12-16)
- **IS-47. Pick a section's icon (IS-7).** Settings → Item Search → Contents → Section icons: six rows,
  each a preview, Choose icon..., a reset mark and an Icon color swatch (grayed). Click Drops from's
  Choose icon... → the icon browser opens over the page on Game icons; pick any icon and Choose → the
  preview, the next tooltip's Drops from heading and the window's Drops from header all show it, and
  the reset mark lights. Open it again, pick a glyph on the Glyphs tab, set the swatch to red → the
  heading's glyph is red. Pick a game icon again → the swatch grays (the color is dropped). Click the
  reset mark → the skull is back. Failure: a pick that shows in one place and not the other, a color on
  a game icon, or a Lua error. Result: pass (owner-marked 2026-12-16)
- **IS-48. Section icons reset, survive and stand down (IS-7).** Pick two sections' icons, `/reload` →
  both kept. The page's Defaults button → every section back to its shipped icon. Switch profile →
  the other profile's icons show (and the browser, if open, closes). Open the browser, then `/sm
  disable` → it closes and Choose icon... does nothing until `/sm enable`. Enter combat and click
  Choose icon... → refused with the gray in-combat notice. Result: pass (owner-marked 2026-12-16)
- **IS-49. A carried quest item names its quest (NS-FIX-6, the owner's smoke of 2026-12-18).** On
  WoW Forever, with "It's a Secret to Everybody" in the quest log (complete or not, not turned in),
  hover Linken's Training Sword (11133) → the Quests section reads one line, "Used in quest: It's a
  Secret to Everybody (52)", with no "Quest item (quest unknown)" line, and the verdict reads Keep
  (its breakdown: In your quest log: It's a Secret to Everybody), not Hold 50 with "A quest item counts
  20 at least". Show it in the window and select Quests → one row for the quest, Role Used in quest;
  click it → the quest view opens on It's a Secret to Everybody. Failure: "quest unknown", the quest
  floor's Hold, the quest listed twice, or a Lua error. Result: owner reported pass (2026-12-25)
- **IS-50. The search box's "x" replaces Clear (PL-R-ItemSearch, LibKa0s#148, the owner's ruling 3 of
  2026-12-19).** Open the window (`/sm`) → no Clear button beside the search box, and the box spans
  the left pane. Type `linen` → an "x" appears inside the box's right edge, the text never runs under
  it, and the matches list once, about a quarter second after the last key (not later than before
  the re-vendor). Hover the "x" → a "Clear" tooltip attached above it, the "x" lit. Click it → the
  box and the matches empty at once, the "x" goes and the box keeps the keys. Type again and delete
  every letter → the matches empty at once. Switch skins → the "x" follows the skin. Failure: a
  Clear button, two "x" marks, a slower search, matches left after the click, or a Lua error.
  Result: owner reported pass (2026-12-25)
- **IS-51. ForeverDB loads idle after login, never on an open (PL-R-ItemSearch SCHED, performance-§14).**
  `/sm debug on`, `/reload`, touch nothing for 10 s → a `ForeverDB load: N ms, heap +M MB (idle)` line
  about 5 s after the loading screen, no hitch you can feel while standing still. Then `/sm` → the window
  opens at once with its matches and detail (no half-second freeze), and `/sm diagnostics` prints
  `ForeverDB load: moment=idle (1 host); base N ms +M MB (idle)`. Repeat with `/reload` and press `/sm`
  within 2 s → the window opens at once on "ForeverDB: loading…", fills a moment later with no freeze in
  the open itself; ForeverDB_Full loads on a later frame of its own. Enter combat right after `/reload`
  and stay in it past 10 s → no load during combat; it loads just after combat ends. Failure: a freeze on
  the open, a load in combat, no diagnostics line, or a Lua error. Result: owner reported pass (2026-12-25)
- **IS-52. The item-name warm and the steps keep apart (PL-R-ItemSearch STEP).** `/sm debug on`,
  `/reload`, wait 20 s → one `item-name index: N ms` line after the `index build:` line, never in the same
  second as the load line. Type `li` in the window's box → the matches list without a stall. Failure: two
  name-index lines, the warm before the creature steps end, a stall on the first search, or a Lua error.
  Result: owner reported pass (2026-12-25)
- **IS-53. The badge passes at 5 ms a step (PL-R-ItemSearch STEP).** Open the window over a creature with
  hundreds of drops (7444) and sort Drops by Badge → the frame rate holds while the badges fill (a 4 ms
  badge a frame: some ten seconds over 577 drops at 60 fps), and no `index step N: X ms (over the 5 ms
  budget)` line repeats. Failure: a stutter while the badges fill, the fill never ending, or a Lua error.
  Result: owner reported pass (2026-12-25)
- **IS-54. Related reads a frame after the show (PL-R-ItemSearch PARTIAL).** `/reload`, open the window
  over a Winterspring creature with many related creatures → the tab strip shows "Related ..." for a
  moment, then "Related N"; selecting it before the count lands shows "Reading ForeverDB..." then the
  rows. A creature with no related creatures shows no Related tab once the read lands. Failure: a hitch
  on the show, "Related ..." that never resolves, or a Lua error. Result: owner reported pass (2026-12-25)
- **IS-55. The unfold runs the kept search a frame later (PL-R-ItemSearch DEBOUNCE).** Open the window,
  type `in`, fold the window at once (the minimize mark) before the matches list, then expand it → the
  body expands with no stall and the matches fill a frame later. Failure: the old matches staying, a stall
  on the expand, or a Lua error. Result: owner reported pass (2026-12-25)
- **IS-56. A detail sort leaves the matches list (PL-R-ItemSearch GC).** Search `linen`, show an item with
  many drops, sort its Drops tab by Level and back, filter by zone → the matches list on the left does not
  flicker or lose its scroll position or selection. Failure: a flicker, the list scrolled back to the top,
  a stale list after a new search, or a Lua error. Result: owner reported pass (2026-12-25)
- **IS-57. The first creature tooltip after `/reload`, A/B (PL-IS-14, ItemSearch#14).** A: disable Item
  Search (`/sm disable` or the AddOns list), `/reload`, wait 20 s, hover a creature with many drops (7451,
  7455 or 7458) → note whether one stutter follows the first tooltip. B: enable it, `/sm debug on`,
  `/reload`, wait 20 s (an idle `creature prewarm` line follows the `index build:` line), hover the same
  creature → the `creature hover` line ends with `first block: item info N reads M asks, Show and layout
  X ms`, and a line `first creature block: the next frame began N ms after the hover returned` follows.
  Hover a second creature, then the first again → the return hover's `lines` part is near 0 ms. Record
  both stutters (A and B) and the next-frame figure: a stutter in A as large as in B is not Item Search's.
  Failure: no first-block parts or next-frame line, a long frame only in B, or a Lua error. Result: owner reported pass (2026-12-25)
- **IS-58. The section icon browser's title (PL-IS-14, the window-titles run's owed follow-up).**
  `/sm config` → Contents → click any Section icons chooser → the icon browser's title bar reads "Item
  Search", not "Ka0s Item Search". Failure: the branded title, or a Lua error. Result: owner reported pass (2026-12-25)
- **IS-59. Switched off, another addon's load builds nothing (PL-R-ItemSearch review).** In Item
  Search's settings turn off both the tooltip block and the window, `/sm debug on`, `/reload`, then open
  TradeCraft's Recipe tree (it loads ForeverDB) and wait 20 s → no `index build:` or `item-name index:`
  line from Item Search. Turn the window back on and wait 20 s → the `index build:` line, then one
  `item-name index:` line. Failure: an index line while switched off, none after the switch, or a Lua
  error. Result: owner reported pass (2026-12-25)
- **IS-60. Item Search's own Full load is named (PL-R-ItemSearch review).** `/sm debug on`, `/reload`,
  open the window (`fullDB` at "window") → a `ForeverDB_Full load: N ms, heap +X MB` line and a
  `ForeverDB_Full loaded: X MB, N ms` line, and no "already loaded by another addon" line. Failure: the
  "another addon" line for Item Search's own load, no cost line, or a Lua error. Result: owner reported pass (2026-12-25)
- **IS-61. The window's new size (IR-IS-W1, R9).** With no saved size (a new profile made in
  Profiles; Reset position keeps the size), open the window → it opens at 1180 x 680 with the left pane 260
  wide; drag the corner grip inward as far as it goes → it stops at 900 x 520 and the tables reflow.
  A profile that saved a size between the minimum and 1180 x 680 (for example 1000 x 600) opens at that
  size, not grown. Failure: the old 980 x 600 default, a floor of 760 x 440, a saved size grown to the
  default, or a Lua error. Result: owner reported pass (2026-12-25)
- **IS-62. The item tabs' one column grammar (IR-IS-W5, R9).** At the default 1180 px width, show
  items that fill each tab and read the columns left to right: Drops from → Source, Type, Level, Zone,
  Chance, pin (a container source, e.g. the Ornate Bronze Lockbox in test mode, starts with its icon);
  Gathered from → Node, Profession, Skill, Zone, Chance, pin; Sold by → Vendor, Level, Zone, Faction,
  Price, pin, each vendor's level in the color of how hard it is for you and a rare or elite vendor's
  name followed by its rank word (Rare, Elite, Rare Elite) in that rank's color; Quests → Quest (the
  game's mark before the title), Role, Level (colored), Giver, For you, pin, with "from level N" in For
  you for a quest you are too low for and no Min or mark column; Crafting (Linen Cloth) → Recipe (the
  spell's icon, then its skill-up glyph, then the name), Profession, Makes (the made item's icon before
  its name), Skill, For you, with no Uses column and "Uses: N of this item" on the row's hover;
  Skinned from (Light Leather) → Creature (a rare beast with its rank word), Level, Zone, Skill, Chance,
  pin. Every Chance column is the same width on every tab, every pin is the last column, and every
  icon is cropped (no gray border). Failure: a column out of that order, a pin not last, an icon
  missing or uncropped, a white level, a mark column left of the Quest column, or a Lua error.
  Result: owner reported pass (2026-12-25)
- **IS-63. Lazy tabs: counts first, a tab's rows on its first pick (IR-IS-W6, spec §3.6, LibKa0s#157).**
  `/reload`, open the window and show an item with sources on several tabs (Linen Cloth, or any item
  both dropped and sold) → every tab's label carries its count at once ("Drops
  from 4", "Sold by 2", Crafting's count under My professions), the open tab's rows are drawn, and the
  show feels no slower than before. Pick each other tab → its rows appear in the same click, and the
  count in its label does not change when it does; pick back and forth → no flicker and no hitch. Show
  an item that very many creatures drop (for example a cloth or a common reagent) with `/sm debug on`
  → the show's timing line stays under 16 ms where it used to run over. Failure: a tab missing from the
  strip until it is clicked, a label count that changes on the first pick, an empty table after a pick,
  a tab that shows the previous item's rows, a hitch on the show, or a Lua error.
  Result: owner reported pass (2026-12-25)
- **IS-64. Waypoints: the shared list and Chat only (IR-IS-ADOPT, LibKa0s#141, R14).** Settings → Item
  Search → Waypoints: the Waypoints dropdown offers Automatic, TomTom, Item Search's arrow and Chat
  only, in that order. Pick Chat only, open the window and click a row's map pin → one chat line,
  "Waypoint set: <name> (<zone>, x, y), shown by Chat only.", and no arrow (neither TomTom's nor Item
  Search's); the arrow's settings blocks are hidden while Chat only is picked; the pin's tooltip says
  "Arrow: Chat only". Pick Automatic again and click a pin → the arrow (TomTom's when it is loaded)
  and the same line naming it. Failure: no Chat only choice, an arrow drawn under Chat only, a chat
  line in another shape, or a Lua error. Result: owner reported pass (2026-12-25)
- **IS-65. TomTom by its folder, and the saved choice kept (IR-IS-ADOPT, LibKa0s#141).** Before
  updating, note your profile's Waypoints choice (TomTom or Item Search's arrow, if you changed it).
  After the update and `/reload`, Settings → Item Search → Waypoints shows the same choice. With the
  TomTom addon enabled and Automatic picked, a pin uses TomTom and `/sm diagnostics` reads
  `TomTom=true`; disable TomTom in the addon list, `/reload` → a pin uses Item Search's arrow and the
  diagnostics read `TomTom=false`. Failure: the choice reset to Automatic, TomTom used while its
  addon is disabled, or a Lua error. Result: owner reported pass (2026-12-25)
- **IS-66. A stand-down withdraws Item Search's pending ForeverDB load (IR-IS-ADOPT, LibKa0s#155).**
  With no other ForeverDB addon enabled (TradeCraft off), `/sm debug on`, `/reload` and enter combat
  at once (a training dummy) before the idle load: hover an item (the block asks for ForeverDB, which
  waits for the combat's end), then `/sm disable`, then leave combat → no `ForeverDB load` line and no
  hitch. `/sm enable` → ForeverDB loads a few seconds later, out of combat, and the block works.
  Failure: ForeverDB loading right after the combat while Item Search is disabled, or a Lua error.
  Result: owner reported pass (2026-12-25)
- **IS-67. ForeverDB_Full that failed to load (IR-IS-ADOPT, LibKa0s#155).** Only where ForeverDB_Full
  can be made to fail its load (for example a copy whose dependency is missing, so the client refuses
  it): open the window → the footer reads "ForeverDB <version> · loaded · Full did not load", Settings →
  Item Search → Item Search window → Load ForeverDB (Full) is dimmed, closing and reopening the window
  tries nothing again, and `/sm diagnostics` reads `full=failed` with `fullReason=failed`. Note in the
  result if the failure could not be made. Failure: a retry on each open, no word in the footer, or a
  Lua error. Result: owner reported pass (2026-12-25)
- **IS-68. Section order on the pooled list (IR-IS-ADOPT, LibKa0s#161).** Settings → Item Search →
  Contents → Section order: six rows, each with its drag handle. Drag Quests to the top → the rows show
  the new order and an item's tooltip writes its sections in it. Click another tab and back, switch
  profile and back, and press Defaults → each time the rows show the order in force, with their
  handles, no doubled or missing row and no hitch. Start a drag and press Escape (or close the
  panel) mid-drag → the ghost goes and nothing moves. Failure: a missing handle, a stale order, a row
  left behind after closing, or a Lua error. Result: owner reported pass (2026-12-25)
- **IS-69. Kept settings bodies (IR-IS-ADOPT, LibKa0s#160, R17).** Settings → Item Search: click
  through every tab and back; then Creatures' tabs → a tab you return to shows at once, its values
  current. Make a second profile with Waypoints set to TomTom and another section order; with the
  Waypoints tab shown, switch to it → the arrow's blocks hide; switch back → they show; on Contents
  the section order follows each profile. The Keep or Sell page still draws its Weights and Unwanted
  types tabs current after a profile switch. Failure: a tab showing the other profile's values or
  rows, the arrow's blocks shown under TomTom, an empty tab, or a Lua error. Result: owner reported pass (2026-12-25)
- **IS-70. Game icons cropped at 0.08 (IR-IS-ADOPT, R10, skinning-§11).** Open the window and search
  `cloth` → each match row's item icon and the shown item's header icon draw without the game's
  bevelled border (a thin inset, as the tooltip's drop icons); a section heading whose icon you picked
  from the game's icons (Settings → Item Search → Contents → Section icons) draws the same in the
  tooltip and the window's tab header. A glyph icon (the shipped ones, the missing-icon ring) draws
  whole. Failure: a bevel or dark border on an item icon, a glyph clipped at its edge, or a Lua error.
  Result: owner reported pass (2026-12-25)
- **IS-71. Sections: one drag list with a checkbox a row (FU-IS-SECTLIST).** Settings → Item Search →
  Contents → the first heading is Sections: one list of six rows (Drops from, Gathered from, Sold by,
  Quests, Crafting, Skinned from), each its drag handle, then a ticked checkbox with the section's name;
  no Sections shown grid and no separate Section order list. Hover a row's box → the section's tooltip as
  before. Untick Sold by → hover an item a vendor sells: no Sold by section; tick it → back. Drag Quests to
  the top → the rows show the new order and the next item tooltip writes Quests first; drag an unticked
  row → its box stays unticked in the new place. Under the list, Details holds Hide completed quests,
  dimmed while Quests is unticked. Untick Add Item Search to item tooltips → every box in the list dims.
  Press Defaults → all six ticked, in the default order. Failure: a box on the wrong section after a
  drag, a section that ignores its box, the old grid still drawn, or a Lua error. Result: owner reported pass (2026-12-25)
- **IS-72. Sections refuse in combat (FU-IS-SECTLIST).** Open Settings → Item Search → Contents, enter
  combat (a target dummy) → the page's combat cover is up; if a box or a row can still be reached, a
  click or a drag writes nothing (one gray "settings are locked during combat" line) and the box goes back. After combat
  the list works again. Failure: a section switched or moved in combat, or a Lua error. Result: owner reported pass (2026-12-25)
- **IS-73. A Skyborne character's race-limited quests (FU-IS-RACEBIT).** On a High Order Skyborne
  character with Westfall Stew in the log, hover Okra (in your bags, or by `/sm` search) → Westfall Stew is
  listed under Quests, marked in your log. Failure: Westfall Stew missing from the item tooltip, or a Lua
  error. Result: owner reported pass (2026-12-25)

## NPC Search tooltip

Each check needs ForeverDB enabled. Hover creatures in a zone that has a quest you are on (Stranglethorn
Vale's Kurzen camp at level 33 to 35 is the mockup's: *The Second Rebellion* and *Bad Medicine*), or any
creature a quest in your log names.

- **NS-TIP-1. The block on a creature (ItemSearch#10).** `/reload`, then hover a hostile creature that
  drops things → under the game's lines a separator and the "Item Search" label with "Level a-b ·
  <rank> · N spawns" on its right, then the sections that have rows, in this order: Quests, Top
  drops (with "by chance" on its heading's right), Still need, Worth per kill (copper total, then "in
  drops" and "money (average)"), Sells N, Trains N, Skinned into (the skill it needs on the right, red
  above your Skinning), then the key hint. Each section at most 3 rows and "and N more". Failure: a
  section out of order, more than 3 rows, a raw `%s`/`%d`, or a Lua error. Result: owner reported pass (2026-12-25)
- **NS-TIP-2. Quests in your log (orange).** With a quest in your log that needs a kill or a drop of
  the hovered creature → its row first, in orange with the game's `?` (IR-IS-T1, R1), and on the right
  the objective's progress from the quest log, "kill 4/8" or "loot 3/10" (IR-IS-T2, R2; NS-TIP-15); the drop that quest needs heads Top drops, orange, after its item icon (no quest mark since IR-IS-T3), with "for <quest>
  (in your log)" under it. Turn the quest in and hover again → the row is no longer orange (a done
  quest is left out while Hide completed quests is on). Failure: an in-log quest not first or not
  orange, or the drop not marked. Result: owner reported pass (2026-12-25)
- **NS-TIP-3. Other quests and repeatables.** A quest you have not taken shows the yellow `!` (IR-IS-T1, R1) and "<verb>
  · level N" (the verb `kill`, `loot`, `starts` or `ends`, IR-IS-T2); the other faction's, race's and class's quests are absent; a creature that takes cloth
  turn-ins shows them as one row, "repeatable (N)", last. Failure: an Alliance quest on a Horde
  character (or the reverse), or each turn-in on its own row. Result: owner reported pass (2026-12-25)
- **NS-TIP-4. No verdict color on drops (FU-IS-NOEDGE, reworded 2026-12-23).** Each shown drop row's
  item icon has no border at all, with Show the badge on or off, then the name in its quality color
  (gray poor, white common, green uncommon, blue rare, purple epic); no glyph of its own. Failure: any
  border around an icon (white, gray or colored), or a name not in its quality color. Result: owner reported pass (2026-12-25)
- **NS-TIP-5. The first hover after login.** Log in, open nothing, hover a creature → no block (and no
  hitch); hover it again a moment later → the block shows (ForeverDB loaded and the creature indexes
  built in the frames after, never in the hover). Failure: a hitch on the hover itself, or no block after the third hover. Result: owner reported pass (2026-12-25)
- **NS-TIP-6. Never on players or pets.** Hover your own character, another player, a hunter's or
  warlock's pet and a critter → only creatures that are not pets get a block. Failure: any block on a
  player or a pet. Result: owner reported pass (2026-12-25)
- **NS-TIP-7. The switches.** In SavedVariables or with `/run`, set the creature block's modifier to
  Shift (`creatures.modifier = "shift"`; its settings row comes with the Creatures page) → no block
  until Shift is held while hovering; turn the item block off (Item tooltip → Add Item Search to item
  tooltips) → no creature block either. Failure: a block with the modifier up, or with the item block
  off. Result: owner reported pass (2026-12-25)
- **NS-TIP-8. Holding the tooltip.** Hover a creature and keep the pointer still for ten seconds while
  it moves and its health changes → the block stays, drawn once, with no flicker and no growing list of
  lines; mouse off and on again → the same block. Failure: duplicated lines, a blink, or a Lua error.
  Result: owner reported pass (2026-12-25)
- **NS-TIP-9. Combat and the stand-down.** Enter combat and hover creatures → once the block has shown
  out of combat this session, it shows on every creature in combat too, with no hitch; `/sm disable` → no block on any creature;
  `/sm enable` → the next hover shows it again. Failure: a block while disabled, or a Lua error.
  Result: owner reported pass (2026-12-25)
- **NS-TIP-10. A creature hover after ForeverDB_Full loads.** Out of combat, hover creatures until
  the block shows, then open the Item Search window (it loads ForeverDB_Full) and close it; hover a
  creature at once → no hitch on the hover (the block shows, from the indexes built before Full); hover
  it again a few seconds later → its drops read from Full. Failure: a visible hitch on the hover itself,
  or no block on the second hover. Result: owner reported pass (2026-12-25)
- **NS-TIP-11. A quest under a collapsed log header.** Take a kill or drop quest, collapse its zone's
  header in the quest log, then hover the quest's creature → the quest is still first, orange with its
  `?` and its progress ("loot 3/10"), and its drop still says "for <quest> (in your log)"; the window's Quests
  tab does not call it Available. Failure: the yellow `!` and "· level N" while the header is collapsed.
  Result: owner reported pass (2026-12-25)
- **NS-TIP-12. A quest ready to turn in (IR-IS-T1, R1).** Finish a kill or drop quest's objectives,
  keep it in your log, and hover its creature → the quest row still first and orange, with the green
  `?` (the game's turn-in mark) and "kill · turn in" or "loot · turn in" on the right in green;
  its drop in Top drops carries its item icon, no `?` (IR-IS-T3). Failure: the gray `?`, an orange `!`, or "in your
  log" on a quest ready to hand in. Result: owner reported pass (2026-12-25)
- **NS-TIP-13. A quest too low for you (IR-IS-T1, R1).** On a character below a quest's minimum
  level, hover a creature that quest names → the quest row has the dim (gray) `!` and "<why> · from
  level N" on the right, N the level the quest can be picked up at (not the quest's own level); a
  quest you can take has the yellow `!` and "<why> · level N". Failure: the yellow `!` on a quest you
  cannot take yet, or "level N" showing the quest's level instead of the pick-up level. Result: owner reported pass (2026-12-25)
- **NS-TIP-14. A completed quest (IR-IS-T1, R1).** Hover a creature named by a quest you have turned
  in → the quest is absent while Item tooltip → Hide completed quests is on; switch it off and hover
  again → the quest shows last, with the green check. Failure: a completed quest shown with the
  setting on, or any mark but the check. Result: owner reported pass (2026-12-25)
- **NS-TIP-15. Quest progress from the quest log (IR-IS-T2, R2, R3).** Take a quest that needs an
  item this creature drops (or needs it killed), loot or kill one, and hover the creature → the quest
  row's right side reads "loot 1/10" (or "kill 1/8"), in orange, the count the quest log shows; loot
  or kill one more and hover again → the count moves on with no `/reload`. A quest that needs both
  this creature killed and its drop shows both, "kill 4/8 · loot 3/10", a finished one in green; with
  every objective from this creature done (the quest not yet ready) the whole right side is green.
  No line of its own under the row, and nothing like Questie's block is added. Failure: "in your
  log" where the log has a count, a count that lags the quest log, or another creature's or item's
  count. **Probe (closes IS-7's quest probe on WoW Forever)**: with the quest in your log, run
  `/dump C_QuestLog.GetQuestObjectives, GetQuestObjectiveInfo, GetNumQuestLeaderBoards, GetQuestLogLeaderBoard`
  and `/dump C_QuestLog.GetQuestObjectives(<questID>)`, and with `/sm debug on`
  hover the creature: the line "quest <id> objectives: N (<rung>)" names the rung that answered
  (`GetQuestObjectives`, `GetQuestObjectiveInfo` or `GetQuestLogLeaderBoard`). Record the rung, and
  for IS-7's turn-in read, `/dump C_QuestLog.ReadyForTurnIn, C_QuestLog.IsComplete, GetQuestLogTitle`
  with which answers true for a finished quest. Result: owner reported pass (2026-12-25)
- **NS-TIP-16. The short verbs (IR-IS-T2, R2).** Hover creatures whose quests you have not taken →
  each quest row's right side starts with `kill` (the creature is an objective), `loot` (it drops an
  objective's item), `starts` (it gives the quest) or `ends` (it takes it in), then " · level N", or
  " · from level N" in gray while the quest is above your level. Failure: the old words "its drop" or
  "gives", or a raw `%s`/`%d`. Result: owner reported pass (2026-12-25)
- **NS-TIP-17. Item icons on Top drops (IR-IS-T3, R4).** With Show the badge on, hover a creature with
  drops → each Top drops row starts with the item's own icon, a little in from the tooltip's left, as
  tall as the line, its art cropped (no gray built-in border inside it) and no border around it
  (FU-IS-NOEDGE, reworded 2026-12-23), then the name in its quality color a small gap after it, every name starting at the same x; no
  `!`, `?` or verdict glyph before the name. A drop for a quest in your log is orange, with "for
  <quest> (in your log)" under it. An item the client has no icon for shows the question-mark glyph,
  whole. Failure: an icon off its line or overlapping the name, a border around an icon, or a quest
  mark on a drop row. Result: owner reported pass (2026-12-25)
- **NS-TIP-18. Item icons on Still need, no check (IR-IS-T3, R4).** On a character with a crafting
  profession, hover a creature that drops a recipe you lack (NS-WD-8's) → each Still need row starts with
  the item's icon with no border (FU-IS-NOEDGE, reworded 2026-12-23), then the name in its quality
  color and its chance; no green check (it read as a completed quest's). Failure: a check mark, a
  missing icon, or a border around an icon. Result: owner reported pass (2026-12-25)
- **NS-TIP-19. The icons follow the tooltip (IR-IS-T3).** Hover a creature with 3 drops, then one with
  1, then an item, a player and the first creature again; hold one for ten seconds while its health
  changes; change the UI scale (System → Graphics → UI Scale) and hover again → each icon sits on its
  row, none left behind on another tooltip or past the rows shown, no flicker on a held tooltip, and
  the icon still crisp and unbordered after the scale change (FU-IS-NOEDGE, reworded 2026-12-23). With `/sm debug on`, the session's first
  creature hover's `[TIMING]` line shows no hitch beyond NS-TIP-5's. Failure: a stray icon, a blink,
  or an icon that smears or grows a border. Result: owner reported pass (2026-12-25)
- **NS-TIP-20. Worth per kill matches the Keep or Sell verdict (IR-IS-T4, R5, FU-IS-WORTH, C4).** With
  Auctionator loaded, Compare with Auctionator prices on (Keep or Sell → Prices) and a scan done, hover
  a creature whose drops include a tradeable item that sells on the auction house for well over a
  vendor's price (e.g. a cloth or a potion) → Worth per kill is higher than with Auctionator disabled,
  and its sub-line reads "in drops (with auction)". Open that drop in the window → its Verdict badge
  says Auction (when its verdict is a sale), and its Value hover's Auction line reads "~<net>", the same
  figure as the badge's "Auction: ~<net>" line (the price after the 5% cut and the deposit, not
  Auctionator's raw price). Turn Compare with Auctionator prices off and hover the creature again → the
  plain vendor figure and "in drops", at once, with no /reload; turn it back on → the auction figure
  returns. Hover a creature whose drops are bound, unpriced, cheap (under about 1s, where the deposit
  eats the price) or only a little over the vendor price (short of the margin) → plain "in drops".
  Failure: the same figure with the switch on and off over an auction-priced drop, a drop counted at
  Auction its badge calls Vendor, a Value hover showing the raw price, or the "with auction" words with
  no auction net counted. Result: owner reported pass (2026-12-25)
- **NS-TIP-21. The worth follows a new scan or a new rule (IR-IS-T4, R5, FU-IS-WORTH).** Hover a
  creature from NS-TIP-20 and note its Worth per kill; open the auction house, run Auctionator's full or
  item scan so a drop's price moves, close the house, and hover the creature again → the figure follows
  the new price. While the house stays open the figure does not move. Then on Keep or Sell → Prices move
  Auction house cut to 50%, then Auction must beat vendor by to 200%, then Auction duration to 24
  hours, hovering the creature after each → the figure moves at once (lower with the larger cut, the
  vendor figure once the margin is out of reach); put each back. Failure: the old figure after the
  house closed or after a Prices change, or a hitch on the hover after the close beyond NS-TIP-5's
  first-hover cost. Result: owner reported pass (2026-12-25)
- **NS-TIP-22. The library's line roles (IR-IS-T5, LibKa0s#142).** Under Ka0s Default, hover a creature
  with quests, drops, Worth per kill and a vendor or skins section → each section heading is in the
  tooltip title's gold (`gtip.title`; the role wins, so it is brighter than the "Item Search" label's
  muted gold, which stays as it was); a row's label is in the body color and its value (a chance, a
  price) in the value color; Worth's "in drops" and "money (average)" lines are a softer gray; "and N
  more" is one point smaller in the footer gray; the key hint is one point smaller, the key in the
  emphasis yellow and the rest muted. The meaning colors are unchanged: a quest in your log orange,
  "turn in" and finished objectives green, a too-high Skinning need red, a quest's level color, item
  names in their quality color. Hover an item → its block's headings, "and N more" and hint take the
  same roles. Switch to another skin and back → every role color follows. Failure: a heading still in
  the muted gold, a meaning color lost to a role, or a color that keeps the old skin. Result: owner reported pass (2026-12-25)
- **NS-TIP-23. No rule between the sections; the separator above the label (IR-IS-T5, reworded by
  FU-IS-HEADGAP3).** With Separator line on, hover a creature with three sections or more → the thin
  separator lies above the "Item Search" label as on an item tooltip, and no rule lies between the
  sections (the owner, 2026-12-23, retired IR-IS-T5's section rules). Hold the tooltip over the creature
  for a few seconds → no blink. Hover a creature, then an item, then a player → no rule left over from
  the last block. Change the UI scale → the separator stays one crisp pixel. Switch Separator line off →
  no separator; the headings' gaps stay. Failure: a rule between two sections, a stray rule on another
  tooltip, or a separator left with the setting off. Result: pass (the owner, 2026-12-23: "tooltips look great now")
- **NS-TIP-24. The role sizes follow the Text size settings (IR-IS-T5).** On the Item tooltip tab, move
  the body text size from 11 to 13 → the rows draw at 13 and "and N more" and the key hint at 12; set
  the heading size to 15 → the headings follow; set the body size to its smallest (8) → the note and
  the hint stay at 8. Each change shows on the tooltip at once. Failure: a note or hint at the body
  size, under 8, or a heading that ignores its setting. Result: owner reported pass (2026-12-25)
- **NS-TIP-25. A gap after each item icon, the quest line under the name (FU-IS-GAP, F1).** Hover a
  creature with drops and a recipe you lack, one of its drops wanted by a quest in your log → on every
  Top drops and Still need row a clear gap of about 4 px lies between the icon's right side and the
  first letter of the name, the same on every row; the orange "for <quest> (in your log)" line under a
  quest drop starts at exactly the x of the name above it. Move the body text size to 13 and back to 11
  on the Item tooltip tab → the gap and the alignment hold at each size. Failure: a name touching its
  icon, a gap that differs between rows, or the quest line starting left or right of the name.
  Result: owner reported pass (2026-12-25)
- **NS-TIP-26. Top drops / Still need: a clear gap between every icon and its name (and the quest
  sub-line under the name) (FU-IS-GAP2).** With `/sm debug on`, hover a creature with Top drops and
  Still need rows, one drop wanted by a quest in your log → on every row a clear gap of about 4 px lies
  between the icon's right side and the first letter of the name; the orange "for <quest> (in your
  log)" line starts at the name's x. The console shows one `[TIP] tip icon room: asked N, drawn X, now
  asking M (font <face> <size>)` line, and none on a second hover of the same creature. Move the body
  text size to 13 → one new `[TIP]` line on the next hover, and the gap holds. Failure: a name touching
  its icon, the quest line off the name, or a `[TIP]` line on every hover.
  Result: owner reported pass (2026-12-25)

- **NS-TIP-27. Quests and Worth per kill rows, and every "and N more", carry no dot (FU-IS-NODOT,
  FU-IS-MOREBULLET; reworded 2026-12-23).** Hover a creature with quests and a worth per kill → the Quests
  rows, its "and N more" line and the two Worth per kill rows start indented with no "·"; with Rows per
  section low enough to cap them, the "and N more" under Top drops, Still need, Sells and Skinned into is
  indented the same with no "·" too. Settings → Creatures → Contents →
  Sections shown lists the switch as "Still need (recipes and collectibles)".
  Result: owner reported pass (2026-12-25)

- **NS-TIP-28. A small gap under every section heading in the creature and item tooltips; icons still
  beside their rows (FU-IS-HEADGAP).** Hover a creature with Quests, Top drops, Still need and Worth
  per kill rows, then an item with Drops from, Sold by and Quests → under every heading a small gap of
  about 3 px before its first row, the same under each heading in both tooltips; each Top drops and
  Still need icon sits beside its own item row (never beside a heading or in a gap); the tooltip is no
  wider than before. With EllesmereUI's tooltip skin on, hover again → the gaps stay small. Move the
  body text size to 13 → the rows grow, the gaps stay the same. A Worth per kill with no parts under it
  has no gap. Failure: a full blank line under a heading (the gap's 1-point font refused), no gap, an
  icon a line off its row, or the gaps growing with the text size.
  Result: pass (the owner, 2026-12-23: "tooltips look great now")

- **NS-TIP-29. The same small gap above and below every section heading in the creature and item
  tooltips; no full blank line before Top drops (FU-IS-HEADGAP2).** Hover a creature with Quests (more
  than the rows shown, so "and N more" closes it), Top drops and Worth per kill, then an item with the
  badge's reasons, Drops from (with "and N more") and Sold by → every heading has the same small gap of
  about 3 px above it as below it, in both tooltips: between "Item Search" (or the last reason) and the
  first heading, between "and N more" and the next heading, and above Worth per kill; there is no full
  blank line before Top drops (or any heading) and no rule between sections (FU-IS-HEADGAP3). Turn the
  Separator line off → the gaps stay, the separator above the label goes. Switch a section off → no gap is left where it was; the block never
  ends on a gap. The Top drops icons stay beside their rows. Failure: a full blank line above a heading,
  a heading flush under the line before it, two gaps stacked, or a gap left by a switched-off section.
  Result: pass (the owner, 2026-12-23: "tooltips look great now")

- **NS-TIP-30. The creature tooltip spaced like the item tooltip: small gap above and below each
  heading, no line between sections (FU-IS-HEADGAP3).** Hover a creature with Quests, Top drops, Still
  need and Worth per kill, then an item with Drops from and Sold by, side by side in a screenshot → each
  creature heading has the same small gap above and below it as each item heading; no thin line lies
  above Top drops, Still need or any other creature heading (the separator above "Item Search" stays in
  both); no full blank line anywhere. With debug logging on, nothing new prints. Failure: a hairline
  between creature sections, a creature heading flush against the line above or below it while the item
  tooltip's are spaced, or a full blank line.
  Result: pass (the owner, 2026-12-23: "tooltips look great now")
- **NS-TIP-31. No border around the icons (FU-IS-EDGE, FU-IS-NOEDGE, reworded 2026-12-23).** With Show
  the badge on, hover a creature with Top drops and Still need rows whose items have different verdicts
  → no icon has a border (no white, gray or colored edge: the art runs to the icon's own edges, at the
  same size and place as before, the gap to the name unchanged); each name is in its item quality's
  color (a poor drop gray, a common one white, an uncommon recipe green). Failure: any border around an
  icon, an icon that moved or changed size, or a name that is not in its quality color. Result: owner reported pass (2026-12-25)
- **NS-TIP-32. No stutter on the first tooltips after `/reload` (FU-IS-STUT1).** `/sm debug on`,
  `/reload`, wait some 10 s without touching anything (do not run `/sm diagnostics` first: its recipe
  count builds the index itself), then hover an item, then a creature → neither first hover stutters; the
  debug console shows a `[TIMING] ItemSearch-recipes: N steps, X ms of steps in all, largest step Y ms`
  line before the hovers, and the item hover's `[TIMING] item hover` line says `recipes ready before the
  hover yes` (FU-IS-STUT2). If a hover still stutters, copy the console: its `first item block: the next
  frames …` or `first creature block: the next frames …` line and any `gc step after a cold creature
  hover` line say whether the long frame held Item Search work. Failure: a visible hitch on either first
  hover, no recipe build line before it, or `recipes ready before the hover no` after the 10 s wait.
  Result: owner reported pass (2026-12-25)
- **NS-TIP-33. A Skyborne character's race-limited quests (FU-IS-RACEBIT).** On a High Order Skyborne
  character with Westfall Stew and Harvesting the Harvesters in the log, hover a Rusty Harvest Golem →
  both quests appear under Quests, in orange with their progress (Okra and Golem Isospring counts),
  beside Keeper of the Flame and Copper Modulator. Failure: either quest missing, a quest with no
  progress, or a Lua error. Result: owner reported pass (2026-12-25)

## NPC Search window

Each check needs ForeverDB enabled. NS-WIN-1..8 came with the window as one browser (NS-IS-03);
NS-WIN-9..15 with the creature's tabs and the quest view (NS-IS-04), which replaced the panes'
one-line summaries.

- **NS-WIN-1. One box, three tabs (ItemSearch#10; tabs IR-IS-W2, R6).** Open the window and type
  `kurzen` → under the search box three tabs read "Items n", "NPCs n" and "Quests n" (Items' count
  first, the other two filling in a frame or two later); the list under "Matches · n" shows only the
  open tab's rows: no group headers, no carets. Click NPCs → each Kurzen creature with its level range
  on the right; click Quests → each quest whose title holds the word, its level on the right. A tab
  with no rows is dimmed and still opens on a click, its note "No creature by that name or id." or
  "No quest by that title or id.". Failure: a group header or caret, a count that never fills in, a
  dimmed tab that takes no click, or a Lua error. Result: owner reported pass (2026-12-25)
- **NS-WIN-2. Which tab a query opens, and each tab's Sort (IR-IS-W2, R6).** With Items open, type
  `linen cloth` → Items stays open. Type `kurzen jungle` (or any creature name no item carries) →
  once the counts fill in, the NPCs tab opens on its own. Click Quests, then type another word with
  quests → Quests stays open; close and open the window → the same tab is still open. Pick Name on
  the "Matches" header's Sort mark with Quests open → the quests sort by title; open NPCs → the
  creatures keep their own order, and the header's note names the open tab's sort. Failure: an empty
  open tab while another lists rows, a tab that resets on a close, or one tab's sort moving
  another's. Result: owner reported pass (2026-12-25)
- **NS-WIN-17. Enter opens the open tab's first row (IR-IS-W2, R6).** Type `kurzen` and click NPCs,
  then press Enter → the first creature shows in the right pane, not the first item. Type a word
  that finds only quests and press Enter → the Quests tab opens and its first quest shows. Failure:
  Enter showing an item while NPCs or Quests is open. Result: owner reported pass (2026-12-25)
- **NS-WIN-18. Indexing while the name index builds (IR-IS-W2, LibKa0s#156).** `/reload`, open the
  window at once and type `linen` before the indexes finish (the debug console's `[TIMING] index
  step` lines still running) → the list says "Indexing…" rather than "No item by that name.", the
  Items tab stays open, and once the item-name index is built the matches appear on their own, with
  no key pressed. Note the frame cost of a keystroke in `/sm perf` (it should stay at or under
  16 ms). Failure: "No item by that name." for an item that exists, matches that never come without
  typing again, or a keystroke frame over 16 ms. Result: owner reported pass (2026-12-25)
- **NS-WIN-21. The Drops tab's columns and its Value (IR-IS-W4, R8).** At the default 1180 px width,
  show a creature with many drops (Kurzen Jungle Fighter, 937) → the Drops tab's columns read Item,
  Chance, Quest, Verdict, Value and the pin, the pin last (at the right edge). Each Item cell starts
  with the item's own icon, cropped (no gray border), its name after it; the Item column is wider than
  Quest (about 3 to 2) and long names fit far better than before. There is no Vendor, Auction or Per
  kill column, with or without Auctionator loaded. Hover a Value → a tooltip titled Value lists
  Vendor, then Auction "~<net>" (the auction price after the cut and deposit) when Compare with
  Auctionator prices is on and Auctionator knows a price, then Chance and Per kill (the cell's own
  figure); without an auction price, or with the comparison off, it has no Auction line. Click a Value cell → the item opens at once, as a
  click anywhere on the row does (NS-WIN-24). Sort by Value → highest first. Drag
  the window to its 900 px minimum → the Item and Quest columns keep their names readable and nothing
  runs past the right edge. Failure: a Vendor or Auction column, the pin first, no icon or an
  uncropped one, a Value hover with the wrong figures, a click on Value that does nothing, or a Lua
  error. Result: owner reported pass (2026-12-25)
- **NS-WIN-22. The creature and quest tabs' one column grammar and the header line (IR-IS-W5, R9).**
  At the default 1180 px width, show a creature and read each tab left to right: Quests → Quest (the
  game's mark before the title), Need, Level (colored), Given by, For you, pin; click a quest's pin →
  a waypoint at its giver, not at the creature. Related (Kurzen Jungle Fighter, 937) → Creature (a
  rare or elite one followed by its rank word in that rank's color), Level, Why, Detail (a quest
  item's icon before its name), pin; scroll the list fast → no hitch, each pin sets a waypoint at that
  creature. Sells (a vendor) → Item (its icon), Price, Stack, Stock, For you. Trains (a trainer) →
  Spell (the spell's or the made item's icon), Level (colored), Skill, Cost, For you. Skinned into (a
  skinnable beast) → Item (its icon), Skill, Chance, Verdict (the item tooltip's verdict word; "..."
  while it is worked out). Then show a quest: Start and end → Name, Role, Zone, pin; Objectives →
  Name (a collect item with its icon), Kind, Dropped by, Chance; Rewards → Reward (an item with its
  icon), Kind, Verdict. Every tab label carries its row count. The creature's header reads its icon,
  its name and one facts line ("Level a-b · <rank> · Hostile · Worth per kill: <money> · <zone> · N
  spawns · id N"), and the buttons alone on the right; hover the facts line → the worth's tooltip.
  Every Chance, Level, money, For you and Verdict column is the same width on every tab it shows on.
  Failure: a column out of that order, a pin not last or setting a waypoint at the wrong place, an
  icon missing or uncropped, Worth per kill on the header's right, a "..." that never changes after a
  reopen, or a Lua error. Result: owner reported pass (2026-12-25)
- **NS-WIN-23. The worth stays in view at the minimum width (IR-IS-REV).** Shrink the window to its
  900 x 520 minimum and show a rare elite with a long zone name (Un'Goro Crater, a creature with many
  spawns) → the facts line reads "Level a-b · Rare Elite · Hostile · Worth per kill: <money> · ..." with
  the figure in full; only the zone, spawns or id at the line's end are cut with "...". Hover the line
  → the worth's tooltip. Failure: the worth cut or missing, the line wrapping onto the tabs, or a Lua
  error. Result: owner reported pass (2026-12-25)
- **NS-WIN-24. The Drops tab's Item header says what a click does (IR-IS-REV; reworded by FU-IS-PANE).**
  On a creature's Drops tab hover the Item header → its tip reads "the item; hover it for the item,
  click it to show the item". Click a row → that item opens in the right pane at once. Failure: the tip
  still naming the Verdict box, a click that stays on the creature, or a Lua error. Result: owner reported pass (2026-12-25)
- **NS-WIN-25. A search the index finished while the window was closed (IR-IS-REV).** Right after
  `/reload`, open the window and type `wolf` at once → a tab says "Indexing..."; press Escape before it
  fills. Wait a few seconds (the index builds), then enter combat and leave it, and open the window
  again → within a frame the tabs show their counts and the list its rows, with no "Indexing..." left;
  no hitch while the window was closed or in the combat. Then type `wol`, pause briefly, and type `f`
  → the tab that opens is one with rows for `wolf` (Items when an item matches, else NPCs, else
  Quests). Failure: "Indexing..." left after the reopen, an empty tab open while another has rows, a
  hitch with the window closed, or a Lua error. Result: owner reported pass (2026-12-25)
- **NS-WIN-19. The verdict panel for an item you hold none of (IR-IS-W3, R7; reworded by FU-IS-PANE).**
  Search `linen cloth` on a character with none in the bags or the bank and click it on the Items
  tab → under Matches the panel shows, headed "Verdict" with "You have 0", the badge and its
  breakdown, in about the bottom 40% of the left column (NS-WIN-26). Buy or loot one → within a moment
  the note reads "You have 1"; sell it → "You have 0" again, and the panel stays. Click a quest row →
  the panel hides and Matches runs to the footer. Failure: no panel for an item you hold none of, a
  panel left on a quest, or a Lua error. Result: owner reported pass (2026-12-25)
- **NS-WIN-20. No verdict panel on a creature (FU-IS-PANE, the owner's note F3; replaces R7's verdict on
  a creature's drop).** Show a creature with several drops (Ctrl-Alt-S over one, or click it in NPCs)
  → no verdict panel: the Matches list runs from under the search tabs to the footer. Click a row on
  the Drops tab → that item opens in the right pane at once (no selected row first), and the panel
  shows for it while the Items tab is open. Back → the creature, the panel gone again. Shift-click a
  drop → it links in chat and the creature stays shown. Failure: a panel on a creature, a click that
  stays on the creature, or a Lua error. Result: owner reported pass (2026-12-25)
- **NS-WIN-26. The left pane splits 60/40 (FU-IS-PANE, the owner's note F2).** On the Items tab, show an
  item → under the search tabs the Matches header and list take about the top 60% of the left column
  and the verdict panel about the bottom 40%, each scrolling on its own (a long match list and a long
  breakdown both scroll). Drag the corner to make the window taller, then shorter (down to its
  smallest) → the split stays about 60/40 at every height while you drag and after you let go. Failure:
  the Matches list held at five rows, the verdict panel taking most of the column, a split that only
  fixes itself on the mouse-up, or a Lua error. Result: owner reported pass (2026-12-25)
- **NS-WIN-27. The verdict panel only for an item on the Items tab (FU-IS-PANE, the owner's note F3).**
  With an item shown on the Items tab, the panel shows. Click the NPCs tab → the panel hides and the
  NPCs list spans the whole left column down to the footer; the Quests tab → the same; the Items tab
  again → the panel is back for the same item. Show a quest, show a creature, and clear the box with
  nothing shown → no panel each time, the list at full height. Failure: a panel on the NPCs or Quests
  tab, on a creature, on a quest or with nothing shown, a gap left where the panel was, or a Lua error.
  Result: owner reported pass (2026-12-25)
- **NS-WIN-3. The creature pane.** Click a creature row → the right pane shows a paw icon, the
  creature's name, "Level a-b · <rank> · Hostile|Friendly · <zone> · N spawns · id N" and the
  creature's tabs (NS-WIN-9); the item header and its tabs are gone, no verdict panel shows
  (NS-WIN-20; FU-IS-PANE), and the row wears the selection.
  Hovering a creature row shows its name, title, level, id and "Click: show this creature". Failure:
  item parts left on screen, an empty pane, or a Lua error. Result: owner reported pass (2026-12-25)
- **NS-WIN-4. The quest pane.** Click a quest row → a scroll icon, the quest's title (orange while it
  is in your log), "Level N · Requires level M · [Alliance only|Horde only ·] <status> · id N" and
  the quest view's tabs (NS-WIN-14). Failure: a quest in your log not orange, or a missing giver.
  Result: owner reported pass (2026-12-25)
- **NS-WIN-5. Back and forward.** Show an item, then a creature, then a quest → the title bar's back
  chevron (left of the title) is lit and its tooltip names the creature; click it twice → the
  creature, then the item; forward is lit and walks back to the quest. Show a new item after two steps
  back → forward goes dim. Close and reopen the window → back still walks the same history; `/reload`
  → the history is empty (session only). Failure: a step that pushes a new entry, or a lit mark that
  does nothing. Result: owner reported pass (2026-12-25)
- **NS-WIN-6. Cross-links from an item.** Show an item that drops from creatures (Drops from tab) →
  each creature row's tooltip ends "Click: show this creature"; click one → its creature pane.
  Back → the item, on the tab it was on. The same from Sold by (a vendor) and Skinned from (a
  skinnable creature); a container or object row opens nothing new; Shift-click on a creature row
  does not open it. Failure: a click that does nothing, or a container row that opens a creature.
  Result: owner reported pass (2026-12-25)
- **NS-WIN-7. The key over a creature.** Hover a creature (its tooltip up) and press the Item Search
  key (Ctrl-Alt-S by default) → the window opens on that creature; press again over the same
  creature → it stays open, nothing new in the history; hover a player and press → the window toggles
  closed. Over an item the key still shows the item. Failure: the key toggling over a creature, or a
  Lua error. Result: owner reported pass (2026-12-25)
- **NS-WIN-8. Without ForeverDB.** Disable ForeverDB, `/reload`, open the window and type a creature's
  name → no creature or quest groups (the usual ForeverDB line under the matches). Hover a creature
  and press the Item Search key → its pane names it "Creature <id>" with "id <id>", under the ForeverDB
  notice, and no Lua error. Result: owner reported pass (2026-12-25)
- **NS-WIN-9. The creature's header.** Show a creature well below your level (e.g. a Kobold Vermin
  at 10+) → its name is gray; one at your level yellow, one well above red. Its line says Hostile (or
  Friendly for a guard of your faction) and the zone you are in when it spawns there. At the right,
  "Worth per kill: <money>"; hover it → Drops (vendor), Money, "Money range: <smallest> to <largest>" and
  Kills recorded. Failure: a white name on a creature with levels, or no range on the hover. Result: owner reported pass (2026-12-25)
  *Note 2026-12-22 (IR-IS-W5, R9):* Worth per kill moved from the header's right into its one facts
  line, before "id N"; the header's right holds the buttons alone (NS-WIN-22). The hover is the same.
- **NS-WIN-10. Nearest spawn.** With a creature that spawns in your zone, hover Nearest spawn →
  "At <zone> x, y", "Distance: N yd" and the arrow that will draw; click it → chat says "Waypoint
  set: ..." and TomTom's or Item Search's arrow points the way. Show a creature on another continent
  → the tooltip names its zone "(another continent)" with no yards. Turn off the window's pins → no
  button. Failure: a waypoint at the wrong place, or yards to another continent. Result: owner reported pass (2026-12-25)
- **NS-WIN-11. The tabs, only with rows.** Show a plain mob (e.g. a Defias Thug) → Drops, Quests (when
  a quest wants it), Where, Related; a vendor → Sells; a trainer → Trains; a skinnable beast →
  Skinned into. No empty tab shows. Click Skinned into, then show another skinnable beast → it opens
  on Skinned into. Failure: an empty tab, or a missing one with rows. Result: owner reported pass (2026-12-25)
- **NS-WIN-12. Drops: sorts, filters, Verdict (columns IR-IS-W4).** On a creature's Drops tab the
  header says "sorted: Chance"; the quest drops for quests in your log sit first, their Quest cell
  orange. The Sort mark offers Chance, the columns, Quality and Quests first; Quality puts the best
  quality first. Filter → Quest drops only leaves the quest drops; Hide gray drops the gray ones; Reset
  puts it back. Each row's Verdict is the item tooltip's verdict. Failure: a missing column, a filter
  that changes nothing. Result: owner reported pass (2026-12-25)
- **NS-WIN-13. Quests, Where, Related, Sells, Trains (columns IR-IS-W5).** Quests: each quest's mark
  before its title, Need (the tooltip's words: loot, kill, starts, ends, with your progress while it
  is in your log), its level, Given by and For you (In your log, Available, Too high, Completed;
  the cloth turn-ins grouped as "N repeatables"), the pin last; Filter → Other faction's quests shows
  the other side's. Where: each zone with its spawns, your zone first, Nearest in yards and a pin.
  Related: "Drops your quest items", "Same family", "Same name" rows. Sells: price, stack, limited
  stock with its restock, and "A recipe you lack" / "Reagent for your recipes" / "For your level".
  Trains: Learn now, Skill N, Level N, Known. Failure: a wrong status, a pin that sets nothing.
  Result: owner reported pass (2026-12-25) *(reworded 2026-12-22 for IR-IS-W5; NS-WIN-22 checks the columns)*
- **NS-WIN-14. The quest view.** Show a quest → Start and end (who gives it and takes it in, a pin
  each), Objectives (Kill, Collect with its best dropper and chance, every dropper on the hover; Use
  for an object) and Rewards (money, experience, You choose and You get items, each item with its
  Verdict). Failure: a missing giver, or an objective with no dropper where one is known. Result: owner reported pass (2026-12-25)
- **NS-WIN-15. Clicks through the history.** From a creature's Drops click an item → the item; Back →
  the creature, on Drops. Click a Quests row → the quest view; click its ender → that creature; Back
  twice → the creature. A Rewards item, a Sells item, a Skinned into item and a trained recipe's row
  open their item; a Related row opens that creature. Shift-click an item row → it links in chat and
  nothing opens. Failure: a click that does nothing, or a history step missing. Result: owner reported pass (2026-12-25)
- **NS-WIN-16. The worth and Per kill match the Keep or Sell verdict (IR-IS-T4, R5, FU-IS-WORTH, C4).**
  With Auctionator loaded and Compare with Auctionator prices on, show NS-TIP-20's creature → the
  header's Worth per kill matches its tooltip; hover it → "Drops (vendor)", then "Drops (with
  auction)" (the higher), then Money, the range and Kills recorded, and the hint names the vendor price
  or the auction price after the cut and deposit. On the Drops tab, a drop whose Verdict badge says
  Auction has a Value of its chance times its auction net (the Value hover's Auction "~" figure), not
  its Vendor price, and the Value sort follows it; a drop whose badge says Vendor, or a bound one, has
  its chance times its Vendor price even when the hover shows an auction figure. The column's header
  tooltip names the same rule. Without Auctionator, or with the comparison off, the hover shows "Drops
  (vendor)" and Money only. Failure: Value at the vendor's price for an Auction drop, Value at the
  auction figure for a Vendor drop, or "Drops (with auction)" with no auction net counted. Result: owner reported pass (2026-12-25)

## NPC Search settings and slash

NS-SET-1..7 came with the Creatures page, the window's creature rows and `/sm npc` (NS-IS-05); NS-SET-8..9 with
the Sections drag list (FU-IS-SECTLIST).

- **NS-SET-1. The Creatures page.** `/sm config` → the sidebar lists Item Search, Creatures, Keep or
  Sell in that order. Open Creatures → three tabs: General (Add Item Search to creature tooltips,
  unheaded; Display: Show it, Top drops order), Contents (Sections: a drag list of seven sections, each
  row a checkbox; Details: Rare and spawn count, Hide gray drops; Drops: Show world drops; Quests: Leave out other factions', races' and classes' quests, Group repeatable turn-ins into
  one row), Item Search window (Search finds: Items, Creatures, Quests; Drops table: Drops table starts
  sorted by; no Auction column switch since IR-IS-W4). Hover each row → its tooltip. Failure: a row
  on the wrong tab, a missing tooltip, or a Lua error. Result: owner reported pass (2026-12-25)
- **NS-SET-2. The switches and Show it.** Untick Add Item Search to creature tooltips → hover a creature:
  no block, and every other General and Contents row dims. Tick it; set Show it to While holding Shift
  → a hover shows no block until you hold Shift as the tooltip opens; Ctrl and Alt the same. On Item
  Search > Item tooltip untick Add Item Search to item tooltips → the Creatures page's rows dim too.
  Failure: a block that ignores a switch or the key, or a row that stays lit. Result: owner reported pass (2026-12-25)
- **NS-SET-3. Top drops order and the sections.** Set Top drops order to Quality, then Value, then
  Quests first → the next hover's Top drops heading names the order and the rows follow it (a drop a
  quest in your log needs still leads). Untick each section in turn → that section leaves the block;
  untick Rare and spawn count → the label line keeps the level and drops the rank and spawns. Tick
  Hide gray drops → no gray drop in Top drops. Failure: a section that stays, or an order that does
  not change. Result: owner reported pass (2026-12-25)
- **NS-SET-4. Quests.** Hover a creature with a quest for the other faction (or race or class) → it is
  not listed; untick Leave out ... → it is listed. Hover a cloth donation quest giver in a capital
  with Group repeatable turn-ins on → one row; off → one row per quest. Failure: a quest you cannot
  take listed with the switch on. Result: owner reported pass (2026-12-25)
- **NS-SET-5. Search finds.** Type `kurzen` in the window: untick Items → no item listed, the
  creatures and quests stay; untick Creatures → the Creatures group goes at once; untick Quests → the
  Quests group goes. Failure: a group that stays listed, or a search that needs retyping. Result: owner reported pass (2026-12-25)
- **NS-SET-6. Drops table.** Set Drops table starts sorted by to Value → open a creature: its Drops
  tab says "sorted: Value, high to low"; sort by Quality, then press Reset → Value again. A profile
  that had Show the Auction column off before IR-IS-W4 loads with no error and no such row. Failure: a
  start order that ignores the setting, or a Reset to another order. Result: owner reported pass (2026-12-25)
- **NS-SET-7. `/sm npc`.** `/sm help` lists `npc`. `/sm npc kurzen jungle fighter` → the window opens on
  that creature with the search listed on the left; `/sm npc 937` → that creature by id; `/sm npc` →
  the window opens. With the window switched off → one chat line saying it is switched off. Failure:
  the item search alone, or a Lua error. Result: owner reported pass (2026-12-25)
- **NS-SET-8. Creature Sections: a drag list with a checkbox a row (FU-IS-SECTLIST).** Settings →
  Creatures → Contents → Sections: seven rows (Quests, Top drops, Still need (recipes and collectibles),
  Worth per kill, Vendor stock, Trainer spells, Skinned into), each its drag handle and a ticked checkbox
  with the section's name and tooltip; Rare and spawn count and Hide gray drops are plain checkboxes under
  Details. Hover a rare with drops and skins (a Winterspring yeti) → Top drops, Worth per kill, Skinned
  into in that order. Drag Skinned into to the top → hover the same creature again: Skinned into leads,
  with no `/reload`. Untick Worth per kill → it leaves the block; drag it → it stays unticked. Untick Add
  Item Search to creature tooltips → every box dims. Failure: the old order after a drag, a stale block on
  the second hover, a box that switches another section, or a Lua error. Result: owner reported pass (2026-12-25)
- **NS-SET-9. Creature Sections: Defaults, profiles and an older profile (FU-IS-SECTLIST).** With a moved
  order and a section unticked, press the Creatures page's Defaults → the default order, every box ticked.
  Make a second profile with another order, switch to it and back → the list and the next creature
  tooltip follow each profile. A profile saved before this change loads with the default order (Quests
  first, Skinned into last) and no error. Failure: a profile showing another's order, a reset that misses
  the order, or a Lua error. Result: owner reported pass (2026-12-25)

## NPC Search test mode

NS-TM-1..5 came with test mode's canned creatures (NS-IS-06); NS-TM-2 was rewritten and NS-TM-6, NS-TM-7 added by
the test-sim re-look of 2026-12-26 (docs/test-sim/2026-12-26, TS-1 to TS-4). No ForeverDB is needed: test mode reads
its own invented creatures and quests, every one named "Sample ...".

- **NS-TM-1. The canned groups.** `/sm test` → the window opens on Linen Cloth as before, and the left
  pane lists Items, Creatures (every Sample creature with its level range) and Quests (the sample
  quests). Failure: no creature or quest group, or a Lua error. Result: owner reported pass (2026-12-25)
- **NS-TM-2. The creature sample tooltip.** Click Sample Gnoll Scout → the window shows its Drops,
  Quests, Where and Related tabs, and a tooltip beside the window shows its name, level and the Search
  Master block: the test-data line, then In your log with Linen for the Sample Grocer first, its title
  green with a green `?` and "turn in" under it (light blue), then Scraps of Linen with "0/10 Linen Cloth
  (32%)" in red, Gnoll Scouting Report with "4/20 Sample Gnoll Scout slain" in yellow, and "and 1 more".
  Quests lists Pelts for the Furrier with its level and one "A Sack of Sample Pelts" row reading
  "repeatable (2)"; Top drops has Ruined Pelt orange with "for The Sample Tanner's Order (in your log)" in
  green, Linen Cloth orange with "for Scraps of Linen (in your log)" in red; then Worth per kill. Set
  Settings → Items → Item tooltip → Display → Rows per section to 4 and show the creature again → In your log adds The Sample
  Tanner's Order with "8/8 Ruined Pelt (45%)" in green and no Broken Fang line. Failure: no tooltip, no
  test-data line, a missing section or sub-line, a tone other than the one named, or a Lua error.
  Result: ruled passed (owner, 2026-12-26)
- **NS-TM-3. Every state.** Click Sample Grocer → Sells 2 (Tigerseye marked limited) and its Sells tab;
  Sample Leatherworking Trainer → Trains 3 and its Trains tab; Sample Ridge Prowler → "Rare" on the
  label line; Sample Plains Stalker → Skinned into with the skill it needs; Sample Wandering Moth →
  the tooltip shows its name and level and no block, the window no tab. Failure: a state with no
  section, or a block on the moth. Result: owner reported pass (2026-12-25)
- **NS-TM-4. The quest view.** Click Gnoll Scouting Report in the Quests group → Start and end (Sample
  Grocer), Objectives (Sample Gnoll Scout to kill) and Rewards (money, experience, a choice of Tough
  Jerky or Linen Cloth). Failure: an empty view. Result: owner reported pass (2026-12-25)
- **NS-TM-5. Down again.** With a creature sample up, click an item row → the sample goes; show a
  creature again, then `/sm test` → the window clears and the sample goes; nothing canned stays after
  a `/reload`. Failure: a sample left on screen. Result: owner reported pass (2026-12-25)
- **NS-TM-6. The common turn-ins.** In test mode click Sample Gnoll Scout → the tooltip shows no "A
  Donation of Sample Cloth" (Linen Cloth is a common drop in the test data); its Quests tab lists them
  only once the tab's Common turn-ins filter is ticked, the row marked and its tooltip saying "Hidden: a
  common turn-in". In Settings → Creatures → Contents → Quests put A Donation of Sample Cloth on Never hide these quests → the
  tooltip lists it again; put Pelts for the Furrier on Always hide these quests → it leaves the tooltip.
  Clear both lists afterwards. Failure: a donation on the tooltip by default, the filter showing nothing,
  a list that changes nothing, or a Lua error. Result: ruled passed (owner, 2026-12-26)
- **NS-TM-7. Still need.** In test mode click Sample Shore Brigand → the tooltip's Still need lists Cat
  Carrier (Bombay) and Orb of Deception, each with its icon (not a question mark) and its name in its
  quality color, and no Pattern: Red Linen Robe; its Drops tab says 3 world drops are hidden. Turn on
  Settings → Creatures → Contents → Drops → Include world-drop recipes in Still need and show the creature again → Pattern: Red Linen
  Robe joins Still need, with its icon. Hover each to see the game's own item tooltip. Failure: no Still
  need, a missing or blank icon, the recipe listed with the setting off, or a Lua error. Result: ruled passed (owner, 2026-12-26)

## NPC Search diagnostics and perf

NS-DIAG-1..2 came with the diagnostics' creatures section and the creature perf scenarios (NS-IS-06).
Each needs ForeverDB enabled.

- **NS-DIAG-1. The creatures section (ItemSearch#10).** `/reload`, `/sm diagnostics` before any
  creature hover → the report has a `creatures` section between `search` and `integrations`:
  `prepared=false`, and one `creature index <name>` line per index with `built=false`. Hover two or
  three creatures until the block shows, then `/sm diagnostics` again → `prepared=true`, `kept=` at
  least 1, and every index line `built=true` with its `ms`, `kb` and `rows` filled and `origin=base`
  (`full` once ForeverDB_Full has loaded and a later build read it). Record each index's ms and kb:
  they are the real build cost the kit's fake cannot show (docs/performance.md). Failure: a missing
  section, an index never built, or a Lua error. Result: owner reported pass (2026-12-25)
- **NS-DIAG-2. A creature hover's cost.** With the block shown once this session, start a `/sm perf`
  capture, hold the pointer still on a creature with several sections for ten seconds, move across
  five or six creatures, and finish the capture → `/sm perf report` lists the `tooltipBlock` bucket
  (the creature block's hover is bracketed in it, as the item hover is). Record its calls and the
  time per call, and whether it rose against IS-20's item-hover numbers. Failure: no `tooltipBlock`
  calls from creature hovers, a visible hitch on a hover, or a Lua error. Result: owner reported pass (2026-12-25)

## NPC Search hitches

NS-PERF-1..3 came with the stepped creature index build (NS-FIX-3, the owner's smoke of 2026-12-18:
a 5-7 s freeze on the Item Search key over a creature, and a stutter of about a second on the first
tooltip after a `/reload`). Each needs ForeverDB and ForeverDB_Full enabled and the Item Search key
bound (Ctrl-Alt-S by default). The two data addons' own loads stay: ForeverDB's (about half a second)
and ForeverDB_Full's (about a second), each a single hitch (docs/performance.md).

- **NS-PERF-1. The key over a creature right after `/reload`.** `/reload`, hover a creature, press
  Ctrl-Alt-S → the window opens on the creature after at most ForeverDB's load hitch, then one more
  hitch of about a second as ForeverDB_Full loads; after that the game runs smoothly (no further
  freeze while the window fills), apart from one short hitch of a tenth of a second or so when the
  Drops tab fills. Failure: a freeze of several seconds, or a third long hitch. Result: owner reported pass (2026-12-25)
- **NS-PERF-2. The first creature hover after `/reload`.** `/reload`, open nothing, hover a creature →
  only ForeverDB's load hitch (about half a second, the frame after the hover), and none on the hover
  itself; hover creatures for the next second or two → no further stutter, and the block shows within
  about half a second of the load. Failure: a second stutter after the load's, or no block after a
  few hovers. Result: owner reported pass (2026-12-25)
- **NS-PERF-3. The Drops tab gains ForeverDB_Full's rows.** `/reload`, hover creatures until the block
  shows, then press Ctrl-Alt-S over a creature that drops many items → the window opens with its
  Drops tab already listing the base's rows; a few seconds later, with nothing clicked, the tab
  repaints with ForeverDB_Full's rows (more drops, or chances that differ). `/sm diagnostics` then
  shows `creature stepper: armed=false` and `creature index drops: ... origin=full`. Failure: rows that
  never change, an empty Drops tab after a few seconds, or a Lua error. Result: owner reported pass (2026-12-25)
- **NS-PERF-4. The header says ForeverDB is being read.** `/reload`, hover nothing, then press
  Ctrl-Alt-S over a creature that drops items → for the first few seconds the header's top right
  reads "Reading ForeverDB..." (its tooltip says the drops, stock and skins fill in when it is done)
  in place of the worth, then, with nothing clicked, the tabs fill and the worth figure shows.
  Failure: an empty creature with no note, a note that never goes away, or a Lua error. Result: owner reported pass (2026-12-25)

NS-PERF-5..8 came with the window's creature badges (NS-FIX-8, the owner's `[TIMING]` log of
2026-12-19: 11.7 s over creature 7045 with 540 drops, nearly all of it a badge per drop). Turn
`/sm debug on` first, so the console shows the `[TIMING]` lines each row names. Use a creature that
drops hundreds of items (7045, 7041 or 9695 in the owner's log), with ForeverDB already loaded (hover a
creature first).

- **NS-PERF-5. No freeze over a creature with hundreds of drops.** Hover such a creature and press
  Ctrl-Alt-S → the window opens within a short hitch (well under a second), never a freeze of several
  seconds; the console's `window show npc <id>` line reads `badge 20x` or fewer. Failure: a freeze of a
  second or more, or a `badge` count in the hundreds on that line. Result: owner reported pass (2026-12-25)
- **NS-PERF-6. The Badge column fills within a few seconds.** *Superseded by NS-PERF-9 to NS-PERF-11
  (NS-FIX-9): only the rows in view get their badges now, and every badge only under the Badge sort;
  do not run it.* Right after NS-PERF-5, open the Drops tab
  → the first rows carry their badge at once and the rows further down read a gray `...`; within a few
  seconds, with nothing clicked, every row carries its badge, and the console reads `badge steps:
  creature <id>: <n> badges in <steps> steps, ... largest step <ms> ms`. Sort by Badge while the `...`
  rows remain → they sort last; again after the fill → Keep rows first. Failure: `...` rows that never
  fill, a stutter while they fill, or a Lua error. Result: owner reported pass (2026-12-25)
- **NS-PERF-7. A reopen is instant, and nothing hitches once a second after.** Close the window, hover
  the same creature and press Ctrl-Alt-S again → it opens at once with every badge in (no `...`), and
  the console's `window show` line has no `badge` count; stand still for ten seconds after either show
  → no long frames once a second, and no batch of `[SCORE] score retry: gave up on ...` lines.
  Failure: the badges worked out again (`badge 540x` or so), a stutter each second, or the gave-up
  batch. Result: owner reported pass (2026-12-25)
- **NS-PERF-8. A creature hover stays light.** Hover such a creature several times, then again after a
  quest log change (accept or abandon a quest) → each `creature hover <id>` line reads
  `collect(Judge)` 12x or fewer (none at all on a repeat hover with nothing changed), and the hover
  shows no visible stutter. Failure: a `collect(Judge)` count in the dozens, or a stutter. Result: owner reported pass (2026-12-25)

NS-PERF-9..13 came with the virtual rows and the badges in view (NS-FIX-9, the owner's second
`[TIMING]` log of 2026-12-19: 474 ms to open over creature 7444, 462 ms of it painting 577 rows, then
"300 fps down to 40 for a few seconds" while the badge stepper took some 19 ms a frame). Turn
`/sm debug on` first, and show the client's frame rate (or an FPS addon). Use creatures 7444
(Winterspring, 577 drops) and 7045 (540 drops), with ForeverDB already loaded and the creature indexes
built (hover a creature and wait for the `index build:` line).

- **NS-PERF-9. No frame-rate drop after the open.** Hover 7444 and press Ctrl-Alt-S → the window opens
  with one short hitch, and the frame rate is back where it was within a second, with no seconds-long
  dip. The console's `window show npc 7444` line has a much smaller `paint` than the old 462 ms; one
  `badges in view: creature 7444: ...` line follows, then no more badge lines while you scroll nothing.
  Copy that line's parts (`facts`, `read`, `judge`, `rest`) into the result: they say where a badge's
  time goes in game. Close, then do the same over 7045. Failure: a dip of several seconds, a `paint`
  in the hundreds of ms, or badge lines that go on with nothing scrolled. Result: owner reported pass (2026-12-25)
- **NS-PERF-10. A fast scroll fills rows and badges as they come into view.** On 7444's Drops tab, drag
  the scroll bar fast to the bottom and back, then wheel through the list → each screen of rows shows
  at once (no blank rows), its Badge cells read a gray `...` for a moment and then their badge, with no
  stutter and no lasting frame-rate drop; a `badges in view:` line follows each place you stop, its
  badge count no more than the rows on screen (the rows just off screen wait). Failure:
  blank or stale rows, `...` cells that never fill while in view, a stutter, or a Lua error. Result: owner reported pass (2026-12-25)
- **NS-PERF-11. The Badge sort reads its badges at a steady frame rate and settles once.** On 7444's
  Drops tab (best order, few badges in yet), pick Sort > Badge → the section header's note reads
  "Reading badges: n left" in gray and counts down over some seconds (superseded by NS-PERF-18 after
  NS-FIX-13: a few seconds over 577 drops); the frame rate stays near normal throughout; the rows not in yet are listed last; when the
  count ends the note goes back to "sorted: Badge", the table sorts once (Keep rows first), and the
  console reads `badge fill: creature 7444: ...` (after NS-FIX-13 up to 8 ms a frame and "over N s", as NS-PERF-18). Pick another
  sort mid-fill → the note goes back at once and the reading stops. Failure: a frame-rate drop while it
  reads, a note that never ends, the rows re-sorting more than once, or a Lua error. Result: owner reported pass (2026-12-25)
- **NS-PERF-12. Every other tab's rows still work.** On a creature, open each tab it has (Quests, Where,
  Related, Sells, Trains, Skinned into), a quest's tabs (Start and end, Objectives, Rewards) and an
  item's tabs (Drops from, Sold by, Quests, Crafting), scrolling each long one → every row hovers its
  tooltip (an item row the item's game tooltip), a click opens what it names, a shift-click on an item
  row links it in chat, a pin sets the waypoint, the stripes alternate, the row font follows Window >
  Layout, and the empty text shows when a filter leaves no rows. Failure: a row with no tooltip or no
  click, a wrong row's item, a missing pin, or a Lua error. Result: owner reported pass (2026-12-25)
- **NS-PERF-13. No stray index step; long frames say how the heap moved.** After the `index build:`
  line, open and close the window over a few creatures and items → no `index step <n> after the build`
  line appears (every run after the build writes one at its first step, however cheap). Any
  `long frame:` line now ends with `heap +x.x MB` (or `-x.x MB: the collector ran` when the collector
  freed a lot in it). Failure: an `index step <n> after the build: ... (nothing to build)` line, an
  `(a rebuild)` one with no ForeverDB_Full load, or a
  long-frame line with no heap figure. Result: owner reported pass (2026-12-25)

NS-PERF-14..16 came with the uncached badges (NS-FIX-10, the owner's report of 2026-12-19 on WoW
Forever: over creature Frostsaber 7431's Drops tab, Tiger Meat, Sabertooth Fang, Long Soft Tail and
Patch of Fine Leather read Hold while each item's tooltip said Auction 75 or Vendor, until a hover
loaded them). Use a fresh `/reload` each time so the client has not loaded the drops yet, turn
`/sm debug on`, and do not hover any row of the table until the check says so.

- **NS-PERF-14. No badge from an item the client has not loaded.** After `/reload`, hover Frostsaber
  (7431) and press Ctrl-Alt-S, and open the Drops tab without hovering any row → each Badge cell
  either reads a gray `...` for a moment and then its badge, or reads its badge at once; no cell reads
  Hold where the item's own tooltip (hover the row only after the cells have settled) says Auction,
  Vendor, Keep or Toss. Tiger Meat, Sabertooth Fang, Long Soft Tail and Patch of Fine Leather read the
  same word as their tooltips. The console's `badges in view: creature 7431: ...` line ends with
  `<n> not loaded by the client`, and when n is above 0 a `badge items in: creature 7431: ...` line
  follows shortly. Failure: a cell reading Hold that its tooltip contradicts, a `...` that never
  fills while its row stays on screen, or a Lua error. Result: owner reported pass (2026-12-25)
- **NS-PERF-15. The same over a creature with hundreds of drops.** After another `/reload`, do the same
  over creature 7444 (577 drops): open without hovering, then scroll slowly through the Drops tab →
  every row on screen settles to its tooltip's word within a moment of stopping, with no stutter and no
  lasting frame-rate drop; then pick Sort > Badge and wait for the note to end → the `...` rows, if
  any are left, are listed last, and every other row's badge matches its tooltip; scroll to the bottom
  and wait → a `...` row settles in place as its item comes in, without the list re-sorting under you.
  Failure: a Hold the tooltip contradicts, a stutter while the items come in, rows jumping while you
  watch, or a Lua error. Result: owner reported pass (2026-12-25)
- **NS-PERF-16. A closed window asks nothing more.** After `/reload`, open the window over 7431 and close
  it at once, before the cells settle → no `badge items in:` line appears after the close, and opening
  it again over 7431 shows the settled badges (or `...` for a moment) with no Hold the tooltip
  contradicts. Failure: a `badge items in:` line while the window is closed, or a Lua error. Result: owner reported pass (2026-12-25)

NS-PERF-17 onward came with the owner's rulings of 2026-12-19 on the `[TIMING]` log over creatures 7443,
7455 and 7458 (NS-FIX-12, NS-FIX-13, NS-DBG-2). Turn `/sm debug on` first.

- **NS-PERF-17. A quest log change keeps the badges it cannot move.** Open the window over creature 7444
  (Winterspring, 577 drops) and let the Drops tab's rows in view settle, then close it. Accept or
  abandon a quest, or turn one in, and open the window over 7444 again → the `window show npc 7444:`
  line has no `badge` part or only a few (at most the few drops tied to a quest), and the `badges in
  view` line, if any, reads a handful of badges, not a screen's worth. Then learn a skill rank or a
  recipe and reopen → the badges are worked out again as before. Failure: a reopen after a quest
  change that works out 20 or more badges, or a badge that disagrees with its item's tooltip. Result: owner reported pass (2026-12-25)
- **NS-PERF-18. The Badge sort settles in seconds.** `/reload`, open the window over creature 7444
  (Winterspring, 577 drops), open the Drops tab and pick Sort > Badge → the header reads "Reading
  badges: n left" and counts down, and the tab sorts once within a few seconds (about 5 at some 4 ms
  a badge; the `badge fill:` line gives the seconds it took, its frames and Item Search's time). The
  frame rate falls while it runs (at 300 fps to about 150) and comes back when it ends, with no frame
  that stutters. Failure: the fill takes much longer than 10 seconds, the game stutters, or the frame
  rate falls to less than about half for its length, or a Lua error. Result: owner reported pass (2026-12-25)
- **NS-PERF-19. The window show line places its paint.** With the window closed, hover creature 7458
  and press Ctrl-Alt-S, close it and press Ctrl-Alt-S again → each `window show npc 7458:` line's
  `paint` part reads `paint <ms> (panel …, matches …, facts …, subject …, rows …, header …, tabs …,
  sort …, section …, table …, footer …, rest …)`, the parts adding up to the paint's figure with a
  small `rest`; open an item from a row → its line reads `rows` and `table` in place of the
  creature's parts. Note which part holds most of a reopen's time. Failure: a `paint` part with no
  brackets, a `rest` near the whole paint, or a Lua error. Result: owner reported pass (2026-12-25)
- **NS-PERF-20. The badges read an item's vendors alone.** `/reload`, open the window over creature
  7444 (Winterspring, 577 drops), let the Drops tab's rows in view settle and hover a few rows' items;
  do the same over 7448 → every badge agrees with its item's tooltip (a sold item still reads its
  vendor's verdict), and the `badges in view` line's `facts` part is much lower than before NS-FIX-14
  (offline a cold badge's facts fell from some 0.5 ms to some 0.03 ms). Failure: a badge that
  disagrees with its tooltip, a `facts` part as large as before, or a Lua error. Result: owner reported pass (2026-12-25)

- **NS-PERF-21. Index steps logged only when clearly over (FU-IS-STEPLOG).** `/sm debug on`, `/reload`,
  wait for the `index build:` line → no run of `index step N: 5.0 ms (over the 5 ms budget)` lines
  before it; a step line shows only for a step past 10 ms (twice the budget), and the `index build:`
  summary still prints. Failure: hundreds of 5.0-5.1 ms step lines, no summary, or a Lua error.
  Result: owner reported pass (2026-12-25)
- **NS-PERF-22. A first creature hover loads no item per drop (FU-IS-FLOOD).** `/reload`, wait a minute,
  hover a creature not hovered this session (5854 has some 750 drops) with Ka0s Probe enabled → its
  line shows about a dozen `GET_ITEM_INFO_RECEIVED`, not hundreds, and no frame over 100 ms. With `/sm
  debug on` the `creature hover` line reads `cold facts: item info N reads (0 not loaded), K skipped`.
  Failure: hundreds of `GET_ITEM_INFO_RECEIVED` on the hover, a frame over 100 ms, or a Lua error.
  Result: owner reported pass (2026-12-25)
## NPC Search world drops

NS-WD-1..7 came with ItemSearch#13: a creature's world drops (no chance, or under 0.1%, and no quest
wanting them) are hidden by default in the window's Drops tab and on the creature tooltip. Each needs
ForeverDB and ForeverDB_Full enabled and Show world drops at its default (off) unless the row says
otherwise. The offline counts (docs/performance.md, *ItemSearch#13*) are over build 2026-12-14; a newer
build may move them a little.

- **NS-WD-1. Chillwind Chimaera opens on its own drops.** Open the window over creature 7448 (Chillwind
  Chimaera, Winterspring; `/sm npc 7448`) → the Drops tab reads about a dozen (`Drops 11` offline), its
  section header `· 11 items` and its note `sorted: Chance · 494 world drops hidden`; the rows are its
  own (the horns and scales, Chillwind Meat, Forked Tongue, Chillwind E'ko, the scroll, and the quest
  drops such as Star Ruby even under 0.1%), with no world epic (Destiny, Lifestone), no set green and no
  recipe at <0.1%. The funnel is filled. Failure: `Drops 505`, a world drop listed, a quest drop
  missing, no note, or a Lua error. Result: owner reported pass (2026-12-25)
- **NS-WD-2. The filter shows the world drops and hides them again.** Over 7448, click the Drops tab's
  funnel → the menu has World drops, unchecked; hover the funnel → its tooltip names the 0.1% floor and
  that a quest drop always shows. Check World drops → the tab reads `Drops 505`, the note says only the
  sort, and the world drops are listed (their chance `?` or `<0.1%`) and sort and scroll as any row;
  uncheck it → back to `Drops 11` and the note; check it and press Reset → hidden again. Open another
  creature with it checked → its world drops show too (the filter is the session's, as the others).
  Failure: the count or note not following, a hitch much longer than a normal open when it turns on, a
  Lua error. Result: owner reported pass (2026-12-25)
- **NS-WD-3. Show world drops sets the default.** Settings → Creatures → Contents → Drops: Show world
  drops, hover it → its tooltip names the 0.1% floor and the quest exception. Turn it on with the window
  open over 7448 → the Drops tab reads `Drops 505` at once and the funnel's World drops is checked;
  `/reload` and open 7448 again → still 505 (the setting is saved); turn it off → `Drops 11` again. The
  row stays usable with Add Item Search to creature tooltips off. Failure: the window not following, the
  setting lost on `/reload`, or a Lua error. Result: owner reported pass (2026-12-25)
- **NS-WD-4. The creature tooltip lists its own drops.** Hover a Chillwind Chimaera (or any Winterspring
  creature) → Top drops lists its own drops only (Still need keeps the world recipes you lack since
  IS13-7: NS-WD-8); turn Show world drops on and hover again → the world drops are back; turn it off. With `/sm debug` on, the warm `creature hover` lines' `lines` part is well under the 5-12 ms
  of the owner's 2026-12-19 log (offline it fell from some 3-5 ms to some 1-2 ms), with fewer
  `collect(Judge)` reads. Failure: a world drop in Top drops with the setting off, nothing back with it
  on, or a Lua error. Result: owner reported pass (2026-12-25)
- **NS-WD-5. The badges cover the shown rows only.** `/reload`, open 7448, let the rows settle → the
  `badges in view` line reads a handful of badges; pick Sort > Badge → the note reads `Reading badges: n
  left · 494 world drops hidden`, n counting down from about a dozen, not some 500, and the tab sorts
  within a second or so; check World drops → the world rows come in with their badges pending (`...`)
  and the fill goes on over them. Failure: a fill over every drop while they are hidden, the world-drop
  count missing from the note during the fill, or a Lua error. Result: owner reported pass (2026-12-25)
- **NS-WD-6. The window show line falls.** With `/sm debug` on, open 7451 and 7458 twice each → the
  reopens' `window show npc` lines read a smaller `paint` than the owner's 2026-12-19 log (7451 146.9
  ms, `facts` 31.2, `rows` 85.9, `table` 14.3; 7458 132.4 ms), `facts` and `table` most of all.
  `rows` stays the largest part: the Related tab's rows, which ItemSearch#13 leaves alone. Failure: the
  same figures as the log, or a Lua error. Result: owner reported pass (2026-12-25)
- **NS-WD-7. Test mode has both kinds.** Test mode on (`/sm test`), open Sample Gnoll Scout → `Drops 2`
  with `· 2 world drops hidden`; check World drops → `Drops 4`, Small Glimmering Shard at `<0.1%` and
  Greater Shadow Protection Potion at `?`; its sample tooltip's Top drops lists the two own drops only.
  Failure: no world drop in test mode, or a Lua error. Result: owner reported pass (2026-12-25)
- **NS-WD-8. Still need lists world recipes (IS13-7).** On a character with a crafting profession, Show
  world drops off, hover a creature of a level band whose world drops carry a recipe or pattern of that
  profession you do not know (Winterspring's 7448 or 7458 for a tailor or alchemist near 300) → Top drops
  lists its own drops only, and Still need lists the world recipes and patterns you lack with their
  `<0.1%` or `?` chance; turn Show world drops on and hover again → Still need lists the same. Hover
  again with `/sm debug` on → the warm `creature hover` line's `collect(Judge)` part is absent or small.
  Failure: no world recipe under Still need with the setting off, a world drop in Top drops, or a Lua
  error. Result: owner reported pass (2026-12-25)
- **NS-WD-9. The Related tab fills in when selected (IS13-8).** With `/sm debug` on, open 7458 (`/sm npc
  7458`) on its Drops tab, close it and open it again → the tab strip reads `Related 2209` (about that on a
  newer build) before Related is ever selected, and the reopen's `window show npc` line reads a much
  smaller `rows` part than before (offline under 1 ms against some 11 ms; the first open of a session
  still reads the related groups, some 11-18 ms offline). Click Related → it lists that many creatures
  (its section header `· 2209 creatures`), sorts and scrolls as before; click Drops and Related again →
  no new hitch. Open 7448 with Related the tab picked last → it opens on Related, filled. Failure: a
  label count that differs from the rows once selected, an empty Related tab, a reopen as slow as before,
  or a Lua error. Result: owner reported pass (2026-12-25)
- **NS-WD-10. A profile switch resets the World drops filter (IS13-R).** Show world drops on in profile A,
  open 7448 (`Drops 505`, World drops checked in the funnel's menu); with the window open, switch to a
  profile B where Show world drops is off → the Drops tab reads `Drops 11` at once and World drops is
  unchecked; copy profile A into B → `Drops 505` again; reset B → `Drops 11`. Failure: the filter keeping
  the old profile's value, or a Lua error. Result: owner reported pass (2026-12-25)
- **NS-WD-11. The funnel is plain with nothing hidden (IS13-R).** Show world drops off, open a creature
  with no world drop (the note reads only `sorted: Chance`, no "world drops hidden"; a quest giver or a
  vendor usually) → the Drops tab's funnel is plain; open 7448 → the funnel is filled (its 494 world drops
  hidden); on its Drops tab check Hide gray → still filled; open the Quests tab of a creature with another
  faction's quests → filled while Other faction's quests is unchecked, as before. Failure: a filled funnel
  with nothing hidden, a plain one over 7448, or a Lua error. Result: owner reported pass (2026-12-25)
- **NS-WD-12. Still need off gives a cheap cold hover (IS13-R2).** Settings → Creatures → Contents →
  Sections shown: untick Still need (recipes and collectibles). With `/sm debug` on, `/reload`, then
  hover a creature with a long world-drop tail (Winterspring's 7448 or 7458) → the block has no Still
  need, and the cold `creature hover` line has no `collect(Judge)` part (before the fix it asked up to 12,
  some 5-7 ms). Switch Still need back on and hover another such creature → Still need is back and the
  cold line's `collect(Judge)` part shows again. Failure: a `collect(Judge)` part with the section off,
  no Still need with it on, or a Lua error. Result: owner reported pass (2026-12-25)
- **NS-WD-13. A profile switch takes the new Drops sort (IS13-R2).** In profile A set Settings → Creatures
  → Item Search window → Drops table starts sorted by to Value, and Show world drops on; in profile B set it
  to Quality, and Show world drops off. In A, open 7448 (sorted by Value, `Drops 505`). With the window
  open, switch to B → the Drops tab is sorted by Quality, reads `Drops 11`, World drops is unchecked, and
  the header shows no Reset mark. Switch back to A → Value, `Drops 505`, no Reset. Failure: the old
  profile's sort kept, a Reset mark showing right after the switch, or a Lua error. Result: owner reported pass (2026-12-25)
- **NS-WD-14. The filter tooltip on a creature with nothing hidden (IS13-R2).** Show world drops off, open
  a creature with no world drop (as NS-WD-11: its funnel is plain) and hover the Drops tab's funnel → the
  tooltip's Showing line reads `everything`, not "no world drops". Open 7448 and hover the funnel → it
  reads `no world drops`. Failure: "no world drops" beside a plain funnel, or a Lua error. Result: owner reported pass (2026-12-25)

## NPC Search common turn-ins

NS-CT-1..8 came with ItemSearch#15 (the owner's rulings of 2026-12-24): a quest that reaches a creature
only through drops 100 or more creatures drop, none of them a quest item, is a common turn-in and is left
out of the creature tooltip's Quests. Each needs ForeverDB enabled, Settings → Creatures → Contents →
Quests at its defaults (Hide common turn-in quests on, both lists empty) and Rows per section at least 5,
unless the row says otherwise. ForeverDB_Full makes the counts larger (Runecloth 279 creatures on the
base, 785 with Full), so a borderline item can differ with and without it.

- **NS-CT-1. A cloth dropper lists its own quests, not the cloth turn-ins.** Hover Blackrock Bootlegger
  (`/sm npc Blackrock Bootlegger` finds it) → Quests lists none of the cloth donations ("A Donation of
  Runecloth" and its siblings, "Additional Runecloth") and no line about hidden quests; Top drops still
  lists Runecloth with its quest mark as before, and Worth per kill reads the same as with the switch off
  (NS-CT-2). Failure: a cloth donation listed, a "hidden" or count line, Runecloth missing from Top drops
  or unmarked, Worth per kill changed, or a Lua error. Result: pass (owner-marked 2026-12-24)
- **NS-CT-2. The switch brings them back.** Untick Hide common turn-in quests and hover Blackrock
  Bootlegger again → the cloth donations are listed under Quests (repeatables grouped as before); tick it
  → gone on the next hover. Failure: the tooltip not following the switch, or a Lua error. Result: pass (owner-marked 2026-12-24)
- **NS-CT-3. A quest in your log always shows.** Pick up a cloth donation (or any common turn-in, such as
  a "Craftsman's Writ" or an Argent Dawn cauldron turn-in) and hover a creature that drops its item →
  it is listed, in the in-log tone with its progress, even with the switch on and even after adding its id
  to Always hide these quests. Failure: an in-log quest missing, or a Lua error. Result: pass (owner-marked 2026-12-24)
- **NS-CT-4. Always hide these quests.** Under Settings → Creatures → Contents → Quests, type a quest id a
  creature lists (one it gives, say) into Always hide these quests and press Add → the entry shows the
  quest's name and id; hover that creature → the quest is gone from Quests. Remove it (the X) → back on
  the next hover. Failure: the entry unnamed with ForeverDB loaded, the quest still listed, or a Lua error.
  Result: pass (owner-marked 2026-12-24)
- **NS-CT-5. Never hide these quests, and one list only.** Add a cloth donation's id (or shift-click its
  quest link) to Never hide these quests → hover Blackrock Bootlegger: that donation is listed, the others
  not. Now try adding the same id to Always hide these quests → it is refused with a line saying it is on
  Never hide these quests (the typed text kept). Failure: the donation still hidden, a quest on both lists,
  or a Lua error. Result: pass (owner-marked 2026-12-24)
- **NS-CT-6. The window's Quests tab keeps them behind its filter.** Open Blackrock Bootlegger in the
  window (`/sm npc Blackrock Bootlegger`) and pick its Quests tab → the cloth donations are not listed and
  the funnel is filled; its menu has Common turn-ins, unchecked, beside Other faction's quests. Check it →
  the donations are listed; hover one → its tooltip says `Creature tooltip: Hidden: a common turn-in` (or
  `on Always hide these quests` for one on that list). Uncheck it → hidden again. Failure: the donations
  listed by default, no Common turn-ins choice, the hover not saying why, or a Lua error. Result: pass (owner-marked 2026-12-24)
- **NS-CT-7. A creature's own turn-ins stay.** Hover a creature whose quest wants an item only a few
  creatures drop (the parts Poacher's Den's quests want drop from 11 creatures; or a Heavy Junkbox
  dropper) → those quests are listed. Hover a creature dropping a quest item many creatures drop (the
  Green Hills of Stranglethorn pages, an Alterac Valley medal) → that quest is listed too. Failure: either
  quest missing, or a Lua error. Result: pass (owner-marked 2026-12-24)
- **NS-CT-8. ForeverDB_Full coming in, and no hitch.** With `/sm debug` on, `/reload`, hover Blackrock
  Bootlegger before the window's first open (the base ForeverDB only) → the donations are hidden; open the
  window (ForeverDB_Full loads) and hover it again → still hidden, and the cold `creature hover` line is
  no longer than a creature with as many drops and no such quests. Failure: a donation listed after Full
  came in, a hover hitch, or a Lua error. Result: pass (owner-marked 2026-12-24)

## NPC Search Still need

NS-SN-1..6 came with ItemSearch#16 (the owner's rulings of 2026-12-24): Still need judges recipes,
companion pets and mounts only; a world-drop recipe (a world drop 20 or more creatures drop) is left out
unless Include world-drop recipes in Still need is on; and a candidate it judged that the client has not
loaded is asked of the client once a session, the open tooltip refreshed when it arrives. Each needs
ForeverDB enabled, a character with a crafting profession whose world patterns it lacks (Tailoring or
Leatherworking for War Reaver's), Settings → Creatures → Contents → Drops at its defaults (Show world
drops off, Include world-drop recipes in Still need off) and Rows per section at least 5, unless the row
says otherwise. Toys were left out of the first build (IS16-1, an owner call recorded in the Record of
docs/superpowers/plans/2026-12-24-is-15-16-17.md); the owner asked for them on 2026-12-24 and NS-SN-7..9
came with IS-TOY-2 (Ka0sAddonsCommonTasks docs/2026-12-24-IS_TOYS): a drop ForeverDB's `toy` table names
is judged like a pet or a mount, by the verdict engine (`C_ToyBox.GetToyInfo`, `PlayerHasToy`), at any
chance and with no world-drop rule, so Include world-drop recipes in Still need does not change it.
NS-SN-3's "recipes, pets and mounts only" still holds for lockboxes and junk that are not toys.

- **NS-SN-1. War Reaver's world patterns are gone.** Hover War Reaver → Still need lists neither Big
  Voodoo Pants nor Big Voodoo Cloak (nor any other 0.02% pattern), and no line says anything was left out;
  Top drops and Worth per kill read as before. Failure: a world pattern listed, a "hidden" or count line,
  or a Lua error. Result: pass (owner-marked 2026-12-24)
- **NS-SN-2. The switch brings them back, after the creature's own.** Tick Include world-drop recipes in
  Still need and hover War Reaver again → the world patterns you lack are listed, after any recipe, pet or
  mount of its own; untick it → gone on the next hover. Failure: the tooltip not following the switch, a
  world pattern above one of the creature's own finds, or a Lua error. Result: pass (owner-marked 2026-12-24)
- **NS-SN-3. Recipes, pets and mounts only.** Hover a creature that drops a lockbox or a junk item past
  the rows Top drops shows (a Heavy Junkbox dropper, say) → Still need never lists the lockbox or the junk;
  hover a creature that drops a companion pet or a mount you lack → Still need lists it. Failure: a
  lockbox or junk item in Still need, a pet or mount you lack missing, or a Lua error. Result: pass (owner-marked 2026-12-24)
- **NS-SN-4. An uncached recipe fills in without a second hover.** `/reload`, then hover (and keep the
  mouse on) a creature with a recipe of its own you lack that you have not seen this session → within a
  moment the tooltip refreshes by itself and Still need lists the recipe, without moving the mouse. With
  `/sm debug` on and `/sm perf` capturing, the hover's frame shows at most a dozen
  `GET_ITEM_INFO_RECEIVED`, not hundreds, and no frame over 100 ms. Failure: the recipe only after a second
  hover, a flood of item loads, a hitch, or a Lua error. Result: pass (owner-marked 2026-12-24)
- **NS-SN-5. Combat.** Pull a creature and, in combat, hover another with an unseen recipe of its own →
  no Lua error and no "Interface action blocked"; the tooltip may not refresh by itself in combat. After
  combat, hover it again → the recipe is listed. Failure: a Lua error, a blocked-action message, or the
  recipe still missing after combat. Result: pass (owner-marked 2026-12-24)
- **NS-SN-6. No loop, no stuck tooltip.** After NS-SN-4's refresh, keep the mouse on the creature for ten
  seconds, then move to another creature and back → the tooltip refreshes once, never flickers or
  refreshes again on its own, and follows the mouse as usual (the next creature's block, not the last
  one's). Failure: repeated refreshes or flicker, a tooltip stuck on the previous creature, or a Lua error.
  Result: pass (owner-marked 2026-12-24)
- **NS-SN-7. A toy you lack is listed (IS-TOY-2).** On a character that has neither, hover a creature that
  drops Pocket Lint or Orb of Deception (the window's Drops from tab on either item names its droppers) → Still need lists the toy, with its icon and its name in its quality color,
  even though its chance is tiny and Include world-drop recipes in Still need is off. Failure: the toy
  missing while another candidate past Top drops is listed, or a Lua error. Result: owner reported pass (2026-12-25)
- **NS-SN-8. A toy you have is not listed (IS-TOY-2).** On a character that has the toy (it shows in the
  Toy Box, or its tooltip says you have it), hover the same creature → Still need does not list it.
  Failure: the owned toy listed, or a Lua error. Result: owner reported pass (2026-12-25)
- **NS-SN-9. Does the verdict engine recognize a toy on WoW Forever? (IS-TOY-2)** Hover Pocket Lint or Orb
  of Deception in your bags or the window → Item Search's badge reads as a collectible (New when you lack
  it), and NS-SN-7 lists it. If no toy ever shows in Still need on any creature and the item's badge never
  treats it as a toy, record that as the finding: WoW Forever's `C_ToyBox.GetToyInfo` does not answer, so
  the verdict engine cannot judge toys (the owner's ruling keeps that decision with the engine). Record
  which you saw. Failure: a Lua error. Result: owner reported pass (2026-12-25)

## NPC Search In your log

NS-IL-1..9 came with ItemSearch#17 (the owner's rulings of 2026-12-24): the quests in your log, ready to
turn in too, leave the creature tooltip's Quests for a section of their own, In your log, first. Each
quest is a title line, then one line per objective the creature answers. Each needs ForeverDB enabled,
Settings → Creatures at its defaults and Rows per section at least 3, unless the row says otherwise. The
examples are Westfall's: Westfall Stew (its Okra from the Harvest Watchers and Golems) and a kill quest
on the same creatures; any quest you hold works the same way.

- **NS-IL-1. Its own section, first.** With Westfall Stew in your log, hover a creature that drops Okra →
  an In your log heading with the Quests icon, spaced like the other headings, comes before Quests and
  Top drops; under it the quest's mark (the gray `?`) and title in orange, with no level and nothing on
  the right; Westfall Stew is not listed in Quests too. Failure: the quest still in Quests, a level or a
  right side on the title line, a heading out of step with the others, or a Lua error. Result: pass (owner-marked 2026-12-24)
- **NS-IL-2. The loot line.** Under NS-IL-1's title → one line "X/Y Okra (NN%)": your count from the
  quest log, then the creature's drop chance for Okra, the same figure as its Top drops row and the
  window's Chance column. Loot one Okra and hover again → the count moves. A loot objective whose chance
  ForeverDB does not know reads "(?)". Failure: no count, a chance that differs from Top drops', a count
  that does not move, or a Lua error. Result: pass (owner-marked 2026-12-24)
- **NS-IL-3. The kill line.** With a kill quest for the creature in your log, hover it → "X/Y <the
  objective's own text>" (for example "4/20 Harvest Golem slain"), with no chance after it. Failure: the
  verb ("kill 4/20"), a chance on a kill line, or a Lua error. Result: pass (owner-marked 2026-12-24)
- **NS-IL-4. The line starts under the title's first letter.** Look at NS-IL-2's line → its first
  character sits right under the title's first letter (after the `?` and its space), the same alignment
  as Top drops' "for <quest> (in your log)" line under its item's name; not further in, not under the
  mark. Change Body text size (Item Search → Item tooltip) and hover again, then switch the skin or let
  EllesmereUI re-font the tooltip → still aligned. Failure: a line starting under the mark or past the
  title's first letter, or one that drifts after a size or font change. Result: pass (owner-marked 2026-12-24)
- **NS-IL-5. The colors say how far along you are.** An objective at 0/Y is soft red, one under way pale
  yellow, one done light green (paler than a ready title's green); the count is always written. Top
  drops' "for <quest> (in your log)" line keeps its words and takes its objective's color. Finish every
  objective → the title turns the green `?` in green, with one light blue "turn in" line under it in place
  of the objectives. Failure: an objective line in the title's orange, a color that does not follow the
  count, Top drops' line still orange, a ready quest listing its objectives, or a Lua error. Result: pass (owner-marked 2026-12-24)
- **NS-IL-6. A quest the creature only gives or takes in.** With a quest in your log that a quest giver
  takes in (and that has no objective on it), hover that NPC → In your log lists the quest with one muted
  "ends here" line (a quest it starts, "starts here"). Failure: no line under the title, the line in a
  progress color, or a Lua error. Result: pass (owner-marked 2026-12-24)
- **NS-IL-7. The cap counts quests; an empty section draws nothing.** Set Rows per section to 1 and hover
  a creature two of your logged quests need → one quest's whole block (its title and every objective
  line), then "and 1 more". Hover a creature none of your quests need → no In your log heading at all.
  Failure: a block cut between its lines, "and N more" counting lines, an empty heading, or a Lua error.
  Result: pass (owner-marked 2026-12-24)
- **NS-IL-8. The Sections row.** Settings → Creatures → Contents → Sections → In your log is the first
  row, with its drag handle and a ticked checkbox and a tooltip. Untick it and hover NS-IL-1's creature →
  no In your log section, and Westfall Stew is not in Quests either; tick it again → back. Drag it under
  Top drops → the tooltip follows on the next hover; Defaults puts it first again. The window's Quests
  tab is unchanged: the quests in your log still come first there. Failure: no row, a tooltip not
  following the box or the drag, an in-log quest back in Quests, a changed Quests tab, or a Lua error.
  Result: pass (owner-marked 2026-12-24)
- **NS-IL-9. A section order stored before this build.** On a profile whose creature section order you
  had dragged before this build, open Settings → Creatures → Contents → Sections → In your log sits just
  above Quests, and every other section keeps the place you gave it. Failure: In your log last, a section
  moved or listed twice, or a Lua error. Result: pass (owner-marked 2026-12-24)

## Wowhead link

WH-1..8 came with the owner's request of 2026-12-19, WH-9 with the owner's of 2026-12-22 (FU-IS-WHBOX): the Wowhead key (Ctrl-Alt-W), the window's
Wowhead button and `/sm wowhead` show an item's, creature's or quest's address on WoW Forever's
Wowhead pages (`https://www.wowhead.com/forever/item=<id>`, `npc=`, `quest=`) in a small fixed
window titled "Wowhead Link" (a line, a one-line box holding the address, a Close button). ForeverDB enabled; a character on which Ctrl-Alt-W ran nothing before.

- **WH-1. The key over a bag item.** Log in → Settings → AddOns → Ka0s Item Search → General →
  Keybindings lists Show Wowhead link on Ctrl-Alt-W. Hover an item in your bags and press Ctrl-Alt-W →
  the Wowhead Link window opens with the line "Press Ctrl+C to copy, then paste the link into your
  browser.", the address `https://www.wowhead.com/forever/item=<the item's id>` selected in the one-line
  box under it and a Close button below; the Item Search window does not open. Press it over another item → the same
  window, the new address. Over nothing (the open world, no tooltip) → nothing happens and nothing is
  printed. Failure: no window, a wrong id, the Item Search window opening, a chat line over nothing, or
  a Lua error. Result: owner reported pass (2026-12-25)
- **WH-2. The key over a creature.** Hover a creature in the world (its unit tooltip up) and press
  Ctrl-Alt-W → `.../forever/npc=<its id>`. In the Item Search window, hover a creature row (a Drops from
  row, or a creature in the left pane's Creatures group) and press it → that creature's address.
  Failure: no window, a player's or a pet's GUID read as a creature, or a Lua error. Result: owner reported pass (2026-12-25)
- **WH-3. The key over a quest.** Press Ctrl-Alt-W over a quest row in the Item Search window (a
  creature's Quests tab, an item's Quests tab, or the left pane's Quests group) →
  `.../forever/quest=<its id>`; a click on an item's Quests row still opens nothing. Then try a
  quest in the game's quest log, and a quest's tooltip if one shows, and note which of the two give a
  link (modules/Wowhead.lua reads a `questID` on the log entry, the 1.12-style QuestLogTitle button, and
  GameTooltip's own Quest data; none is measured on WoW Forever yet). Failure: no link over the
  window's quest rows, or a Lua error; record the quest log and tooltip outcome either way. Result: owner reported pass (2026-12-25)
- **WH-4. The header button.** Open an item in the Item Search window → a Wowhead button (a link
  mark) at the header's top right, the "Shift-click the name or icon to link it" hint to its left; its
  tooltip names the address; a click opens the Wowhead Link window on the item. Open a creature with
  a known spawn → the button sits left of Nearest spawn, the creature's name clear of both; on a
  creature with no Nearest spawn and on a quest it sits at the top right. Open an item with a long
  name → the name stops before the hint, cut short on one line, never under it. Fold the window with the
  minimize mark → the button hides with the body and comes back on expand. Failure: the button over
  another control or the name, a wrong address, or a Lua error. Result: owner reported pass (2026-12-25)
- **WH-5. The slash forms.** `/sm wowhead npc 7448` → `.../forever/npc=7448`; `/sm wowhead quest 2`
  → `quest=2`; `/sm wowhead item 2589` and `/sm wowhead 2589` → `item=2589`. With the Item Search window
  open on a creature, `/sm wowhead` → that creature's address; with the window closed, `/sm wowhead`,
  `/sm wowhead spell 5` and `/sm wowhead npc abc` each print one line, `Usage: /sm wowhead
  [item|npc|quest] <id>`, and open nothing. `/sm help` lists `wowhead`. Failure: a link for bad input, a
  silent refusal, or a Lua error. Result: owner reported pass (2026-12-25)
- **WH-6. Copy and paste.** With the window open, press Ctrl+C (the address is already selected), then
  paste it into a web browser's address bar → the item's, creature's or quest's page on Wowhead's WoW
  Forever section opens. Type a key into the box → the address stays as it was. Failure: an empty
  clipboard, a partial address, a page that is not the subject's, or a box the address can be typed
  away in. Result: owner reported pass (2026-12-25)
- **WH-7. Escape and Close.** With the box focused, press Escape → the window fades out and closes.
  Open it again and press Escape with the box not focused (click the window's title first) → it
  closes. Open it again and click Close, then the title bar's close mark → each closes it. Enter
  combat and press Ctrl-Alt-W over an item → the window still opens (it is a plain frame). Failure: a
  window Escape leaves open, an error in combat, or a Lua error. Result: owner reported pass (2026-12-25)
- **WH-8. A rebind in Key Bindings.** In the game's Key Bindings (Options → Keybindings → AddOns → Ka0s
  Item Search) or on General → Keybindings, put another key in Show Wowhead link's first slot, in place
  of Ctrl-Alt-W → that key opens the link and Ctrl-Alt-W no longer does (a key put in the second slot
  instead leaves both working); `/reload` → the new key stays and Ctrl-Alt-W is not put back. On
  a new character whose Ctrl-Alt-W already runs something else, Item Search leaves it alone. Failure:
  a default that comes back or takes a bound key, or a Lua error. Result: owner reported pass (2026-12-25)

- **WH-9. The window's look (FU-IS-WHBOX).** Open the Wowhead Link window (Ctrl-Alt-W over a bag item)
  → a small window, narrower than before (400 wide), in Item Search's skin: the title "Wowhead Link"
  with the close mark centered in the title bar; under it the line "Press Ctrl+C to copy, then paste the
  link into your browser." centered, in the muted text color; under that a single-line box with a fill
  and a thin edge (the edge in the focus color while the box has the keys) holding the whole address,
  centered, selected, with even space at both ends; and a Close button centered under the box, its label
  centered in it. No resize grip in any corner, no scroll bar, and dragging a corner or edge does not
  resize it; the title bar still moves it. Try it with the Item Search window open (it opens over that
  window) and closed (the screen's center), and under another skin (General → Skin). Failure: a grip or
  a scroll bar, a multi-line or full-width text area, an address cut off or run past the box's edge, a
  Close button or label off center, or a Lua error. Result: owner reported pass (2026-12-25)
- **WH-10. No link for test data (docs/test-sim/2026-12-26 TS-5).** `/sm test`, then click Sample Gnoll
  Scout → the subject header has no Wowhead button; `/sm wowhead` prints "Sample Gnoll Scout is test data
  and has no Wowhead page" and opens nothing; Ctrl-Alt-W over the Sample Gnoll Scout row prints the same
  line; click Gnoll Scouting Report → no button either. Click Linen Cloth → its Wowhead button shows and
  opens `.../forever/item=2589`. `/sm test` again (test mode off). Failure: a button or a window on a
  canned creature or quest, no line, a canned item with no button, or a Lua error. Result: ruled passed (owner, 2026-12-26)

## Panel

- **PANEL-1. Pages.** Settings → AddOns → Ka0s Item Search: the landing page shows the logo and the
  slash commands; General has the Master controls, Skin and Keybindings tabs, and Keybindings lists
  Toggle Item Search window and Item Search under the line about Ctrl-Alt-S; Item Search has Item
  tooltip, Contents, Badge, Item Search window and Waypoints (no Keybindings tab), each tab's
  headings as `docs/settings-panel.md` lists them, none repeating its tab's name (Contents: Sections
  shown, Section order, Filters and data; Item Search window: Opening and data, Bars; Waypoints: Map
  pins, Arrow look, Arrow text, Arrow position), the Section order drag list under its own heading;
  on Waypoints, Waypoint pins comes before Waypoints, and hovering Waypoint pins ends "Needs Enable the
  Item Search window (Item Search > Item Search window).";
  Keep or Sell has Prices, Scoring, Weights and Unwanted types, and Prices dims while Auctionator is
  not loaded; Profiles works. On Badge, untick Add Item Search to item tooltips first (on Item
  tooltip) → Show the badge and Explain the badge dim, Look's rows do not. Each page's Defaults resets
  its own tabs only: Keep or Sell's puts the auction prices back, Item Search's does not touch
  them. Result: pass (owner-marked 2026-12-10)
- **PANEL-2. Minimap button.** Uncheck Minimap button → the button hides; Reset all settings does not
  bring it back. Hovering the button (checked again) shows the status tooltip; right-click shows
  Enabled, Locked, Test mode, Show window. Result: owner reported pass (2026-12-25)
- **PANEL-3. Reset all settings ends test mode (LibKa0s v1.130.0, C1).** `/sm test`, then Settings →
  AddOns → Ka0s Item Search → Reset all settings → Yes → one "All settings reset to defaults." line,
  test mode ends, and the first-run skin picker opens again with the window behind it in test mode
  as its preview (INSTALL-3). Close the picker → test mode is off and the window is hidden; the
  minimap button's right-click menu shows Test mode unchecked. Failure: test mode or the window
  survives the close. Result: pass (owner-marked 2026-12-10)
- **PANEL-4. General's Window tab (FF-2, LibKa0s#98).** Settings → AddOns → Ka0s Item Search → General
  → the tabs read Master controls, Window, Skin, Keybindings in that order. Window holds Fade windows and
  displays (ticked), Fade-in duration (s) and Fade-out duration (s) (sliders 0 to 1 in 0.05 steps, both at
  0.2). Untick the fade → both sliders dim; tick it → they come back. General's Defaults puts all three
  back. Switch to another profile → its own values show. Result: pass (owner-marked 2026-12-16)

## Profile

- **PROFILE-1. Switch.** Create a second profile, set Master scale to 1.5 in it, switch back → the
  window returns to the first profile's scale. Result: owner reported pass (2026-12-25)

## State

- **STATE-1. Disabled means off.** `/sm disable` → the window hides, `/sm toggle` answers one disabled
  line, the key binding prints that line and does nothing, the right-click menu grays all but
  Enabled. `/sm enable` restores it. Result: owner reported pass (2026-12-25)

## Combat

- **COMBAT-1. Combat.** Turn test mode on, then enter combat → the band and test mode end. In combat,
  `/sm config` → a gray refusal, the panel stays closed. Result: owner reported pass (2026-12-25)
- **COMBAT-2. Reset all settings accepted in combat (LibKa0s v1.130.0, C3).** Out of combat, set
  Master scale to 1.5, press Reset all settings and leave its confirmation up (it sits above the
  page's combat cover). Enter combat and press Yes → one gray "settings are locked during combat"
  notice, no "All settings reset to defaults." line, and after combat Master scale still reads 1.5.
  Failure: the reset line, a setting back at its default, a second notice, or a Lua error.
  Result: pass (owner-marked 2026-12-10)

## Diagnostics

- **DIAG-1. Report.** `/sm diagnostics` → the debug console holds the report, both markers naming
  Ka0s Item Search, with the identity, settings, state, search, integrations, skin and rejected
  sections. Result: owner reported pass (2026-12-25)
- **DIAG-2. Perf.** `/sm perf` prints the workflow; a capture stands the addon down (feature verbs
  answer "Not available during a performance capture.") and finishing it stands it back up. Result: owner reported pass (2026-12-25)
- **DIAG-3. Feature verbs during a capture (LIB-ABT-6).** Start a perf capture, then type `/sm lock`,
  `/sm unlock`, `/sm hide` and `/sm skin` → each answers "Not available during a performance
  capture." on one line and nothing changes (the window's lock is as it was after the capture ends).
  `/sm version` and `/sm help` still answer. No Lua error. Result: owner reported pass (2026-12-25)
- **DIAG-4. A capture names its client (RV-IS, LibKa0s v1.132.0 Perf 19).** `/sm perf start`, wait a
  few seconds, `/sm perf finish`, then `/sm perf report` → the report's context opens with
  `client:    WoW Forever (<interface>)`, and its `who:` line reads your full name with its surname
  and the realm's ruleset in brackets, not `Name-`. Result: pass (owner-marked 2026-12-16)
- **DIAG-5. The debug console folds (RV133-IS, LibKa0s v1.133.0 DebugLogWindow 6).** `/sm debug` →
  the console's title bar reads Copy, Clear, minimize, settings, close from the left. Click minimize →
  the console folds to its title bar where it stands (the log, scrollbar, footer and grip hide; the title
  bar does not move) and the mark turns to expand; click it → the console comes back at the height it had,
  width unchanged. `/reload` and reopen → it opens expanded. Result: pass (owner-marked 2026-12-16)
- **DIAG-6. The debug console fades (FF-1, LibKa0s v1.134.0 DebugLog 25; FF-2).** `/sm debug` → the
  console fades in; its close mark → it fades out. Untick General → Window → Fade windows and displays →
  `/sm debug` opens and closes it at once. Escape closes it at once either way. Tick the fade again.
  Result: pass (owner-marked 2026-12-16)
- **DIAG-7. Load-time indexing in chat (LN-AD-ItemSearch, LibKa0s v1.140.1 Stepper 3).** With General →
  Master controls → Announce load-time indexing in chat ticked (the default), `/reload` with the setting
  on: one 'Indexing done: ...' line with times in chat, under this addon prefix, and no 'Indexing: ...'
  start line; setting off: no lines. (Another Ka0s addon that takes part in the same shared work may
  print the line under its own prefix instead; never both.) Result: owner reported pass (2026-12-25)

## Degraded

- **DEGRADED-1. No LibKa0s.** Rename `libs/LibKa0s` and `/reload` → one line names the missing
  library; `/sm help` still answers, `/sm toggle` still opens a plain window (no badge's gear part, no
  ForeverDB, no marks on the section headers: HB-IS), no Lua error. Restore the folder. Result: owner reported pass (2026-12-25)

## Non-English client

- **LOC-1. deDE / frFR client.** What a translation could break: the gathering nodes are keyed by
  their English names (LibKa0s-Recipes-1.0's GatherNode: a localized node shows "?" for its skill), the verdict
  engine's tier-token words are read through `NS.L` (LibKa0s-Verdict-1.0's TierTokens.WORDS), and
  the profession window's learner and the merchant read take ids, not names. On a deDE or frFR client
  run IS-1, IS-6, IS-16 and DIAG-1 → the block, the search and the report work with no stray `%s` or
  `%d`; a gathering node's skill may read "?". Failure: a raw key with a format artifact, or an error.
  Result: owner reported pass (2026-12-25)

## Pending sign-off

| ID | Origin | Why it is owed |
|---|---|---|
| NS-TM-2, NS-TM-6, NS-TM-7, WH-10 | TS-1 to TS-6, the test-sim re-look of 2026-12-26 (docs/test-sim/2026-12-26): In your log's objective sub-lines and a ready quest, the common turn-ins, Still need and no Wowhead link on test mode's canned creatures and quests | NS-TM-2 was rewritten for In your log (its 2026-12-25 pass cleared); NS-TM-6, NS-TM-7 and WH-10 are new and not yet run in the client |
| NS-SN-7 .. NS-SN-9 | IS-TOY-2, toys in Still need (the owner, 2026-12-24: "Add toys"; Ka0sAddonsCommonTasks docs/2026-12-24-IS_TOYS, ItemSearch-only re-vendor of LibKa0s v1.141.0, the verdict engine decides) | a toy you lack listed, one you have left out, and whether `C_ToyBox.GetToyInfo` answers on WoW Forever at all are not yet run in the client |
| IS-21 | FU-IS-ITEMMORE, no dot before the item tooltip's "and N more" either (the owner, 2026-12-23: "Do both of these", on removing the item tooltip's bullet) | IS-21 was reworded from "each and N more line starts with the bullet", so its earlier result is cleared; not yet run in the client |
| NS-TIP-33, IS-73 | FU-IS-RACEBIT, Skyborne's race bits (95 to 32, 96 to 33) and a quest in your log never hidden by its masks (the owner, 2026-12-23: Rusty Harvest Golem's tooltip missing Westfall Stew and Harvesting the Harvesters, both in the log of a High Order Skyborne character) | the race-limited quests on a Skyborne character are not yet run in the client |
| NS-TIP-27 | FU-IS-MOREBULLET, no dot before any creature section's "and N more" (the owner, 2026-12-23, with a screenshot: "remove the bullet point from the 'and 17 more' from top drops") | NS-TIP-27 was reworded from "Top drops' and N more keeps its dot", so any earlier result is cleared; not yet run in the client |
| NS-PERF-22 | FU-IS-FLOOD, a creature's facts never make the client load an item (proven in game 2026-12-23 with a per-frame probe: the first hover of 5854, some 750 drops, fired some 750 `GET_ITEM_INFO_RECEIVED` in one frame, a 300-400 ms hitch in EllesmereUIBlizzardSkin's and ItemTree's handlers) | the first hover's event count and frame time are not yet run in the client; whether WoW Forever 1.60 has `C_Item.IsItemDataCachedByID` is the owner's probe to confirm |
| DIAG-7 | LN-AD-ItemSearch, the load-time indexing notice (Ka0sAddonsCommonTasks docs/2026-12-23-LOAD_NOTICES; the owner, 2026-12-23: "whatever indexing is going on at load, give a start and end notification in the chat frame ... also time taken") | the start and end lines and the setting are not yet run in the client |
| IS-71, IS-72, NS-SET-8, NS-SET-9, NS-SET-1, IS-40, IS-68 | FU-IS-SECTLIST, one Sections drag list a Contents tab, a row a section with its drag handle and an enabled checkbox, and a creature section order (`creatures.sectionOrder`) the block writes in (the owner, 2026-12-23, two screenshots: "Make both of these just the drag and drop container with an enabled checkbox for each row") | NS-SET-1's Contents description was reworded, so any earlier result is cleared; IS-40 and IS-68 name the Section order heading, now Sections (read them on the Sections list); none of the lists is yet run in the client |
| NS-PERF-21 | FU-IS-STEPLOG, an index step logged only past twice the 5 ms budget (the owner's log of 2026-12-23: some 370 "index step N: 5.0 ms (over the 5 ms budget)" lines a load) | the quiet console during the build is not yet run in the client |
| NS-TIP-31, NS-TIP-4, NS-TIP-17, NS-TIP-18, NS-TIP-19, NS-TIP-25, NS-TIP-26 | FU-IS-NOEDGE, the creature tooltip's item icons with no border at all (the owner, 2026-12-23, with a screenshot: "All item icons have a white border, remove this please") | NS-TIP-31, NS-TIP-4, NS-TIP-17, NS-TIP-18 and NS-TIP-19 were reworded from the neutral edge and NS-TIP-25 and NS-TIP-26 from the "colored edge", so any earlier result is cleared; the borderless icons are not yet run in the client |
| NS-TIP-32 | FU-IS-STUT1, the recipe index built at the idle moment a step a frame (the owner, 2026-12-23: "There is still a micro stutter on first tooltip load after a /reload - can something be done about this?") | the idle build and the first hovers after it are not yet run in the client |
| NS-TIP-31, NS-TIP-4, NS-TIP-17, NS-TIP-18 | FU-IS-EDGE, the creature tooltip's item icons with a neutral edge whatever the verdict (the owner, 2026-12-23: "remove the icon border quality coloring - its distracting (and also seems incorrect). Instead the item name should be colored by quality") | NS-TIP-4, NS-TIP-17 and NS-TIP-18 were reworded from the verdict-colored edge, so any earlier result is cleared; the neutral edges are not yet run in the client |
| NS-WIN-21 | FU-IS-REV, the review of the IR follow-ups (Ka0sAddonsCommonTasks docs/2026-12-22-IR_FOLLOWUPS, 2026-12-22): its click step still read R7's select-then-open after FU-IS-PANE made a Drops row open its item on the first click | NS-WIN-21's click step was reworded, so any earlier result is cleared; the one-click open from a Value cell is not yet run in the client |
| NS-TIP-30, NS-TIP-29, NS-TIP-23 | FU-IS-HEADGAP3, the creature block spaced like the item block with no rule between its sections (the owner, 2026-12-23, on FU-IS-HEADGAP2's creature tooltip: "no gaps", "horizontal separator between sub sections", "make npc tooltips also like item tooltips") | NS-TIP-23 and NS-TIP-29 were reworded from the section rules, so any earlier result is cleared; the creature spacing against the item tooltip's is not yet run in the client |
| NS-TIP-29 | FU-IS-HEADGAP2, the same small gap above every section heading as below it in both tooltip blocks (the owner, 2026-12-23: "add the gap above and below the sub header text"; his screenshots showed "Drops from" and "Sold by" flush under the row before and a full blank line before Top drops): a gap line above each heading, a section rule's spacer drawn at the gap's size as that gap | the gaps above, the rule in the gap and the missing full blank line are not yet run in the client |
| NS-TIP-28 | FU-IS-HEADGAP, a small gap under every section heading in both tooltip blocks (the owner, 2026-12-23: "a minor gap below sub section headers"): a 1-point spacer line under each heading | the gap's size, the hung icons' rows, EllesmereUI's re-font and the text size moves are not yet run in the client |
| NS-TIP-26, NS-TIP-25 | FU-IS-GAP2, the icon's room measured in the line's font and asked wider when the client draws the spacer narrow (the owner's screenshot, 2026-12-22: the name at x=36 where 39 was asked, after FU-IS-GAP) | FU-IS-GAP's one-unit-tall spacer did not restore the gap; the measured room, the `[TIP]` line and NS-TIP-25 are not yet run in the client |
| NS-TIP-25, NS-TIP-17 | FU-IS-GAP, a 4 px gap between each Top drops and Still need icon and its name, the "for <quest>" line under the name (the owner's note F1, Ka0sAddonsCommonTasks docs/2026-12-22-IR_FOLLOWUPS, 2026-12-22) | the gap, the sub-line's alignment and both at another body size are not yet run in the client; NS-TIP-17's "small gap" should now be visible |
| NS-WIN-26, NS-WIN-27, NS-WIN-19, NS-WIN-20, NS-WIN-24, NS-WIN-3 | FU-IS-PANE, the left pane split 60% Matches and 40% verdict, the verdict for an item on the Items tab alone, a Drops row's click opening its item (the owner's notes F2 and F3, Ka0sAddonsCommonTasks docs/2026-12-22-IR_FOLLOWUPS, 2026-12-22) | NS-WIN-19, NS-WIN-20, NS-WIN-24 and NS-WIN-3 were reworded from R7's verdict on a creature's drop, so any earlier result is cleared; the split at every height and during a drag, the panel hiding on the NPCs and Quests tabs, a creature and a quest, and the one-click drop are not yet run in the client |
| NS-WIN-23 .. NS-WIN-25, NS-WIN-22, NS-WIN-20 | IR-IS-REV, the review fixes of the Item Search redesign (Ka0sAddonsCommonTasks docs/2026-12-21-IS_REDESIGN_LK140, 2026-12-22): the worth ahead of the zone in the creature's facts line, the Drops Item header's words, a keystroke dropping the last query's later tab searches, an index finished while the window was closed searched on the next open, a creature's drop judged from the badge facts | NS-WIN-22's facts line order changed; the worth at 900 px, the header tip, the reopen after the index and the typed-over pick are not yet run in the client; NS-WIN-20's breakdown should read as before |
| IS-64 .. IS-70 | IR-IS-ADOPT, the library adoptions of the Item Search redesign (Ka0sAddonsCommonTasks docs/2026-12-21-IS_REDESIGN_LK140, 2026-12-22): the shared waypoint list with Chat only, TomTom by its folder and the saved choice migrated (LibKa0s#141, R14); the stand-down's WithdrawLoad and a failed Full (LibKa0s#155); the section order on the pooled ReorderPool (LibKa0s#161); kept settings bodies with the Waypoints probe (LibKa0s#160, R17); game icons cropped 0.08 (R10) | none is yet run in the client |
| IS-59 .. IS-60 | PL-R-ItemSearch review fixes (Ka0sAddonsCommonTasks docs/2026-12-19-PERF_LOADS_WINDOWS, 2026-12-20): no after-load work while switched off, Item Search's own Full load named | not yet run in the client |
| IS-58 | PL-IS-14, the section icon browser's bare title (Ka0sAddonsCommonTasks docs/2026-12-18-WINDOW_TITLES, follow-up 3) | the title bar is not yet seen in the client |
| IS-57 | PL-IS-14, the first creature tooltip's long frame named and cut (ItemSearch#14, 2026-12-20) | the A/B against a disabled Item Search, the first block's parts and the next-frame line are not yet run in the client |
| IS-51 .. IS-56 | PL-R-ItemSearch, the PERF_LOADS_WINDOWS run (Ka0sAddonsCommonTasks docs/2026-12-19-PERF_LOADS_WINDOWS, 2026-12-20): ForeverDB on the shared scheduler, the name warm, 5 ms badge steps, the Related read, the unfold search, view-only repaints | not yet run in the client |
| IS-50 | PL-R-ItemSearch, the search box's clear mark replacing the Clear button (LibKa0s#148, Ka0sAddonsCommonTasks docs/2026-12-19-PERF_LOADS_WINDOWS, 2026-12-20) | the "x", its tooltip, the click, the emptied box and the unchanged search delay are not yet run in the client |
| WH-1 .. WH-8 | WH-1, the Wowhead link (the owner's request of 2026-12-19) | the key over a bag item, a creature and a quest, the header button, the slash forms, the copy and paste into a browser, Escape and Close, and a rebind are not yet run in the client |
| WH-9 | WH-9, the Wowhead link window's look (the owner's request of 2026-12-22, FU-IS-WHBOX) | the fixed window with no grip or scroll bar, the one-line box and the centered Close button are not yet seen in the client |
| NS-WIN-1 .. NS-WIN-8 | NS-IS-03, the window as one browser (ItemSearch#10, Ka0sAddonsCommonTasks docs/2026-12-18-NPC_SEARCH, 2026-12-18) | the grouped search, the folds and sorts, the creature and quest panes, back and forward, the cross-links and the key over a creature are not yet run in the client |
| NS-WIN-9 .. NS-WIN-15 | NS-IS-04, the creature's tabs and the quest view (ItemSearch#10, 2026-12-18) | the creature's header, Nearest spawn, the tabs and their sorts, filters and Auction column, the quest view and the clicks through the history are not yet run in the client |
| NS-SET-1 .. NS-SET-7 | NS-IS-05, the Creatures page, the window's creature rows and `/sm npc` (ItemSearch#10, Ka0sAddonsCommonTasks docs/2026-12-18-NPC_SEARCH, 2026-12-18) | the page, its switches and dimming, the drops order, the search switches, the Drops tab's start order and the slash verb are not yet run in the client |
| NS-TM-1 .. NS-TM-5 | NS-IS-06, test mode's canned creatures (ItemSearch#10, 2026-12-18) | the canned groups, the creature sample tooltip, every state and the quest view in test mode are not yet run in the client |
| NS-DIAG-1, NS-DIAG-2 | NS-IS-06, the diagnostics' creatures section and the creature perf scenarios (ItemSearch#10, Ka0sAddonsCommonTasks docs/2026-12-18-NPC_SEARCH, 2026-12-18) | the creature index builds' real cost and a creature hover's cost are not yet measured in the client |
| NS-PERF-1 .. NS-PERF-4 | NS-FIX-3 and NS-FIX-4, the stepped creature index build (ItemSearch#10, Ka0sAddonsCommonTasks docs/2026-12-18-NPC_SEARCH, 2026-12-18) | the key over a creature after `/reload`, the first creature hover's hitch and the Drops tab's switch to Full's rows and the header's reading note are not yet run in the client |
| NS-PERF-5, NS-PERF-7, NS-PERF-8 | NS-FIX-8, the window's creature badges kept, the badge pass off the verdict engine's cache and score retry, Still need bounded (ItemSearch#10, the owner's `[TIMING]` log of 2026-12-19); NS-PERF-6 is superseded by NS-PERF-9 .. NS-PERF-11 | the show over a creature with hundreds of drops, the reopen, the quiet after and the hover are not yet run in the client |
| NS-PERF-9 .. NS-PERF-13 | NS-FIX-9, the virtual rows, the badges for the rows in view under a hard average cap, the Badge sort's fill, no stray index step, the long frame's heap figure (ItemSearch#10, the owner's second `[TIMING]` log of 2026-12-19) | the frame rate after the open, a fast scroll, the Badge sort's fill, every tab's rows and the index step and heap lines are not yet run in the client |
| NS-WD-12 .. NS-WD-14 | IS13-R2, the review's fixes (Still need off asks nothing, a profile switch restarts the Drops view, the filter tooltip) (2026-12-19) | the cheap cold hover with Still need off, the new profile's Drops sort with Reset hidden, and the filter tooltip with nothing hidden are not yet run in the client |
| NS-WD-9 .. NS-WD-11 | IS13-8, a tab's rows built when it is shown, and IS13-R, the review's fixes (the World drops filter on a profile switch, the funnel) (2026-12-19) | the Related count before selection and its rows on selection, the faster reopen, the filter following a profile switch, copy and reset, and the plain funnel are not yet run in the client |
| NS-WD-8 | IS13-7, Still need keeps the world recipes whatever Show world drops says (the owner's ruling of 2026-12-19) | the world recipes under Still need with the setting off and on are not yet read in the client |
| NS-WD-1 .. NS-WD-7 | IS13, a creature's world drops hidden by default (ItemSearch#13, 2026-12-19) | 7448's own drops and the note, the World drops filter both ways, Show world drops as the default, the creature tooltip's own drops, the badges and the Badge sort over the shown rows, the window show line and test mode's two world drops are not yet run in the client |
| NS-PERF-20 | NS-FIX-14, the badges read an item's vendors from ItemVendors alone, not ItemSources (LibKa0s#151) | the badges over 7444 and 7448 and the `badges in view` facts part are not yet read in the client |
| NS-PERF-19 | NS-DBG-2, the window show's paint parts in its `[TIMING]` line (the owner's question of 2026-12-19: where a reopen's some 65 ms of paint go) | the parts over 7458 are not yet read in the client |
| NS-PERF-18 | NS-FIX-13, the Badge sort's fill on the real time, not the frame rate (the owner's ruling of 2026-12-19) | the fill over 7444 at the owner's frame rate is not yet run in the client |
| NS-PERF-17 | NS-FIX-12, a creature's drop badge kept across the quest log updates that cannot change it (the owner's ruling of 2026-12-19) | the reopen after a quest change is not yet run in the client |
| NS-PERF-14 .. NS-PERF-16 | NS-FIX-10, a creature's drop badge never answers from an item the client has not loaded: pending, asked for once a window show, worked out again when it comes in (ItemSearch#10, the owner's report of 2026-12-19 over creature 7431) | the fresh `/reload` opens over 7431 and 7444 without a hover, and the closed window, are not yet run in the client |
| NS-TIP-10, NS-TIP-11 | NS-REV, the review's two NPC Search fixes: no index rebuild on a hover after a ForeverDB_Full load, and a quest under a collapsed log header still in your log (ItemSearch#10, 2026-12-18) | the hover after Full loads and the collapsed header are not yet run in the client |
| NS-TIP-1 .. NS-TIP-9 | NS-IS-02, the creature block on unit tooltips (ItemSearch#10, Ka0sAddonsCommonTasks docs/2026-12-18-NPC_SEARCH, 2026-12-18) | the Unit hook, its sections, the in-log marks, the first-hover load and index build, the gates and the refill are not yet run in the client |
| INSTALL-1 .. LOC-1, apart from IS-1 .. IS-24 (signed off 2026-11-28, ItemSearch#5) and WINDOW-7, WINDOW-8, IS-27, IS-39, IS-40, PANEL-1, PANEL-3, COMBAT-2 (owner-marked 2026-12-10) | the v0.1.0 scaffold | no client run has been recorded yet |
| IS-25 | review 2026-11-28-2, F-002 (the role font objects) | the restore-by-object change is not yet run in the client |
| NS-WIN-1, NS-WIN-2, NS-WIN-17, NS-WIN-18 | IR-IS-W2, the search tabs (Items, NPCs, Quests) under the box, one tab's search a keystroke, Enter on the open tab and "Indexing…" (ruling R6, LibKa0s#156, spec §3.2, Ka0sAddonsCommonTasks docs/2026-12-21-IS_REDESIGN_LK140, 2026-12-22) | NS-WIN-1 and NS-WIN-2 were rewritten from the fold-away groups, so any earlier result is cleared; the tabs, their counts and dimming, the pick, the session's tab, Enter and the Indexing note are not yet run in the client |
| NS-WIN-21, NS-WIN-12, NS-WIN-16, NS-SET-1, NS-SET-6, NS-WD-13 | IR-IS-W4, the creature's Drops tab as Item (with its icon, flex weight 3), Chance 120, Quest (flex weight 2), Verdict 76, Value 84 and the pin last; Vendor, Auction and Per kill folded into Value with its hover; the Auction column's switch retired by schema step 4 (ruling R8, spec §3.4, Ka0sAddonsCommonTasks docs/2026-12-21-IS_REDESIGN_LK140, 2026-12-22) | NS-WIN-12, NS-WIN-16, NS-SET-1, NS-SET-6 and NS-WD-13 were reworded from the Auction and Per kill columns, so any earlier result is cleared; the new columns, the icons, the Value hover and click, the widths at 900 px and the retired switch are not yet run in the client |
| IS-63 | IR-IS-W6, lazy item tabs: every tab's count from the cached facts with no row built, the open tab's rows alone at the show and each other tab on its first pick (spec §3.6, LibKa0s#157, Ka0sAddonsCommonTasks docs/2026-12-21-IS_REDESIGN_LK140, 2026-12-22) | the labels before a pick, the counts that hold on the first pick, a pick's rows and the cold show of a widely dropped item are not yet run in the client |
| IS-62, NS-WIN-22, NS-WIN-9, NS-WIN-13, NS-WIN-14, WINDOW-8 | IR-IS-W5, one column grammar on every item, creature and quest tab (the name with its icon first, the pin last, shared widths: Level 64, Chance 120, money 84, For you 110, Verdict 76, pin 28), the quest mark and the recipe glyph in the name cell, rank words on creature names, Worth per kill in the creature header's facts line (ruling R9, spec §3.5, Ka0sAddonsCommonTasks docs/2026-12-21-IS_REDESIGN_LK140, 2026-12-22) | NS-WIN-13 and NS-WIN-14 were reworded from the old columns, so any earlier result is cleared; NS-WIN-9 and WINDOW-8 carry a dated note; the new columns, icons, rank words, pins (a quest's at its giver, Related's), verdicts and the header line are not yet run in the client |
| NS-WIN-19, NS-WIN-20 | IR-IS-W3, the verdict panel for every item shown, held or not, and on a creature for its top drop or the Drops row clicked (ruling R7, spec §3.3, Ka0sAddonsCommonTasks docs/2026-12-21-IS_REDESIGN_LK140, 2026-12-22); NS-WIN-3 now expects the panel on a creature | the panel for an item you hold none of, "You have 0", the quest pane hiding it, the drop row's selection, the second click opening the item and the kept selection are not yet run in the client |
| IS-61 | IR-IS-W1, the window's default 1180 x 680, minimum 900 x 520 and 260 px left pane (ruling R9, spec §3.1, Ka0sAddonsCommonTasks docs/2026-12-21-IS_REDESIGN_LK140, 2026-12-22) | the new default on a fresh profile, the grip's new floor and a smaller saved size kept are not yet run in the client |
| NS-TIP-22 .. NS-TIP-24 | IR-IS-T5, the tooltip on LibKa0s-TooltipBlock-1.0's line roles and a rule between the creature block's sections (LibKa0s#142, ruling R16, spec §2.5, Ka0sAddonsCommonTasks docs/2026-12-21-IS_REDESIGN_LK140, 2026-12-22) | the role colors (the headings' brighter gold), the smaller note and hint, the section rules on held, switched and rescaled tooltips and the Separator line switch are not yet run in the client |
| NS-TIP-20, NS-TIP-21, NS-WIN-16, NS-WIN-21 | FU-IS-WORTH, worth per kill matches the Keep or Sell verdict: a drop counts at its auction net (after the 5% cut and the deposit) only when Compare with Auctionator prices is on and the verdict's rule says Auction, else its vendor price; a Prices tab change prices it again at once (owner call C4, lead call W1, Ka0sAddonsCommonTasks docs/2026-12-22-IR_FOLLOWUPS, 2026-12-22) | NS-TIP-20, NS-TIP-21 and NS-WIN-16 were rewritten and NS-WIN-21's Value hover reworded, so any earlier result is cleared; the net on the Value hover, the badge and Value agreeing, the switch and the Prices changes moving the figure at once are not yet run in the client |
| NS-TIP-1, NS-TIP-20, NS-TIP-21, NS-WIN-9, NS-WIN-16 | IR-IS-T4, worth per kill and Per kill at the best of vendor and auction, priced again once the auction house closes (ruling R5, Ka0sAddonsCommonTasks docs/2026-12-21-IS_REDESIGN_LK140, 2026-12-22; the rule is now FU-IS-WORTH's, the row above) | the "best of" sub-line, the header hover's Drops (vendor) and Drops (best), the Per kill column on an auction-priced drop and the figure following a scan are not yet run in the client |
| NS-TIP-2, NS-TIP-4, NS-TIP-12, NS-TIP-17 .. NS-TIP-19 | IR-IS-T3, item icons with the verdict edge on Top drops and Still need, no quest mark on drops and no check on Still need (ruling R4, Ka0sAddonsCommonTasks docs/2026-12-21-IS_REDESIGN_LK140, 2026-12-22) | the hung icons, their crop and 1 px edge in each verdict's tone, the neutral edge with the badge off, and the icons on a held, switched and rescaled tooltip are not yet run in the client |
| NS-TIP-2, NS-TIP-3, NS-TIP-11, NS-TIP-12, NS-TIP-15, NS-TIP-16 | IR-IS-T2, the creature block's short verbs and quest-log progress (`Compat.QuestObjectives`; rulings R2 and R3, Ka0sAddonsCommonTasks docs/2026-12-21-IS_REDESIGN_LK140, 2026-12-22) | the verbs, "loot 3/10" and "kill 4/8 · loot 3/10", the green finished objective and the rung that answers on WoW Forever (IS-7's open probe) are not yet run in the client |
| NS-TIP-2, NS-TIP-3, NS-TIP-11 .. NS-TIP-14 | IR-IS-T1, the creature block's quest marks in the game's convention (ruling R1, Ka0sAddonsCommonTasks docs/2026-12-21-IS_REDESIGN_LK140, 2026-12-22) | the `?` in your log, the green `?` and "turn in", the yellow and dim `!` with "from level N", and the check are not yet run in the client |
| IS-42 .. IS-45 | IS-9, quest relations in the tooltip and the window (ItemSearch#9, 2026-12-13) | the labeled lines, the unknown-quest line and the schema v2 fold are not yet run in the client |
| IS-49 | NS-FIX-6, a quest's source item names its quest (ForeverDB `qx` position 18, LibKa0s QuestsSourcingItem; the owner's smoke of 2026-12-18) | the carried quest item's Used in quest line, its Keep and the Quests tab's row and click are not yet run in the client |
| IS-46 .. IS-48 | IS-7, the section headings' icons (ItemSearch#7, 2026-12-14) | the shipped icons on WoW Forever, the browser, the picks and the stand-down are not yet run in the client |
| WINDOW-3, WINDOW-15 .. WINDOW-17 | TS-1 to TS-3, the canned set's twelfth item, Wanted Notice, and Tigerseye's quests and six sections (docs/test-sim/2026-12-14) | WINDOW-3's count moved from eleven to twelve, so its 2026-12-10 sign-off is cleared; the quest item tied to no quest, the completed quest and the six heading icons on one item are not yet run in the client |
| WINDOW-10 .. WINDOW-14 | MIN-IS, the window's fold to its title bar (the M6 minimize rollout, 2026-12-14; WINDOW-14 from its review, IS-M6REV) | the mark, the stored fold, the kept size and spot, what expands it and the folded test-mode word are not yet run in the client |
| WINDOW-14, WINDOW-22 | FF-3, the folded test-mode word moved to the library fold's marker (2026-12-15) | the word's new place after the title, its color and its skin repaint are not yet run in the client |
| WINDOW-18 .. WINDOW-21, PANEL-4, DIAG-6 | FF-1 and FF-2, the LibKa0s v1.134.0 re-vendor and the window fade (LibKa0s#98, Ka0sAddonsCommonTasks docs/2026-12-15-FADE_AND_FOLDED_MARKER, 2026-12-15) | the Window tab, the window's fade in and out, its reversal, 0 s, the switch off and the debug console's fade are not yet run in the client |
| WINDOW-23 | R8B-RV1 and R8B-GRIP, the LibKa0s v1.135.0 re-vendor and the locked window's hidden grip (Ka0sAddonsCommonTasks docs/2026-12-15-OWNER_FEEDBACK_ROUND8, 2026-12-16) | the grip hiding on every lock route, through a fold and a close, and the Lock frame tooltip are not yet run in the client |
| WINDOW-24, WINDOW-25 | TS-1 and TS-2, test mode's edges through the window fade and test mode expanding a folded, locked window (docs/test-sim/2026-12-16) | test mode's fade in and out, its reversal, the combat edge and the grip staying hidden on test mode's expand are not yet run in the client |
| DIAG-5 | RV133-IS, the LibKa0s v1.133.0 re-vendor (2026-12-14) | the debug console's minimize mark and fold are not yet run in the client |
| WINDOW-9, DIAG-4 | RV-IS, the LibKa0s v1.132.0 re-vendor (2026-12-13) | the real-name check and the perf capture's client line are not yet run in the client |
| WINDOW-6, IS-28 | RV124A-IS, the LibKa0s v1.124.0 adoptions (2026-12-01) | the library's SetArt, PlaceOr, FollowGrowth and HideFor are not yet run in the client |
| IS-29 | HB-IS, the section headers' marks on the library strip (2026-12-01) | the strip's spacing, badge and shown state are not yet run in the client |
| IS-30 .. IS-35 | TB-IS, the tooltip block on LibKa0s-TooltipBlock-1.0 (2026-12-01) | the library's hook, separator, line fonts, hung badge and columns, sweep and stand-down are not yet run in the client |
| IS-38 | audit 2026-12-08, IS-28 (a shift-click opening chat from addon code, events-frames-taint-§10) | whether the edit box Item Search opened is tainted for a later protected chat command is not yet measured in the client; no code change until it is |

## Release load check

- **REL-LOAD-1. The release build loads clean on each client (releasing-§2.B7).** With Lua errors on
  (`/console scriptErrors 1`, or BugSack), log in to the world on Retail, then `/reload`; repeat on WoW
  Forever. No Lua error and no taint warning at login or after the reload, on either client. **Fail:**
  any Lua error naming this addon or LibKa0s, at login or after the reload.
  Result: Retail: owner reported pass (2026-12-25); Forever: owner reported pass (2026-12-25)

## Rename to Search Master (ItemSearch#11, 2026-12-25)

Ka0s Item Search is now Ka0s Search Master: folder `SearchMaster`, saved data `SearchMasterDB` and
`SearchMasterPerfDB`, slash `/sm` and `/searchmaster`. Run these on a fresh install: the
`AddOns/SearchMaster` folder in place, no `AddOns/ItemSearch` folder, and neither `ItemSearch.lua` nor
`SearchMaster.lua` under `WTF/Account/<account>/SavedVariables/`.

- **SMR-1. AddOns list.** At the character screen open the AddOns list → Ka0s Search Master is listed
  with the new shield icon, and there is no Ka0s Item Search entry. Log in: no Lua error.
  Result: owner reported pass (2026-12-25)
- **SMR-2. New slash commands.** `/sm help` and `/searchmaster help` → the same command list, headed by
  the version. `/sm toggle` and `/searchmaster toggle` each open the window, and again close it.
  Result: owner reported pass (2026-12-25)
- **SMR-3. Old slash commands gone.** `/is help` and `/itemsearch help` → the game's own unknown-command
  line; the addon prints nothing and opens nothing. **Fail:** either one reaches the addon.
  Result: owner reported pass (2026-12-25)
- **SMR-4. Launcher logo.** The minimap button shows the new Search Master logo, and so does the
  addon's icon on a data broker display, if one is installed. The button's tooltip names Ka0s Search
  Master.
  Result: owner reported pass (2026-12-25)
- **SMR-5. Settings.** `/sm` → the settings open on the Ka0s Search Master category, its landing page
  showing the new logo. Under it the pages read General, Items, Creatures, Keep or Sell and Profiles,
  in that order; no page is named Item Search.
  Result: owner reported pass (2026-12-25)
- **SMR-6. Key bindings.** Options → Keybindings lists a Ka0s Search Master category with three keys:
  Toggle Search Master window (unbound), Search Master (Ctrl-Alt-S) and Show Wowhead link
  (Ctrl-Alt-W). Log in on a second character: Ctrl-Alt-S and Ctrl-Alt-W are set there too, on that
  character's first login, when those keys run nothing else.
  Result: owner reported pass (2026-12-25)
- **SMR-7. Fresh saved data.** Change one setting, then log out. `WTF/Account/<account>/SavedVariables/`
  now holds `SearchMaster.lua`, whose table is `SearchMasterDB` with the setting in it. Then copy an old
  `ItemSearch.lua` in beside it and log in: the addon still runs on its own settings, and nothing from
  `ItemSearchDB` shows up. **Fail:** any setting read from `ItemSearchDB`.
  Result: owner reported pass (2026-12-25)
- **SMR-8. The window, the tooltip and chat.** Open the window → its title reads Search Master (and
  the same in test mode, `/sm test`). Hover an item → the block's label line reads Search Master, and
  its last line reads `Ctrl-Alt-S: open in Search Master`. The addon's chat lines start with the cyan
  `[SM]` tag.
  Result: owner reported pass (2026-12-25)
- **SMR-9. Debug console and perf window.** `/sm debug` → the console's title reads Search Master, and
  `/sm diagnostics` writes its markers with Ka0s Search Master. `/sm perf` → the perf window's title
  reads Search Master.
  Result: owner reported pass (2026-12-25)
- **SMR-10. Keys carried over from Ka0s Item Search.** Before the first login under Search Master, with
  an old `bindings-cache.wtf` (account or character) that maps keys to `CLICK
  ItemSearchToggleWindow:LeftButton`, `CLICK ItemSearchKey:LeftButton` and `CLICK
  ItemSearchWowheadKey:LeftButton` (bind a key to each under Ka0s Item Search before the rename, or
  keep a pre-rename copy), log in → Options → Keybindings → Ka0s Search Master shows those same keys on
  Toggle Search Master window, Search Master and Show Wowhead link, and each works: the toggle key
  opens and closes the window, the Search Master key opens the item under the pointer, the Wowhead key
  opens the copy window. A Ctrl-Alt-S the old Item Search key held is on Search Master, not left
  "taken". `/reload` → the keys stay. **Fail:** a key that does nothing, or a key lost.
  Result: owner reported pass (2026-12-25)
