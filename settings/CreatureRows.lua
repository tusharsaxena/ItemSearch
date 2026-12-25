local _, NS = ...
-- settings/CreatureRows.lua — the Creatures page's schema rows (NPC Search, ItemSearch#10; the run's spec,
-- Ka0sAddonsCommonTasks docs/2026-12-18-NPC_SEARCH/03_SPEC.md §6, mockup board NPCSettings). The
-- addon loads on WoW Forever alone, so no row carries a `clients` declaration (clients-§9).
--
-- The page (`creatures`, settings/Pages.lua) draws three schema tabs, in this order:
--   * General: Add Search Master to creature tooltips, unheaded (the creature block's switch, under the
--     item block's own, Items > Item tooltip's first row); Display (Show it: always, or only while
--     Shift, Ctrl or Alt is held; Top drops order: chance, quality, value or quests first).
--   * Contents: Sections (FU-IS-SECTLIST: one drag list, a row a section of the creature block with its
--     enabled checkbox, over creatures.sections.* and creatures.sectionOrder, settings/CreaturePage.lua);
--     Details (Rare and spawn count, the label line's facts, and Hide gray drops); Drops (Show world drops, ItemSearch#13:
--     the block's and the window's Drops tab's default, so it never dims with the block's switch; and Include
--     world-drop recipes in Still need, ItemSearch#16, the block's alone); Quests
--     (Leave out other factions', races' and classes' quests, Group repeatable turn-ins, Hide common
--     turn-in quests, and the Always hide and Never hide quest lists, ItemSearch#15: map rows drawn as two
--     id lists under the subsection, settings/CreaturePage.lua).
--   * Search Master window: Search finds (Items, Creatures, Quests: what the Search Master window's search box lists);
--     Drops table (the order a creature's Drops tab starts in).
-- Rows per section is the item block's (tooltip.rows, Items > Item tooltip > Display); the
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

-- A dependent row's tail when its parent, Add Search Master to creature tooltips, is on another tab
-- (options-ui-§21, Dependent rows), and the item block's switch it sits under.
local NEEDS_BLOCK = " " .. L["Needs Add Search Master to creature tooltips (Creatures > General)."]
local NEEDS_ITEM_BLOCK = " " .. L["Needs Add Search Master to item tooltips (Items > Item tooltip)."]

-- The creature block's sections, in the order it writes them by default (NS.NPCSearchTip.ORDER, the
-- default of creatures.sectionOrder), then the label line's Rare and spawn count, each with its
-- switch's label and tooltip.
local SECTIONS = {
    -- ItemSearch#17 (IS17-1): the quests in your log in a section of their own, first
    { key = "inLog", label = L["In your log"],
      tip = L["The creature's quests in your log, ready to turn in too: each title, then your progress on every objective this creature answers, a drop with its chance here (3/10 Okra (48%)). Red not started, yellow under way, green done; turn in in blue."] },
    { key = "quests", label = L["Quests"],
      tip = L["The creature's other quests, each with its level: the ones you can pick up, the ones you are too low for, and the ones you completed while Hide completed quests is off. You kill it, it drops an objective, it gives the quest or takes it in."] },
    { key = "drops", label = L["Top drops"],
      tip = L["Its likeliest drops in the Top drops order, each with its badge; a drop a quest in your log needs is orange, with the quest under it."] },
    -- ItemSearch#16 (IS-REV, TDS-01): recipes, pets and mounts, toys too (IS-TOY-2); world-drop recipes behind their switch
    { key = "stillNeed", label = L["Still need (recipes and collectibles)"],
      tip = L["The drops you would collect: a recipe for one of your professions you do not know, a companion pet, mount or toy you lack; world-drop recipes only while Include world-drop recipes in Still need is on."] },
    { key = "worth", label = L["Worth per kill"],
      tip = L["What a kill brings on average: each drop's chance times its vendor price, or its auction price after the cut and deposit when the Keep or Sell comparison says Auction, plus the money it drops."] },
    { key = "vendor", label = L["Vendor stock"],
      tip = L["What a vendor sells, the best three for you first (a recipe you lack, a reagent your recipes use, food, drink and ammunition for your level), with the price and limited stock marked."] },
    { key = "trainer", label = L["Trainer spells"],
      tip = L["What a trainer teaches: how many you can learn now and the next one."] },
    { key = "skins", label = L["Skinned into"],
      tip = L["What the creature skins into, with the Skinning skill it needs and yours."] },
    { key = "rare", label = L["Rare and spawn count"],
      tip = L["On the block's Search Master line: the creature's rank (Elite, Rare, Rare Elite, Boss) and how many spawn points ForeverDB knows."] },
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
    M.bool("creatures.enabled", C.enabled, L["Add Search Master to creature tooltips"],
        L["Under every creature's tooltip, say which of its quests are in your log, what it drops for you, what a kill is worth, what it sells or trains and what it skins into. Needs the ForeverDB addon, as the item tooltip does."]
            .. NEEDS_ITEM_BLOCK,
        M.with(at, { solo = true, disabledIf = M.unless("tooltip.enabled", true) }))
    local sub = M.with(at, { subgroup = L["Display"], disabledIf = off })
    M.pick("creatures.modifier", C.modifier, M.choices({
        "always", L["Always"], "shift", L["While holding Shift"], "ctrl", L["While holding Ctrl"],
        "alt", L["While holding Alt"],
    }), L["Show it"],
        L["Add the block on every creature hover, or only while you hold Shift, Ctrl or Alt as the tooltip opens. Each section shows Rows per section rows (Items > Item tooltip > Display)."]
            .. " " .. L["Needs Add Search Master to creature tooltips."], sub)
    M.pick("creatures.order", C.order, M.choices({
        "chance", L["Chance"], "quality", L["Quality"], "value", L["Value"], "quests", L["Quests first"],
    }), L["Top drops order"],
        L["The order the Top drops section lists the creature's drops in: likeliest first, best quality first, most worth per kill first, or the quest drops first. A drop a quest in your log needs always leads."]
            .. " " .. L["Needs Add Search Master to creature tooltips."], sub)
end

-- ── Contents ────────────────────────────────────────────────────────────────────────────────

-- The order's check: the eight orderable sections (not `rare`, a part of the label line), once each.
local ORDER_KEYS = {}
for _, s in ipairs(SECTIONS) do
    if s.key ~= "rare" then ORDER_KEYS[#ORDER_KEYS + 1] = s.key end
end
Settings.CREATURE_ORDER_KEYS = ORDER_KEYS
Settings.CREATURE_SECTIONS_HEADING = L["Sections"]
Settings.CREATURE_QUESTS_HEADING = L["Quests"]

-- A quest id list's check (creatures.questHide, creatures.questShow): a plain list of whole positive
-- numbers, none twice, empty allowed.
local function questIds(v)
    if type(v) ~= "table" then return false end
    local seen, n = {}, 0
    for _, id in pairs(v) do
        n = n + 1
        if type(id) ~= "number" or id < 1 or id ~= math.floor(id) or seen[id] then return false end
        seen[id] = true
    end
    return n == #v
end

local function contents()
    local C = D.creatures
    -- Sections (FU-IS-SECTLIST): each orderable section's switch and the order, kept in the schema
    -- (Defaults, `/sm set`, `/sm list`) and drawn as the one drag list, a row a section with its enabled
    -- checkbox (skipRender; settings/CreaturePage.lua over settings/SectionList.lua).
    local listed = { page = PAGE, group = L["Contents"], subgroup = Settings.CREATURE_SECTIONS_HEADING,
        disabledIf = off, skipRender = true }
    local rare
    for _, s in ipairs(SECTIONS) do
        if s.key == "rare" then rare = s
        else M.bool("creatures.sections." .. s.key, C.sections[s.key], s.label, s.tip .. NEEDS_BLOCK, listed) end
    end
    M.map("creatures.sectionOrder", C.sectionOrder, M.orderOf(ORDER_KEYS), L["Creature section order"],
        L["The order the creature tooltip writes its sections in. Drag a section by its handle to move it."], listed)
    -- Details: Rare and spawn count (the label line's facts: not a section, so not orderable) and Hide
    -- gray drops, plain checkboxes under the list.
    local details = { page = PAGE, group = L["Contents"], subgroup = L["Details"], disabledIf = off }
    M.bool("creatures.sections.rare", C.sections.rare, rare.label, rare.tip .. NEEDS_BLOCK, details)
    M.bool("creatures.hideGray", C.hideGray, L["Hide gray drops"],
        L["Leave the gray (poor) drops no quest wants out of the Top drops section."] .. NEEDS_BLOCK, details)
    local floor = NS.ItemSearch.Percent(NS.Constants.ITEM_SEARCH.DROP_FLOOR)
    local wide = NS.Constants.ITEM_SEARCH.WORLD_DROPPERS
    M.bool("creatures.worldDrops", C.worldDrops, L["Show world drops"],
        L["List a creature's world drops: the ones ForeverDB gives every creature of its level band, with no chance or one under %s. Off, the creature tooltip's Top drops and the Search Master window's Drops tab list its own drops: a chance of %s or more, or a quest drop whatever its chance. The Drops tab's filter shows them while you look. Either way Worth per kill counts every drop, and Still need judges the world drops' recipes, pets, mounts and toys you lack, leaving out the recipes %d or more creatures drop unless Include world-drop recipes in Still need is on."]:format(floor, floor, wide),
        { page = PAGE, group = L["Contents"], subgroup = L["Drops"], onChange = worldDefault })
    -- ItemSearch#16 (IS16-2): Still need's world-drop recipes (NS.NPCSearch.WorldRecipe), the tooltip's alone
    M.bool("creatures.stillNeedWorld", C.stillNeedWorld, L["Include world-drop recipes in Still need"],
        L["Let Still need list the recipes you lack that are world drops %d or more creatures drop (no chance, or one under %s), such as the patterns every creature of a level band drops at 0.02%%. Off, Still need lists the creature's own finds: its recipes, companion pets, mounts and toys, and the world drops' pets, mounts and toys."]:format(wide, floor) .. NEEDS_BLOCK, M.with(details, { subgroup = L["Drops"] }))
    local quests = M.with(details, { subgroup = Settings.CREATURE_QUESTS_HEADING })
    M.bool("creatures.hideOther", C.hideOther, L["Leave out other factions', races' and classes' quests"],
        L["Leave out the quests your faction, race or class cannot take, and the ones ForeverDB marks unobtainable or gone. The Search Master window's Quests tab lists them behind its filter."]
            .. NEEDS_BLOCK, quests)
    M.bool("creatures.groupRepeat", C.groupRepeat, L["Group repeatable turn-ins into one row"],
        L["Draw a repeatable quest offered under one title in many places (a cloth donation in every capital) as one row, after the others."]
            .. NEEDS_BLOCK, quests)
    -- ItemSearch#15 (IS15-2): the common turn-in rule's switch and the two lists (precedence: in your log,
    -- Never hide, Always hide, the rule). An open window repaints: its Quests tab's filter reads them.
    local lists = M.with(quests, { onChange = repaintSearchWindow })
    M.bool("creatures.hideCommon", C.hideCommon, L["Hide common turn-in quests"],
        L["Leave out of Quests the quests that reach a creature only through a trade good %d or more creatures drop, such as a cloth donation's Runecloth. A quest in your log always shows. The Search Master window's Quests tab lists them behind its filter, and Top drops and Worth per kill still count them."]:format(NS.Constants.ITEM_SEARCH.COMMON_DROPPERS)
            .. NEEDS_BLOCK, lists)
    M.map("creatures.questHide", C.questHide, questIds, L["Always hide these quests"],
        L["Quests the creature tooltip never lists, whatever the rule, unless they are in your log."] .. NEEDS_BLOCK, lists)
    M.map("creatures.questShow", C.questShow, questIds, L["Never hide these quests"],
        L["Quests the creature tooltip always lists, even when they are common turn-ins or on Always hide."] .. NEEDS_BLOCK, lists)
end

-- ── Search Master window ──────────────────────────────────────────────────────────────────────────────────

local function window()
    local W = D.window
    local needs = " " .. L["Needs Enable the Search Master window (Items > Search Master window)."]
    local wOff = M.unless("window.enabled", true)
    local finds = { page = PAGE, group = L["Search Master window"], subgroup = L["Search finds"], disabledIf = wOff,
        onChange = searchAgain }
    M.bool("window.searchItems", W.searchItems, L["Items"],
        L["The Search Master window's search box lists the items whose name matches, or the item with that id."] .. needs, finds)
    M.bool("window.searchNPCs", W.searchNPCs, L["Creatures"],
        L["The search box lists the creatures whose name matches, or the creature with that id, under Creatures."] .. needs, finds)
    M.bool("window.searchQuests", W.searchQuests, L["Quests"],
        L["The search box lists the quests whose title matches, or the quest with that id, under Quests."] .. needs, finds)
    local drops = M.with(finds, { subgroup = L["Drops table"], onChange = repaintSearchWindow })
    M.pick("window.dropsSort", W.dropsSort, M.choices({
        "chance", L["Chance"], "quality", L["Quality"], "value", L["Value"], "quests", L["Quests first"],
    }), L["Drops table starts sorted by"],
        L["The order a creature's Drops tab starts in each session; a column's title or the Sort mark changes it while you look, and Reset puts this one back."]
            .. needs, M.with(drops, { onChange = restartDrops }))
end

NS.SchemaRuntime.AddRows(M.Collect(function()
    general()
    contents()
    window()
end))
