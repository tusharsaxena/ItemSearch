local _, NS = ...
-- settings/CreatureRows.lua — the Creatures page's schema rows (NPC Search, ItemSearch#10; the run's spec,
-- Ka0sAddonsCommonTasks docs/2026-12-18-NPC_SEARCH/03_SPEC.md §6, mockup board NPCSettings). The
-- addon loads on WoW Forever alone, so no row carries a `clients` declaration (clients-§9).
--
-- The page (`creatures`, settings/Pages.lua) draws three schema tabs, in this order:
--   * General: Add Item Search to creature tooltips, unheaded (the creature block's switch, under the
--     item block's own, Item Search > Item tooltip's first row); Display (Show it: always, or only while
--     Shift, Ctrl or Alt is held; Top drops order: chance, quality, value or quests first).
--   * Contents: Sections shown (one switch per section of the creature block, the Rare and spawn count
--     on the label line's right among them, then Hide gray drops); Drops (Show world drops, ItemSearch#13:
--     the block's and the window's Drops tab's default, so it never dims with the block's switch); Quests
--     (Leave out other factions', races' and classes' quests, Group repeatable turn-ins).
--   * Item Search window: Search finds (Items, Creatures, Quests: what the Item Search window's search box lists);
--     Drops table (the order a creature's Drops tab starts in, the Auction column while Auctionator is
--     loaded).
-- Rows per section is the item block's (tooltip.rows, Item Search > Item tooltip > Display); the
-- creature block's tooltips say so rather than drawing it twice. The in-log highlight is the skin's
-- owner token is.inLog (core/SkinSetup.lua), beside the quest marks: a skin color, not a setting.
-- Every `default` references defaults/Profile.lua (savedvariables-§2). The makers and checks are
-- settings/RowMakers.lua's (NS.Settings.RowMakers).

local Settings = NS.Settings
local L        = NS.L
local M        = Settings.RowMakers
local D        = NS.defaults.profile

local PAGE = "creatures"
Settings.CREATURES_PAGE = PAGE

-- A dependent row's tail when its parent, Add Item Search to creature tooltips, is on another tab
-- (options-ui-§21, Dependent rows), and the item block's switch it sits under.
local NEEDS_BLOCK = " " .. L["Needs Add Item Search to creature tooltips (Creatures > General)."]
local NEEDS_ITEM_BLOCK = " " .. L["Needs Add Item Search to item tooltips (Item Search > Item tooltip)."]

-- The creature block's sections, in the order it writes them (NS.NPCSearchTip.ORDER), then the label
-- line's Rare and spawn count, each with its switch's label and tooltip.
local SECTIONS = {
    { key = "quests", label = L["Quests"],
      tip = L["The quests the creature belongs to: the ones in your log first, marked in orange, then the rest with their level. You kill it, it drops an objective, it gives the quest or takes it in."] },
    { key = "drops", label = L["Top drops"],
      tip = L["Its likeliest drops in the Top drops order, each with its badge; a drop a quest in your log needs is orange, with the quest under it."] },
    { key = "stillNeed", label = L["Recipes and collectibles you still need"],
      tip = L["The drops you would collect, whatever their chance: a recipe for one of your professions you do not know, a pet, mount or toy you lack."] },
    { key = "worth", label = L["Worth per kill"],
      tip = L["What a kill brings on average: each drop's chance times the best of its vendor and auction prices, plus the money it drops."] },
    { key = "vendor", label = L["Vendor stock"],
      tip = L["What a vendor sells, the best three for you first (a recipe you lack, a reagent your recipes use, food, drink and ammunition for your level), with the price and limited stock marked."] },
    { key = "trainer", label = L["Trainer spells"],
      tip = L["What a trainer teaches: how many you can learn now and the next one."] },
    { key = "skins", label = L["Skinned into"],
      tip = L["What the creature skins into, with the Skinning skill it needs and yours."] },
    { key = "rare", label = L["Rare and spawn count"],
      tip = L["On the block's Item Search line: the creature's rank (Elite, Rare, Rare Elite, Boss) and how many spawn points ForeverDB knows."] },
}
Settings.CREATURE_SECTIONS = SECTIONS

-- A creature setting moved: the creature block's lines are kept per tooltip and keyed on every option
-- they read (modules/NPCSearchTipCache.lua), so the next hover draws the new ones with no reaction here.
-- A window setting moved: an open window repaints (its search runs again for the search switches).
local function repaintSearchWindow()
    local W = NS.ItemSearchWindow
    if W and W.ApplySettings then W.ApplySettings() end
end

local function searchAgain()
    local W = NS.ItemSearchWindow
    if W and W.IsShown and W.IsShown() and W.SearchNow then W.SearchNow() else repaintSearchWindow() end
end

-- Show world drops moved: the Drops tab's World drops filter takes it and an open window repaints
-- (the block's lines key on it, modules/NPCSearchTipCache.lua).
local function worldDefault()
    local NP = NS.NPCSearchPane
    if NP and NP.WorldDefault then NP.WorldDefault() else repaintSearchWindow() end
end

-- The Drops tab's start order moved: its kept view state is dropped, so the next paint starts in the
-- new order (NP.RestartDrops, which a profile switch runs too).
local function restartDrops()
    local NP = NS.NPCSearchPane
    if NP and NP.RestartDrops then NP.RestartDrops() else repaintSearchWindow() end
end

local function off() return NS.GetSetting("tooltip.enabled") ~= true or NS.GetSetting("creatures.enabled") ~= true end

-- ── General ─────────────────────────────────────────────────────────────────────────────────

local function general()
    local C = D.creatures
    local at = { page = PAGE, group = L["General"] }
    M.bool("creatures.enabled", C.enabled, L["Add Item Search to creature tooltips"],
        L["Under every creature's tooltip, say which of its quests are in your log, what it drops for you, what a kill is worth, what it sells or trains and what it skins into. Needs the ForeverDB addon, as the item tooltip does."]
            .. NEEDS_ITEM_BLOCK,
        M.with(at, { solo = true, disabledIf = M.unless("tooltip.enabled", true) }))
    local sub = M.with(at, { subgroup = L["Display"], disabledIf = off })
    M.pick("creatures.modifier", C.modifier, M.choices({
        "always", L["Always"], "shift", L["While holding Shift"], "ctrl", L["While holding Ctrl"],
        "alt", L["While holding Alt"],
    }), L["Show it"],
        L["Add the block on every creature hover, or only while you hold Shift, Ctrl or Alt as the tooltip opens. Each section shows Rows per section rows (Item Search > Item tooltip > Display)."]
            .. " " .. L["Needs Add Item Search to creature tooltips."], sub)
    M.pick("creatures.order", C.order, M.choices({
        "chance", L["Chance"], "quality", L["Quality"], "value", L["Value"], "quests", L["Quests first"],
    }), L["Top drops order"],
        L["The order the Top drops section lists the creature's drops in: likeliest first, best quality first, most worth per kill first, or the quest drops first. A drop a quest in your log needs always leads."]
            .. " " .. L["Needs Add Item Search to creature tooltips."], sub)
end

-- ── Contents ────────────────────────────────────────────────────────────────────────────────

local function contents()
    local C = D.creatures
    local shown = { page = PAGE, group = L["Contents"], subgroup = L["Sections shown"], disabledIf = off }
    for _, s in ipairs(SECTIONS) do
        M.bool("creatures.sections." .. s.key, C.sections[s.key], s.label, s.tip .. NEEDS_BLOCK, shown)
    end
    M.bool("creatures.hideGray", C.hideGray, L["Hide gray drops"],
        L["Leave the gray (poor) drops no quest wants out of the Top drops section."] .. NEEDS_BLOCK, shown)
    local floor = NS.ItemSearch.Percent(NS.Constants.ITEM_SEARCH.DROP_FLOOR)
    M.bool("creatures.worldDrops", C.worldDrops, L["Show world drops"],
        L["List a creature's world drops: the ones ForeverDB gives every creature of its level band, with no chance or one under %s. Off, the creature tooltip's Top drops and the Item Search window's Drops tab list its own drops: a chance of %s or more, or a quest drop whatever its chance. The Drops tab's filter shows them while you look; Still need lists the world recipes you lack and Worth per kill counts every drop either way."]:format(floor, floor),
        { page = PAGE, group = L["Contents"], subgroup = L["Drops"], onChange = worldDefault })
    local quests = M.with(shown, { subgroup = L["Quests"] })
    M.bool("creatures.hideOther", C.hideOther, L["Leave out other factions', races' and classes' quests"],
        L["Leave out the quests your faction, race or class cannot take, and the ones ForeverDB marks unobtainable or gone. The Item Search window's Quests tab lists them behind its filter."]
            .. NEEDS_BLOCK, quests)
    M.bool("creatures.groupRepeat", C.groupRepeat, L["Group repeatable turn-ins into one row"],
        L["Draw a repeatable quest offered under one title in many places (a cloth donation in every capital) as one row, after the others."]
            .. NEEDS_BLOCK, quests)
end

-- ── Item Search window ──────────────────────────────────────────────────────────────────────────────────

local function window()
    local W = D.window
    local needs = " " .. L["Needs Enable the Item Search window (Item Search > Item Search window)."]
    local wOff = M.unless("window.enabled", true)
    local finds = { page = PAGE, group = L["Item Search window"], subgroup = L["Search finds"], disabledIf = wOff,
        onChange = searchAgain }
    M.bool("window.searchItems", W.searchItems, L["Items"],
        L["The Item Search window's search box lists the items whose name matches, or the item with that id."] .. needs, finds)
    M.bool("window.searchNPCs", W.searchNPCs, L["Creatures"],
        L["The search box lists the creatures whose name matches, or the creature with that id, under Creatures."] .. needs, finds)
    M.bool("window.searchQuests", W.searchQuests, L["Quests"],
        L["The search box lists the quests whose title matches, or the quest with that id, under Quests."] .. needs, finds)
    local drops = M.with(finds, { subgroup = L["Drops table"], onChange = repaintSearchWindow })
    M.pick("window.dropsSort", W.dropsSort, M.choices({
        "chance", L["Chance"], "quality", L["Quality"], "value", L["Per kill"], "quests", L["Quests first"],
    }), L["Drops table starts sorted by"],
        L["The order a creature's Drops tab starts in each session; a column's title or the Sort mark changes it while you look, and Reset puts this one back."]
            .. needs, M.with(drops, { onChange = restartDrops }))
    M.bool("window.auctionColumn", W.auctionColumn, L["Show the Auction column with Auctionator"],
        L["Add an Auction column to a creature's Drops tab with the price Auctionator last saw for each item. Needs the Auctionator addon: while it is not loaded the column is not drawn."]
            .. needs, drops)
end

NS.SchemaRuntime.AddRows(M.Collect(function()
    general()
    contents()
    window()
end))
