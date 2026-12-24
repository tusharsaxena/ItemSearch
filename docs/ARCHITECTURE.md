# Architecture — Ka0s Item Search

The engineer brief and the hub of the doc set (documentation-§3). Topic detail lives in the pages the
Documentation map lists; this file keeps a summary and one link per topic.

## Overview

Ka0s Item Search answers "what is this item and should I keep it?" for any item on WoW Forever: an
item-tooltip block with a Keep / Hold / Auction / Vendor / Toss badge, and the Item Search window
(where the item drops, how it is crafted or gathered, who sells it, recorded vendor and Auctionator
prices, map waypoints, and your upgrade verdict). It began inside Ka0s Drop Watcher (DropWatcher#17)
and was split out as its own addon (DropWatcher#19, design
`DropWatcher/docs/superpowers/specs/2026-11-27-itemsearch-split-design.md`). The "is this an upgrade
for me" engine is `LibKa0s-Verdict-1.0`, shared with Drop Watcher, never copied.

**Clients: WoW Forever only, by owner decision (2026-11-27, clients-§2, clients-§9).** The data
source, the ForeverDB addon, exists only on WoW Forever, so the addon's core has nothing to read on
Retail. The TOC carries `## Interface: 16001` with `## AllowLoadGameType: camelot` and
`## ExcludeLoadGameType: standard`. Retail support is tracked in ItemSearch#1 (transferred from
DropWatcher#18).

**Brand: the bare addon name inside the addon's own windows, by owner decision (2026-12-04).** The
Item Search window (its test-mode title too), the debug console and the perf window are titled
`C.BRAND_SHORT` ("Item Search"). "Ka0s Item Search" (`C.BRAND`) stays where the addon is named
among others or as a whole: the TOC `## Title` (the AddOns list), the top-level settings page and
the settings strings, chat lines, the launcher/LDB label, the skin picker's owner label, the
TomTom waypoint source, the key binding header and the diagnostics markers.

v2.0.0, the first release, is the born-compliant scaffold (the Ace3 substrate, the LibKa0s setup files, one descriptor
and one degradation stub each) with Drop Watcher's Item Search ported onto it whole (plan task C3):
the tooltip block and its badge, the Item Search window, ForeverDB's load and ForeverDB_Full,
recorded vendor prices, Auctionator prices, waypoints, the profession window's learner, the Item
Search key, test mode's canned set, and the verdict's settings from `LibKa0s-Verdict-1.0`'s drop-in
section (R10), on the page the 2026-11-29 settings reorg renamed from Comparison to Keep or Sell. The verdict's gear and collection parts come from this addon's own
`client = "forever"` instance of the major (`core/VerdictSetup.lua`).

No data is migrated from Drop Watcher: `library-stack-§6` forbids reading another addon's
SavedVariables, so players start fresh (design ruling R5).

**NPC Search (ItemSearch#10, 2026-12-18).** Item Search answers the same question for a creature:
a second tooltip block, on unit tooltips, lists the quests the creature belongs to (the ones in your
log first, in the owner token `is.inLog`), its top drops with their verdict glyphs and the quest drops
marked, the drops you would still collect, its worth per kill, what it sells or trains, what it skins
into and its rank and spawn count. The window becomes one browser over items, creatures and quests:
one search box lists all three in groups, the right pane shows one subject (an item, a creature with
its seven tabs, or a quest view), and back and forward walk a session history of 50 subjects. Every
creature read goes through LibKa0s-ForeverDB-1.0's creature lookups (its `ForeverDBCreatures`
secondary, v1.136.0: `DropsOf`, `QuestsOf`, `SearchNPCs`, `SearchQuests`, `VendorItems`, `Services`,
`Rare`, `Money`, `ItemPrice`, `Trains`, `SkinsInto`, `QuestInfo`, with `PrepareIndexes` and
`IndexStatus`), so Item Search reads no ForeverDB row position of its own. The settings are the
Creatures page (`settings/CreatureRows.lua`). The design and its calls are the run's
(Ka0sAddonsCommonTasks `docs/2026-12-18-NPC_SEARCH/03_SPEC.md`); the window keeps the title "Item
Search" (the rename is ItemSearch#11).

## Module Map

Every file, its responsibility and why the TOC orders it as it does: [module-map.md](module-map.md).
In short: `core/` holds the identity, the constants, the one setup file per LibKa0s major (Media,
Env, Core, Skin, Bus, Widgets, Pool, Lifecycle, Perf, DebugLog, Launcher, ForeverDB, Verdict), the
AceAddon entry with the event dispatcher (`core/ItemSearch.lua`), the store (`core/Database.lua`), the
compat layer (`core/Compat.lua`, `core/CompatSearch.lua`) and `NS.Recipes`, the LibKa0s-Recipes-1.0
seam over the recipe table and the gathering nodes (`core/RecipesSetup.lua`, ItemSearch#8); `defaults/Profile.lua` is the defaults tree; `modules/`
holds the model, the tooltip block and its lines cache (`modules/ItemSearchTipCache.lua`, one entry
per tooltip, ItemSearch#4; the block's kept content is a LibKa0s-TooltipBlock-1.0 block), its text
sizes (`modules/ItemSearchTipFonts.lua`, the roles and sizes the block's LineFont draws, the gap line under
every section heading in both blocks at `C.ITEM_SEARCH.TIP_HEAD_GAP` points among them, FU-IS-HEADGAP, and the
same gap above every heading, FU-IS-HEADGAP2, the only thing parting sections in either block (no rule
between the creature block's sections, FU-IS-HEADGAP3); the library
block puts every font string back on a clear or a hide), the badge's look and frames (`modules/ItemSearchTipBadge.lua`,
one builder for the tooltip's pill and the verdict panel's), the creature block's hung item icons
(`modules/ItemSearchTipIcons.lua`, IR-IS-T3; the name's room after each icon measured on a hidden probe in the line's
font, FU-IS-GAP2), the badge, the window and its pure halves, the UI helpers, test mode and
the diagnostics sections, and NPC Search's files (the creature model `modules/NPCSearchModel.lua` and
its cache `modules/NPCSearch.lua`, the creature block `modules/NPCSearchTip.lua` and its lines cache,
the window's history, groups and subject pane, the creature's tabs, rows and pane, test mode's canned
creatures) and the Wowhead link (`modules/Wowhead.lua`: an item's, creature's or quest's address on
WoW Forever's Wowhead pages in a small fixed window of its own (a line, a one-line box, Close), from the Wowhead key, the subject
header's Wowhead button or `/is wowhead`); `settings/` holds the schema, the slash table, the row makers and
the settings pages.

Libraries (`library-stack-§3`, vendored under `libs/`): Ace3 (AceAddon, AceEvent, AceTimer, AceDB,
AceDBOptions, AceConsole, AceGUI, AceConfig), LibStub, CallbackHandler-1.0, LibSharedMedia-3.0,
LibDataBroker-1.1 and LibDBIcon-1.0 (the launcher), and LibKa0s v1.141.0, whole, its icon catalog
included (`LibKa0s icons: all`, IS-7: the Section icons rows' browser offers every glyph), and its WoW Forever
data files too (`LibKa0s forever: yes`: `libs\LibKa0s\LibKa0sForever.xml`, listed in the TOC right after
`LibKa0s.xml`, loads ForeverDB, Recipes and the gathering nodes; library-stack-§7). The addon wires Core, Env, Media, Skin, Bus, Schema, Widgets, Pool, Lifecycle, Perf,
DebugLog, Slash, Options, Launcher, Compat (`IsSecret`), ForeverDB, Verdict, Recipes (the recipe table and the gathering nodes, through
`core/RecipesSetup.lua`), Tooltip (the placers,
`PlaceOr`, `FollowGrowth` and `HideFor`, through `modules/RowTooltip.lua`), TooltipBlock (the item
tooltip's block: `HookType`, the readers and one `NewBlock`, `modules/ItemSearchTip.lua`; the creature
block is a second `HookType`, for the Unit data type, drawn through the same block,
`modules/NPCSearchTip.lua`),
IconBrowser (the section headings' icons, `core/IconBrowserSetup.lua`; the browser is Options'
`O.IconChooser` lease, IS-7) and WaypointArrow (Item Search's arrow, and since IR-IS-ADOPT the shared
waypoint list of LibKa0s#141: `Resolve` over auto, tomtom, arrow and chat, TomTom told by its folder
name, `AddTomTomWaypoint`, the one chat line `SetLine`, `ProviderValues` for the Waypoints row and
`MigrateProvider` for schema step 5; `modules/ItemSearchWaypoint.lua`). Game icon art is cropped by
the library's `ICON_CROP` (0.08, skinning-§11, R10): Core's `SetIcon` on the window's item header,
match rows and tab cells and the tooltip's hung drop icons, Widgets' `IconText` for a section
heading's game icon (`modules/ItemSearchHeadIcons.lua`); glyphs are drawn whole. The window's section headers carry their Filter, Sort and Reset
marks on Widgets' `HeaderButtons` strip (`modules/ItemSearchGrid.lua`), and the block's `Separator` takes its
pixel from Core's `PixelSize`. Optional addons, each presence-guarded at its one read
([compat-layer.md](compat-layer.md)): ForeverDB, ForeverDB_Full, Auctionator, Pawn; TomTom is read
through LibKa0s-WaypointArrow-1.0 (by its folder name, its `AddWaypoint` under pcall).

### Per-client features

Every feature serves WoW Forever; the addon is Forever-only by owner decision and carries no
`clients` declaration (clients-§4, clients-§9).

## Settings Schema

One schema (`settings/Schema.lua`, on LibKa0s-Schema-1.0) drives the panel, the CLI and resets; the
single write seam is `NS.SetByPath`. Profile rows live under `ItemSearchDB.profiles.<name>`, the
installation's rows under `ItemSearchDB.global`. Every row, default and migration:
[schema.md](schema.md).

The tooltip's look rows (2026-11-28): the block's text sizes (`tooltip.labelSize` 14,
`tooltip.headingSize` 12, `tooltip.bodySize` 11, read per paint after the lines cache) and the verdict
badge's look (`tooltip.badgeSize` 10, `tooltip.badgeFlags` `""` (no outline), `tooltip.badgeColorsFromSkin`
on, `tooltip.badgeColors.<look>.text` / `.background` per verdict), the badge's read by both the
tooltip and the window's verdict panel; a badge row's change empties the badge memo
(`IST.ForgetLooks`) and repaints the window. The section headings' icons (IS-7, ItemSearch#7):
`tooltip.icons` and `tooltip.iconColors`, map rows keyed by section and written whole, the player's
pick in front of each tooltip heading and the window's section header alike
(`modules/ItemSearchHeadIcons.lua`; the shipped icons are `C.ITEM_SEARCH.HEAD_ICONS`); the escape is
kept per pick, and the lines cache keys on both tables. The recipe glyphs, quest marks and badge
icons are semantic and stay fixed (the owner's ruling, 2026-12-13). The panel rows:
[settings-panel.md](settings-panel.md).

NPC Search's rows (schema v3, 2026-12-18): the creature block's `creatures.*` (its switch, under
`tooltip.enabled`; the modifier, always / Shift / Ctrl / Alt; the top drops order; Hide gray drops;
Show world drops (`creatures.worldDrops`, ItemSearch#13: the block's and the window's Drops tab's default);
leave out other factions', races' and classes' quests; group repeatable turn-ins; Hide common turn-in
quests (`creatures.hideCommon`) and the Always hide and Never hide quest lists (`creatures.questHide`,
`creatures.questShow`), ItemSearch#15, new keys with no schema step; Include world-drop recipes in Still
need (`creatures.stillNeedWorld`, ItemSearch#16, a new key with no schema step); one switch per
section, In your log among them, `creatures.sections.inLog`, ItemSearch#17) and the window's `window.searchItems`, `.searchNPCs`, `.searchQuests` and `.dropsSort`, on the
Creatures page. Rows per section stays the item block's `tooltip.rows`. The v2 → v3 step is a no-op
that stamps the version: the rows arrive with their defaults and no stored value moves. The v3 → v4
step (IR-IS-W4, ruling R8) removes `window.auctionColumn` from every stored profile: the Drops tab's
Vendor, Auction and Per kill columns folded into one Value column, so the Auction column's switch went
with its row. The v4 → v5 step (IR-IS-ADOPT, LibKa0s#141, R14) runs a stored `waypoints` through
LibKa0s-WaypointArrow-1.0's `MigrateProvider` with the ItemSearch map: auto, tomtom and arrow keep their
meaning, anything off the shared list reads as auto, and nothing stored writes nothing. The v5 → v6 step
(ItemSearch#17, IS17-1) writes the creature block's In your log section (`inLog`) just before `quests` in
a stored `creatures.sectionOrder`, reading the gaps AceDB leaves in a stored array (an entry equal to the
default's is stripped at logout) from the v5 default and writing the list back whole; nothing stored
writes nothing, so the default (In your log first) stands.

Kept settings bodies (IR-IS-ADOPT, LibKa0s#160, R17): the Item Search and Creatures pages render with
`keep` (`settings/Pages.lua`), so a tab click, a skin change and a profile switch (`reloadProfile`
refreshes the panels under `O.ViewSwitch(nil, ...)`) re-show a tab's body and run its refreshers.
Each page's Sections list (FU-IS-SECTLIST, `settings/SectionList.lua`: a row a section, its drag handle
and an enabled checkbox) is LibKa0s-Widgets-1.0's pooled `ReorderPool` (LibKa0s#161), built once with its
host and bound again on each render; the Waypoints tab takes a `KeepProbe` on the choice whose value
shows or hides the arrow's rows. The Keep or Sell page is not kept: its Weights and Unwanted types
tabs are LibKa0s-Verdict-1.0's host tabs, which vouch for no faithful re-show (a library follow-up).

Named non-setting state (architecture-§5): the window's `profile.window.point`, `.size`, `.tab` and
`.minimized` (owner `modules/ItemSearchWindow.lua`; `minimized` is the window folded to its title bar by
the minimize mark, MIN-IS), the recorded `global.prices` (`modules/ItemSearchPrices.lua`),
the learned `global.learnedRecipes` (`modules/ItemSearchLearn.lua`) and `char.keyDefaulted` and
`char.wowheadKeyDefaulted` (`modules/ItemSearchKey.lua`); each owner and writer is in [schema.md](schema.md)'s Writers table.
LibDBIcon also writes its own `minimapPos` into `global.minimap`, the table the Minimap button row
shares. NPC Search stores nothing beyond its settings: the window's history of subjects, each group's
fold and sort, each creature or quest tab's view state and the tab picked last per subject kind live
for the session only.

Structural registries: `NS.FEATURE_EVENTS` (every game event, `{ event, method }` rows appended at
load, registered once each by the dispatcher in `core/ItemSearch.lua`) and `NS.STAND_DOWN` /
`NS.STAND_UP` (each module's teardown and rebuild step, run by the latch's two callbacks).

## Message Bus

Two messages, declared once in `core/Bus.lua` as `NS.MSG.<KEY>` through LibKa0s-Bus-1.0's strict
catalog, so a misspelled constant raises.

| Constant | Wire name | Sender | Payload | Consumers |
|---|---|---|---|---|
| `TEST_MODE_CHANGED` | `Ka0s_ItemSearch_TestModeChanged` | `core/ItemSearch.lua` (`NS.ToggleTestMode`, `OnEnterCombat`) | on (boolean) | `modules/TestMode.lua` (the canned set and the sample tooltip, or their end) |
| `GEAR_CHANGED` | `Ka0s_ItemSearch_GearChanged` | `core/VerdictSetup.lua` (the verdict engine's `onChange("gear")`) | none | `modules/ItemSearchVerdictPanel.lua` (works the breakdown out again) |

## Slash Commands

`/is` and `/itemsearch`, one LibKa0s-Slash-1.0 dispatcher over `NS.COMMANDS` (`settings/Slash.lua`):
`help`, `config`, `skin`, `show`, `hide`, `toggle`, `search`, `npc`, `wowhead`, `lock`, `unlock`, `test`, `enable`,
`disable`, `list`, `get`, `set`, `reset`, `resetall`, `debug`, `diagnostics`, `perf`, `version`. The bare
command opens the settings panel. While disabled, every verb but the library's live set refuses on
one line. The table with each verb's handler and refusal: [slash-dispatch.md](slash-dispatch.md).

## Event Subscriptions

Every event is a `NS.FEATURE_EVENTS` row; `NS.RegisterRuntime` (`core/ItemSearch.lua`) registers each
event once, its one handler directly or, for an event two rows share, the dispatcher
(`OnSharedFeatureEvent`, each handler under pcall).

| Event | Declared in | Handler | Why |
|---|---|---|---|
| `PLAYER_REGEN_DISABLED` | `core/ItemSearch.lua` | `OnEnterCombat` | combat ends test mode (preview-mode) |
| `PLAYER_ENTERING_WORLD` | `modules/ItemSearch.lua` | `OnItemSearchWorld` | the Item Search key's one-time default (it loads nothing: LibKa0s-ForeverDB-1.0's scheduler loads ForeverDB at its idle moment, performance-§14) |
| `PLAYER_REGEN_ENABLED` | `modules/ItemSearch.lua`, `modules/ItemSearchLearn.lua`, `modules/NPCSearch.lua`, `modules/NPCSearchBadges.lua`, `core/VerdictSetup.lua` | `OnItemSearchRegen`, `OnItemSearchLearnRegen`, `OnNPCSearchRegen`, `OnNPCSearchBadgesRegen`, `OnVerdictEvent` | the item-name warm, the key and the reads that waited out combat (the scheduler waits out combat for the loads itself, on its own frame); the creature indexes' stepper and the window's badge pass, which waited out combat, step again the next frame; the engine's held bag read |
| `ADDON_LOADED` | `modules/ItemSearch.lua` | `OnItemSearchAddonLoaded` | ForeverDB_Full loaded by another addon: the per-item cache and the spot memo emptied once (NPC Search's creature, related and quest caches with them, through `IS.Invalidate`), never a load of ours, whatever `fullDB` says (IS-38) |
| `TRADE_SKILL_SHOW`, `TRADE_SKILL_LIST_UPDATE` | `modules/ItemSearchLearn.lua` | `OnItemSearchTradeSkill` | the profession window's recipes, learned |
| `MERCHANT_SHOW`, `MERCHANT_UPDATE`, `MERCHANT_CLOSED` | `modules/ItemSearchPrices.lua` | `OnItemSearchMerchant*` | the vendor's prices, recorded (debounced) |
| `QUEST_LOG_UPDATE`, `QUEST_TURNED_IN`, `SKILL_LINES_CHANGED`, `TRADE_SKILL_SHOW`, `PLAYER_LEVEL_UP`, `NEW_RECIPE_LEARNED`, `NEW_MOUNT_ADDED`, `NEW_PET_ADDED`, `NEW_TOY_ADDED`, `AUCTION_HOUSE_CLOSED`, `SPELLS_CHANGED` | `modules/ItemSearchVerdict.lua` | `OnItemSearchVerdictEvent` | `AUCTION_HOUSE_CLOSED` also moves the auction scan stamp (`NS.ItemSearchAuction.Stamp`, IR-IS-T4), so a creature's kept static facts are priced again for its worth per kill; the badge's memo goes stale (and with its generation the creature block's kept lines, `modules/NPCSearchTipCache.lua`); `QUEST_LOG_UPDATE` and `QUEST_TURNED_IN` are quest-only bumps, so a creature's drop badge that reads no quest state is kept (NS-FIX-12) |
| `QUEST_LOG_UPDATE` | `modules/NPCSearch.lua` | `OnNPCSearchQuestLog` | NPC Search's set of quest ids in your log goes stale; it is read again once, on its next ask (`NS.Compat.QuestLogIDs`), so a burst of updates costs one read; the verdict's generation moves, so each in-log quest's objectives (`NS.NPCSearch.Objectives`, the creature tooltip's progress, IR-IS-T2) are read again once on the next hover |
| `GET_ITEM_INFO_RECEIVED`, `ITEM_DATA_LOAD_RESULT` | `modules/NPCSearchBadges.lua`, `modules/NPCSearch.lua` | `OnNPCSearchBadgesItem`, `OnNPCSearchNeedItem` | an item Item Search asked the client for came in: the window's pending badge (NS-FIX-10), or a Still need candidate the creature tooltip judged uncached (ItemSearch#16, IS16-3: the held creature lines let go and the open creature tooltip refreshed, a frame later, out of combat) |
| `BAG_UPDATE_DELAYED`, `PLAYERBANKSLOTS_CHANGED`, `QUEST_LOG_UPDATE`, `QUEST_TURNED_IN`, `SKILL_LINES_CHANGED`, `TRADE_SKILL_SHOW`, `PLAYER_LEVEL_UP`, `NEW_RECIPE_LEARNED`, `AUCTION_HOUSE_CLOSED` | `modules/ItemSearchVerdictPanel.lua` | `OnItemSearchPanelEvent` | the verdict panel repaints (throttled) |
| `PLAYER_EQUIPMENT_CHANGED`, `BAG_UPDATE_DELAYED`, `SPELL_TEXT_UPDATE`, `NEW_MOUNT_ADDED`, `NEW_PET_ADDED`, `NEW_TOY_ADDED`, `NEW_RECIPE_LEARNED`, `SKILL_LINES_CHANGED`, `TRAIT_CONFIG_UPDATED`, `CHARACTER_POINTS_CHANGED`, `PLAYER_LEVEL_UP` | `core/VerdictSetup.lua` | `OnVerdictEvent` | the verdict engine's own: one row per name `lib.EventsFor("forever")` lists (LibKa0s-Verdict-1.0's instance events on WoW Forever), none when the library is absent |

The tooltip blocks are two `TooltipDataProcessor` post calls, not events: the item block's for the
Item type (`modules/ItemSearchTip.lua`) and NPC Search's creature block's for the Unit type
(`modules/NPCSearchTip.lua`), each hooked through LibKa0s-TooltipBlock-1.0's `HookType` on the first
OnEnable, unhooked by a stand-down (which also releases everything the block hung) and hooked again
by a stand-up. Every registration goes through `NS.SafeRegisterEvent`
(events-frames-taint-§1); a refused name lands in `NS.rejectedEvents`, which the `[Init]` summary and
the diagnostics report print. The stand-
down unregisters every event and message and cancels every timer: the AceTimer ones, and each
one-shot a module arms (the after-load work, the item-name warm, Full's repaint, the creature
indexes' stepper, the creature pane's Related read, the window's unfold search, the window's badge pass, the window's uncached-item retry, Still need's arrivals' refresh and the verdict
panel's retry and throttle), which are `C_Timer.NewTimer` handles
for that reason, never `C_Timer.After` (slash-commands-§7, IS-26). The stand-up re-registers from
current state.

## Taint Notes

Nothing touches a protected function or a secure frame. The window and its rows are plain frames;
both key bindings click plain, non-secure buttons. The tooltip block writes into the game's tooltip
from a TooltipDataProcessor post call (LibKa0s-TooltipBlock-1.0's `HookType` trampoline; no
hooksecurefunc on a secure method) and skips a forbidden or non-writable tooltip (`TB.Writable`); its
own work is never re-entered (the block's `Guard`). The one-time
default key calls SetBinding only out of combat (it is #nocombat; in combat the try waits for
`PLAYER_REGEN_ENABLED`). Item Search never loads ForeverDB or ForeverDB_Full itself: LibKa0s-ForeverDB-1.0's
shared load scheduler does, out of combat, on a frame of its own, never inside a tooltip post call or a
window open (performance-§14). `IS.Schedule` gives it Item Search's wish at the stand-up (the base at the
idle moment some 5 s after login, Full on use) and `IS.Ask` turns a hover, a key or an open into a
`RequestLoad` that lands on a later frame. Only an open window asks for ForeverDB_Full: its close and the stand-down withdraw the ask (`IS.UnwantFull`), so a
hover never loads Full, even after a window opened and closed in test mode (IS-27). The stand-down also
calls the library's `WithdrawLoad(host)` (LibKa0s#155) after recording the "never" wish, so a base or
Full load still armed for Item Search alone is canceled rather than landing for a stood-down addon. A
`FullStatus()` of "failed" (a `LoadFull` this session failed, Item Search's or another addon's) settles
the window's ask: Full is not asked again until a `/reload`, the Load ForeverDB (Full) row dims, the
footer reads "Full did not load" and the diagnostics line carries `fullReason`. The settings
panel never opens in combat (the library refuses, options-ui-§2).

**Common turn-in quests (ItemSearch#15).** A quest reaches a creature that is not its giver, ender or
kill target through the drops it wants; when every one of those is a trade good 100 or more creatures
drop (`C.ITEM_SEARCH.COMMON_DROPPERS`; LibKa0s-ForeverDB-1.0's `ItemSourceCounts`, read from whatever is
loaded, the base and Full once it is in) and none is a quest item, the quest is a common turn-in
(`NPC.CommonTurnIn`, the owner's live rule: no shipped list, so nothing to re-derive per build).
`NPC.LiveQuests` leaves it out of the creature tooltip's Quests by the owner's precedence (a quest in your
log, Never hide, Always hide, the rule while `creatures.hideCommon` is on) and hands the left-out rows to
`NPC.LiveDrops`, so Top drops' quest marks and order, Worth per kill and the in-log line do not change.
The tooltip says nothing of them (the owner's option A). The window's facts keep them, marked `common`,
behind the Quests tab's Common turn-ins filter. The counts are memoized per item for the session
(`modules/NPCSearch.lua`), emptied when ForeverDB_Full comes in or the reader changes.

**In your log (ItemSearch#17, the owner's rulings of 2026-12-24).** Every quest in your log, ready to turn
in too, leaves the creature tooltip's Quests for a section of its own, In your log
(`creatures.sections.inLog`, on), first in `NT.ORDER`. Each quest is a block (`NT.Lines`' `inLogLines`):
the title line (the quest's mark and title in `is.inLog`, the green `?` and the good tone once ready; no
level, nothing on the right), then one objective sub-line per objective the creature answers
(`NPC.QuestProgress`, which carries the objective's own text and a loot objective's item id): a loot one
reads "3/10 Okra (48%)", the creature's drop chance for that item in `IS.Percent`'s words ("(?)" unknown),
a kill one "4/20 Harvest Golem slain". A ready quest has one "turn in" sub-line; a quest the creature only
gives or takes in (or one whose objectives the client did not answer) one muted relation sub-line
("starts here", "ends here", "loot", "kill"). A sub-line's color says how far along it is (option A):
four owner tokens, `is.objTodo` (0/Y, #ff8080), `is.objProgress` (X/Y or no count, #ffe680), `is.objDone`
(Y/Y, #7dff7d) and `is.objTurnIn` ("turn in", #80d8ff), C.TONE's `objTodo`, `objProgress`, `objDone` and
`objTurnIn`; the count is always written, so no state rests on color alone. Top drops' "for <quest> (in
your log)" line keeps its words and takes the tone of that quest's objective for the item (`objDone` for
a ready quest, `objProgress` with none matching). A sub-line starts under the title's first letter: the
title's lead (indent, mark, space) is measured at paint on the icon room's probe, the spacer asked at
that width corrected as FU-IS-GAP2's room is (`NS.ItemSearchTipIcons`' THE LEAD, kept per tooltip, font
and lead; `C.ITEM_SEARCH.TIP_ICON.LEAD` asked when no measure answers). The section's cap
(`tooltip.rows`) and its "and N more" count quests, not lines; an empty section draws no heading. Quests
keeps every other row (to pick up, too low, done while Hide completed quests is off). The window's Quests
tab is unchanged; it already lists the quests in your log first.

The creature block (NPC Search) keeps the same rules on the Unit post call. The creature id comes from
the unit's GUID (`data.guid`, else the tooltip's `GetUnit` through `UnitGUID`), and the GUID meets
`IsSecret` before any string work (`NS.Compat.CreatureIDFromGUID`): a secret GUID, a player, a pet or
any other kind gets no block. The block never loads ForeverDB and never builds a reverse index inside
the post call: the first creature hover asks the scheduler for ForeverDB (`IS.Ask`) and arms the
creature indexes' stepper (`NS.NPCSearch.PrepareSoon`), and a hover before any index build ended draws
nothing.

**The stepped index build (NS-FIX-3).** The creature lookups' reverse indexes are built a few
milliseconds a frame, never in one go: built in one go over ForeverDB_Full (1.67 million drop pairs)
they froze the client for most of a second, and the owner saw a 5-7 s freeze on the Item Search key
over a creature. Item Search opts in to the library's stepped build at its stand-up (`NPC.OptIn`, the
first `PrepareIndexesStep` call, before any load of its own), so no lookup ever builds an index after
that: a lookup answers from the index last built (the base's while Full's rebuild steps) or, before any
build, as unavailable. The stepper is a chain of cancelable next-frame `C_Timer.NewTimer` handles, one
`PrepareIndexesStep(C.ITEM_SEARCH.INDEX_STEP.BUDGET)` call (5 ms) a frame, re-armed while the library
answers `pending`. It is armed by a creature hover, the window's open, and a cache clear, but once a
build has ended only when ForeverDB_Full's state differs from the one that build read (`IS.FullIn`;
NS-FIX-9: before, every show and every cache clear took one empty step, the stray "index step 335" of
the owner's 2026-12-19 log). Each later run's first step writes an `index step <n> after the build`
`[TIMING]` line, however cheap, so a stray step shows in the console (NS-FIX-9 review). It steps only once `IS.State()` is `loaded`, never in a frame where ForeverDB
or ForeverDB_Full loaded (`IS.LoadPending`, `IS.FullPending`, `IS.JustLoaded`: it waits a frame), never
in combat (it waits for `PLAYER_REGEN_ENABLED`, the progress kept in the library), and never while
stood down (the stand-down cancels the pending handle). When a run that had work ends, NPC Search's
kept creatures, related groups and quest views are emptied and an open window showing a creature or a
quest repaints (`W.Refresh`, `onFull`'s path), so Full's rows replace the base's; after the session's
first build the window's last search runs again (`W.SearchAgain`). `NPC.Prepare` (the one-go
`PrepareIndexes`) stays for the tests and the perf scenarios; no production path calls it. The block
shares the item block's guard, so neither re-enters the other.

**The virtual rows (NS-FIX-9).** The owner's second `[TIMING]` log (2026-12-19) measured the first
Ctrl-Alt-S over creature 7444 (577 drops) at 474 ms, 462 ms of it the paint, which built, placed,
refonted and painted a row frame for every drop; each reopen painted for 140-210 ms. Every table of the
window (`modules/ItemSearchGrid.lua`, the item tabs and the creature and quest tabs alike) now paints
only the rows in view plus `ISG.BUFFER` (4) each side (`ISG.ViewRange`, from the scroll offset and the
scroll frame's height; `ISG.FALLBACK_ROWS` (40) from the top while the frame has no height yet). The
content keeps the height of every row, so the scroll bar is true. A scroll (`OnVerticalScroll`: the
wheel, the bar, a drag) or a new height (`OnSizeChanged`) runs `ISG.Scrolled`, which parks the row
frames that left the view (hidden, still the pool's, taken back by the next full paint's `ReleaseAll`)
and paints only the rows that came in; a row still in view is not touched. `ISG.RepaintRows` paints the
rows in view again in place when their data changed (a badge came in), with nothing sorted or moved.
A row keeps every behavior it had (its tooltip, click, link, pin, font, stripe and the window's
selection look), since it is painted by the same `ISG.PaintRow`. `ISG.Rows` (the tests' `TableRows`)
answers the rows painted now.

**One column grammar (IR-IS-W5, ruling R9, spec §3.5).** Every tab of the three modes reads the
name with its icon first, then kind, level, zone, the number, For you, and the pin last on a tab whose
rows have a place; the shared widths live in `TABS.WIDTH` (Level 64, Chance 120, money 84, For you 110,
Verdict 76, pin 28). The grid paints a text cell's extras at paint, never at build: `iconItem` or
`iconSpell` (the icon at the cell's left, cropped 0.08 through LibKa0s-Core's `SetIcon`), `mark` (the
quest mark before the title), `craft` (the recipe's skill-up glyph before its name) and `tag` (a word
after the text in its tone: `ISC.CreatureCell`'s Rare, Elite, Rare Elite or Boss). A row's pin takes
its `spot`, or a `lazySpot` (a function and its two arguments) worked out at the row's first paint and
kept on the row (`ISG.SpotOf`), so a Related list of thousands of rows builds no spot. The creature's
Worth per kill joined its header's one facts line (`NP.WorthText`, `B.CreatureLine`'s `worth`), its
hover button laid over that line. Crafting has no pin: neither ForeverDB nor LibKa0s maps a recipe to
the trainers who teach it.

**The window's creature badges (NS-FIX-8, NS-FIX-9).** The owner's `[TIMING]` log of 2026-12-19
measured Ctrl-Alt-S over a creature with 540 drops at 11.7 s in one frame, 11.2 s of it the verdict
badge of every drop. NS-FIX-8 stepped them: 20 in the show's frame, then 8 ms or 40 badges a frame,
always at least one, until every drop had its badge. The owner's second log measured some 19 ms a badge
in game (offline 1.2 ms), so that stepper took one badge a frame at 19 ms for seconds: 300 fps down to
40. `modules/NPCSearchBadges.lua` owns a creature's drop badges:

- *The badge* is the item tooltip's verdict (`IVD.ForBadge`, the same memo as `IVD.For`) over
  `IS.BadgeFacts`: IS.Get's facts when its cache keeps the item, else `IS.BadgeStatic`'s lighter facts
  (the item, its quests, the quest it starts, its vendors and its crafting: what the verdict reads),
  with no drop, gathering, reward or skinning rows. They are kept apart from IS.Get's cache (at most
  `C.ITEM_SEARCH.BADGE_STEP.MEMO_CAP`) and emptied with it. The verdict engine's judge is read through
  `IVD.PeekJudge` (its `ReadFacts` and `JudgeFacts`): no item load, no entry in the engine's item-facts
  cache, and no score retry. A badge's time is kept in parts (`NB.TakeParts`: `facts`, `read` for the
  engine's `ReadFacts`, `judge` for its `JudgeFacts`, timed through `IVD.SetPartsSink`, and `rest`) for
  the `[TIMING]` lines.
- *The memo* keeps each item's badge answer until its retry time while the client had not cached the
  item or Pawn had not scored it, and for gear while your gear's signature stands: a reopen or a
  repaint of the same creature works nothing out. The creature tooltip's few badges read and fill the
  same memo. Its generations (NS-FIX-12, the owner's ruling of 2026-12-19: badges survive the quest log
  updates that cannot change them): `IVD.Bump(questOnly)` moves `IVD.Generation` on every bump, and
  `IVD.SteadyGeneration` on every bump but a quest-only one (`QUEST_LOG_UPDATE`, `QUEST_TURNED_IN`).
  The memo empties when the steady generation moves (a skill, a level, a recipe, a collectible, the
  auction house shut, a spell, and every `IS.Invalidate`). An entry is *quest-linked* when the facts
  it was worked out from carry a quest row (`facts.quests`: `QuestsForItem` and `QuestsSourcingItem`)
  or a quest the item starts (`facts.startsQuest`), or when there are no facts to tell; it records
  `IVD.Generation` and is stale once that moves. The verdict reads the quest state only through those
  two (`questPart`, `trivial` and the confidence's `questsAnswered` in `modules/ItemSearchVerdict.lua`):
  the quest item's floor reads the quest part's sum, 0 without them, and the client's facts and the
  gear and collection judges read no quest. Every other caller of `IVD.Generation` (the tip caches,
  the verdict panel, Still need) is unchanged.
- *The uncached (NS-FIX-10).* The owner's report of 2026-12-19 (WoW Forever, creature 7431): Tiger
  Meat and three other drops read Hold in the window while the item tooltip said Auction 75, and
  corrected only after a hover loaded them. A badge is never worked out from an item the client has
  not loaded: without it `IVD.ClientFacts` knows no sell price, auction or bind, and the verdict says a
  plain Hold. `NB.Badge` asks `IVD.ClientCached` first (`Compat.ItemCached`, a `GetItemInfo` read that
  builds no table, skipped for an item `C_Item.IsItemDataCachedByID` calls unloaded so the ask never
  loads it, FU-IS-FLOOD; test mode's canned items count as loaded), and an item not loaded answers pending:
  the muted `...`, last under the Badge sort, nothing kept in the memo. The window's badges (the
  show's first ones and the pass's) ask the client for the item (`Compat.RequestItem`) at most once an
  item a window show, a visit counting toward the pass's `MOST`, and the item then waits: `NB.Want`
  leaves waiting items out of the pass's lists, so the pass never spins on them. Its arrival
  (`GET_ITEM_INFO_RECEIVED` or `ITEM_DATA_LOAD_RESULT` with success, both `NS.FEATURE_EVENTS` rows
  registered through `NS.SafeRegisterEvent`, so a client without one keeps the other) for a waiting
  item is collected and handed on the next frame, all of a frame's arrivals at once, to
  `NP.Arrived`: the arrived drops still pending go to the pass (`NB.Want` with `keepFill`, the fill
  left as it is), wherever their rows now sit, and land in place (`NP.BadgesLanded`; no re-sort, no
  repaint). Only rows that were on screen asked, so these are few; under the Badge sort a pending drop
  sits last, off screen, and still settles (NS-FIX-10 review). Only the pass over the rows on screen
  asks the client for an item: the Badge sort's fill leaves out every item the client has not loaded,
  so it asks for nothing off screen and never ends with a drop it could still work out. An arrival for
  an item not pending does nothing; the window's hide forgets what it asked
  (`NB.Hidden`), so a hidden window does nothing; the pass waits out combat as ever. The verdict's own
  memo (`IVD.For`) marks an answer worked out from an uncached item, and that answer is stale as soon
  as the client has the item, for the item tooltip too. The creature tooltip asks for nothing: an
  uncached drop there shows no badge glyph yet. A gear item whose Pawn score is still pending keeps
  NS-FIX-8's rule (kept until its retry time, worked out again at the next paint of its row after
  that): the item is loaded, only the scorer is not ready, and the item tooltip's judge answers the
  same unscored verdict until it is. Once the score settles the badge can trail the tooltip until
  its retry time (`C.ITEM_SEARCH.VERDICT.RETRY`, 1 s) has passed and its row paints again (an open
  owner call).
- *The show.* The window's creature view (`NP.CreatureFacts`) works out at most
  `C.ITEM_SEARCH.BADGE_STEP.FIRST` (20) badges in its own frame, and none once `SHOW_BUDGET` (8) ms of
  them are spent on the real clock (`NPC.Me`'s `badgeBudget`); it reads the kept ones past them and
  marks the rest `badgePending` (a muted `...` in the Verdict column, no sort key, so the Verdict sort puts
  them last).
- *The pass, for the rows in view only.* Each paint of the Drops tab's rows in view, a scroll's
  included (the grid's `onView`), hands the pending drops on screen, in the view's order, to the pass
  (`NP.InView`, `NB.Want`); any other tab wants nothing. "On screen" is `ISG.ViewRange`'s strict range,
  without the buffer: the buffer's rows are painted, and their badges wait until they scroll on
  (NS-FIX-9 review; with the buffer each scroll stop worked out up to 8 badges off screen). Nothing works out a badge off screen, except
  while the tab is sorted by Badge, which needs every badge: then the rest are wanted after the rows in
  view (the fill). One chain of cancelable next-frame `C_Timer.NewTimer` handles works them out under a
  hard average cap on the real clock: a badge runs only while the credit is above zero and its real
  cost comes off it, and at most `MOST` run a frame, so a badge dearer than the credit leaves it in
  debt and the next frames idle. The rows in view (`VIEW`) earn 6 ms of credit a frame (never more
  than 6 banked, 10 badges a frame): at the owner's 19 ms a badge, one every third frame. The fill
  (`FILL`, NS-FIX-13, the owner's ruling of 2026-12-19: the Badge sort took some 1.5 minutes over 577
  drops at 60 fps) earns a share of the real time instead of a fixed credit a frame: `SHARE` (0.5) of
  the ms since the pass's last frame, at least `FLOOR` (0.25 ms) a frame so a clock that does not move
  still goes on, never more than `BANK` (8 ms) banked, 16 badges a frame at most. Its pace so follows
  the real time, not the frame rate, and Item Search takes about half the time while it runs. Within a
  frame it starts no badge, after its first, that its last badge's cost says would carry the frame's
  work past `SLICE` (8 ms); one badge dearer than that still runs alone, since a badge cannot be split.
  At 4 ms a badge the fill over 577 drops takes some 4.6 s at 300 fps (about 150 fps meanwhile), and
  two badges a frame at 60 fps: some 4.8 s where the frame has the idle time, some 7 s where the
  client already takes the whole 16.7 ms. Never in a frame where
  ForeverDB or ForeverDB_Full loaded (`IS.LoadedThisFrame`), never in combat (it waits for
  `PLAYER_REGEN_ENABLED`). Each frame's badges land in the pane's built rows in place (the cell and the
  Badge sort key) and the rows in view among them repaint (`NP.BadgesLanded`, `ISG.RepaintRows`). While
  the fill runs, the section header reads "Reading badges: n left" (muted, in place of the sort note),
  and its end sorts the tab once, view only (`NP.BadgesIn`). A stand-down, the window hiding (an
  `OnHide` hook and each frame's check) and the window showing another subject cancel the pass.
- *Still need* (the creature tooltip) asks the verdict engine's collection judge, kept per item under
  the verdict's generation, for at most `C.ITEM_SEARCH.STILL_NEED_SCAN` (12) candidates past the
  top rows, most likely first; the window draws no Still need and asks none, nor does a hover with the
  section switched off (`creatures.sections.stillNeed`, the live context's `stillNeed`, IS13-R2).
  ItemSearch#16 (the owner's rulings of 2026-12-24): the candidates are recipes, companion pets and mounts
  (misc subclasses 2 and 5), so lockboxes, junk and items of unknown class spend no ask (IS16-1), and toys
  (IS-TOY-2, the owner's rulings of 2026-12-24): ForeverDB's class cannot tell a toy from a lockbox, so
  `NPC.StaticFacts` marks a drop `toy` when the reader's `IsToy` (LibKa0s-ForeverDB-1.0 11, ForeverDB's
  `toy` table) names it, once per drop at the static build; a reader without `IsToy` (test mode's) marks
  none. Whether the player lacks a toy stays the verdict engine's call (`C_ToyBox.GetToyInfo`,
  `PlayerHasToy`), the same `collect` as a pet's or a mount's, and a toy has no world-drop rule. A world-drop recipe (`NPC.WorldRecipe`: a world drop `C.ITEM_SEARCH.WORLD_DROPPERS`, 20,
  or more creatures drop, through the common turn-in rule's memoized `ItemSourceCounts`) is left out unless
  `creatures.stillNeedWorld` is on, and then judged after every one of the creature's own finds (IS16-2).
  A judged candidate the client has not loaded (`C_Item.IsItemDataCachedByID` says so) is asked of the
  client once a session (`Compat.RequestItem`), so a hover asks for at most 12 items and only ones it
  judged; their arrival moves `NPC.NeedGeneration` a frame later (the creature lines cache keys on it) and
  refills the open creature tooltip (`NT.RefreshOpen`, `Compat.RefreshTooltip`: its `RefreshData`, out of
  combat, while it still shows that creature) (IS16-3).

**A tab's rows built when it is shown (IS13-8).** A creature or quest show builds the shown tab's rows
alone (`NP.Paint` through `rowsOf`: `NS.NPCSearchCells.CreatureTab` or `QuestTab`); another tab's are built
the first time it is selected and kept with that build, so a reselect, a sort, a filter or Reset reuses
them, and a new build (another show, the history's back or forward, a World drops flip, any repaint that is
not view only) starts empty again. The player and the rows' context are read once per build and kept for
the tabs built later. Each tab's label counts without a build (`NC.CreatureCounts`, `NC.QuestCounts`): the
raw lists' sizes the rows come one for one from (the drops, the quests, the zones that are a map and a
count, the related groups' sizes, the stock, the spells, the skins; a quest's givers and enders, its
objectives, and its rewards with money and experience each counted once above 0); the tests hold each
count equal to the built tab's rows. The Related count needs the related groups, so `NPC.RelatedOf` is
still read at the show (kept per creature for the session). The remembered tab and `TABS.Pick`'s fallback
read the counts, and the badge pass reads the Drops tab's rows only while that tab is shown and built. An
item's tabs are lazy the same way (IR-IS-W6, spec §3.6, LibKa0s#157): a show reads every tab's count
from the cached facts with no row built (`ISC.Counts`: each tab's input list's size, the World drop row,
the quest links or the one "quest unknown" row, and Crafting's My professions count through
`ISC.HasProfession`), and `paintTab` builds the open tab's rows alone (`ISC.Build(facts, me, ctx, key)`),
keeping each tab built in the last build for the item's later picks; the tests hold each count equal to
the built tab's rows. The counts come from the facts and not from ForeverDB's `ItemSourceCounts`: the
facts the tooltip and the verdict panel read already hold every source, described, and the tabs split the
library's kinds their own way (a gathering node's object is Gathered from, a test-named source and a
nameless object are left out, named objects are merged), so only the facts give the counts the rows will.

**World drops (ItemSearch#13).** ForeverDB gives every creature of a level band its world drops: the
band's recipes, ores and gems under 0.1%, and the world epics, blues and set greens with no chance at
all. Chillwind Chimaera (7448) lists 505 drops and about a dozen are its own. A drop is the creature's
own when its chance is known and at least `C.ITEM_SEARCH.DROP_FLOOR` (0.001, 0.1%), or it has quest rows
(a quest drop), whatever its chance; every other drop is a world drop (`NPC.IsWorldDrop`,
`modules/NPCSearchModel.lua`). The rule reads the chance alone, never ForeverDB's `world` table, so a
creature's real drop is never hidden, and a drop at exactly the floor shows.

- *The cut is in the live half.* `NPC.LiveDrops` with `me.worldDrops` false leaves the world drops out
  before anything else and only counts them, so they are not copied, sorted or badged; `NPC.Live`
  carries `worldHidden` (that count) and `worldShown`. The static facts (`NPC.StaticFacts`, kept per
  creature for the session) still carry every drop: Worth per kill stays over every drop (a fact about
  the creature; an unknown chance adds nothing anyway), Related reads them, and showing the world drops
  needs no second read. Their per-drop item and price reads are some 2.5-4 ms once per creature a
  session (docs/performance.md, *ItemSearch#13*).
- *The window.* The Drops tab's filter menu has "World drops", off by default, its default
  `creatures.worldDrops` (Show world drops, Creatures > Contents > Drops, off). Like the other filters it
  is view state for the session, never saved, and Reset puts the default back; the setting's change
  moves it in an open window (`NP.WorldDefault`). Unlike them it decides what is built:
  `NP.CreatureFacts` asks for the facts with the filter's value, so a hidden world drop gets no row
  (`NS.NPCSearchCells.Creature`), no badge (the show's first ones, the pass in view and the Badge sort's
  fill all read the built rows) and no place in the table. A flip is a view click, but `NP.Kept`
  answers nil for facts built the other way, so its repaint builds afresh, once, and every view-only
  repaint after it reuses that build. Each Drops row carries its drop's `worldDrop` mark, so a build
  made with them shown and then reused with the filter off still leaves them out of the view (IS13-R).
  A profile switch, copy or reset restarts the Drops tab from the new profile (`NP.RestartDrops`, from
  `reloadProfile` in core/ItemSearch.lua, the same path a change of `window.dropsSort` takes): its start
  sort and its World drops filter are the new profile's and Reset hides (IS13-R2). The funnel fills for
  this filter only while the build left a world drop out (the filter's `builtOut`, `TABS.Narrowed`' third
  argument): a creature with none to hide shows a plain funnel, and the filter tooltip's "Showing" does
  not name it either (`NP.FilterTip`, IS13-R2). The tab label counts the rows built (`Drops 12`; every drop with
  the filter on), the section header's note adds "· N world drops hidden" after the sort note or the
  fill's "Reading badges" while any are hidden, and the filter tooltip names the floor and the quest
  exception. A creature with world drops alone keeps its Drops tab, empty, so the filter stays in reach
  (`NT.Tabs`' `hidden`).
- *The creature tooltip* reads the same setting (`NT.Options`' `worldDrops`, in the lines cache's key):
  Top drops lists the creature's own drops while it is off. Still need keeps the world recipes whatever
  the setting (IS13-7, the owner's ruling): `NPC.LiveDrops` keeps the cut world drops' Still need
  candidates aside (the static rows, sorted in the drops' order) and `NPC.StillNeed` scans them after the own drops
  past the top rows, inside the same `STILL_NEED_SCAN` (12) asks, so a cold hover asks at most 12
  collection reads either way (docs/performance.md, *Still need keeps the world recipes*). Since
  ItemSearch#16 the world-drop recipes among them (20 or more creatures drop them) are left out unless
  `creatures.stillNeedWorld` is on (IS16-2).
- Related, Quests and the creature's other tabs are unchanged. An item view lists every source as
  before, world drops included: a world drop is a creature's to hide, never an item's. Test mode's Sample
  Gnoll Scout has two world drops for the smoke tests, Small Glimmering Shard (10978, under the floor) and
  Greater Shadow Protection Potion (13459, no chance), so those items' Drops from tabs list the Scout too.

## Known Limitations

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
  library's sync fallback), and so does any other first lookup (`/is diagnostics`' recipe count).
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
  numbers are recorded in the repo yet; a `/is perf` run recorded as a perf-analysis bundle would add them.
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
  is ForeverDB's data, and Item Search keeps no quest seed of its own (the owner's ruling).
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
  came in during that frame's scroll event; the client's own layout of the rows painted is outside Item
  Search's timing lines.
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
- The first creature hover of a session shows nothing for about half a second: ForeverDB loads the
  next frame, then the creature indexes step over some 25 frames (5 ms each), and the block shows from
  the next hover after that. In combat the steps pause until combat ends. Spawn counts and the Where
  tab are fuller with ForeverDB_Full loaded (the library's Spots).
- Two load hitches remain, and both are the client's own `LoadAddOn` of a data addon: ForeverDB's
  (some 0.5 s and 110-130 MB of Lua heap, measured offline over the real data at v2026.12.14.248) on
  the first item or creature hover or the window's first open, and ForeverDB_Full's (some 0.8 s and
  210 MB) on the window's first open of a session. Item Search cannot spread a `LoadAddOn` across
  frames. Everything Item Search adds after them is stepped: the creature indexes build over Full in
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

## Documentation map

### Required (documentation-§3, Tier 1)

| Doc | Covers |
|---|---|
| `ARCHITECTURE.md` | This file — the hub: overview, module map summary, schema, bus, slash, events, taint, limitations, this map, deviations |
| `scope.md` | What Item Search answers, and what it deliberately leaves to the game and to other addons |
| `module-map.md` | Every non-vendored file, its responsibility and the TOC's load order |
| `schema.md` | The SavedVariables shape, every default and the migration path |
| `settings-panel.md` | The `Page \| Covers` table and the page → tab → row tree |
| `data-flow.md` | Lifecycle, events, the stand-down, test mode, what the window draws |
| `common-tasks.md` | Recipes: add a setting, a slash verb, a message, a locale string, a perf bucket |

### Conditional (documentation-§3, Tier 2)

| Doc | Status | Trigger |
|---|---|---|
| `slash-dispatch.md` | Present | Eight verbs or more in `NS.COMMANDS` (22 as measured on 2026-12-18) |
| `forever-quirks.md` | Present | Clients is `Forever` (forever-quirks-§1); holds the vendored Forever catalog |
| `forever-probes.md` | Present | Clients is `Forever` and Item Search carries unanswered Forever probes (the auction deposit, the gathering nodes on a localized client) |
| `debug.md` | Present | The diagnostics dump is a debug surface beyond the default console (debug-logging-§14) |
| `profiles.md` | Present | The Profiles page ships in the options UI |
| `perf-analysis/README.md` | Present | The performance harness is wired (`core/PerfSetup.lua`) |
| `midnight-quirks.md` | Not applicable | Clients is `Forever`: the Retail catalog is carried only where Clients includes Retail, and the name is retired in a Forever addon |
| `compat-layer.md` | Present | `core/Compat.lua` and `core/CompatSearch.lua` hold the client calls made outside LibKa0s's majors |
| `message-bus.md` | Not applicable | Two messages, not more than ten |
| `known-limitations.md` | Not applicable | Known Limitations is under 60 lines |
| `taint.md` | Not applicable | Taint Notes is under 60 lines |

### Verification and record (documentation-§3)

| Doc | Covers |
|---|---|
| `testing.md` | How to run the harness and lint under the Forever profile; the green commit gate |
| `smoke-tests.md` | The in-game smoke-test suite, on WoW Forever |
| `test-cases.md` | The generated case inventory (authoritative pass count) |
| `performance.md` | The addon performance page: buckets, brackets, the capture workflow |
| `automated-tests/README.md` | What the automated-test record is and how to produce it |
| `automated-tests/RESULTS.md` | One row per run; generated by the runner, never hand-edited apart from the watch list's `Disposition` column (automated-tests-§4) |

### Addon-specific (documentation-§3, Tier 3)

| Doc | Covers |
|---|---|
| `curseforge.json` | The CurseForge-only project settings (categories, flags, relations, logo hash) that `/dev-copilot:wow-update-curseforge-project` manages; absent keys are unmanaged |

`validate-seeds.md` was retired with Item Search's own recipe table and gathering nodes
(ItemSearch#8): both are LibKa0s-Recipes-1.0's, and their seed contract is LibKa0s's.

Frozen and generated material is out of the map and named once per directory (documentation-§3):
`docs/audits/`, `docs/reviews/`, `docs/automated-tests/<run>/`, `docs/perf-analysis/<run>/`,
`docs/revendor/<date>-v<tag>/`, `docs/test-sim/<date>/` (the test and sim mode re-looks,
`/dev-copilot:wow-test-sim-mode-data`), `docs/settings-rework/<date>/` (the settings-panel reworks,
`/dev-copilot:wow-settings-rework`), `docs/superpowers/`, `docs/investigations/` and
`docs/seed-research/<date>-<flavor>/` (the seed bundles, frozen; historical since ItemSearch#8 moved the table into LibKa0s). `docs/automated-tests/<run>/`,
`docs/perf-analysis/<run>/`, `docs/seed-research/`, `docs/audits/`, `docs/reviews/`, `docs/revendor/`, `docs/test-sim/`, `docs/settings-rework/` and `docs/superpowers/` exist today; the split's design, plan and research live in Drop Watcher's
`docs/superpowers/`.

## Documented deviations

| Rule | What differs | Why | Decided | Re-check trigger |
|---|---|---|---|---|
| launcher-§6, *No default key* and *Labels* | The Item Search key's binding (`CLICK ItemSearchKey:LeftButton`, Bindings.xml's second row) gets a default key at run time: Ctrl-Alt-S (stored `ALT-CTRL-S`, the client's modifier order), set once per character by `NS.ItemSearchKey.TryDefaultKey` (`modules/ItemSearchKey.lua`, the `char.keyDefaulted` flag) only while the key runs nothing and the binding has no key, saved to the binding set in force; Bindings.xml itself carries no `default` attribute. Its label (`modules/Window.lua`) is the owner's "Item Search", a noun, not a verb phrase | Owner ruling R11 of the split (Drop Watcher `docs/superpowers/specs/2026-11-27-itemsearch-split-design.md` §2), carrying over Drop Watcher's own row for the same key (decided 2026-11-25, Ka0sAddonsCommonTasks `docs/2026-11-25-ITEM_SEARCH/03_SPEC.md` §4.6): the key is the feature's headline way in, and the never-steal check answers the rule's reason, a key that collides with an existing binding (`tests/test_item_search_key.lua`, Review Focus 3; smoke IS-2) | 2026-11-27 | A smoke report of the key taking a bound key, or the standard ruling on runtime default keys |
| launcher-§6, *No default key* | The Wowhead key's binding (`CLICK ItemSearchWowheadKey:LeftButton`, Bindings.xml's third row, labeled "Show Wowhead link") gets a default key at run time: Ctrl-Alt-W (stored `ALT-CTRL-W`), set once per character by `NS.ItemSearchKey.TryWowheadKey` (`modules/ItemSearchKey.lua`, the `char.wowheadKeyDefaulted` flag) by the Item Search key's rules: only while the key runs nothing and the binding has no key, out of combat, saved to the binding set in force; Bindings.xml carries no `default` attribute | The owner's request of 2026-12-19 (the Wowhead link, Ka0sAddonsCommonTasks session of the NPC Search run): the key is the link's main way in, and the never-steal check answers the rule's reason as for the row above (`tests/test_wowhead.lua`; smoke WH-1, WH-8) | 2026-12-19 | A smoke report of the key taking a bound key, or the standard ruling on runtime default keys |
| options-ui-§16 (*A size-only font row*) | The verdict badge's size-only font rows (`tooltip.badgeSize`, `tooltip.badgeFlags`) sit beside a per-verdict text color, `tooltip.badgeColors.<look>.text`, one swatch per verdict under one `tooltip.badgeColorsFromSkin` companion for all ten swatches (`settings/ItemSearchRows.lua`, `modules/ItemSearchTipBadge.lua`), while the size-only shape carries no color (the moment one is offered, the whole block binds) | Owner ruling (2026-11-28, tooltip polish, `docs/superpowers/plans/2026-11-28-tooltip-polish.md`): the owner asked for per-verdict colors, which a single composed Font block's one color cannot express. Narrowed 2026-12-08 (audit IS-32): the size-only rows themselves are compliant since v2.124.0, and the colors stay registered only until the owner rules whether they are the badge font's color or a per-verdict meaning palette (options-ui-§17), which would need no row | 2026-11-28 | The owner reading the per-verdict colors as a meaning palette (delete this row), or a request for the badge's face or shadow to be configurable |

Settled by the standard (audit 2026-12-08, IS-32): v2.124.0 added options-ui-§16's size-only font row and
skinning-§7's size-only resize of tooltip lines, the rulings WowAddonStandards#24 and #25 asked for, so the
rows for the badge's and the block's size-only font rows and for the tooltip lines' reversible resize
retired, and the badge row above was narrowed to its per-verdict colors.

Closed since a frozen bundle (bundles are never edited, audit-review-history): the 2026-11-28 audit's
IS-01 (ForeverDB loaded from a login-event path, `clients-§11`) and its dependent IS-01.1 (the docs
that described the login load) are **fixed** in IS-F1.11 by conforming, the owner's choice of the
audit's Option A: ForeverDB loads on a feature's first ask (the first item hover, deferred a frame,
or the window's first open), never at login, so the register carries no `clients-§11` row.
Since LibKa0s#150 (the owner's ruling of 2026-12-19, performance-§14) the library's shared scheduler
loads it at the idle moment a few seconds after login instead (`IS.Schedule`, `moment = "idle"`), a
feature's first ask only bringing that load forward; still never in combat and never while Item Search is off.
`docs/audits/2026-11-28/06_FIX_PASS.md` still reads "open for the owner": it is frozen as written.

Settled upstream by standard v2.122.0 (WowAddonStandards 2026-11-28, so the register carries no row
for any of them; the frozen fix-pass notes still read "rejected" and "upstream"): the same audit's
**IS-02** (`disabledIf` on the arrow's color rows, `options-ui-§17`, anti-pattern #74): the narrow
reading is now the rule, so a color row wholly unread while a condition holds, as the arrow's are
while TomTom draws, may be dimmed (WowAddonStandards#17, which also settles #13); **IS-12**
(`docs/seed-research/` missing from documentation-§3's frozen list): documentation-§3 now names
`docs/seed-research/<date>-<flavor>/` a frozen store (WowAddonStandards#15); and **IS-15**
(clients-§11's declaration and Retail test for a Forever-only addon): clients-§11 now reads a
Forever-only addon's TOC gate as its registration gate and its Retail test (WowAddonStandards#16).

### Files over the 1500-line cap

Nothing is over the cap. The files in the 1000-1500 band, each with its disposition, are
`docs/automated-tests/RESULTS.md`'s *Files by `layout-§1` band* table, regenerated with every
automated-test record; this hub does not restate their line counts.
