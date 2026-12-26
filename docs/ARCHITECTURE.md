# Architecture — Ka0s Search Master

The engineer brief and the hub of the doc set (documentation-§3). Topic detail lives in the pages the
Documentation map lists; this file keeps a summary and one link per topic.

## Overview

Ka0s Search Master answers "what is this item and should I keep it?" for any item on WoW Forever: an
item-tooltip block with a Keep / Hold / Auction / Vendor / Toss badge, and the Search Master window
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
Search Master window (its test-mode title too), the debug console and the perf window are titled
`C.BRAND_SHORT` ("Search Master"). "Ka0s Search Master" (`C.BRAND`) stays where the addon is named
among others or as a whole: the TOC `## Title` (the AddOns list), the top-level settings page and
the settings strings, chat lines, the launcher/LDB label, the skin picker's owner label, the
TomTom waypoint source, the key binding header and the diagnostics markers.

v2.0.0, the first release, is the born-compliant scaffold (the Ace3 substrate, the LibKa0s setup files, one descriptor
and one degradation stub each) with Drop Watcher's Item Search ported onto it whole (plan task C3):
the tooltip block and its badge, the Search Master window, ForeverDB's load and ForeverDB_Full,
recorded vendor prices, Auctionator prices, waypoints, the profession window's learner, the Search
Master key, test mode's canned set, and the verdict's settings from `LibKa0s-Verdict-1.0`'s drop-in
section (R10), on the page the 2026-11-29 settings reorg renamed from Comparison to Keep or Sell. The verdict's gear and collection parts come from this addon's own
`client = "forever"` instance of the major (`core/VerdictSetup.lua`).

No data is migrated from Drop Watcher: `library-stack-§6` forbids reading another addon's
SavedVariables, so players start fresh (design ruling R5).

**NPC Search (ItemSearch#10, 2026-12-18).** Search Master answers the same question for a creature:
a second tooltip block, on unit tooltips, lists the quests the creature belongs to (the ones in your
log first, in the owner token `is.inLog`), its top drops with their verdict glyphs and the quest drops
marked, the drops you would still collect, its worth per kill, what it sells or trains, what it skins
into and its rank and spawn count. The window becomes one browser over items, creatures and quests:
one search box lists all three in groups, the right pane shows one subject (an item, a creature with
its seven tabs, or a quest view), and back and forward walk a session history of 50 subjects. Every
creature read goes through LibKa0s-ForeverDB-1.0's creature lookups (its `ForeverDBCreatures`
secondary, v1.136.0: `DropsOf`, `QuestsOf`, `SearchNPCs`, `SearchQuests`, `VendorItems`, `Services`,
`Rare`, `Money`, `ItemPrice`, `Trains`, `SkinsInto`, `QuestInfo`, with `PrepareIndexes` and
`IndexStatus`), so Search Master reads no ForeverDB row position of its own. The settings are the
Creatures page (`settings/CreatureRows.lua`). The design and its calls are the run's
(Ka0sAddonsCommonTasks `docs/2026-12-18-NPC_SEARCH/03_SPEC.md`); the window kept the title "Item
Search" until ItemSearch#11 renamed the addon Search Master (2026-12-25).

## Module Map

Every file, its responsibility and why the TOC orders it as it does: [module-map.md](module-map.md).
In short: `core/` holds the identity, the constants, the one setup file per LibKa0s major (Media,
Env, Core, Skin, Bus, Widgets, Pool, Lifecycle, Perf, DebugLog, Launcher, ForeverDB, Verdict), the
AceAddon entry with the event dispatcher (`core/SearchMaster.lua`), the store (`core/Database.lua`), the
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
header's Wowhead button or `/sm wowhead`); `settings/` holds the schema, the slash table, the row makers and
the settings pages.

Libraries (`library-stack-§3`, vendored under `libs/`): Ace3 (AceAddon, AceEvent, AceTimer, AceDB,
AceDBOptions, AceConsole, AceGUI, AceConfig), LibStub, CallbackHandler-1.0, LibSharedMedia-3.0,
LibDataBroker-1.1 and LibDBIcon-1.0 (the launcher), and LibKa0s v1.142.0, whole, its icon catalog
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
`O.IconChooser` lease, IS-7) and WaypointArrow (Search Master's arrow, and since IR-IS-ADOPT the shared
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
single write seam is `NS.SetByPath`. Profile rows live under `SearchMasterDB.profiles.<name>`, the
installation's rows under `SearchMasterDB.global`. Every row, default and migration:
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

Kept settings bodies (IR-IS-ADOPT, LibKa0s#160, R17): the Items and Creatures pages render with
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
load, registered once each by the dispatcher in `core/SearchMaster.lua`) and `NS.STAND_DOWN` /
`NS.STAND_UP` (each module's teardown and rebuild step, run by the latch's two callbacks).

## Message Bus

Two messages, declared once in `core/Bus.lua` as `NS.MSG.<KEY>` through LibKa0s-Bus-1.0's strict
catalog, so a misspelled constant raises.

| Constant | Wire name | Sender | Payload | Consumers |
|---|---|---|---|---|
| `TEST_MODE_CHANGED` | `Ka0s_SearchMaster_TestModeChanged` | `core/SearchMaster.lua` (`NS.ToggleTestMode`, `OnEnterCombat`) | on (boolean) | `modules/TestMode.lua` (the canned set and the sample tooltip, or their end) |
| `GEAR_CHANGED` | `Ka0s_SearchMaster_GearChanged` | `core/VerdictSetup.lua` (the verdict engine's `onChange("gear")`) | none | `modules/ItemSearchVerdictPanel.lua` (works the breakdown out again) |

## Slash Commands

`/sm` and `/searchmaster`, one LibKa0s-Slash-1.0 dispatcher over `NS.COMMANDS` (`settings/Slash.lua`):
`help`, `config`, `skin`, `show`, `hide`, `toggle`, `search`, `npc`, `wowhead`, `lock`, `unlock`, `test`, `enable`,
`disable`, `list`, `get`, `set`, `reset`, `resetall`, `debug`, `diagnostics`, `perf`, `version`. The bare
command opens the settings panel. While disabled, every verb but the library's live set refuses on
one line. The table with each verb's handler and refusal: [slash-dispatch.md](slash-dispatch.md).

## Event Subscriptions

Every event is a `NS.FEATURE_EVENTS` row; `NS.RegisterRuntime` (`core/SearchMaster.lua`) registers each
event once, its one handler directly or, for an event two rows share, the dispatcher
(`OnSharedFeatureEvent`, each handler under pcall).

| Event | Declared in | Handler | Why |
|---|---|---|---|
| `PLAYER_REGEN_DISABLED` | `core/SearchMaster.lua` | `OnEnterCombat` | combat ends test mode (preview-mode) |
| `PLAYER_ENTERING_WORLD` | `modules/ItemSearch.lua` | `OnItemSearchWorld` | the pre-rename keys moved to the Search Master commands (`IK.MoveOldBindings`), then the Search Master key's and the Wowhead key's one-time defaults (it loads nothing: LibKa0s-ForeverDB-1.0's scheduler loads ForeverDB at its idle moment, performance-§14) |
| `PLAYER_REGEN_ENABLED` | `modules/ItemSearch.lua`, `modules/ItemSearchLearn.lua`, `modules/NPCSearch.lua`, `modules/NPCSearchBadges.lua`, `core/VerdictSetup.lua` | `OnItemSearchRegen`, `OnItemSearchLearnRegen`, `OnNPCSearchRegen`, `OnNPCSearchBadgesRegen`, `OnVerdictEvent` | the item-name warm, the key and the reads that waited out combat (the scheduler waits out combat for the loads itself, on its own frame); the creature indexes' stepper and the window's badge pass, which waited out combat, step again the next frame; the engine's held bag read |
| `ADDON_LOADED` | `modules/ItemSearch.lua` | `OnItemSearchAddonLoaded` | ForeverDB_Full loaded by another addon: the per-item cache and the spot memo emptied once (NPC Search's creature, related and quest caches with them, through `IS.Invalidate`), never a load of ours, whatever `fullDB` says (IS-38) |
| `TRADE_SKILL_SHOW`, `TRADE_SKILL_LIST_UPDATE` | `modules/ItemSearchLearn.lua` | `OnItemSearchTradeSkill` | the profession window's recipes, learned |
| `MERCHANT_SHOW`, `MERCHANT_UPDATE`, `MERCHANT_CLOSED` | `modules/ItemSearchPrices.lua` | `OnItemSearchMerchant*` | the vendor's prices, recorded (debounced) |
| `QUEST_LOG_UPDATE`, `QUEST_TURNED_IN`, `SKILL_LINES_CHANGED`, `TRADE_SKILL_SHOW`, `PLAYER_LEVEL_UP`, `NEW_RECIPE_LEARNED`, `NEW_MOUNT_ADDED`, `NEW_PET_ADDED`, `NEW_TOY_ADDED`, `AUCTION_HOUSE_CLOSED`, `SPELLS_CHANGED` | `modules/ItemSearchVerdict.lua` | `OnItemSearchVerdictEvent` | `AUCTION_HOUSE_CLOSED` also moves the auction scan stamp (`NS.ItemSearchAuction.Stamp`, IR-IS-T4), so a creature's kept static facts are priced again for its worth per kill; the badge's memo goes stale (and with its generation the creature block's kept lines, `modules/NPCSearchTipCache.lua`); `QUEST_LOG_UPDATE` and `QUEST_TURNED_IN` are quest-only bumps, so a creature's drop badge that reads no quest state is kept (NS-FIX-12) |
| `QUEST_LOG_UPDATE` | `modules/NPCSearch.lua` | `OnNPCSearchQuestLog` | NPC Search's set of quest ids in your log goes stale; it is read again once, on its next ask (`NS.Compat.QuestLogIDs`), so a burst of updates costs one read; the verdict's generation moves, so each in-log quest's objectives (`NS.NPCSearch.Objectives`, the creature tooltip's progress, IR-IS-T2) are read again once on the next hover |
| `GET_ITEM_INFO_RECEIVED`, `ITEM_DATA_LOAD_RESULT` | `modules/NPCSearchBadges.lua`, `modules/NPCSearch.lua` | `OnNPCSearchBadgesItem`, `OnNPCSearchNeedItem` | an item Search Master asked the client for came in: the window's pending badge (NS-FIX-10), or a Still need candidate the creature tooltip judged uncached (ItemSearch#16, IS16-3: the held creature lines let go and the open creature tooltip refreshed, a frame later, out of combat) |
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
`PLAYER_REGEN_ENABLED`). Search Master never loads ForeverDB or ForeverDB_Full itself: LibKa0s-ForeverDB-1.0's
shared load scheduler does, out of combat, on a frame of its own, never inside a tooltip post call or a
window open (performance-§14). `IS.Schedule` gives it Search Master's wish at the stand-up (the base at the
idle moment some 5 s after login, Full on use) and `IS.Ask` turns a hover, a key or an open into a
`RequestLoad` that lands on a later frame. Only an open window asks for ForeverDB_Full: its close and the stand-down withdraw the ask (`IS.UnwantFull`), so a
hover never loads Full, even after a window opened and closed in test mode (IS-27). The stand-down also
calls the library's `WithdrawLoad(host)` (LibKa0s#155) after recording the "never" wish, so a base or
Full load still armed for Search Master alone is canceled rather than landing for a stood-down addon. A
`FullStatus()` of "failed" (a `LoadFull` this session failed, Search Master's or another addon's) settles
the window's ask: Full is not asked again until a `/reload`, the Load ForeverDB (Full) row dims, the
footer reads "Full did not load" and the diagnostics line carries `fullReason`. The settings
panel never opens in combat (the library refuses, options-ui-§2).

The paragraphs that used to follow this one describe what Search Master builds and draws, not taint;
they are in [data-flow.md](data-flow.md#design-notes).

## Known Limitations

Search Master is WoW Forever only, starts with no settings carried over from Drop Watcher, and leans on
ForeverDB, whose loads and indexes set most of the limits. Some client behavior is assumed, not measured
(auction deposits, what the quest log gives). The full list is in [known-limitations.md](known-limitations.md).

## Documentation map

### Required (documentation-§3, Tier 1)

| Doc | Covers |
|---|---|
| `ARCHITECTURE.md` | This file — the hub: overview, module map summary, schema, bus, slash, events, taint, limitations, this map, deviations |
| `scope.md` | What Search Master answers, and what it deliberately leaves to the game and to other addons |
| `module-map.md` | Every non-vendored file, its responsibility and the TOC's load order |
| `schema.md` | The SavedVariables shape, every default and the migration path |
| `settings-panel.md` | The `Page \| Covers` table and the page → tab → row tree |
| `data-flow.md` | Lifecycle, events, the stand-down, test mode, what the window draws; its Design notes hold how the indexes and the creature, quest and item views are built |
| `common-tasks.md` | Recipes: add a setting, a slash verb, a message, a locale string, a perf bucket |

### Conditional (documentation-§3, Tier 2)

| Doc | Status | Trigger |
|---|---|---|
| `slash-dispatch.md` | Present | Eight verbs or more in `NS.COMMANDS` (23 as measured on 2026-12-25) |
| `forever-quirks.md` | Present | Clients is `Forever` (forever-quirks-§1); holds the vendored Forever catalog |
| `forever-probes.md` | Present | Clients is `Forever` and Search Master carries unanswered Forever probes (the auction deposit, the gathering nodes on a localized client) |
| `debug.md` | Present | The diagnostics dump is a debug surface beyond the default console (debug-logging-§14) |
| `profiles.md` | Present | The Profiles page ships in the options UI |
| `perf-analysis/README.md` | Present | The performance harness is wired (`core/PerfSetup.lua`) |
| `midnight-quirks.md` | Not applicable | Clients is `Forever`: the Retail catalog is carried only where Clients includes Retail, and the name is retired in a Forever addon |
| `compat-layer.md` | Present | `core/Compat.lua` and `core/CompatSearch.lua` hold the client calls made outside LibKa0s's majors |
| `message-bus.md` | Not applicable | Two messages, not more than ten |
| `known-limitations.md` | Present | Known Limitations passed ~60 lines (108 list lines on 2026-12-25), so it spilled; the hub keeps a summary and the link |
| `taint.md` | Not applicable | Taint Notes is under 60 lines (23 as measured on 2026-12-25, after its design paragraphs moved to `data-flow.md`) |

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

`validate-seeds.md` was retired with Search Master's own recipe table and gathering nodes
(ItemSearch#8): both are LibKa0s-Recipes-1.0's, and their seed contract is LibKa0s's.

Frozen and generated material is out of the map and named once per directory (documentation-§3):
`docs/audits/`, `docs/reviews/`, `docs/automated-tests/<run>/`, `docs/perf-analysis/<run>/`,
`docs/revendor/<date>-v<tag>/`, `docs/test-sim/<date>/` (the test and sim mode re-looks,
`/dev-copilot:wow-test-sim-mode-data`), `docs/settings-rework/<date>/` (the settings-panel reworks,
`/dev-copilot:wow-settings-rework`), `docs/pre-release-checklist/<date>/` (the pre-release check's record,
frozen once a release tag carries it), `docs/superpowers/`, `docs/investigations/` and
`docs/seed-research/<date>-<flavor>/` (the seed bundles, frozen; historical since ItemSearch#8 moved the table into LibKa0s). `docs/automated-tests/<run>/`,
`docs/perf-analysis/<run>/`, `docs/seed-research/`, `docs/audits/`, `docs/reviews/`, `docs/revendor/`, `docs/test-sim/`, `docs/settings-rework/` and `docs/superpowers/` exist today; the split's design, plan and research live in Drop Watcher's
`docs/superpowers/`.

## Documented deviations

| Rule | What differs | Why | Decided | Re-check trigger |
|---|---|---|---|---|
| launcher-§6, *No default key* and *Labels* | The Search Master key's binding (`CLICK SearchMasterKey:LeftButton`, Bindings.xml's second row) gets a default key at run time: Ctrl-Alt-S (stored `ALT-CTRL-S`, the client's modifier order), set once per character by `NS.ItemSearchKey.TryDefaultKey` (`modules/ItemSearchKey.lua`, the `char.keyDefaulted` flag) only while the key runs nothing and the binding has no key, saved to the binding set in force; Bindings.xml itself carries no `default` attribute. Its label (`modules/Window.lua`) is the owner's "Search Master", a noun, not a verb phrase | Owner ruling R11 of the split (Drop Watcher `docs/superpowers/specs/2026-11-27-itemsearch-split-design.md` §2), carrying over Drop Watcher's own row for the same key (decided 2026-11-25, Ka0sAddonsCommonTasks `docs/2026-11-25-ITEM_SEARCH/03_SPEC.md` §4.6): the key is the feature's headline way in, and the never-steal check answers the rule's reason, a key that collides with an existing binding (`tests/test_item_search_key.lua`, Review Focus 3; smoke IS-2) | 2026-11-27 | A smoke report of the key taking a bound key, or the standard ruling on runtime default keys |
| launcher-§6, *No default key* | The Wowhead key's binding (`CLICK SearchMasterWowheadKey:LeftButton`, Bindings.xml's third row, labeled "Show Wowhead link") gets a default key at run time: Ctrl-Alt-W (stored `ALT-CTRL-W`), set once per character by `NS.ItemSearchKey.TryWowheadKey` (`modules/ItemSearchKey.lua`, the `char.wowheadKeyDefaulted` flag) by the Search Master key's rules: only while the key runs nothing and the binding has no key, out of combat, saved to the binding set in force; Bindings.xml carries no `default` attribute | The owner's request of 2026-12-19 (the Wowhead link, Ka0sAddonsCommonTasks session of the NPC Search run): the key is the link's main way in, and the never-steal check answers the rule's reason as for the row above (`tests/test_wowhead.lua`; smoke WH-1, WH-8) | 2026-12-19 | A smoke report of the key taking a bound key, or the standard ruling on runtime default keys |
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
feature's first ask only bringing that load forward; still never in combat and never while Search Master is off.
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
