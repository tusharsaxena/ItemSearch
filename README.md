# Ka0s Item Search

![WoW](https://img.shields.io/badge/WoW-Forever_1.60.1-purple)
![License](https://img.shields.io/badge/License-MIT-orange)
![Standard](https://img.shields.io/badge/Ka0s-WoW_Addon_Standard-yellow)
![Tests](https://img.shields.io/badge/Tests-547%2F547_passing-green)

WoW Forever only. It reads its item, drop and quest data from the ForeverDB addon, which exists only on WoW Forever, so there is nothing for it to read on Retail.

Ka0s Item Search looks up any item for you: where it drops, how it is crafted or gathered, who sells it, what it fetches at a vendor or on the auction house, and whether it would be an upgrade for your character. It used to be a part of Ka0s Drop Watcher and now stands on its own, so you don't need Drop Watcher installed to use it. Settings live under the game's Settings, AddOns, Ka0s Item Search, and `/is` (or `/itemsearch`) opens them.

## Usage

### The tooltip

With the ForeverDB addon installed, every item tooltip gets a short block at the bottom, in your bags, chat links, the loot window and other addons' tooltips alike. It opens under a thin line with the label **Item Search** and a badge on the right that says what to do with the item: **Keep**, **Hold**, **Auction**, **Vendor** or **Toss**, with a score out of 100 for how sure it is of that word (`Auction 100` is a clear call, `Hold 15` a guess while something is still unknown), and a line or two on why, each row of the block under a small bullet. The word comes from what the item is still good for to this character: its quests, your recipes, an upgrade, a new collectible. It's advice only: Item Search never moves, sells or deletes anything, and when it isn't sure it never says Toss. The badge's size, an optional outline (off by default) and each word's text and background colors are settings, and so are the sizes of the label, the section headings and the rest of the block (Settings, Item Search, on the Badge and Item tooltip tabs).

Under the badge come the item's sources, three rows each by default, the most useful to you first: where it drops with the chances, the herbs, veins and fishing spots it's gathered from with the skill each needs, who sells it (your faction's vendors, with a count of the rest), the quests that want it (with the game's own `!` and `?` marks), the recipes it goes into (with their skill levels in their colors) and what it's skinned from. The last line names the key that opens Item Search on it, `Ctrl-Alt-S: open in Item Search`.

An item worth selling says **Vendor**, unless you have the Auctionator addon and the price it last saw, less the house's cut and the deposit, beats the vendor's by more than 10%: then it says **Auction**, with the vendor's price and the auction's each on its own line under the badge (`Vendor: 80s`, then `Auction: ~1g 20s`, the auction figure already less the cut and the deposit), in the tooltip and the window alike. A bound item, or one Auctionator has no price for, always says Vendor.

The upgrade part of the verdict is the same engine Ka0s Drop Watcher judges your loot with, so the two addons agree. It uses Pawn when you have it, else your own stat weights, set under Settings, Keep or Sell.

### The window and the key

Hover an item and press **Ctrl-Alt-S** to open the Item Search window on it. With nothing under the pointer the key opens or closes the window. Item Search sets Ctrl-Alt-S once, and only when that key isn't already bound to something else; if it's taken, pick your own under Options, Keybindings, Ka0s Item Search, or on the Keybindings tab of the General settings page. `/is toggle`, `/is search` followed by a name or an item id, a second key binding (Toggle Item Search window, unbound to start with) and the minimap button's menu open it too.

Search by name or item id, and the item's facts sit in tabs (Drops from, Gathered from, Sold by, Quests, Crafting, Skinned from), each a table you can sort by any column, filter and reset. A map pin on a row sets a waypoint there: TomTom's when it's installed, otherwise Item Search's own small arrow. When you hold the item, the bottom of the left column shows the same badge with the reasons explained. The window remembers its size, its spot and the tab you picked; the lock mark at its top right stops it moving (`/is lock`, `/is unlock`).

Item Search writes down the price of everything a vendor sells when you open one, so the next search of that item names it. When you open a profession window, it learns any recipe the shipped table lacks.

### Test mode and skins

Test mode shows sample items, without needing ForeverDB: turn it on with `/is test`, the Test mode checkbox on the General page, or the minimap menu. The window opens on eleven sample items with invented sources, enough to show every tab, every badge word (Keep, Hold, Auction, Vendor and Toss) and the verdict panel on any character. A sample tooltip shows the block beside it, and an amber band under the title says you are looking at sample content. Turning it off, or entering combat, puts everything back. With the Item Search window switched off, test mode does not start: you get the window's "switched off" line and the checkbox stays unticked.

`/is skin` opens the skin picker. While it is up the window shows in test mode, so you can see each skin on it; Apply saves your pick.

## How it works

- ForeverDB loads the first time Item Search needs it: the first item you hover, or the first time you open the window. Never at login, and never in combat (it waits for the fight to end). The first hover after a login shows no block; the next one does. ForeverDB (Full), if installed, loads the first time you open the window in a session, never in combat (it is large, some 80 MB, and you can tell it never to load).
- Without ForeverDB the tooltip shows nothing of Item Search, and the window still finds an item by id and shows its recipes.
- Item Search keeps its own settings, separate from every other addon. Nothing is copied over from Drop Watcher, so you start fresh.
- When you disable the addon (`/is disable`, or Enabled in the minimap menu), it stops completely: the window closes, the tooltip block goes and nothing runs until you enable it again with `/is enable`.

## FAQ

| Question | Answer |
|---|---|
| Does it work on Retail? | No. It reads ForeverDB, which only exists on WoW Forever, so the game does not list it on Retail. |
| Do I need Drop Watcher? | No. Item Search is its own addon now and runs without it. |
| Will my Item Search settings from Drop Watcher carry over? | No. Item Search keeps its own settings and starts fresh; your recorded vendor prices start over too. |
| Do I need ForeverDB? | For the tooltip block and name search, yes. Without it the window still searches by item id and shows recipes. |
| Why does the badge say Hold with a low score? | Something it needs is still unknown: ForeverDB loading, the item's info, or Pawn's score. It works it out again once it is known. |

## Troubleshooting

| Symptom | Fix |
|---|---|
| No block on item tooltips | ForeverDB isn't installed or enabled, or Add Item Search to item tooltips is off (Settings, Item Search). The first hover of a session loads ForeverDB and shows nothing: hover the item again. |
| Ctrl-Alt-S does nothing | It was already bound to something else, so Item Search left it. Bind the Item Search key under Options, Keybindings, Ka0s Item Search. |
| The window won't move | It is locked. Click the lock mark at its top right, or type `/is unlock`. |
| Every command says the addon is disabled | Type `/is enable`. |
| The minimap button is gone | Tick Minimap button on the General page. |
| Something looks wrong and I want to report it | Follow [Reporting a bug](#reporting-a-bug) below. |

## Reporting a bug

- Type `/is debug on` and reproduce the bug.
- Type `/is diagnostics`.
- If the debug window isn't open, open it with `/is debug`. Press **Copy**, copy the entire output, and include it with your bug report.

The report is added after the debug trace in the same window, so one copy carries both.

## Issues and feature requests

Ideas and problems go on the GitHub issues page, https://github.com/tusharsaxena/ItemSearch/issues. That list is what the work gets planned from, so please file there rather than in comments.

## Version History

| Version | Date | Highlights |
|---|---|---|
| 0.1.0 | unreleased | - Ka0s Item Search's first build, moved out of Ka0s Drop Watcher: the item tooltip block and its Keep / Hold / Auction / Vendor / Toss badge, the Item Search window with its tabs, waypoints and verdict panel, recorded vendor and Auctionator prices, the Ctrl-Alt-S key, test mode, skins and the settings panel<br>- The tooltip block's rows all take a bullet, its text is a point smaller (the label, the headings and the body each have a size setting), a sale's prices sit on their own Vendor and Auction lines, and the badge's size, an optional outline and each verdict's colors are settings |

## Credits

The window's icons and sorted-column triangles are drawn from [Open Iconic](https://github.com/iconic/open-iconic) by Waybury (MIT), and the waiting hourglass, the recipe glyphs, the quest check, the verdict badges, the verdict panel's (?) help mark, the waypoint pin and the filter and sort icons from [Phosphor](https://phosphoricons.com) by Phosphor Icons (MIT). The ring drawn in place of an item icon that isn't known yet is `help` by Sbed from [Game-icons.net](https://game-icons.net) (CC BY 3.0, changed from the original: rasterized and recolored white). Only the icons the addon draws are shipped, with their license text and credits beside them.
