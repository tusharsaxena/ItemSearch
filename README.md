# Search Master (Forever)

![Interface](https://img.shields.io/badge/Forever-1.60.1-brown)
![CurseForge Version](https://img.shields.io/curseforge/v/1864875)
<br>
![License](https://img.shields.io/badge/License-MIT-orange)
![Standard](https://img.shields.io/badge/Ka0s-WoW_Addon_Standard-yellow)
![Tests](https://img.shields.io/badge/Tests-982%2F982_passing-green)

![Search Master: Every item and creature, where it comes from and what it's worth](https://media.forgecdn.net/attachments/2491/602/searchmaster-showcase-gif.gif)

Ka0s Search Master tells you two things about any item: where it comes from, and whether you should
keep it. Every item tooltip gets a short block listing where the item drops, which herbs, veins or
fishing spots give it, who sells it, which quests want it and which recipes use it, topped by a badge
that says **Keep**, **Hold**, **Auction**, **Vendor** or **Toss**. Press a key over any item and the
Search Master window opens on it, with every source in a table you can sort and filter and a map pin
on each row that points you there.

The badge weighs what the item is still good for to this character: its quests, your recipes, an
upgrade for your gear, a collectible you don't have yet, and what it sells for at a vendor or on the
auction house. It's advice only, and Search Master never moves, sells or deletes anything.

WoW Forever only. It reads its item, drop and quest data from the ForeverDB addon, which exists only on WoW Forever.

## Screenshots

**_Where does it come from, and is it worth keeping?_**

![Where does it come from, and is it worth keeping?](https://media.forgecdn.net/attachments/2491/603/searchmaster-showcase-01-jpg.jpg)

**_The answer is already on the tooltip_**

![The answer is already on the tooltip](https://media.forgecdn.net/attachments/2491/604/searchmaster-showcase-02-jpg.jpg)

**_Items, creatures, quests, one search_**

![Items, creatures, quests, one search](https://media.forgecdn.net/attachments/2491/605/searchmaster-showcase-03-jpg.jpg)

**_Keep it, or sell it?_**

![Keep it, or sell it?](https://media.forgecdn.net/attachments/2491/606/searchmaster-showcase-04-jpg.jpg)

**_Every creature, inside out_**

![Every creature, inside out](https://media.forgecdn.net/attachments/2491/607/searchmaster-showcase-05-jpg.jpg)

**_Know a creature before you pull it_**

![Know a creature before you pull it](https://media.forgecdn.net/attachments/2491/608/searchmaster-showcase-06-jpg.jpg)

**_Nine skins, one click_**

![Nine skins, one click](https://media.forgecdn.net/attachments/2491/609/searchmaster-showcase-07-jpg.jpg)

## Usage

### Getting started

Install the ForeverDB addon alongside Search Master (the CurseForge app adds it for you) and hover any
item: in your bags, a chat link, the loot window or another addon's tooltip. ForeverDB loads a few
seconds after you log in, and a hover before then starts the load and shows nothing. After that, a
thin line and a **Search Master** label appear under the game's own lines, with the badge on the
right. Then come the item's sources, three rows each with the most useful first: drops with their
chances, gathering nodes with the skill each needs, your faction's vendors, quests (with the game's
`!` and `?` marks, and how the item ties to each: Starts quest, Drop for quest, Used in quest or
Reward from), the recipes it goes into with their skill levels, and what it's skinned from. The last
line names the key that opens the item in the window, `Ctrl-Alt-S: open in Search Master`.

### The keep-or-sell badge

The badge carries a score out of 100 for how sure it is (`Auction 100` is a clear call, `Hold 15` a
guess while something is still unknown), and a line or two under it say why. When it says to sell, it
picks between **Vendor** and **Auction**. With Auctionator installed, an item says Auction when the
price Auctionator last saw, less the auction house's cut and your deposit, beats the vendor price by
more than 10%, and both prices sit on their own lines under the badge (`Vendor: 80s`, then `Auction:
~1g 20s`). A bound item, or one Auctionator has no price for, says Vendor. For gear, the upgrade check
uses Pawn when you have it and your own stat weights when you don't.

### The Search Master window

Hover an item and press **Ctrl-Alt-S** to open the Search Master window on it; with nothing under the
pointer the key opens or closes the window. Search Master sets Ctrl-Alt-S once, and only if that key
isn't already bound. If it's taken, pick your own on Settings → General → Keybindings, where a second
binding, Toggle Search Master window, starts unbound. `/sm toggle` and the minimap button's
right-click menu open the window too (`/sm show` and `/sm hide` only open or only close it), and `/sm
search linen` (or an item id, as in `/sm search 2589`) searches from chat. `/sm disable` switches the
whole addon off until `/sm enable`.

Search by name or item id. The results list items, creatures and quests in separate groups; click any
of them anywhere in the window to open it, and the back and forward arrows beside the title step
through what you opened. An item opens on the Drops from, Gathered from, Sold by, Quests, Crafting and
Skinned from tabs, a quest on its Start and end, Objectives and Rewards tabs. Each is a table you can
sort by any column, filter and reset. While an item is shown, the bottom 40% of the left column
repeats its badge with the reasons spelled out and how many you have, even none; for a creature or a
quest the search results take the whole column.

### Waypoints and the window's frame

The map pin on a row sets a waypoint: TomTom's arrow when TomTom is installed, Search Master's own
arrow when it isn't, or only a chat line naming the place if you pick Chat only. Settings → Items →
Waypoints holds that choice and the look of Search Master's arrow.

Drag the window by its title and resize it from the corner. The lock mark at its top right (or `/sm
lock` and `/sm unlock`) holds it in place and hides the corner grip, and the minimize mark beside it
folds it to its title bar and back. It remembers its size, spot, tab and whether it was folded. The
window fades in and out; Settings → General → Window turns the fade off or sets its length, from 0 to
1 second (0.2 by default).

### Creatures

Creatures get the same treatment. Hover one and its tooltip gains a **Search Master** block with its
level, rank and spawn count, the quests in your log first (each with your progress on what this
creature gives, such as "3/10 Okra (48%)" with its drop chance), its other quests, its top drops with
their badges (a drop one of your quests needs comes first), the recipes, pets, mounts and toys you
still lack from it, what a kill is worth on average, and what it sells, trains or skins into. Press
the Search Master key over a creature, or type `/sm npc` and a name or id, and the window opens on it
with Drops, Quests, Where, Related, Sells, Trains and Skinned into tabs and a Nearest spawn button
that sets a waypoint. Settings → Creatures turns the block or any of its sections off, or shows it
only while you hold Shift, Ctrl or Alt.

### Creature drops

Each drop row shows the item, its chance, the quest it is for, its verdict and its Value: what it adds
to a kill on average, at its vendor price or, when the verdict says Auction, at its auction price
after the cut and deposit. Hover a Value to see both prices.

A creature lists its own drops: those with a chance of 0.1% or more, and every quest drop. The world
drops ForeverDB gives every creature of a level band stay hidden until you turn on the Drops tab's
World drops filter, or Show world drops on Settings → Creatures → Contents. Also hidden by default are
common turn-in quests (ones that reach a creature only through a widely dropped trade good) and
world-drop recipes (patterns 20 or more creatures drop). The same Contents tab brings them back (Hide
common turn-in quests under Quests, Include world-drop recipes in Still need under Drops), and its
Always hide and Never hide lists hide or keep single quests. Pickpocket loot isn't listed, because
ForeverDB doesn't record it.

### Wowhead links

Press **Ctrl-Alt-W** over an item, a creature or a quest, in your bags, the world or the window, and a
small window shows its Wowhead link already selected: Ctrl+C copies it. The Wowhead button in the
window's header does the same for what the window shows, and `/sm wowhead npc 7448` (or `item`,
`quest`, or a bare item id) works from chat. Ctrl-Alt-W is set the way Ctrl-Alt-S is: once, and only
if the key is free.

### Test mode and looks

Test mode shows all of this without ForeverDB. Turn it on with `/sm test`, the Test mode box on
Settings → General → Master controls, or the minimap menu. The window opens on twelve sample items
with made-up sources, enough to show every tab and all five badge words on any character, with a
sample tooltip beside it. An amber band under the window's title and a *Test data* line in the block
mark the samples. Type `/sm test` again, or enter combat, to turn it off.

`/sm skin` opens the skin picker, which also appears the first time you log in and shows the window in
test mode while it's up, so you can see each skin on it. **Apply** saves your pick; close the picker
without it and your old skin stays. Each section heading in the tooltip and the window carries a small
icon. Pick your own on Settings → Items → Contents → Section icons (a game icon, a raid marker or a
glyph in any color), or press Reset icon to put the original back.

Everything else is on the addon's page under Settings → AddOns, which `/sm` on its own (or `/sm config`) opens, and `/sm
help` (or `/searchmaster help`) lists every command.

## How the search and the badge work

- ForeverDB holds the game's items, creatures, vendors and quests. Search Master loads it a few seconds after you log in, once the game is idle, or sooner on your first hover or when you first open the window, and never in combat. With the tooltip block and the window both off, it never loads.
- For each item it collects the sources from ForeverDB and from its own recipe and gathering lists, then puts the best ones for you first: spots in your zone, quests already in your log, recipes you know and can still skill up on. Vendors your side can't use go last.
- It adds what it sees for itself. Opening a vendor writes down the price of everything that vendor sells, so a later search names it, and opening a profession window teaches it any recipe its own list is missing.
- The badge's word comes from how useful the item still is to this character. When nothing gives it a reason to stay, the price decides between Auction and Vendor. While something is still unknown (ForeverDB loading, the item's details, Pawn's score) the badge says Hold with a low score and works the word out again once that arrives.
- ForeverDB (Full), if you have it, knows where far more creatures and vendors stand, so more rows get a zone and a map pin. It is large (some 80 MB), so Search Master loads it only on the window's first open of a session and never in combat. Set Load ForeverDB (Full) on Settings → Items → Search Master window to Never to keep it from loading at all.

## FAQ

| Question | Answer |
|----------|--------|
| I used it when it was called Item Search. Where did my settings go? | Item Search was renamed Search Master, and its saved data has a new name, so it starts on defaults. To keep your old settings and recorded prices, log out and open `WTF/Account/YourAccountName/SavedVariables/`. Rename `ItemSearch.lua` to `SearchMaster.lua`, then inside it rename `ItemSearchDB` to `SearchMasterDB` and `ItemSearchPerfDB` to `SearchMasterPerfDB`. Your keys carry over by themselves: at login, any key you had on the three Item Search keys (Toggle window, the Item Search key, the Wowhead key) moves to the matching Search Master key. `/is` is now `/sm`. |
| Does it work on Retail? | No. It reads ForeverDB, which only exists on WoW Forever, so the game doesn't list it on Retail. |
| Do I need ForeverDB? | For the tooltip block and name search, yes. Without it the window still searches by item id and shows the recipes an item goes into. |
| Why does the badge say Hold with a low score? | It's still waiting on something: ForeverDB loading, the item's details, or Pawn's score. The badge updates when that arrives. |
| Will it ever sell or delete my items? | No, the badge is only advice. And when Search Master isn't sure about an item, it won't tell you to toss it. |
| Can I get Auction prices without Auctionator? | No. Without Auctionator every sale says Vendor. The auction length, the house's cut and how much the auction must beat the vendor by are on Settings → Keep or Sell → Prices. |
| How does it decide gear is an upgrade? | Through Pawn when Pawn is installed, otherwise through your own stat weights on Settings → Keep or Sell → Weights, where you can also import a Pawn scale. Unwanted types, on the same page, marks the item types that should never count as an upgrade for you. |
| Why don't I see the other faction's vendors? | Hide the other faction's vendors is on by default (Settings → Items → Contents). The tooltip counts them on one line, and the window's Sold by tab shows them when you turn off its Only my faction filter. |
| Can I make the tooltip block shorter? | Yes. Settings → Items → Item tooltip sets Rows per section, and Only while holding Shift shows the block only when you want it. The Contents tab turns single sections off and changes their order. |
| Why does a creature show no block on the first hover? | ForeverDB loads a few seconds after you log in, and then Search Master builds the creature lists it reads, never in combat. A hover before that only starts the work, so hover it again a moment later. Players and pets never get a block. |
| Can it show which quest rewards an item? | Yes. The Quests section lists every quest the item ties to, and each line says how: Starts quest, Drop for quest, Used in quest or Reward from. A quest item ForeverDB links to no quest reads Quest item (quest unknown). |
| Can I change how the badge looks? | Settings → Items → Badge sets its font size and outline. Untick Use the skin's colors there to give each word its own text and background color. |
| Why won't the settings open in combat? | The game protects its settings window during combat, so `/sm config` prints a gray line instead of opening it. Try again once combat ends. |

## Troubleshooting

| Symptom | Fix |
|---------|-----|
| No block on item tooltips | Check that ForeverDB is installed and enabled, and that Add Search Master to item tooltips is ticked on Settings → Items → Item tooltip. A hover before ForeverDB has loaded, in the first few seconds after login, shows nothing, so hover the item again. |
| Ctrl-Alt-S does nothing | It was already bound to something else, so Search Master left it alone. Pick a key for Search Master on Settings → General → Keybindings. |
| The window won't move or resize | It's locked, and a locked window has no corner grip. Click the lock mark at its top right, or type `/sm unlock`. |
| Chat says Search Master's window is switched off | Tick Enable the Search Master window on Settings → Items → Search Master window. Test mode needs the window too. |
| I only see sample items | Test mode is on. Type `/sm test`, or untick Test mode on Settings → General → Master controls. |
| Every command says the addon is disabled | Type `/sm enable`. |
| The minimap button is gone | Tick Minimap button on Settings → General → Master controls. |
| Something looks wrong and I want to report it | Follow [Reporting a bug](#reporting-a-bug) below. |

## Reporting a bug

- Type `/sm debug on` and reproduce the bug.
- Type `/sm diagnostics`.
- If the debug window isn't open, open it with `/sm debug`. Press **Copy**, copy the entire output, and include it with your bug report.

The report is added after the debug trace in the same window, so one copy carries both.

## Issues and feature requests

Bugs, ideas and planned work all go in the GitHub issue tracker:
[https://github.com/tusharsaxena/SearchMaster/issues](https://github.com/tusharsaxena/SearchMaster/issues).
Please file reports there rather than in comments, so nothing gets lost.

## Version History

| Version | Date | Highlights |
|---|---|---|
| 2.2.0 | 2026-12-26 | - Item Search is now Search Master, typed as `/sm` or `/searchmaster`. Your key bindings carry over, but settings and recorded prices start fresh; the FAQ shows how to bring the old ones across<br>- Hover a creature to see its quests, its own drops, what it is worth per kill, and what it sells, trains or can be skinned into. The window now opens items, creatures and quests, with back and forward, and Items, NPCs and Quests search tabs<br>- The creature tooltip hides common turn-in quests, shows your progress on quests in your log, and lists a Still need section of the recipes, pets, mounts and toys you have not collected yet<br>- Press Ctrl-Alt-W over an item, creature or quest to get its Wowhead link<br>- ForeverDB loads and its search indexes build a little at a time after login, so opening the window or hovering a creature no longer stalls the game |
| 2.1.0 | 2026-12-17 | - Added how each quest ties to the item, in the tooltip's Quests section and the window's Quests tab: Starts quest, Drop for quest, Used in quest or Reward from. A quest item that ForeverDB ties to no quest reads Quest item (quest unknown)<br>- Added an icon to each tooltip section heading and to the window's section header. Pick one per section on Settings > Item Search > Contents > Section icons<br>- Added a minimize button that folds the Item Search window to its title bar. A locked window now hides its resize grip and its corner no longer resizes it<br>- Added a Window tab under General that sets how long the Item Search window and the library's windows take to fade in and out, or turns fading off<br>- Made ForeverDB a required relation on CurseForge, so the CurseForge app installs it with Item Search |
| 2.0.0 | 2026-12-13 | - First release, for WoW Forever. Added an Item Search block to item tooltips with where the item drops, how it is made or gathered, what it sells for and a Keep / Hold / Auction / Vendor / Toss badge<br>- Added the Item Search window on Ctrl-Alt-S, with its tabs, waypoints through TomTom or the built-in arrow, and a verdict panel for items you hold<br>- Added vendor prices recorded at merchants and Auctionator prices, shown on separate Vendor and Auction lines<br>- Added settings for tooltip text sizes, section order, the badge's look and skins, on a settings page with a Contents tab<br>- Added a test mode that shows every badge word, every tab and the verdict panel on any character |

## Credits

The window's icons and sorted-column triangles are drawn from [Open Iconic](https://github.com/iconic/open-iconic) by Waybury (MIT), and the waiting hourglass, the recipe glyphs, the quest check, the badge icons, the (?) help mark in the window, the waypoint pin and the filter and sort icons from [Phosphor](https://phosphoricons.com) by Phosphor Icons (MIT). The ring drawn in place of an item icon that isn't known yet is `help` by Sbed from [Game-icons.net](https://game-icons.net) (CC BY 3.0, changed from the original: rasterized, its background removed and recolored white). The Section icons browser offers the whole of all three sets as glyphs, so every icon ships, each set with its license text and credits beside it. The Game-icons.net marks (CC BY 3.0) are by Andy Meneely, Aussiesim, Carl Olsen, Caro Asercion, Cathelineau, Catsu, DarkZaitzev, Delapouite, Faithtoken, Felbrigg, GeneralAce135, Guard13007, HeavenlyDog, Irongamer, John Colburn, John Redman, Kier Heyl, Lorc, Lord Berandas, Lucas, Pepijn Poolman, Pierre Leducq, PriorBlue, Quoting, Rihlsul, Sbed, SeregaCthtuf, Skoll, Sparker, SpencerDub, Starseeker, Viscious Speed, Willdabeast, Zajkonur and Zeromancer, and every one was changed the way `help` was. `AUTHORS.txt` names each mark's author, and the icon browser's tooltip does too.
