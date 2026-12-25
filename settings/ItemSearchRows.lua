local _, NS = ...
-- settings/ItemSearchRows.lua — the Items page's schema rows, and the Keep or Sell page's Prices rows (Item Search spec §4.7, mockup
-- board 3; moved from Ka0s Drop Watcher, DropWatcher#19). The addon loads on WoW Forever alone, so
-- no row carries a `clients` declaration (clients-§9).
--
-- The Items page (`itemSearch`, settings/Pages.lua) draws five schema tabs, in this order
-- (the settings reorg of 2026-11-29, docs/superpowers/plans/2026-11-29-settings-reorg.md):
--   * Item tooltip: Add Search Master to item tooltips, unheaded (the block's switch; with Search
--     Master's window switch it decides whether ForeverDB loads at all, spec §2); Display
--     (Comparison tooltips too, Rows per section, Show the key hint, Only while holding Shift,
--     Separator line, Show recipe skill levels; round 3 spec §4.2, §5); Text size.
--   * Contents: Sections (FU-IS-SECTLIST: one drag list, a row a section with its enabled checkbox,
--     settings/SectionList.lua over LibKa0s-Widgets-1.0's ReorderPool, drawn by the page's
--     afterSubgroup hook over the `tooltip.sections.*` rows and the `tooltip.order` map row, all
--     skipRender); Details (Hide completed quests); Section icons (IS-7: one icon chooser per
--     section over the `tooltip.icons` and `tooltip.iconColors` map rows, skipRender, written whole,
--     drawn by the same hook); Filters and data (Only
--     professions you know, one switch for the tooltip and the window, feedback spec §4; Hide the
--     other faction's vendors, the same, R4-DW-08; Record vendor prices, round 3 spec §4.4).
--   * Badge: In the tooltip (Show the Keep / Hold / Auction / Vendor / Toss badge, Explain the
--     badge, dimmed with the badge off; round 3 spec §4.5); Look (the badge's size, flags, colors).
--   * Search Master window: Opening and data (its switch and Load ForeverDB (Full), round 3 spec
--     §4.6); Bars (Use class color, else Use the skin's color, else the swatch; IS-18). Density, Font
--     size, Zone and level columns and Remember recent searches went in ISF-DW-05 (feedback spec
--     §5.1, §5.2, §5.4; schema step 17). The window remembers its size and last tab with no
--     setting; its lock is the Master controls' Lock row.
--   * Waypoints (ISF-DW-07, feedback spec §6): Map pins (Waypoint pins, then Waypoints: Automatic,
--     TomTom or Search Master's arrow, which only a pin's click uses); then Search Master's arrow's own
--     blocks, LibKa0s's WaypointArrowSettings rows (settings/ItemSearchArrowRows.lua, after the
--     Options instance), under Arrow look, Arrow text and Arrow position.
--   The headings restate no tab's name or stem (options-ui-§7; the settings rework of 2026-12-09,
--   docs/settings-rework/2026-12-09/).
-- The Search Master key is set on General > Keybindings alone.
-- The Keep or Sell page's Prices tab (the Auctionator comparison, R5-DW-13..16) is declared here
-- too, ahead of the verdict's own tabs (settings/Pages.lua).
-- Every `default` references defaults/Profile.lua (savedvariables-§2). The makers and checks are
-- settings/RowMakers.lua's (NS.Settings.RowMakers), so a row here is shaped like every other row.

local K = NS.Constants
local Settings = NS.Settings
local L        = NS.L
local M        = Settings.RowMakers
local D        = NS.defaults.profile

local PAGE = "itemSearch"
-- The Keep or Sell page (settings/Pages.lua); its key stays the verdict section's "comparison".
Settings.KEEP_OR_SELL_PAGE = "comparison"

-- A dependent row's tail when its parent, Add Search Master to item tooltips, is on another tab
-- (options-ui-§21, Dependent rows).
local NEEDS_BLOCK = " " .. L["Needs Add Search Master to item tooltips (Items > Item tooltip)."]

-- The tooltip block's sections, in their default order (NS.ItemSearchTip.ORDER), each with its
-- switch's label and tooltip. The section order list names them the same way.
local SECTIONS = {
    { key = "drops", label = L["Drops from"],
      tip = L["The creatures, objects and containers that drop the item, likeliest first, with their chance, and the level a world drop starts at."] },
    { key = "gathered", label = L["Gathered from"],
      tip = L["The herbs, veins and fishing nodes the item is gathered from, with the profession and skill each needs and its chance."] },
    { key = "vendors", label = L["Sold by"],
      tip = L["The vendors that sell the item, each with its price where one is known; the ones only the other faction can buy from are counted on one line, or listed in red with Hide the other faction's vendors off."] },
    { key = "quests", label = L["Quests"],
      tip = L["Every quest the item ties to, each line saying how: Starts quest, Drop for quest, Used in quest or Reward from. A quest item ForeverDB ties to no quest says Quest item (quest unknown)."] },
    { key = "crafting", label = L["Crafting"],
      tip = L["The recipes the item is a reagent in, with the skill-up color your rank gives a recipe you know."] },
    { key = "skinned", label = L["Skinned from"],
      tip = L["The creatures the item is skinned from, likeliest first, with their chance."] },
}
Settings.ITEM_SEARCH_SECTIONS = SECTIONS

-- The section order's check: every entry a known section, none twice, at least one.
local KEYS = {}
for i, s in ipairs(SECTIONS) do KEYS[i] = s.key end
local validOrder = M.orderOf(KEYS)
Settings.ValidSectionOrder = validOrder

-- A switch moved: Search Master reads ForeverDB's state again (modules/ItemSearch.lua's IS.Refresh; a
-- switch is not an ask, so it loads nothing, clients-§11), and the window closes once its switch is off.
local function refreshSearch()
    if NS.ItemSearch and NS.ItemSearch.Refresh then NS.ItemSearch.Refresh() end
end
local function windowSwitch()
    refreshSearch()
    local W = NS.ItemSearchWindow
    if W and not W.Available() then W.Close() end
end
local function repaintSearchWindow()
    local W = NS.ItemSearchWindow
    if W and W.ApplySettings then W.ApplySettings() end
end
-- "Only professions you know": the window's Crafting filter follows the setting again (spec §4).
local function followProfessions()
    local W = NS.ItemSearchWindow
    if W and W.FollowProfessionsSetting then W.FollowProfessionsSetting() else repaintSearchWindow() end
end
-- "Hide the other faction's vendors": the window's Sold by filter follows the setting again (R4-DW-08).
local function followFaction()
    local W = NS.ItemSearchWindow
    if W and W.FollowFactionSetting then W.FollowFactionSetting() else repaintSearchWindow() end
end

-- ── the Keep or Sell page's Prices tab, and the Items page's tooltip tabs ──────────

-- A Sell verdict's Auction or Vendor answer (R5-DW-13..16): its comparison with Auctionator's prices,
-- under its own heading. Each row is dimmed while Auctionator is not loaded, and the length and the
-- two percentages while the comparison is off; a change makes every kept verdict stale, moves the
-- auction scan stamp so every kept creature's worth per kill is priced again under the new rule
-- (FU-IS-WORTH, owner call C4), and repaints the window's verdict panel.
local function auctionChanged()
    local IVD = NS.ItemSearchVerdict
    if IVD and IVD.Bump then IVD.Bump() end
    local IAU = NS.ItemSearchAuction
    if IAU and IAU.Restamp then IAU.Restamp() end
    repaintSearchWindow()
end

-- On the Keep or Sell page's Prices tab (settings reorg 2026-11-29): the tab holds this one subject,
-- so it draws no subsection heading (options-ui-§7).
local function auctionRows()
    local A, AD = K.ITEM_SEARCH.AUCTION, D.auction
    local missing = function() return not NS.Compat.AuctionatorLoaded() end
    local at = { page = Settings.KEEP_OR_SELL_PAGE, group = L["Prices"], disabledIf = missing,
        onChange = auctionChanged }
    local needs = L["Needs the Auctionator addon: while it is not loaded, every sale says Vendor."]
    M.bool("auction.enabled", AD.enabled, L["Compare with Auctionator prices"],
        L["When the badge says to sell an item, compare the price Auctionator last saw on the auction house with the vendor's: Auction when an auction brings more, after the house's cut and the deposit, by the margin below; else Vendor. A bound item, or one Auctionator has no price for, always says Vendor."]
            .. " " .. needs, at)
    local sub = M.with(at, {
        disabledIf = function() return missing() or NS.GetSetting("auction.enabled") ~= true end })
    local list = {}
    for _, hours in ipairs(A.DURATIONS) do
        list[#list + 1] = hours
        list[#list + 1] = L["%d hours"]:format(hours)
    end
    M.pick("auction.duration", AD.duration, M.choices(list), L["Auction duration"],
        L["The auction length the deposit is worked out for: a share of the vendor price, larger for a longer auction. The deposit counts against the auction, as it is lost when the item does not sell."]
            .. " " .. needs, sub)
    M.slider("auction.cut", AD.cut, 0, A.CUT_MAX, 1, L["Auction house cut (%)"],
        L["The share of the sale price the auction house keeps, 5% on a faction auction house."] .. " " .. needs,
        M.with(sub, { validate = M.wholeIn(0, A.CUT_MAX) }))
    M.slider("auction.margin", AD.margin, 0, A.MARGIN_MAX, 1, L["Auction must beat vendor by (%)"],
        L["How much more than the vendor's price, in percent, an auction must bring after the cut and the deposit before the badge says Auction."]
            .. " " .. needs, M.with(sub, { validate = M.wholeIn(0, A.MARGIN_MAX) }))
end

-- The block's text sizes (the owner, 2026-11-28), under their own heading after Display:
-- whole points from C.ITEM_SEARCH.TIP_FONT.MIN to MAX, drawn on the next paint
-- (modules/ItemSearchTipFonts.lua); a write repaints the role fonts, so the lines on screen follow
-- at once (IST.RepaintFonts, review F-002).
local function repaintTipFonts()
    local IST = NS.ItemSearchTip
    if IST and IST.RepaintFonts then IST.RepaintFonts() end
end

local function textSizes(sub)
    local T, F = D.tooltip, K.ITEM_SEARCH.TIP_FONT
    local at = M.with(sub, { subgroup = L["Text size"], validate = M.wholeIn(F.MIN, F.MAX),
        onChange = repaintTipFonts })
    local needs = " " .. L["Needs Add Search Master to item tooltips."]
    M.slider("tooltip.labelSize", T.labelSize, F.MIN, F.MAX, 1, L["Search Master label"],
        L["The size, in points, of the block's Search Master line, in the tooltip's own font."] .. needs, at)
    M.slider("tooltip.headingSize", T.headingSize, F.MIN, F.MAX, 1, L["Section headings"],
        L["The size, in points, of each section's heading (Drops from, Sold by, Crafting ...), in the tooltip's own font."]
            .. needs, at)
    M.slider("tooltip.bodySize", T.bodySize, F.MIN, F.MAX, 1, L["Rows and reasons"],
        L["The size, in points, of every other line of the block: the rows, \"and N more\", the badge's reasons and the key hint, in the tooltip's own font. The item's own lines above the block keep the game's size."]
            .. needs, at)
end

-- The verdict badge's look (the owner, 2026-11-28: "give it an outline (make this text configurable -
-- font color, font flags, background colors per verdict type, etc)"), under Look on the Badge tab,
-- after In the tooltip: the text's size and flags, then Use the skin's colors and each look's text and
-- background swatches on one line (modules/ItemSearchTipBadge.lua). The tooltip's pill and the
-- window's verdict panel's read them both, so no row dims with the tooltip block's switch. Each
-- look's pair is a palette (one color per verdict, options-ui-§17's exemption: no class color), and
-- a swatch is wholly unread while the skin's colors are on, so it is dimmed then (the narrow reading
-- of options-ui-§17, standard v2.122.0). A change builds the badge's parts again (IST.ForgetLooks)
-- and repaints the window.
local function badgeChanged()
    local IST = NS.ItemSearchTip
    if IST and IST.ForgetLooks then IST.ForgetLooks() end
    repaintSearchWindow()
end

local BADGE_LOOK_LABELS = { keep = L["Keep"], hold = L["Hold"], auction = L["Auction"], vendor = L["Vendor"], toss = L["Toss"] }

local function badgeColorRows(at)
    local T = D.tooltip
    M.bool("tooltip.badgeColorsFromSkin", T.badgeColorsFromSkin, L["Use the skin's colors"],
        L["Draw each verdict's badge in the skin's color for it, its text and icon in a dark shade of that color. The text and background color swatches below are not read while this is on."],
        M.with(at, { startsLine = true }))
    local skin = M.unless("tooltip.badgeColorsFromSkin", false)
    local unread = " " .. L["Not read while Use the skin's colors is on."]
    for _, look in ipairs(K.ITEM_SEARCH.BADGE.LOOKS) do
        local word, base = BADGE_LOOK_LABELS[look], "tooltip.badgeColors." .. look
        M.add(M.with(at, { path = base .. ".text", type = "color", default = T.badgeColors[look].text,
            label = L["%s text color"]:format(word), startsLine = true, validate = M.isColor, disabledIf = skin,
            tooltip = L["The color of the %s badge's text and icon."]:format(word) .. unread }))
        M.add(M.with(at, { path = base .. ".background", type = "color", default = T.badgeColors[look].background,
            label = L["%s background color"]:format(word), validate = M.isColor, disabledIf = skin,
            tooltip = L["The color of the %s badge's pill."]:format(word) .. unread }))
    end
end

-- The Badge tab (settings reorg 2026-11-29): In the tooltip (the badge's switch and its reasons, which
-- need the tooltip block on the Item tooltip tab), then Look (the rows above, read by the tooltip's
-- pill and the window's verdict panel alike).
local function badgeTab()
    local T, S = D.tooltip, K.ITEM_SEARCH.BADGE.SIZE
    local inTip = { page = PAGE, group = L["Badge"], subgroup = L["In the tooltip"] }
    local off = M.unless("tooltip.enabled", true)
    M.bool("tooltip.badge", T.badge, L["Show the Keep / Hold / Auction / Vendor / Toss badge"],
        L["On the block's Search Master label line, on the tooltip's right side, show a badge that says what to do with the item: Keep, Hold, Auction, Vendor or Toss, with a score from 0 to 100 of how sure it is of that word. The word comes from what the item is still good for to this character (its quests, your recipes, an upgrade, a new collectible). Advice only: Search Master never moves or deletes an item, and when it isn't sure it never says Toss."]
            .. NEEDS_BLOCK, M.with(inTip, { disabledIf = off }))
    M.bool("tooltip.reasons", T.reasons, L["Explain the badge"],
        L["Under the badge, name the two things that weigh most in it and the largest thing that pulls it down, then, when Search Master isn't sure, what would make it surer (open your profession window, wait for the item info). Needs Show the Keep / Hold / Auction / Vendor / Toss badge."],
        M.with(inTip, { disabledIf = function() return off() or NS.GetSetting("tooltip.badge") ~= true end }))
    local at = { page = PAGE, group = L["Badge"], subgroup = L["Look"], onChange = badgeChanged }
    local both = " " .. L["Used by the tooltip's badge and the Search Master window's verdict panel."]
    M.slider("tooltip.badgeSize", T.badgeSize, S.MIN, S.MAX, 1, L["Font size"],
        L["The size, in points, of the Keep / Hold / Auction / Vendor / Toss badge's text. The pill grows with it."] .. both,
        M.with(at, { startsLine = true, validate = M.wholeIn(S.MIN, S.MAX) }))
    M.pick("tooltip.badgeFlags", T.badgeFlags, M.choices({
        "", L["None"], "OUTLINE", L["Outline"], "THICKOUTLINE", L["Thick outline"],
    }), L["Font flags"], L["The outline around the badge's text: an outline keeps it readable on every verdict's color."] .. both, at)
    badgeColorRows(at)
end

-- The Item tooltip tab: the block's switch leads unheaded (options-ui-§7's master switch), then
-- Display (what the block draws and when) and Text size.
local function itemTooltipTab()
    local T = D.tooltip
    local at = { page = PAGE, group = L["Item tooltip"] }
    local off = M.unless("tooltip.enabled", true)
    M.bool("tooltip.enabled", T.enabled, L["Add Search Master to item tooltips"],
        L["Under every item tooltip (your bags, chat links, the loot window, other addons' tooltips), say where the item drops, who sells it, its quests and its recipes. Needs the ForeverDB addon: without it the tooltip shows nothing of Search Master. ForeverDB loads a few seconds after you log in, or sooner when you hover an item or open the Search Master window first, and never in combat. With this and the Search Master window both off, it never loads."],
        M.with(at, { solo = true, onChange = refreshSearch }))
    local sub = M.with(at, { subgroup = L["Display"], disabledIf = off })
    M.bool("tooltip.comparison", T.comparison, L["Comparison tooltips too"],
        L["Add the block to the comparison tooltips beside the item tooltip as well. Needs Add Search Master to item tooltips."], sub)
    M.slider("tooltip.rows", T.rows, NS.ItemSearch.TIP_ROWS_MIN, NS.ItemSearch.TIP_ROWS_MAX, 1,
        L["Rows per section"],
        L["How many rows each section of the tooltip shows, 1 to 20, before \"and N more\": drop sources, vendors, quests, recipes and skinned creatures alike. The Search Master window lists every one. Needs Add Search Master to item tooltips."],
        M.with(sub, { validate = M.wholeIn(NS.ItemSearch.TIP_ROWS_MIN, NS.ItemSearch.TIP_ROWS_MAX) }))
    M.bool("tooltip.hint", T.hint, L["Show the key hint"],
        L["Close the block with a line naming the key bound to Search Master and what it does. No line while the key is unbound. Needs Add Search Master to item tooltips."], sub)
    M.bool("tooltip.shiftOnly", T.shiftOnly, L["Only while holding Shift"],
        L["Add the block only while you hold Shift as the tooltip opens. Needs Add Search Master to item tooltips."], sub)
    M.bool("tooltip.header", T.header, L["Separator line"],
        L["Draw a thin line across the tooltip above Search Master's block, on item and creature tooltips. Needs Add Search Master to item tooltips."], sub)
    M.bool("tooltip.craftSkill", T.craftSkill, L["Show recipe skill levels"],
        L["On each recipe row of the Crafting section, show the skill levels where the recipe's orange, yellow, green and gray start, each in its color, the band your rank is in bracketed, in place of the profession's name. Needs Add Search Master to item tooltips."], sub)
    textSizes(sub)
end

-- The Contents tab, what Search Master shows: Sections (FU-IS-SECTLIST: each section's switch and the
-- `tooltip.order` map row, all skipRender; its heading heads the one drag list, a row a section with
-- its enabled checkbox, that settings/Pages.lua's afterSubgroup hook draws after them,
-- settings/SectionList.lua), Details (Hide completed quests, a plain checkbox), Section icons, then
-- Filters and data (the rows that shape the tooltip and the window alike).
Settings.ITEM_SEARCH_SECTIONS_HEADING = L["Sections"]
Settings.ITEM_SEARCH_SECTION_ICONS = L["Section icons"]

local function contentsTab()
    local T = D.tooltip
    local off = M.unless("tooltip.enabled", true)
    -- Each section's switch and the order, kept in the schema (Defaults, `/sm set`, `/sm list`) and
    -- drawn as the one drag list (skipRender, settings/ItemSearchPage.lua over settings/SectionList.lua).
    local sections = { page = PAGE, group = L["Contents"], subgroup = Settings.ITEM_SEARCH_SECTIONS_HEADING,
        disabledIf = off, skipRender = true }
    for _, s in ipairs(SECTIONS) do
        M.bool("tooltip.sections." .. s.key, T.sections[s.key], s.label, s.tip .. NEEDS_BLOCK, sections)
    end
    M.map("tooltip.order", T.order, validOrder, L["Section order"],
        L["The order the tooltip writes its sections in. Drag a section by its handle to move it."],
        sections)
    -- Details: what the list's sections draw, plain checkboxes under it.
    M.bool("tooltip.hideCompleted", T.hideCompleted, L["Hide completed quests"],
        L["Leave the quests you have completed out of the tooltip. The Search Master window still lists them. Needs Quests."],
        { page = PAGE, group = L["Contents"], subgroup = L["Details"],
            disabledIf = function() return off() or NS.GetSetting("tooltip.sections.quests") ~= true end })
    -- Each section heading's icon (IS-7, ItemSearch#7): two map rows written whole, skipRender, drawn
    -- as one O.IconChooser per section by the page's afterSubgroup hook under Section icons
    -- (settings/ItemSearchPage.lua). A write repaints the window's section header; the tooltip's lines
    -- cache sees the new tables (IST.Options). Not dimmed with the block: the window draws them too.
    local HI = NS.ItemSearchHeadIcons
    local icons = { page = PAGE, group = L["Contents"], subgroup = Settings.ITEM_SEARCH_SECTION_ICONS,
        onChange = repaintSearchWindow }
    M.map(HI.ICONS_PATH, T.icons, HI.ValidIcons, L["Section icons"],
        L["The icon in front of each section's heading, in the tooltip and the Search Master window. Reset icon puts the section's own icon back."], icons)
    M.map(HI.COLORS_PATH, T.iconColors, HI.ValidColors, L["Section icon colors"],
        L["The color each section's glyph icon is drawn in. Only a glyph takes a color; white is none."], icons)
    local data = { page = PAGE, group = L["Contents"], subgroup = L["Filters and data"] }
    -- One switch for the tooltip and the window's Crafting tab (spec §4).
    M.bool("myProfessionsOnly", D.myProfessionsOnly, L["Only professions you know"],
        L["Show only the recipes of professions you have, in the tooltip and, to start with, in the Search Master window's Crafting tab. The tooltip counts the rest on one line. Until your skills are read, every recipe shows."],
        M.with(data, { onChange = followProfessions }))
    M.bool("hideOtherFaction", D.hideOtherFaction, L["Hide the other faction's vendors"],
        L["Leave out the vendors only the other faction can buy from, in the tooltip's Sold by and, to start with, in the Search Master window's Sold by tab (its Only my faction filter). The tooltip counts them on one line. A vendor ForeverDB names no faction for always shows."],
        M.with(data, { onChange = followFaction }))
    -- Round 3 spec §4.4: the prices the merchant window shows, recorded.
    M.bool("recordPrices", D.recordPrices, L["Record vendor prices"],
        L["When you open a vendor, write down the price of everything it sells, so the Sold by tab and the tooltip show it the next time you look the item up. Kept for every character on this account; a later visit updates it."],
        M.with(data, { onChange = repaintSearchWindow }))
end

-- ── Search Master window ──────────────────────────────────────────────────────────────────────

local function window()
    local W = D.window
    local at = { page = PAGE, group = L["Search Master window"], subgroup = L["Opening and data"],
        onChange = repaintSearchWindow }
    M.bool("window.enabled", W.enabled, L["Enable the Search Master window"],
        L["The Search Master window: search an item by name or id and see every source, quest and recipe. Opened by the Search Master key, the Show window key, the minimap button's menu or /sm search. Off, it does not open, and with the tooltip block off too ForeverDB is never loaded."],
        M.with(at, { solo = true, onChange = windowSwitch }))
    -- Round 3 spec §4.6: when ForeverDB_Full (the uncapped companion addon, its map spots) loads, if ever.
    local on = M.unless("window.enabled", true)
    M.pick("fullDB", D.fullDB, M.choices({
        "window", L["When the Search Master window opens"], "never", L["Never"],
    }), L["Load ForeverDB (Full)"],
        L["ForeverDB (Full) knows where far more creatures and vendors stand than ForeverDB alone, so more rows get a zone and a waypoint pin. It is large (some 80 MB while loaded), so it loads only on the Search Master window's first open of a session, never in combat and never from a tooltip, or never. Unavailable while ForeverDB_Full is not installed. Needs Enable the Search Master window."],
        M.with(at, {
            -- "failed" (LibKa0s#155): a load this session failed, so Full will not load until a /reload.
            disabledIf = function()
                local st = NS.ForeverDB.FullStatus()
                return on() or st == "missing" or st == "failed"
            end,
            onChange = function() if NS.ItemSearch.TryFull then NS.ItemSearch.TryFull() end end,
        }))
    local bars = M.with(at, { subgroup = L["Bars"] })
    -- The swatch and its Use class color companion on one line, Use the skin's color on the next
    -- (options-ui-§17, IS-18): class, then skin, then swatch (modules/ItemSearchWindow.lua's
    -- barColor). No `disabledIf` on any of them: the swatch's opacity is read under every mode
    -- (anti-pattern #74).
    M.add(M.with(bars, { path = "window.barColor", type = "color", default = W.barColor,
        label = L["Bar color"], startsLine = true, validate = M.isColor, classColorSource = "player",
        tooltip = L["The color of the drop chance bars in DROPS FROM. Not read while Use class color or Use the skin's color is on, except for its opacity."] }))
    M.bool("window.barClassColor", W.barClassColor, L["Use class color"],
        L["Draw the drop chance bars in your class's color. Bar color, beside this, is not read while this is on, except for its opacity."], bars)
    M.bool("window.barFromSkin", W.barFromSkin, L["Use the skin's color"],
        L["Draw the drop chance bars in the skin's accent color. Bar color is not read while this is on, except for its opacity; Use class color, while on, wins over this."], bars)
end

-- ── Waypoints (Item Search feedback spec §6, §9) ────────────────────────────────────────────

-- Map pins: the pins' switch, then who draws the way to a pin, which only a pin's click sets, so the
-- parent leads and each tooltip names the row it needs (options-ui-§21, Dependent rows). Search
-- Master's arrow's own rows (LibKa0s-WaypointArrow-1.0's WaypointArrowSettings) follow on this tab,
-- composed after the Options instance exists (settings/ItemSearchArrowRows.lua).
Settings.ITEM_SEARCH_WAYPOINTS = L["Waypoints"]
Settings.ITEM_SEARCH_MAP_PINS = L["Map pins"]   -- its afterSubgroup takes the kept body's probe (settings/Pages.lua)

local function waypoints()
    local at = { page = PAGE, group = Settings.ITEM_SEARCH_WAYPOINTS, subgroup = Settings.ITEM_SEARCH_MAP_PINS }
    local WP = NS.ItemSearchWaypoint
    M.bool("window.pins", D.window.pins, L["Waypoint pins"],
        L["Show a map pin on each row of the Search Master window with a known spot. Clicking it sets a waypoint there, with the arrow Waypoints names. Needs Enable the Search Master window (Items > Search Master window)."],
        M.with(at, { onChange = repaintSearchWindow }))
    -- The shared list (LibKa0s-WaypointArrow-1.0's ProviderValues, LibKa0s#141): Automatic, TomTom,
    -- Search Master's arrow, Chat only, in the library's order and Search Master's words.
    M.pick(WP.SETTING, D.waypoints, WP.Values(), L["Waypoints"],
        -- A function tooltip (LibKa0s#133, Options 40): read on each hover, so it names who draws now.
        -- WP.Method and WP.MethodLabel are pure reads.
        function()
            return L["Who shows a waypoint pin's way. Automatic uses TomTom when it is loaded, and Search Master's arrow otherwise. TomTom needs the TomTom addon: while it is not loaded, Search Master's arrow is used instead. Chat only names the place in one chat line and draws no arrow. Search Master's arrow's settings below show while this is Automatic or Search Master's arrow."]
                .. " " .. L["Now: %s."]:format(WP.MethodLabel(WP.Method()))
                .. " " .. L["Needs Waypoint pins."]
        end,
        M.with(at, { onChange = function()
            WP.ApplySettings()
            repaintSearchWindow()
        end }))
end

-- The Items page's tabs in strip order (the strip partitions by group in declaration order),
-- then the Keep or Sell page's Prices tab, declared before settings/Pages.lua registers the
-- verdict's rows so it leads that page's strip.
NS.SchemaRuntime.AddRows(M.Collect(function()
    itemTooltipTab()
    contentsTab()
    badgeTab()
    window()
    waypoints()
    auctionRows()
end))
