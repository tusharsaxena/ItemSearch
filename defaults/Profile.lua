local _, NS = ...
-- defaults/Profile.lua — the AceDB defaults tree, the only place a default is written
-- (savedvariables-§2). Every schema row's `default` reads it.

local AU = NS.Constants.ITEM_SEARCH.AUCTION

-- The verdict's six Comparison values (owner ruling R10): LibKa0s-Verdict-1.0's DEFAULTS, Ka0s Drop
-- Watcher's out-of-box values, so a fresh install judges as it does. A fresh copy, so this tree
-- shares no table with the library. The literal six stand in when the library is absent.
local V = LibStub and LibStub("LibKa0s-Verdict-1.0", true)
local COMPARISON = V and V.Settings and V.Settings.Defaults() or {
    scorer = "auto", weights = {}, sidegradeBand = 0, compareOwned = false, heirloomProtect = true,
    undesired = {},
}

-- The verdict badge's colors per look (modules/ItemSearchTipBadge.lua): read only while Use the
-- skin's colors is off, each the color Ka0s Default draws today (the look's owner token's default,
-- core/SkinSetup.lua), its text that tone times C.ITEM_SEARCH.BADGE.INK, as the badge inks it.
local function badgeColors()
    local B, out = NS.Constants.ITEM_SEARCH.BADGE, {}
    for _, look in ipairs(B.LOOKS) do
        local c = NS.SKIN_TOKENS[NS.Constants.TONE_TOKEN[B.TONE[look]]].default
        out[look] = { background = { r = c[1], g = c[2], b = c[3] },
            text = { r = c[1] * B.INK, g = c[2] * B.INK, b = c[3] * B.INK } }
    end
    return out
end

NS.defaults = {
    profile = {
        enabled = true,     -- the Enable Ka0s Search Master row (slash `enable` / `disable`)
        scale   = 1,        -- the Search Master window's scale (0.5 .. 2)
        alpha   = 1,        -- the Search Master window's opacity (0 .. 1)
        locked  = false,    -- the Search Master window cannot be dragged while true
        -- The load-time indexing notice in chat (LN-AD-ItemSearch, core/AnnounceSetup.lua): on by default.
        announceLoad = true,
        -- The General > Window tab (FF-2, LibKa0s#98): windows fade in on show and out on hide, the
        -- durations in seconds (0 = no fade). LibKa0s-Widgets-1.0's fader reads this table at every
        -- show and hide (W.RegisterFade, core/WidgetsSetup.lua); the library's own windows follow it.
        general = { fade = true, fadeIn = 0.2, fadeOut = 0.2 },
        -- The window (modules/ItemSearchWindow.lua): its switch, its bar color (the player's class
        -- color, the skin's accent, or the custom one; IS-18) and the waypoint pins. Its drop point, size and last tab are drag-,
        -- resize- and pick-only state no control sets (`point`, `size`, `tab`), written by
        -- modules/ItemSearchWindow.lua alone (architecture-§5's named-owner rule; docs/ARCHITECTURE.md
        -- names the writer), with no default: it opens centered at C.ITEM_SEARCH.WINDOW's size on the
        -- first tab. `minimized` is the window folded to its title bar (MIN-IS; the minimize mark's
        -- state, stored like the lock and written by modules/ItemSearchWindow.lua alone): a profile from
        -- before it reads this default, so it opens expanded.
        window = {
            enabled = true, barFromSkin = true, barClassColor = false,
            barColor = { r = 0.90, g = 0.75, b = 0.30 }, pins = true, minimized = false,
            -- NPC Search (ItemSearch#10, the Creatures page's Window tab): what the search box finds
            -- (items, creatures, quests) and the order a creature's Drops table starts in ("chance",
            -- "quality", "value", the Value column, or "quests"). The Auction column's switch
            -- (`auctionColumn`) retired with the column (IR-IS-W4; core/Database.lua's step 4).
            searchItems = true, searchNPCs = true, searchQuests = true, dropsSort = "chance",
        },
        -- Only the professions you know, in the tooltip and as the window's default.
        myProfessionsOnly = true,
        -- Leave the other faction's vendors out of the tooltip's Sold by (counted on one dim line)
        -- and, to start with, out of the window's Sold by tab.
        hideOtherFaction = true,
        -- The tooltip block (modules/ItemSearchTip.lua): its switch, Shift-only, the separator, the
        -- key hint, the comparison tooltips (off), the rows per section, completed quests hidden,
        -- the recipe rows' skill levels, the Keep / Hold / Auction / Vendor / Toss badge and its
        -- reasons, the text sizes, the sections and the order they are written in (the page's drag
        -- list writes it whole).
        tooltip = {
            enabled = true, shiftOnly = false, header = true, hint = true, comparison = false,
            rows = 3, hideCompleted = true, craftSkill = true, badge = true, reasons = true,
            -- The block's text sizes in points (the owner, 2026-11-28): the Search Master label 2
            -- larger than the client's 12, the section headings at 12, everything else 1 smaller.
            labelSize = 14, headingSize = 12, bodySize = 11,
            -- The verdict badge's look (the owner, 2026-11-28: "make this text configurable"; no outline by
            -- default, the owner's later call: the outline read badly in the client), the tooltip's and the window's verdict panel's: its text's size in
            -- points, its font flags ("", "OUTLINE" or "THICKOUTLINE"), whether its colors follow the
            -- skin, and each look's text and background colors, read while they do not.
            badgeSize = 10, badgeFlags = "", badgeColorsFromSkin = true, badgeColors = badgeColors(),
            -- Quests holds every quest the item ties to (IS-9: the old "also" section folded in;
            -- schema v2, core/Database.lua).
            sections = { drops = true, gathered = true, vendors = true, quests = true, crafting = true,
                skinned = true },
            order = { "drops", "gathered", "vendors", "quests", "crafting", "skinned" },
            -- Each section heading's icon (IS-7, ItemSearch#7), keyed by section and written whole:
            -- the player's pick, a texture path or FileDataID (none: the shipped icon,
            -- C.ITEM_SEARCH.HEAD_ICONS), and a picked glyph's color, six lowercase hex digits (none: white).
            icons = {}, iconColors = {},
        },
        -- The creature block on unit tooltips (modules/NPCSearchTip.lua, ItemSearch#10): its switch
        -- (under the tooltip block's, tooltip.enabled), when it shows ("always", "shift", "ctrl" or
        -- "alt" held), the top drops' order ("chance", "quality", "value" or "quests"), gray drops no
        -- quest wants left out, the other faction's, race's and class's quests left out, repeatable
        -- turn-ins grouped to one row, and each section's switch. Rows per section are the item
        -- block's (tooltip.rows). Show world drops (ItemSearch#13), off: a creature's drops with no
        -- chance or one under 0.1% that no quest wants are left out of the block and, to start with, out
        -- of the window's Drops tab. sectionOrder (FU-IS-SECTLIST): the order the block writes its eight
        -- sections in, the Contents tab's drag list (NS.NPCSearchTip.ORDER's; `rare` is the label line's).
        -- In your log (ItemSearch#17, IS17-1) comes first, before Quests (schema v6 writes it there in an
        -- order stored before it, core/Database.lua).
        creatures = {
            enabled = true, modifier = "always", order = "chance", hideGray = false, hideOther = true,
            groupRepeat = true, worldDrops = false,
            -- ItemSearch#15: the common turn-in quests left out of the creature tooltip's Quests, and the
            -- quests always left out and never left out (quest id lists, settings/CreaturePage.lua's writers)
            hideCommon = true, questHide = {}, questShow = {},
            -- ItemSearch#16 (IS16-2): Still need judges the world-drop recipes too (default: left out)
            stillNeedWorld = false,
            sections = { inLog = true, quests = true, drops = true, stillNeed = true, worth = true, vendor = true,
                trainer = true, skins = true, rare = true },
            sectionOrder = { "inLog", "quests", "drops", "stillNeed", "worth", "vendor", "trainer", "skins" },
        },
        -- Record the prices the merchant window shows (into global.prices,
        -- modules/ItemSearchPrices.lua), and when ForeverDB_Full loads: "window" (the window's first
        -- open of a session) or "never".
        recordPrices = true,
        fullDB = "window",
        -- A Sell verdict's Auction or Vendor answer (modules/ItemSearchAuction.lua): compare with
        -- Auctionator's prices (read only while it is loaded), the auction's length in hours (2, 8
        -- or 24), the house's cut in percent and how much more than the vendor, in percent, the
        -- auction must bring after the cut and the deposit.
        auction = { enabled = true, duration = AU.DURATION, cut = AU.CUT, margin = AU.MARGIN },
        -- Who draws the way to a pin (modules/ItemSearchWaypoint.lua): "auto" (TomTom when it is
        -- loaded, else Search Master's arrow), "tomtom" or "arrow".
        waypoints = "auto",
        -- Search Master's arrow (LibKa0s-WaypointArrow-1.0): its settings at the library's own key
        -- names, seeded from its DEFAULTS: the look, the Text block and the Position block (offsets
        -- from the screen's center, written by a drag, and the arrow's own lock).
        arrow = {
            style = "raised", useSkinColors = true,
            farColor = { r = 1, g = 0.82, b = 0, a = 1 }, nearColor = { r = 0.35, g = 0.80, b = 0.45, a = 1 },
            scale = 1,
            font = "Ka0s Prototype", fontFromSkin = true, fontSize = 12,
            fontColor = { r = 1, g = 1, b = 1, a = 1 }, fontColorFromSkin = true, useClassColorFont = false,
            fontFlags = "@skin", fontShadow = true, fontShadowFromSkin = true,
            textPosition = "BELOW", showLabel = false, distanceUnits = "yards",
            x = 0, y = 200, lock = false,
        },
        -- The verdict's six (settings/Pages.lua's Comparison page).
        comparison = COMPARISON,
        skin = {
            source      = "ka0s",                     -- Ka0s skins, or EllesmereUI
            skin        = NS.DEFAULT_SKIN or "ka0s",  -- the library's per-client default: WoW Forever here
            ignorePanel = true,                       -- skinning-§3: the settings panel keeps the client look by default
            ignoreFonts = false,
            font        = "",                         -- a LibSharedMedia key; "" keeps the skin's
            texture     = "",                         -- a LibSharedMedia key; "" keeps the skin's
            outline     = "hud",
            pickerSeen  = false,                      -- the first-run skin picker was closed here
        },
    },
    -- 0, never the current version: AceDB strips a value equal to its default at logout and
    -- backfills it onto legacy accounts (savedvariables-§1). minimap is LibDBIcon's own table,
    -- shared with the Minimap button row (launcher-§3).
    global = { schemaVersion = 0, minimap = { hide = false } },
    -- Per character: whether the Search Master key's one-time default was tried here
    -- (modules/ItemSearchKey.lua). No default value is stored; the key is written on the try.
    char = {},
}
