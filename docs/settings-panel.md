# Settings panel — Ka0s Item Search

The panel is LibKa0s-Options-1.0's, built from the schema (options-ui). Its category registers at
login; each page body builds on its first show.

| Page | Covers |
|---|---|
| Ka0s Item Search (landing) | The logo, the tagline and the slash command list |
| General | Master controls, the skin, both key bindings |
| Item Search | The item tooltip's block, its sections and their order, the Item Search window, the waypoints and the arrow, the Item Search key |
| Comparison | The verdict's six settings: scoring, every spec's stat weights, unwanted item types |
| Profiles | AceDB profiles: switch, copy, reset, delete |

Every page but the landing has a Defaults button that resets that page's rows; the global reset
is General's. The Item Search and Comparison pages are registered by `settings/Pages.lua`.

## Landing

Drawn by the library from `NS.LANDING` (`settings/General.lua`): logo `media/logos/itemsearch.logo.tga`,
the TOC's `## Notes`, and one row per `NS.COMMANDS` entry. No tab strip (options-ui-§13).

## General

### Master controls

Composed by `H.MasterControls` with General visibility omitted (the window is opened by the player)
and no Sim mode row (Item Search ships no simulator):

| Row | Schema path |
|---|---|
| Enable Ka0s Item Search | `enabled` |
| Master scale | `scale` |
| Master opacity | `alpha` |
| Lock frame | `locked` |
| Debug console | `state.debugConsole` (session) |
| Minimap button | `global.minimap.shown` (inverts onto `global.minimap.hide`) |
| Test mode | `state.testMode` (session) |
| Reset position | button: `NS.Window.ResetPosition` |
| Reset all settings | button: the confirmation, then the profile reset |

### Skin

The library's Appearance tab over `skin.source`, `skin.skin`, `skin.ignorePanel`, `skin.ignoreFonts`,
`skin.font`, `skin.texture` and `skin.outline`, written through `NS.WriteSkinChoice`.
*Ignore settings panel* defaults to on (skinning-§3).

### Keybindings

The library's Keybindings tab over `NS.BINDINGS`: *Toggle Item Search window*
(`CLICK ItemSearchToggleWindow:LeftButton`) and *Item Search* (`CLICK ItemSearchKey:LeftButton`).
Keys stay the client's and are never stored in a profile (options-ui-§20). Bindings.xml carries no
default key (launcher-§6); the Item Search key is given Ctrl-Alt-S (stored `ALT-CTRL-S`) once per
character, only while that key runs nothing and the binding has none (owner ruling R11).

The launcher's right-click menu lists Enabled, Locked, Test mode and Show window; Show window shares
its handler with `/is toggle` and the key binding (launcher-§2, launcher-§6).

## Item Search

Rows from `settings/ItemSearchRows.lua` and `settings/ItemSearchArrowRows.lua`, on three schema tabs
and one host tab.

### Item tooltip

| Subgroup | Rows (schema paths) |
|---|---|
| Tooltip block | Add Item Search to item tooltips (`tooltip.enabled`, solo: the others dim while it is off), Comparison tooltips too (`tooltip.comparison`), Rows per section (`tooltip.rows`, 1 to 20), Show the key hint (`tooltip.hint`), Only while holding Shift (`tooltip.shiftOnly`), Separator line (`tooltip.header`), Show the Keep / Hold / Auction / Vendor / Toss badge (`tooltip.badge`), Explain the badge (`tooltip.reasons`, dims with the badge off), Show recipe skill levels (`tooltip.craftSkill`) |
| Text size | Item Search label (`tooltip.labelSize`, 14), Section headings (`tooltip.headingSize`, 12), Rows and reasons (`tooltip.bodySize`, 11): sliders, 8 to 20 points, drawn on the next paint; each dims with the block off |
| Badge | Font size (`tooltip.badgeSize`, 10, 8 to 16 points), Font flags (`tooltip.badgeFlags`: None (the default), Outline, Thick outline), Use the skin's colors (`tooltip.badgeColorsFromSkin`, on), then per verdict (Keep, Hold, Auction, Vendor, Toss) a text color and a background color on one line (`tooltip.badgeColors.<look>.text`, `.background`; Ka0s Default's colors), dimmed while Use the skin's colors is on (the narrow reading of options-ui-§17). Read by the tooltip's badge and the window's verdict panel; none dims with the tooltip block off |
| Auction prices | Compare with Auctionator prices (`auction.enabled`), Auction duration (`auction.duration`: 2, 8 or 24 hours), Auction house cut (%) (`auction.cut`), Auction must beat vendor by (%) (`auction.margin`); every row dims while Auctionator is not loaded |
| Tooltip and window | Only professions you know (`myProfessionsOnly`), Hide the other faction's vendors (`hideOtherFaction`) |
| Sections | one switch per section (`tooltip.sections.drops`, `.gathered`, `.vendors`, `.quests`, `.crafting`, `.skinned`, `.also`), Hide completed quests (`tooltip.hideCompleted`) |

After the group: *Section order*, the library's ReorderList over `tooltip.order` (a map row, written
whole through the seam; `settings/ItemSearchPage.lua`).

### Item Search window

| Subgroup | Rows |
|---|---|
| Window | Enable the Item Search window (`window.enabled`, solo), Record vendor prices (`recordPrices`), Load ForeverDB (Full) (`fullDB`: When the Item Search window opens, Never; dims while ForeverDB_Full is not installed) |
| Bars | Bar color (`window.barColor`, `classColorSource = "player"`) beside Use class color (`window.barClassColor`, off by default), then Use the skin's color (`window.barFromSkin`) on the next line. The bars draw the player's class color while Use class color is on and it resolves, else the skin's accent while Use the skin's color is on, else the swatch, its opacity kept under every mode (`modules/ItemSearchWindow.lua` through the library's `FollowColor`; options-ui-§17, IS-18). No row dims (anti-pattern #74) |

### Waypoints

Waypoints (`waypoints`: Automatic, TomTom, Item Search's arrow) and Waypoint pins (`window.pins`);
then the arrow's own blocks, LibKa0s-WaypointArrow-1.0's WaypointArrowSettings at `arrow.*` (Waypoint
arrow, Arrow text, Arrow position with its Reset position button), every row dimmed while Waypoints
resolves to TomTom.

### Keybindings

The library's key editor over the Item Search key alone (the same row General › Keybindings draws).

## Comparison

LibKa0s-Verdict-1.0's drop-in settings section (owner ruling R10, `NS.Verdict.Settings`), every value
at `comparison.*`, defaulted from `defaults/Profile.lua` (the library's DEFAULTS, so a fresh install
judges as Ka0s Drop Watcher does out of the box):

| Tab | Rows |
|---|---|
| Scoring | Score with (`comparison.scorer`: Automatic, Pawn, My weights, None), Sidegrade band (`comparison.sidegradeBand`), Compare against items in my bags (`comparison.compareOwned`), Protect heirlooms (`comparison.heirloomProtect`) |
| Weights | the library's editor: a spec strip of your class's talent trees, one slider per stat, the Pawn scale import box (`comparison.weights`, a map) |
| Unwanted types | the library's editor: the same strip, one checkbox per item type your class's loot comes in (`comparison.undesired`, a map) |

Every editor write goes through `NS.SetByPath`; a change makes every kept badge verdict stale and
repaints an open window.

## Profiles

AceDBOptions drawn by AceConfigDialog into the page ([profiles.md](profiles.md)).
