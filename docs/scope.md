# Scope — Ka0s Item Search

## What it does

Item Search answers two questions about any item on WoW Forever: where does it come from, and should
I keep it?

- an item-tooltip block: a Keep / Hold / Auction / Vendor / Toss badge, how sure it is, and the
  item's sources at a glance (drops, gathering nodes, vendors, quests, recipes, skinning), ranked for
  you and capped per section, with the Item Search key's hint;
- the Item Search window: search by name or item ID; where the item drops, how it is crafted or
  gathered, who sells it, which quests want or reward it, in sortable, filterable tabs; recorded
  vendor prices and Auctionator prices; map waypoints to a source (TomTom, Item Search's own arrow, or a chat line alone);
  and the verdict panel explaining the badge's score, for the item shown, held or not, or a creature's
  top or selected drop;
- your upgrade verdict on gear and a new collectible's, from `LibKa0s-Verdict-1.0`, the same engine
  Drop Watcher judges loot with, configured on the addon's own Keep or Sell page;
- the profession window's recipes the shipped table lacks, learned as you open it, and the vendor
  prices you see, recorded;
- NPC Search (ItemSearch#10): the same question for a creature. A block on creature tooltips (its
  quests, yours first; its top drops with their badges; what you still need from it; worth per kill;
  what it sells, trains and skins into; its rank and spawns), and the window as one browser over
  items, creatures and quests, with back and forward and the creature's Drops, Quests, Where,
  Related, Sells, Trains and Skinned into tabs, configured on the Creatures page;
- test mode, which shows a canned item set, and canned creatures and quests, without ForeverDB.

Everything Drop Watcher's Item Search did at the split (DropWatcher#19) is here; Drop Watcher keeps
none of it.

## What it deliberately does not do

- **Retail.** The addon is Forever-only by owner decision; Retail does not list it (clients-§9).
  ItemSearch#1 tracks a Retail data source.
- **Group loot.** Watching drops, rolls and other players' gear is Drop Watcher's job.
- **Read Drop Watcher's data.** It never reads `DropWatcherDB`, never depends on Drop Watcher and has
  no presence hook either way (library-stack-§6); players start fresh.
- **Ship ForeverDB.** The item, NPC and quest data come from the separate ForeverDB addon, an
  optional dependency read through `LibKa0s-ForeverDB-1.0`; without it the addon says so and stays
  quiet.
- **Pickpocket loot.** ForeverDB has no pickpocket table, so NPC Search lists kill loot alone.
- **A simulator.** Test mode is the preview; there is no Sim mode (design ruling R7).
- **Move or delete items.** The badge is advice: Item Search never moves, sells or deletes an item,
  and when it is not sure it never says Toss.
- **Load ForeverDB at login.** ForeverDB loads once, on first use (clients-§11): the first item hover
  asks for it and the load runs the next frame, never inside the tooltip's post call; the window's
  first open loads it at once. Never in combat, and never while Item Search is off or in test mode.
