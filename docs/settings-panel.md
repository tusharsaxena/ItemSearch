# Settings panel — Ka0s Search Master

The panel is LibKa0s-Options-1.0's, built from the schema (options-ui). Its category registers at
login; each page body builds on its first show.

| Page | Covers |
|---|---|
| Ka0s Search Master (landing) | The logo, the tagline and the slash command list |
| General | Master controls, the window fade, the skin, the three key bindings |
| Items | The item tooltip's block, its sections, filters and their order, the badge, the Search Master window, the waypoints and the arrow |
| Creatures | NPC Search (ItemSearch#10): the creature tooltip's block, when it shows, its sections and quests, what the window's search finds and how a creature's drops start sorted |
| Keep or Sell | Every input that decides the badge's word: auction prices, then the verdict's six settings (scoring, every spec's stat weights, unwanted item types) |
| Profiles | AceDB profiles: switch, copy, reset, delete |

Every page but the landing has a Defaults button that resets that page's rows; the global reset
is General's. The Items, Creatures and Keep or Sell pages are registered by `settings/Pages.lua`. The
layout is the settings reorg of 2026-11-29 (`docs/superpowers/plans/2026-11-29-settings-reorg.md`),
relabeled by the settings rework of 2026-12-09 (`docs/settings-rework/2026-12-09/`) so no heading
restates its tab's name or a stem of it (options-ui-§7): a tab is a row's `group` and a heading inside
it is its `subgroup`; schema paths never moved.

## Landing

Drawn by the library from `NS.LANDING` (`settings/General.lua`): logo `media/logos/searchmaster.logo.tga`,
the TOC's `## Notes`, and one row per `NS.COMMANDS` entry. No tab strip (options-ui-§13).

## General

### Master controls

Composed by `H.MasterControls` with General visibility omitted (the window is opened by the player)
and no Sim mode row (Search Master ships no simulator):

| Row | Schema path |
|---|---|
| Enable Ka0s Search Master | `enabled` |
| Master scale | `scale` |
| Master opacity | `alpha` |
| Lock frame | `locked` |
| Debug console | `state.debugConsole` (session) |
| Minimap button | `global.minimap.shown` (inverts onto `global.minimap.hide`) |
| Test mode | `state.testMode` (session) |
| Announce load-time indexing in chat | `announceLoad` (default on): one `Indexing done: ...` line in chat with each part's time when load-time indexing ends (no start line since LibKa0s v1.140.1, Stepper 3) (LN-AD-ItemSearch, `core/AnnounceSetup.lua`, LibKa0s-Stepper-1.0's Announce). The work shared by Ka0s addons (the ForeverDB load, the recipe index) is announced once, by one addon |
| Reset position | button: `NS.Window.ResetPosition` |
| Reset all settings | button: the confirmation, then the profile reset; in combat the press and the accept are refused through the library (`O.RefuseInCombat`, options-ui-§2) |

### Window

The library's three fade rows (`H.FadeRows{ base = "general" }`, LibKa0s#98), declared after the
Master controls so the tab sits between them and Skin:

| Row | Schema path | Default |
|---|---|---|
| Fade windows and displays | `general.fade` | on |
| Fade-in duration (s) | `general.fadeIn` | 0.2 (0 to 1, step 0.05; 0 = no fade) |
| Fade-out duration (s) | `general.fadeOut` | 0.2 (0 to 1, step 0.05; 0 = no fade) |

Both sliders are disabled while the fade is off. LibKa0s-Widgets-1.0's fader reads the three keys at
every show and hide (`NS.RegisterFadeConfig`, `core/WidgetsSetup.lua`), so a write or a profile switch
takes at once. They drive the Search Master window and the library's own windows (the debug console, the
copy window, the perf panel, the waypoint arrow; the icon browser and the skin picker fade in only).

### Skin

The library's Appearance tab over `skin.source`, `skin.skin`, `skin.ignorePanel`, `skin.ignoreFonts`,
`skin.font`, `skin.texture` and `skin.outline`, written through `NS.WriteSkinChoice`.
*Ignore settings panel* defaults to on (skinning-§3).

### Keybindings

The library's Keybindings tab over `NS.BINDINGS`: *Toggle Search Master window*
(`CLICK SearchMasterToggleWindow:LeftButton`), *Search Master* (`CLICK SearchMasterKey:LeftButton`) and
*Show Wowhead link* (`CLICK SearchMasterWowheadKey:LeftButton`).
Keys stay the client's and are never stored in a profile (options-ui-§20). The one host line under
the library's intro (`spec.intro`) says what the Search Master key does and that Ctrl-Alt-S is set
once (R11). This is the only place the keys are set. Bindings.xml carries no
default key (launcher-§6); the Search Master key is given Ctrl-Alt-S (stored `ALT-CTRL-S`) once per
character, only while that key runs nothing and the binding has none (owner ruling R11), and the Wowhead
key Ctrl-Alt-W (stored `ALT-CTRL-W`) by the same rules. Before either default, each login moves any key
still bound to a pre-rename `CLICK ItemSearch*` command to its Search Master command
(`IK.MoveOldBindings`, the 2026-12-25 rename).

The launcher's right-click menu lists Enabled, Locked, Test mode and Show window; Show window shares
its handler with `/sm toggle` and the key binding (launcher-§2, launcher-§6).

## Items

Rows from `settings/ItemSearchRows.lua` and `settings/ItemSearchArrowRows.lua`, on five schema tabs:
Item tooltip, Contents, Badge, Search Master window, Waypoints. The page has no Keybindings tab: the
Search Master key is General > Keybindings'.

### Item tooltip

*Add Search Master to item tooltips* (`tooltip.enabled`, solo) leads the tab with no heading
(options-ui-§7's master switch); every other row here dims while it is off. Its tooltip says when
ForeverDB loads (FU-IS-STALETEXT): a few seconds after login at the library scheduler's idle moment
(LibKa0s#150, `IS.Schedule`), or sooner on an item hover or the window's open, never in combat, and
never while this switch and the window's are both off.

| Subsection | Rows (schema paths) |
|---|---|
| Display | Comparison tooltips too (`tooltip.comparison`), Rows per section (`tooltip.rows`, 1 to 20), Show the key hint (`tooltip.hint`), Only while holding Shift (`tooltip.shiftOnly`), Separator line (`tooltip.header`, the line above the block on item and creature tooltips; no rule between the creature block's sections since FU-IS-HEADGAP3), Show recipe skill levels (`tooltip.craftSkill`) |
| Text size | Search Master label (`tooltip.labelSize`, 14), Section headings (`tooltip.headingSize`, 12), Rows and reasons (`tooltip.bodySize`, 11): sliders, 8 to 20 points, repainted at once |

### Contents

What Search Master shows, in the tooltip and the window alike.

| Subsection | Rows |
|---|---|
| Sections | one drag list, a row a section (FU-IS-SECTLIST, the owner 2026-12-23: Sections shown and Section order merged): each row the drag handle, then an enabled checkbox carrying the section's label and its tooltip (Drops from, Gathered from, Sold by, Quests, Crafting, Skinned from; Quests lists every quest the item ties to, each line labeled with its relation, IS-9). Dragging a row reorders the sections, written whole to `tooltip.order` (a map row); a row's box writes that section's switch, the same keys as before (`tooltip.sections.drops`, `.gathered`, `.vendors`, `.quests`, `.crafting`, `.skinned`). Every one of those rows stays in the schema, skipRender, so the page's Defaults, `/sm set` and `/sm list` reach them. The boxes dim with the tooltip block off (options-ui-§21); a box and a drop are refused in combat (`O.RefuseInCombat`, options-ui-§2), the box going back to the stored value. The list is `settings/SectionList.lua` over LibKa0s-Widgets-1.0's pooled ReorderPool (LibKa0s#161: built once with its host, bound again on every render, `IsDragging` the drag's read), an AceGUI CheckBox made once a pooled row; drawn by the subsection's afterSubgroup hook (`settings/ItemSearchPage.lua`, `ISP.Sections`); its one-line help keeps the row gap above the list (`O.TextRow`'s `gapBelow`, LibKa0s#127) |
| Details | Hide completed quests (`tooltip.hideCompleted`, a plain checkbox under the list: what the Quests section draws, not a section); dims with the tooltip block off or Quests off |
| Section icons | one LibKa0s `O.IconChooser` per section (IS-7, ItemSearch#7: preview, Choose icon..., Reset icon, Icon color) over `tooltip.icons` and `tooltip.iconColors` (map rows, skipRender, written whole through `NS.ItemSearchHeadIcons`), drawn by the subsection's afterSubgroup hook (`settings/ItemSearchPage.lua` `ISP.SectionIcons`). The browser is the Options instance's own lease (Game icons, Markers, Glyphs, search), built on the first click; a color is kept only for a glyph; Reset icon puts the shipped icon back (`C.ITEM_SEARCH.HEAD_ICONS`), and so does the page's Defaults. Not dimmed with the tooltip block: the window's section header draws the same icon. The addon's stand-down closes the browser (`O.IconChooserStandDown`) |
| Filters and data | Only professions you know (`myProfessionsOnly`), Hide the other faction's vendors (`hideOtherFaction`), Record vendor prices (`recordPrices`): each shapes the tooltip and the Search Master window alike |

### Badge

| Subsection | Rows |
|---|---|
| In the tooltip | Show the Keep / Hold / Auction / Vendor / Toss badge (`tooltip.badge`), Explain the badge (`tooltip.reasons`, dims with the badge off); both dim with the tooltip block off, which their tooltips name with its location |
| Look | Font size (`tooltip.badgeSize`, 10, 8 to 16 points), Font flags (`tooltip.badgeFlags`: None (the default), Outline, Thick outline), Use the skin's colors (`tooltip.badgeColorsFromSkin`, on), then per verdict (Keep, Hold, Auction, Vendor, Toss) a text color and a background color on one line (`tooltip.badgeColors.<look>.text`, `.background`; Ka0s Default's colors), dimmed while Use the skin's colors is on (the narrow reading of options-ui-§17). Read by the tooltip's badge and the window's verdict panel; none dims with the tooltip block off |

### Search Master window

| Subsection | Rows |
|---|---|
| Opening and data | Enable the Search Master window (`window.enabled`, solo), Load ForeverDB (Full) (`fullDB`: When the Search Master window opens, Never; dims while ForeverDB_Full is not installed) |
| Bars | Bar color (`window.barColor`, `classColorSource = "player"`) beside Use class color (`window.barClassColor`, off by default), then Use the skin's color (`window.barFromSkin`) on the next line. The bars draw the player's class color while Use class color is on and it resolves, else the skin's accent while Use the skin's color is on, else the swatch, its opacity kept under every mode (`modules/ItemSearchWindow.lua` through the library's `FollowColor`; options-ui-§17, IS-18). No row dims (anti-pattern #74) |

### Waypoints

Map pins: Waypoint pins (`window.pins`), then Waypoints (`waypoints`: LibKa0s-WaypointArrow-1.0's
shared list, LibKa0s#141: Automatic, TomTom, Search Master's arrow, Chat only; the library's
`ProviderValues` in this addon's words). Chat only draws no arrow: a pin's click writes the one chat
line alone. Only a pin's click sets a waypoint, so the pins lead and each tooltip names the row
it needs: Waypoint pins ends "Needs Enable the Search Master window (Items > Search Master window).",
Waypoints "Needs Waypoint pins." (options-ui-§21, *Dependent rows*). Then the arrow's own blocks,
LibKa0s-WaypointArrow-1.0's WaypointArrowSettings at `arrow.*` (Arrow look, Arrow text, Arrow
position with its Reset position button); the look block's heading is this addon's `subgroup`
argument, so Character Ledger may name the same block differently. The arrow's blocks show while
Waypoints is Automatic or Search Master's arrow, the choices that can pick the arrow, and are hidden
while it is TomTom or Chat only, Reset position with them (`shownWhen`, options-ui-§22). Under Automatic they
are dimmed while TomTom is loaded, since TomTom then draws the way. Waypoints' tooltip is a function
(LibKa0s#133, Options 40), read on each hover: after its fixed sentence it names who draws now,
"Now: TomTom.", "Now: Search Master's arrow." or "Now: Chat only." (`WP.Method`, `WP.MethodLabel`), then
its dependent-row tail.

Kept bodies (LibKa0s#160, R17): the Items and Creatures pages render with `keep`, so a tab click,
a skin change and a profile switch re-show a tab's body and run its refreshers. Map pins' afterSubgroup
hook draws nothing and takes the body's probe on the Waypoints choice (`ISP.WaypointsProbe`): a profile
with another choice builds the Waypoints tab anew, since the arrow's rows' `shownWhen` is a shape no
refresher redraws. The Keep or Sell page is not kept (LibKa0s-Verdict-1.0's host tabs vouch for no
faithful re-show).

## Creatures

NPC Search's page (ItemSearch#10, schema v3), rows from `settings/CreatureRows.lua` on three schema
tabs: General, Contents, Search Master window. Rows per section is the item block's (`tooltip.rows`,
Items > Item tooltip > Display), so it is not drawn twice; the tooltips of Show it and the
sections say so. The in-log highlight is the skin's owner token `is.inLog` beside the quest marks, a
skin color rather than a row.

### General

*Add Search Master to creature tooltips* (`creatures.enabled`, solo, on) leads the tab with no heading.
It dims while Add Search Master to item tooltips (`tooltip.enabled`) is off, and its tooltip ends with
that row's name and location (options-ui-§21). Every other General and Contents row dims while either
switch is off.

| Subsection | Rows (schema paths) |
|---|---|
| Display | Show it (`creatures.modifier`: Always (the default), While holding Shift, While holding Ctrl, While holding Alt), Top drops order (`creatures.order`: Chance (the default), Quality, Value, Quests first; a drop a quest in your log needs always leads) |

### Contents

| Subsection | Rows |
|---|---|
| Sections | one drag list, a row a section of the creature block (FU-IS-SECTLIST), the same list as the Items page's (`settings/CreaturePage.lua` over `settings/SectionList.lua`): each row the drag handle and an enabled checkbox with the section's label and tooltip. In your log (`creatures.sections.inLog`, ItemSearch#17: the quests in your log, ready to turn in too, each title with its progress on every objective this creature answers; first), Quests (`creatures.sections.quests`, every other quest), Top drops (`.drops`), Still need (recipes and collectibles) (`.stillNeed`), Worth per kill (`.worth`), Vendor stock (`.vendor`), Trainer spells (`.trainer`), Skinned into (`.skins`), all on. Dragging writes the order the block writes its sections in, whole, to `creatures.sectionOrder` (a map row, new with this list; default `inLog, quests, drops, stillNeed, worth, vendor, trainer, skins`; schema v6 writes `inLog` just before `quests` in an order stored before ItemSearch#17); the block reads it at paint (`NT.Options().sectionOrder`) and the lines cache keys on it, so a move refills the next hover. The order alone has a schema step, the 5 → 6 one in docs/schema.md (`insertInLog` in `core/Database.lua`); the switches need none, an older profile reading their defaults through AceDB. The switches and the order stay schema rows, skipRender (Defaults, `/sm set`, `/sm list`). The boxes dim with either block switch off; a box and a drop are refused in combat |
| Details | Rare and spawn count (`creatures.sections.rare`, on: the label line's rank and spawns, a part of the label line, not a section, so it has no place in the order) and Hide gray drops (`creatures.hideGray`, off), plain checkboxes under the list |
| Drops | Show world drops (`creatures.worldDrops`, off, ItemSearch#13): a creature's drops with no chance or one under 0.1% that no quest wants, left out of the block's Top drops and, to start with, out of the window's Drops tab, whose World drops filter shows them while you look; never dimmed, since it is the window's default too. Then Include world-drop recipes in Still need (`creatures.stillNeedWorld`, off, ItemSearch#16): Still need judges the recipes that are world drops 20 or more creatures drop too, after the creature's own finds; off, it lists the creature's own recipes, pets, mounts and toys and the world drops' pets, mounts and toys (IS-TOY-2). It dims with either block switch off |
| Quests | Leave out other factions', races' and classes' quests (`creatures.hideOther`, on; also the ones ForeverDB marks unobtainable or gone, which the window's Quests tab lists behind its filter), Group repeatable turn-ins into one row (`creatures.groupRepeat`, on), Hide common turn-in quests (`creatures.hideCommon`, on, ItemSearch#15: a quest that reaches the creature only through drops 100 or more creatures drop, none a quest item, left out of the block's Quests; the window's Quests tab lists it behind its Common turn-ins filter), then two quest id lists, LibKa0s IdLists over map rows (skipRender, so Defaults, `/sm set` and `/sm list` reach them): Always hide these quests (`creatures.questHide`) and Never hide these quests (`creatures.questShow`), both empty. An entry is a quest id or a shift-clicked quest link, named from ForeverDB once it is loaded; a quest is on one list only (the writers, `CP.AddQuest` and `CP.RemoveQuest` in `settings/CreaturePage.lua`, refuse it on the other with a sentence, and store a new list each write). Precedence, highest first: a quest in your log always shows, then Never hide, then Always hide, then the rule while its switch is on. The lists dim with either block switch off |

### Search Master window

Every row dims while Enable the Search Master window (`window.enabled`) is off, and its tooltip names
that row and its location.

| Subsection | Rows |
|---|---|
| Search finds | Items (`window.searchItems`), Creatures (`window.searchNPCs`), Quests (`window.searchQuests`), all on: what the window's search box lists; a change searches again at once |
| Drops table | Drops table starts sorted by (`window.dropsSort`: Chance (the default), Quality, Value, Quests first; the start of each session's Drops tab and what its Reset goes back to). The Auction column's switch went with the column (IR-IS-W4: one Value column, per kill at the vendor price or the auction net the Keep or Sell verdict picks, FU-IS-WORTH) |

The page's Defaults resets these rows alone.

## Keep or Sell

Every input that decides the badge's word, on one page (the page key stays `comparison`):

| Tab | Rows |
|---|---|
| Prices | Compare with Auctionator prices (`auction.enabled`), Auction duration (`auction.duration`: 2, 8 or 24 hours), Auction house cut (%) (`auction.cut`), Auction must beat vendor by (%) (`auction.margin`); every row dims while Auctionator is not loaded. This addon's rows (`settings/ItemSearchRows.lua`); one subject, so no heading |
| Scoring | LibKa0s-Verdict-1.0's: Score with (`comparison.scorer`: Automatic, Pawn, My weights, None), Sidegrade band (`comparison.sidegradeBand`), Compare against items in my bags (`comparison.compareOwned`), Protect heirlooms (`comparison.heirloomProtect`) |
| Weights | the library's editor: a spec strip of your class's talent trees, one slider per stat, the Pawn scale import box (`comparison.weights`, a map) |
| Unwanted types | the library's editor: the same strip, one checkbox per item type your class's loot comes in (`comparison.undesired`, a map) |

Scoring, Weights and Unwanted types are LibKa0s-Verdict-1.0's drop-in section (owner ruling R10,
`NS.Verdict.Settings`), every value at `comparison.*`, defaulted from `defaults/Profile.lua` (the
library's DEFAULTS, so a fresh install judges as Ka0s Drop Watcher does out of the box). Without the
library major the page draws the Prices tab alone. Every write goes through `NS.SetByPath`; a change
makes every kept badge verdict stale and repaints an open window. The page's Defaults resets all four
tabs, the weights included (options-ui-§13: a page's Defaults is page-wide), which is why the badge's
look stays on the Items page.

## Profiles

AceDBOptions drawn by AceConfigDialog into the page ([profiles.md](profiles.md)).
