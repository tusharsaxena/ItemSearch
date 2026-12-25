# Schema — Ka0s Search Master

## SavedVariables

Exactly two (savedvariables-§4, toc-file-§2):

- `SearchMasterDB` — AceDB-3.0, defaults from `defaults/Profile.lua`.
- `SearchMasterPerfDB` — LibKa0s-Perf-1.0's capture ring, outside the profile tree (performance-§5).

The addon was called Ka0s Item Search until the rename to Ka0s Search Master on 2026-12-25 (ItemSearch#11),
and the old names were `ItemSearchDB` and `ItemSearchPerfDB`. Nothing migrates them, so an install from
before the rename starts on defaults. To keep the old data, log out and edit the files under
`WTF/Account/<account>/SavedVariables/`: rename `ItemSearch.lua` to `SearchMaster.lua`, then inside it
rename the global `ItemSearchDB` to `SearchMasterDB` (and `ItemSearchPerfDB` to `SearchMasterPerfDB`, if
it is there). The README's FAQ carries the same steps.

Nothing is read from any other addon's SavedVariables; Drop Watcher's Item Search data is not
migrated (library-stack-§6, design ruling R5): a player who used Item Search inside Drop Watcher
starts fresh here, and Drop Watcher deletes its own copy.

## Shape and defaults

```
SearchMasterDB
  global
    schemaVersion = 0            -- default 0; the runner raises it to NS.SCHEMA_VERSION (6)
    minimap = { hide = false }   -- LibDBIcon's own table (launcher-§3); LibDBIcon adds minimapPos
    prices = { [npcID] = { [itemID] = { p, q, t } } }   -- recorded vendor prices; no default
    learnedRecipes = { [spell] = { skillLine, reagents, made, name, build } }   -- no default
  char
    keyDefaulted = true          -- the Search Master key's one-time default was tried here; no default
    wowheadKeyDefaulted = true   -- the Wowhead key's one-time default (Ctrl-Alt-W) was tried here; no default
  profiles.<name>
    enabled = true               -- Enable Ka0s Search Master; /sm enable, /sm disable
    scale   = 1                  -- Master scale (0.5 .. 2)
    alpha   = 1                  -- Master opacity (0 .. 1)
    locked  = false              -- Lock frame (the window's lock mark); /sm lock, /sm unlock
    announceLoad = true          -- Announce load-time indexing in chat (General > Master controls)
    general = {                  -- General > Window (FF-2, LibKa0s#98); read by the library's fader
      fade = true,               -- Fade windows and displays
      fadeIn = 0.2,              -- Fade-in duration (s), 0 .. 1, 0 = no fade
      fadeOut = 0.2,             -- Fade-out duration (s), 0 .. 1, 0 = no fade
    }
    window = {
      enabled = true,            -- Enable the Search Master window
      barClassColor = false,     -- DROPS FROM's bars: the class color, else the skin's accent,
      barFromSkin = true,        -- else the swatch, its opacity kept (IS-18)
      barColor = { r = 0.90, g = 0.75, b = 0.30 },
      pins = true,               -- Waypoint pins
      minimized = false,         -- folded to its title bar (the minimize mark, MIN-IS); see Writers
      searchItems = true,        -- Creatures > Search Master window > Search finds: Items (NPC Search, v3)
      searchNPCs = true,         --   ... Creatures
      searchQuests = true,       --   ... Quests
      dropsSort = "chance",      -- a creature's Drops tab starts in: "chance" | "quality" | "value" | "quests"
      -- drag-, resize- and pick-only state, no default (see Writers): point, size, tab
    }
    myProfessionsOnly = true     -- Only professions you know (tooltip and window)
    hideOtherFaction  = true     -- Hide the other faction's vendors (tooltip and window)
    tooltip = {
      enabled = true, shiftOnly = false, header = true, hint = true, comparison = false,
      rows = 3,                  -- 1 .. 20 rows per section
      hideCompleted = true, craftSkill = true, badge = true, reasons = true,
      labelSize = 14, headingSize = 12, bodySize = 11,   -- the block's text sizes, 8 .. 20 points
      badgeSize = 10,            -- the verdict badge's text, 8 .. 16 points (tooltip and window panel)
      badgeFlags = "",          -- "" (none), "OUTLINE" or "THICKOUTLINE"
      badgeColorsFromSkin = true,   -- off: the swatches below
      badgeColors = { keep, hold, auction, vendor, toss = { text = {r,g,b}, background = {r,g,b} } },
      sections = { drops, gathered, vendors, quests, crafting, skinned = true },   -- Quests: every quest the item ties to (IS-9)
      order = { "drops", "gathered", "vendors", "quests", "crafting", "skinned" },
      icons = {},                -- IS-7: [section] = a texture path or FileDataID; none: the shipped icon
      iconColors = {},           -- IS-7: [section] = "rrggbb", a picked glyph's color; none: white
    }
    creatures = {                -- NPC Search's creature block (ItemSearch#10, schema v3); rows per
                                 -- section are tooltip.rows
      enabled = true,            -- Add Search Master to creature tooltips (dims under tooltip.enabled)
      modifier = "always",       -- Show it: "always" | "shift" | "ctrl" | "alt"
      order = "chance",          -- Top drops order: "chance" | "quality" | "value" | "quests"
      hideGray = false,          -- Hide gray drops no quest wants
      worldDrops = false,        -- Show world drops (ItemSearch#13): a drop with no chance or under 0.1%
                                 -- that no quest wants; the block's and the window Drops tab's default
      hideOther = true,          -- leave out other factions', races' and classes' quests (and gone ones)
      groupRepeat = true,        -- group repeatable turn-ins into one row, sorted last
      hideCommon = true,         -- ItemSearch#15: leave the common turn-in quests out of Quests (every
                                 -- relation a drop, every linking item 100+ creatures drop, no quest item)
      questHide = {},            -- quest ids always left out (Always hide these quests); never one in your log
      questShow = {},            -- quest ids never left out (Never hide these quests), over questHide.
                                 -- New keys, no schema step: an older profile reads these defaults
      stillNeedWorld = false,    -- ItemSearch#16: Still need judges the world-drop recipes too (a world
                                 -- drop 20+ creatures drop), after the creature's own finds. A new key,
                                 -- no schema step
      sections = { inLog, quests, drops, stillNeed, worth, vendor, trainer, skins, rare = true },
                                 -- inLog (ItemSearch#17): the quests in your log, a section of their own
      sectionOrder = { "inLog", "quests", "drops", "stillNeed", "worth", "vendor", "trainer", "skins" },
                                 -- FU-IS-SECTLIST: the order the block writes its sections in (the
                                 -- Contents tab's drag list); `rare` is the label line's, never ordered.
                                 -- New key, no schema step: an older profile reads this default. v6
                                 -- writes inLog just before quests in an order stored before it
    }
    recordPrices = true          -- Record vendor prices
    fullDB = "window"            -- Load ForeverDB (Full): "window" (the window's first open) | "never"
    auction = { enabled = true, duration = 8, cut = 5, margin = 10 }   -- 2 / 8 / 24 h; 0..50 %; 0..200 %
    waypoints = "auto"           -- "auto" | "tomtom" | "arrow" | "chat" (LibKa0s-WaypointArrow-1.0's shared list)
    arrow = { ... }              -- LibKa0s-WaypointArrow-1.0's settings at its own key names (its DEFAULTS)
    comparison = {               -- the verdict's six (LibKa0s-Verdict-1.0's Settings.DEFAULTS, R10)
      scorer = "auto", weights = {}, sidegradeBand = 0, compareOwned = false,
      heirloomProtect = true, undesired = {},
    }
    skin = {
      source = "ka0s", skin = <library default: WoW Forever>,
      ignorePanel = true, ignoreFonts = false,
      font = "", texture = "", outline = "hud",
      pickerSeen = false,
    }
```

Session-only rows (never stored): `state.debugConsole` (the console checkbox) and `state.testMode`.
NPC Search keeps its window state for the session alone and never stores it: the history of
subjects (`modules/ItemSearchHistory.lua`, 50 entries), the open search tab and each tab's sort
(`modules/ItemSearchGroups.lua`), each creature or quest tab's sort and filters and the tab picked
last per subject kind (`modules/NPCSearchPane.lua`). `window.tab` stays the item's tab.
The Minimap button row's path is `global.minimap.shown`; its get/set invert onto `global.minimap.hide`.

The verdict engine reads the six `comparison.*` values on every judgment (`NS.VerdictConfig`,
`core/VerdictSetup.lua`); no verdict mode is stored, so the library's Forever default (scoreFirst)
stands.

## Writers

Every row goes through `NS.SetByPath` (`settings/Schema.lua`). The named non-setting state and its
writers (architecture-§5):

| State | Owner | Writers |
|---|---|---|
| `profile.window.point` | `modules/ItemSearchWindow.lua` | `savePoint` (a title-bar drag's end, a resize's end), `ISW.ResetPosition` (Master controls' Reset position) |
| `profile.window.size` | `modules/ItemSearchWindow.lua` | `onResizeStop` (the corner grip) |
| `profile.window.tab` | `modules/ItemSearchWindow.lua` | `ISW.SelectTab` (a tab pick) |
| `profile.window.minimized` | `modules/ItemSearchWindow.lua` | the fold's `set` (`ISW.ToggleFold`, the minimize mark's click; the expand on showing an item or searching for text). Default `false`, so a profile from before it opens expanded; a fold never writes `point` or `size` |
| `global.prices` | `modules/ItemSearchPrices.lua` | the merchant window's read (MERCHANT_SHOW, a debounced MERCHANT_UPDATE); the cap's prune |
| `global.learnedRecipes` | `modules/ItemSearchLearn.lua` (store made by `modules/ItemSearch.lua`'s `IS.Learned`) | the profession window's read; the session's first `IS.Learned` prunes entries the shipped table covers |
| `char.keyDefaulted` | `modules/ItemSearchKey.lua` | `IK.TryDefaultKey`, once per character |
| `char.wowheadKeyDefaulted` | `modules/ItemSearchKey.lua` | `IK.TryWowheadKey`, once per character |
| `global.minimap.minimapPos` | LibDBIcon | LibDBIcon's own drag |

## Migrations

| Version | Step | What it does |
|---|---|---|
| 0 → 1 | pre-versioning | nothing to reshape; the stamp itself |
| 1 → 2 | `foldAlso`, per profile (IS-9, ItemSearch#9) | the tooltip's "also" section (Reward from / starts quest) folded into Quests: `tooltip.sections.also` removed, Quests switched on when it was on, and "also" taken out of `tooltip.order` (Quests keeps its place) |
| 2 → 3 | a no-op (NPC Search, ItemSearch#10) | the stamp: `creatures.*` (`creatures.worldDrops` too, ItemSearch#13, added before v3 shipped) and `window.searchItems`, `.searchNPCs`, `.searchQuests`, `.dropsSort`, `.auctionColumn` arrive with their defaults; no stored value moves or changes meaning |
| 3 → 4 | `retireAuctionColumn`, per profile (IR-IS-W4, ruling R8) | `window.auctionColumn` removed: the creature's Drops tab folds Vendor, Auction and Per kill into one Value column (per kill at the best of the vendor and auction prices), so the Auction column's switch has nothing left to show or hide; every other `window.*` value stays (`dropsSort = "value"` is the Value column) |
| 4 → 5 | `migrateWaypoints`, per profile (IR-IS-ADOPT, LibKa0s#141, ruling R14) | a stored `waypoints` goes through LibKa0s-WaypointArrow-1.0's `MigrateProvider` with the ItemSearch map: auto, tomtom and arrow keep their meaning, anything off the shared list (auto, tomtom, arrow, chat) reads as auto; nothing stored writes nothing (the default stands); without the library the value is left as it is |
| 5 → 6 | `insertInLog`, per profile (ItemSearch#17, IS17-1) | the creature block's In your log section (`inLog`) written just before `quests` in a stored `creatures.sectionOrder` (after every stored section when Quests is not among them, so the block's read puts Quests after it). AceDB keeps an array index by index, stripping each entry equal to the default's at logout and filling the gaps from the default on load, so the stored list is read with the v5 default in its gaps and written back whole; nothing stored writes nothing (the default, In your log first, stands); an order that has `inLog` is left as it is |

A new step is appended to `STEPS` in `core/Database.lua` with `to = N`, and `NS.SCHEMA_VERSION` is
raised to `N` in the same change. A profile-scoped step sets `perProfile = true`. Drop Watcher's
Item Search schema steps (16 to 18) are not carried: this addon's first build has nothing to reshape.

Each step has its own test in `tests/test_database.lua`, and one end-to-end upgrade test (releasing-§2.B10,
PRR-B10) seeds a store stamped v2 with 2.1.0-release's keys alone, runs the runner to v6 and checks every
value where it now lives, the stamp and a second run that moves nothing.
