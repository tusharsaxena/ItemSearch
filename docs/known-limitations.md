# Known limitations — Ka0s Search Master

What Search Master does not do, or does only in part. Moved out of ARCHITECTURE.md's Known Limitations on
2026-12-25, when that section passed the hub's ~60-line limit (documentation-§3).

- WoW Forever only: Retail does not list the addon (ItemSearch#1 tracks a Retail data source).
- No settings, recorded prices or key binding carry over from Drop Watcher's Item Search: the
  addon starts fresh (library-stack-§6).
- Without ForeverDB the tooltip block is absent and the window searches by item id alone (with the
  shipped recipe table's Crafting tab); ForeverDB_Full adds map spots and is some 80 MB while loaded.
- ForeverDB loads through the library's shared scheduler, idle some 5 s after login (performance-§14),
  so a hover after that shows the block at once. A hover or an open before it asks for the load, which
  runs on a later frame (the window paints "ForeverDB: loading…" meanwhile); the load itself is still a
  one-time hitch of the 12 MB load, at a moment the player is idle. The item-name index (no stepped form
  in the library) is built once in a frame of its own after the creature steps (docs/performance.md).
- LibKa0s-Recipes-1.0's recipe index (some 3 MB, the first item hover's crafting rows read it) is built
  at the idle moment, a step a frame (`IS.StartRecipeIndex`, the `ItemSearch-recipes` WhenIdle job queued
  at the stand-up; FU-IS-STUT1). A hover before it finishes still builds the rest in its own frame (the
  library's sync fallback), and so does any other first lookup (`/sm diagnostics`' recipe count).
- The gathering nodes' skills are typed in from the classic values and keyed by the English node
  names: a localized client reads "?" for a node's skill (smoke IS-16, LOC-1; probe P-LOC1).
- The Wowhead key reads a quest from GameTooltip's own data (`Enum.TooltipDataType.Quest`) or from a
  quest log entry under the mouse (a `questID` on the entry, or the 1.12-style `QuestLogTitle<n>`
  button). Which of these WoW Forever's quest log and quest tooltips give is not measured (smoke
  WH-3); the window's own quest rows always count. A chat link's pinned tooltip is never a hover.
- WoW Forever's auction deposits (5%, 20%, 60% by length) are assumed from the Classic house's rule,
  never measured: the client's GetAuctionDeposit needs an item in the sell slot (probe P-AH1,
  `docs/forever-probes.md`).
- The tooltip badge judges and prices the hovered link (its item level and suffix, IS-39), but the
  window's verdict panel is id-based: it judges the base item rebuilt from the id, so a suffixed or
  upgraded variant can read differently there. Whether WoW Forever produces suffix or bonus links at
  all is unverified (smoke IS-37).
- Recorded vendor prices are account-wide and keyed by vendor alone, so a reputation discount is
  not modeled: a price recorded at a discount reads as that vendor's price for every character
  until a later visit overwrites it (`modules/ItemSearchPrices.lua`).
- The badge's gear part waits for Pawn to score an item when the scorer is Pawn; until then the badge
  carries no gear part and is worked out again a second on (Review Focus 2).
- The tooltip block's lines cache (ItemSearch#4) was built before the client's refill rate of a held
  tooltip was measured. Smoke IS-20 passed (ItemSearch#5, 2026-11-28), but no `tooltipBlock` capture
  numbers are recorded in the repo yet; a `/sm perf` run recorded as a perf-analysis bundle would add them.
- A quest line names the item's relation from what ForeverDB links (IS-9, ItemSearch#9): Starts quest
  (`start`), Drop for quest (a `qx` objective that also has drop rows), Used in quest (any other
  objective, or the quest's source item: `qx` position 18, the item the quest hands over at accept
  and wants back at the turn-in, read through the library's `QuestsSourcingItem`, NS-FIX-6) and
  Reward from (`rew`). A source item is Used in quest even when creatures drop it; a quest the item
  both starts and is the source item of reads one Starts quest line. The verdict scores a source
  item's quest like an objective's (in your log: Keep), and a quest the item starts counts once.
  There is no "Given by quest" line, and the quest view does not list a quest's source item (the
  library's `QuestInfo` does not answer position 18). A quest item ForeverDB links to no quest
  (Wanted Notice 221314 has only `item` and `drop` rows) reads "Quest item (quest unknown)": the gap
  is ForeverDB's data, and Search Master keeps no quest seed of its own (the owner's ruling).
- A creature's world drops are hidden by chance alone (ItemSearch#13): a drop of its own that ForeverDB
  records with no chance, or under 0.1%, reads as a world drop unless a quest wants it. The Drops tab's
  World drops filter and Show world drops show them. The Related tab's "Drops your quest items" still
  lists every creature that drops a quest item, so a gem a quest asks for (Star Ruby, under 0.1%) brings
  some 1,500 creatures. Since IS13-8 their rows are built only when the Related tab is selected (some
  10-14 ms offline, once a show), but the groups themselves are read on a creature's first show of a
  session (`NPC.RelatedOf`, some 11-18 ms offline), because the tab's count needs them: the largest part
  left in a creature's first open (docs/performance.md, *A tab's rows built when it is shown*).
- NPC Search has no pickpocket loot: ForeverDB carries no pickpocket table, so a creature's drops are
  its kill loot alone.
- A creature's window badges past the first ones fill as their rows come into view (NS-FIX-9): a row
  scrolled into view reads a muted `...` for a few frames, more when a badge is dear (in game some 19 ms
  each, one every third frame). The Badge sort needs every badge, so picking it fills them all at about
  half the real time (NS-FIX-13), some 5 s over 577 drops at 4 ms a badge, longer when badges are
  dearer (at 19 ms a badge some 22 s), and the frame rate falls meanwhile (300 fps to about 150): the header reads "Reading badges: n left" meanwhile, the rows not in yet are
  listed last, and the tab sorts once when the last is in. A window badge does not wait for Pawn: it
  reads the verdict engine's judge without the engine's score retry, so a gear drop Pawn has not scored
  yet reads its badge with no gear part (as the tooltip's first answer does) until the creature is shown
  again after the memo's retry time. A cold badge reads the item's vendors alone (`ItemVendors`,
  NS-FIX-14, LibKa0s#151), never its drop rows: before, `ItemSources` built and sorted 365,655 source
  rows over creature 7444's 577 drops, some 98% of a cold badge's facts, for two vendors.
- The window's tables paint only the rows in view (NS-FIX-9). A very fast scroll paints the rows that
  came in during that frame's scroll event; the client's own layout of the rows painted is outside Search
  Master's timing lines.
- The Skinning skill a creature needs is worked out by the classic rule from its level (level 20 or
  less: (level - 10) x 10, at least 1; above 20: level x 5), since ForeverDB has no column for it.
  WoW Forever's own requirement is not probed.
- Worth per kill is each drop's chance times its vendor sell price (the client's, else ForeverDB's
  `iprice`), or its auction net when the Keep or Sell verdict's own rule says Auction (owner call C4,
  FU-IS-WORTH; quest items and unpriced items count 0), plus the money ForeverDB's `gold` table records
  as the average per kill. The net is Auctionator's last scanned price after the house's cut and the
  deposit, and the drop is judged by `NS.ItemSearchAuction.Via` over the facts the badge reads, so a
  drop's Value and its Verdict badge never disagree: with Compare with Auctionator prices off, without
  Auctionator, for a bound item, with no price, or with a net short of the margin, the drop counts at
  the vendor's. A creature's kept figure is priced again when the auction house closes (Forever's
  Auctionator has no database-update callback), so a scan's new prices reach it then, and at once when
  a Prices tab setting changes (`IAU.Restamp`). It is an average over the recorded kills, not a forecast; the window's hover
  on the figure shows the smallest-to-largest range and the kill count.
- The Related tab's "Same family" is a heuristic: creatures that share the first word of the name and
  a spawn zone. It can pair unrelated creatures that share a first word.
- A creature hover before the idle load (above) shows nothing for about half a second: ForeverDB loads
  on a later frame, then the creature indexes step over some 25 frames (5 ms each), and the block shows from
  the next hover after that. In combat the steps pause until combat ends. Spawn counts and the Where
  tab are fuller with ForeverDB_Full loaded (the library's Spots).
- Two load hitches remain, and both are the client's own `LoadAddOn` of a data addon: ForeverDB's
  (some 0.5 s and 110-130 MB of Lua heap, measured offline over the real data at v2026.12.14.248) at
  the scheduler's idle moment some 5 s after login, or sooner on the first item or creature hover or
  the window's first open, and ForeverDB_Full's (some 0.8 s and
  210 MB) on the window's first open of a session. Search Master cannot spread a `LoadAddOn` across
  frames. Everything Search Master adds after them is stepped: the creature indexes build over Full in
  some 165 frames of about 5 ms each (some 0.9 s in all, +85 MB of heap during the build, garbage
  included; the packed drops index keeps some 38 MB). Until that build ends, the window's creature
  tabs show the base's rows (or none, the first time), then Full's.
- When Full's index build ends with the window on a creature, the repaint reads every shown drop's
  item facts afresh over Full (the item cache was emptied by Full's load): some 0.1 s for a creature
  with 77 drops, once.
- Nearest spawn measures yards only where the client's map reads answer; a creature on another
  continent is named with no distance. The quest view draws its three parts (Start and end,
  Objectives, Rewards) as tabs of the window's own kind rather than the mockup's stacked sections, so
  their clicks, tooltips and pins behave as every other tab's.
- A creature in your log's quest is matched by quest id: the set is read from the quest log after each
  `QUEST_LOG_UPDATE`. Repeatable turn-ins are grouped by title, so two different repeatables that
  share a title read as one row.
