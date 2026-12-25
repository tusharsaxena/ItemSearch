-- tests/test_npc_search_settings.lua — NPC Search's settings and slash verb (ItemSearch#10, NS-IS-05; the
-- run's spec §6, mockup board NPCSettings): the Creatures page's rows (settings/CreatureRows.lua), their
-- defaults (defaults/Profile.lua) and dimming, the page's registration and its Defaults, the window rows'
-- reactions (what the search finds, the Drops tab's start order, the Auction column), the in-log owner
-- token, and `/sm npc`. Every ForeverDB value is the kit fake's invented data.

local T = _G.IS_TEST
local test, assertEqual, assertTrue, assertFalse, assertNil =
    T.test, T.assertEqual, T.assertTrue, T.assertFalse, T.assertNil

local FDB = dofile("tests/_kit/mock_foreverdb.lua")
local IDS = FDB.IDS

local function enabled(opts)
    opts = opts or {}
    local NS, _, m = T.enableAddon{ mock = function(mm)
        FDB.install(mm, { preset = opts.preset or "present" })
        mm.GetCoinTextureString = function(copper) return ("%dc"):format(copper) end
    end }
    NS.db.char = NS.db.char or {}
    if opts.load ~= false then
        m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
        NS.ForeverDB.Available()   -- ForeverDB loaded (the scheduler loads it; a lookup loads in the harness)
        -- the creature indexes built, as the stepper builds them a frame at a time (NS-FIX-3)
        NS.NPCSearch.Prepare()
    end
    return NS, m
end

-- The page's rows in declaration order: path, tab, subsection ("" for the unheaded master switch).
local ROWS = {
    { "creatures.enabled",            "General", "" },
    { "creatures.modifier",           "General", "Display" },
    { "creatures.order",              "General", "Display" },
    { "creatures.sections.inLog",     "Contents", "Sections" },
    { "creatures.sections.quests",    "Contents", "Sections" },
    { "creatures.sections.drops",     "Contents", "Sections" },
    { "creatures.sections.stillNeed", "Contents", "Sections" },
    { "creatures.sections.worth",     "Contents", "Sections" },
    { "creatures.sections.vendor",    "Contents", "Sections" },
    { "creatures.sections.trainer",   "Contents", "Sections" },
    { "creatures.sections.skins",     "Contents", "Sections" },
    { "creatures.sectionOrder",       "Contents", "Sections" },
    { "creatures.sections.rare",      "Contents", "Details" },
    { "creatures.hideGray",           "Contents", "Details" },
    { "creatures.worldDrops",         "Contents", "Drops" },
    { "creatures.stillNeedWorld",     "Contents", "Drops" },
    { "creatures.hideOther",          "Contents", "Quests" },
    { "creatures.groupRepeat",        "Contents", "Quests" },
    { "creatures.hideCommon",         "Contents", "Quests" },
    { "creatures.questHide",          "Contents", "Quests" },
    { "creatures.questShow",          "Contents", "Quests" },
    { "window.searchItems",           "Item Search window", "Search finds" },
    { "window.searchNPCs",            "Item Search window", "Search finds" },
    { "window.searchQuests",          "Item Search window", "Search finds" },
    { "window.dropsSort",             "Item Search window", "Drops table" },
}

local function rowOf(NS, path) return NS.FindSchemaRow(path) end

-- ── the page ────────────────────────────────────────────────────────────────────────────────

test("npc settings: every spec §6 row is on the Creatures page, in order, on its tab, with its default", function()
    local NS = enabled({ load = false })
    local rows = NS.SchemaForPage("creatures")
    -- red under: a row missing, moved to another tab or page, or a default that is not defaults/Profile.lua's
    assertEqual(#rows, #ROWS, "the page's row count")
    for i, want in ipairs(ROWS) do
        local row = rows[i]
        assertEqual(row.path, want[1], "row " .. i)
        assertEqual(row.group, want[2], want[1] .. "'s tab")
        assertEqual(row.subgroup or "", want[3], want[1] .. "'s subsection")
        assertTrue(row.clients == nil, want[1] .. " declares no clients (Forever only)")
        local stored = NS.GetSetting(want[1])
        assertTrue(stored ~= nil, want[1] .. " reads a default")
        if type(row.default) == "table" then
            -- a list default (creatures.sectionOrder): the stored copy holds the same entries
            assertEqual(table.concat(stored, ","), table.concat(row.default, ","), want[1] .. "'s default is the defaults tree's")
        else
            assertEqual(row.default, stored, want[1] .. "'s default is the defaults tree's")
        end
    end
    assertTrue(rowOf(NS, "creatures.enabled").solo, "the master switch leads unheaded")
    assertEqual(NS.ValidateSchema(), 0, "the schema validates, the page known")
    assertTrue(NS.Helpers.__panelFor("creatures") ~= nil, "the page is registered")
end)

test("npc settings: the spec's defaults: on, always, chance, every section, gray kept, others left out, grouped", function()
    local NS = enabled({ load = false })
    local G = NS.GetSetting
    assertTrue(G("creatures.enabled")); assertEqual(G("creatures.modifier"), "always"); assertEqual(G("creatures.order"), "chance")
    for _, key in ipairs({ "quests", "drops", "stillNeed", "worth", "vendor", "trainer", "skins", "rare" }) do
        assertTrue(G("creatures.sections." .. key), key .. " on")
    end
    assertFalse(G("creatures.hideGray")); assertTrue(G("creatures.hideOther")); assertTrue(G("creatures.groupRepeat"))
    -- ItemSearch#15 (IS15-2): the common turn-ins hidden, no quest on either list
    assertTrue(G("creatures.hideCommon")); assertEqual(#G("creatures.questHide"), 0); assertEqual(#G("creatures.questShow"), 0)
    assertTrue(G("window.searchItems")); assertTrue(G("window.searchNPCs")); assertTrue(G("window.searchQuests"))
    assertEqual(G("window.dropsSort"), "chance")
    -- red under: the retired Auction column's switch still in the tree (IR-IS-W4, R8: one Value column)
    assertNil(G("window.auctionColumn"))
end)

test("npc settings: the choices check their values; a bad one is refused through the seam", function()
    local NS = enabled({ load = false })
    -- red under: a dropdown with no oneOf check (the CLI could store anything)
    assertFalse((NS.SetByPath("creatures.modifier", "meta")))
    assertFalse((NS.SetByPath("creatures.order", "price")))
    assertFalse((NS.SetByPath("window.dropsSort", "best")))
    assertTrue((NS.SetByPath("creatures.modifier", "alt")))
    assertTrue((NS.SetByPath("window.dropsSort", "value")))
    assertEqual(NS.NPCSearchTip.Options().modifier, "alt", "the block reads the row")
end)

test("npc settings: the block's rows dim with either switch off; the window rows with the window off", function()
    local NS = enabled({ load = false })
    local R = function(p) return rowOf(NS, p) end
    assertFalse(R("creatures.enabled").disabledIf(), "on by default")
    assertFalse(R("creatures.order").disabledIf())
    NS.SetByPath("tooltip.enabled", false)
    -- red under: a creature row that stays lit while the item block it hangs under is off
    assertTrue(R("creatures.enabled").disabledIf(), "the item block's switch")
    assertTrue(R("creatures.sections.drops").disabledIf())
    NS.SetByPath("tooltip.enabled", true)
    NS.SetByPath("creatures.enabled", false)
    assertFalse(R("creatures.enabled").disabledIf(), "its own switch never dims itself")
    assertTrue(R("creatures.modifier").disabledIf()); assertTrue(R("creatures.groupRepeat").disabledIf())
    assertFalse(R("window.searchNPCs").disabledIf(), "the window rows do not follow the block")
    NS.SetByPath("window.enabled", false)
    assertTrue(R("window.searchItems").disabledIf()); assertTrue(R("window.dropsSort").disabledIf())
    -- a dependent row names its parent and where it is (options-ui-§21)
    assertTrue(R("creatures.sections.quests").tooltip:find("(Creatures > General)", 1, true) ~= nil)
    assertTrue(R("window.dropsSort").tooltip:find("(Item Search > Item Search window)", 1, true) ~= nil)
end)

test("npc settings: the page's Defaults puts every row back and touches no other page", function()
    local NS = enabled({ load = false })
    NS.SetByPath("creatures.order", "quality")
    NS.SetByPath("creatures.sections.vendor", false)
    NS.SetByPath("window.searchQuests", false)
    NS.SetByPath("tooltip.rows", 7)
    local ctx = NS.Helpers.__panelFor("creatures")
    NS.Helpers.RestoreDefaults("creatures", ctx)
    -- red under: a page Defaults that misses a row, or resets the Item Search page's
    assertEqual(NS.GetSetting("creatures.order"), "chance")
    assertTrue(NS.GetSetting("creatures.sections.vendor"))
    assertTrue(NS.GetSetting("window.searchQuests"))
    assertEqual(NS.GetSetting("tooltip.rows"), 7, "Rows per section is the Item Search page's")
end)

-- ── the Sections list (FU-IS-SECTLIST, the owner 2026-12-23) ──────────────────────────────────

-- Show the Creatures page on its Contents tab; answer its ctx.
local function openContents(NS)
    local ctx = NS.Helpers.__panelFor("creatures")
    assertTrue(ctx ~= nil, "the Creatures page was built")
    ctx.panel.__isTree = true
    ctx.panel:Show()
    ctx.panel:__fire("OnShow")
    ctx.activeTab = "Contents"
    NS.Helpers.RefreshPanel(ctx, true)
    return ctx
end

local function listOf(ctx)
    local labels, ticks = {}, {}
    for i, row in ipairs(ctx.isSectionOrder.rows) do
        if row:IsShown() then
            labels[i], ticks[i] = row.check.labelText, row.check:GetValue() and "1" or "0"
        end
    end
    return table.concat(labels, ","), table.concat(ticks)
end

local NT_DEFAULT = "In your log,Quests,Top drops,Still need (recipes and collectibles),Worth per kill,Vendor stock,Trainer spells,Skinned into"

test("npc settings: Sections is one drag list of the block's eight sections with their checkboxes; Rare and spawn count and Hide gray drops under Details", function()
    local NS = enabled({ load = false })
    -- red under: no creature order to drag (the block's order fixed in NT.ORDER); In your log first (IS17-1)
    assertEqual(table.concat(NS.GetSetting("creatures.sectionOrder"), ","),
        "inLog,quests,drops,stillNeed,worth,vendor,trainer,skins", "the default order")
    local ctx = openContents(NS)
    assertTrue(ctx.isSectionList ~= nil and type(ctx.isSectionList.Stats) == "function", "the library's pooled ReorderPool")
    local labels, ticks = listOf(ctx)
    assertEqual(labels, NT_DEFAULT)
    assertEqual(ticks, "11111111")
    local heads, boxes = {}, {}
    local function walk(w)
        if type(w) ~= "table" then return end
        if w.type == "Heading" then heads[#heads + 1] = w.text end
        if w.type == "CheckBox" and w.labelText then boxes[w.labelText] = true end
        for _, c in ipairs(w.children or {}) do walk(c) end
    end
    walk(NS.Helpers.EnsureScroll(ctx))
    assertEqual(table.concat(heads, ","), "Sections,Details,Drops,Quests")
    assertTrue(boxes["Rare and spawn count"] and boxes["Hide gray drops"], "the two plain checkboxes under Details")
    assertNil(boxes["Top drops"], "no section switch drawn in the flow")
end)

test("npc settings: a move writes creatures.sectionOrder whole; a row's box switches its section; Defaults restores both", function()
    local NS = enabled({ load = false })
    local CP = NS.addon.Settings.CreaturePage
    local ctx = openContents(NS)
    assertTrue(CP.Move(8, 1))
    assertEqual(table.concat(NS.GetSetting("creatures.sectionOrder"), ","), "skins,inLog,quests,drops,stillNeed,worth,vendor,trainer")
    assertEqual(table.concat(NS.NPCSearchTip.Options().sectionOrder, ","), "skins,inLog,quests,drops,stillNeed,worth,vendor,trainer",
        "the block reads it")
    NS.Helpers.RefreshPanel(ctx, true)
    local rows = ctx.isSectionOrder.rows
    assertEqual((listOf(ctx)), "Skinned into," .. NT_DEFAULT:gsub(",Skinned into$", ""))
    rows[4].check:__fire("OnValueChanged", false)   -- Top drops, now fourth
    assertFalse(NS.GetSetting("creatures.sections.drops"), "the same saved key as the old switch")
    local _, ticks = listOf(ctx)
    assertEqual(ticks, "11101111")
    rows[2].check:__fire("OnValueChanged", false)   -- In your log (IS17-1): its own switch
    assertFalse(NS.GetSetting("creatures.sections.inLog"))
    assertFalse(NS.NPCSearchTip.Options().sections.inLog, "the block reads it")
    rows[2].check:__fire("OnValueChanged", true)
    -- red under: a refused order (a bad key, one twice, rare among them)
    assertFalse((NS.SetByPath("creatures.sectionOrder", { "quests", "quests" })))
    assertFalse((NS.SetByPath("creatures.sectionOrder", { "rare", "quests" })))
    NS.Helpers.RestoreDefaults("creatures", ctx)
    NS.Helpers.RefreshPanel(ctx)
    assertEqual(table.concat(NS.GetSetting("creatures.sectionOrder"), ","), "inLog,quests,drops,stillNeed,worth,vendor,trainer,skins")
    assertEqual(listOf(ctx), NT_DEFAULT)
    assertEqual(select(2, listOf(ctx)), "11111111")
end)

test("npc settings: the in-log highlight is the owner token is.inLog, orange under Ka0s Default", function()
    local NS = enabled({ load = false })
    local tok = NS.SKIN_TOKENS["is.inLog"]
    assertTrue(tok ~= nil, "the owner token is registered")
    assertEqual(tok.follow, "sem.warn", "other skins draw it in their warning tone")
    assertEqual(NS.Constants.TONE_TOKEN.inLog, "is.inLog", "the tone the quest marks and rows read")
end)

-- ── the window rows ─────────────────────────────────────────────────────────────────────────

test("npc settings: Search finds Items off lists no item; Creatures and Quests still list theirs", function()
    local NS = enabled()
    local W = NS.ItemSearchWindow
    W.Open()
    W.SetQuery("Fixture"); W.SearchNow()
    local before = W.Groups()
    assertTrue(#before.items > 0 and #before.creatures > 0, "precondition: the fake's items and creatures match")
    NS.SetByPath("window.searchItems", false)
    -- red under: a window that ignores window.searchItems
    local g = W.Groups()
    assertEqual(#g.items, 0, "no item listed")
    assertTrue(#g.creatures > 0, "the creatures still listed")
    NS.SetByPath("window.searchNPCs", false)
    assertEqual(#W.Groups().creatures, 0, "the creatures' switch, searched again at once")
    W.Close()
end)

test("npc settings: the Drops tab starts in window.dropsSort's order, and Reset puts that order back", function()
    local NS = enabled()
    local NP = NS.NPCSearchPane
    assertEqual(NP.StartState("npcDrops").sort.col, "best", "Chance is the tab's best")
    NS.SetByPath("window.dropsSort", "value")
    -- red under: a start state that ignores the setting
    local st = NP.StartState("npcDrops")
    assertEqual(st.sort.col, "perKill"); assertTrue(st.sort.desc, "Per kill starts high to low")
    assertEqual(NP.ViewState("npcDrops").sort.col, "perKill", "the setting's change restarted the tab")
    NP.SortBy("npcDrops", "quality")
    assertEqual(NP.ViewState("npcDrops").sort.col, "quality")
    NP.ResetView("npcDrops")
    assertEqual(NP.ViewState("npcDrops").sort.col, "perKill", "Reset goes back to the start order")
    assertEqual(NP.StartState("npcQuests").sort.col, "best", "another tab keeps its best")
    NS.SetByPath("window.dropsSort", "chance")
end)

test("npc settings: the Drops table's start order offers Value, the per kill column's word (R8)", function()
    local NS = enabled({ load = false })
    local labels = {}
    for _, c in ipairs(rowOf(NS, "window.dropsSort").values) do labels[#labels + 1] = c.text end
    assertEqual(table.concat(labels, ","), "Chance,Quality,Value,Quests first")
    -- red under: the old "Per kill" word for a column now titled Value (IR-IS-W4)
    assertTrue(rowOf(NS, "window.auctionColumn") == nil, "no Show the Auction column row")
end)

-- ── /sm npc ─────────────────────────────────────────────────────────────────────────────────

test("npc settings: /sm npc is in the slash table, after search", function()
    local NS = enabled({ load = false })
    local at = {}
    for i, e in ipairs(NS.COMMANDS) do at[e[1]] = i end
    assertTrue(at.npc ~= nil, "the verb")
    assertEqual(at.npc, at.search + 1)
end)

test("npc settings: /sm npc <id> shows that creature, /sm npc <name> its first match, with the search listed", function()
    local NS = enabled()
    local W = NS.ItemSearchWindow
    NS.Slash:OnSlash("npc " .. IDS.gnoll)
    assertTrue(W.IsShown(), "the window opened")
    assertEqual(W.Subject().kind, "npc"); assertEqual(W.Subject().id, IDS.gnoll)
    NS.Slash:OnSlash("npc fixture stalker")
    -- red under: a name verb that runs the item search alone
    assertEqual(W.Subject().kind, "npc")
    assertEqual(W.Subject().id, IDS.stalker)
    assertTrue(#W.Groups().creatures >= 1, "the creature group listed")
    W.Close()
end)

test("npc settings: /sm npc with the window switched off says so and opens nothing", function()
    local NS, m = enabled()
    NS.SetByPath("window.enabled", false)
    m.__resetPrinted()
    NS.Slash:OnSlash("npc " .. IDS.gnoll)
    assertFalse(NS.ItemSearchWindow.IsShown())
    assertTrue(table.concat(m.__printed(), "\n"):find("switched off", 1, true) ~= nil)
    assertNil(NS.ItemSearchWindow.Subject())
end)
