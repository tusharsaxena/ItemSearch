# Scope — Ka0s Item Search

## What it does

Item Search answers two questions about any item on WoW Forever: where does it come from, and should
I keep it?

- an item-tooltip block: a Keep / Hold / Auction / Vendor / Toss badge, how sure it is, and the
  item's sources at a glance;
- the Item Search window: search by name or item ID; where the item drops, how it is crafted or
  gathered, who sells it, which quests reward it; recorded vendor prices and Auctionator prices; map
  waypoints to a source;
- your upgrade verdict on gear, from `LibKa0s-Verdict-1.0`, the same engine Drop Watcher judges loot
  with, configured on the addon's own Comparison page.

The first commits ship the scaffold those features plug into: the window, test mode, skins,
settings, the launcher and the key binding. The features are ported from Drop Watcher next.

## What it deliberately does not do

- **Retail.** The addon is Forever-only by owner decision; Retail does not list it (clients-§9).
  ItemSearch#1 tracks a Retail data source.
- **Group loot.** Watching drops, rolls and other players' gear is Drop Watcher's job.
- **Read Drop Watcher's data.** It never reads `DropWatcherDB`, never depends on Drop Watcher and has
  no presence hook either way (library-stack-§6); players start fresh.
- **Ship ForeverDB.** The item, NPC and quest data come from the separate ForeverDB addon, an
  optional dependency read through `LibKa0s-ForeverDB-1.0`; without it the addon says so and stays
  quiet.
- **A simulator.** Test mode is the preview; there is no Sim mode (design ruling R7).
