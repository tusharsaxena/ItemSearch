-- tests/test_item_search_settings.lua — Item Search's settings page (DropWatcher#17, Item Search
-- spec §4.7, mockup board 3), WoW Forever's alone: its rows (settings/ItemSearchRows.lua), their
-- defaults (defaults/Profile.lua) and reactions, the Item tooltip tab's section order drag list and
-- the page's Keybindings tab over the Item Search key alone (settings/ItemSearchPage.lua), and the
-- window's gear opening the settings panel.

local T = _G.IS_TEST
local test, assertEqual, assertTrue, assertFalse, assertNil =
    T.test, T.assertEqual, T.assertTrue, T.assertFalse, T.assertNil

local FDB = dofile("tests/_kit/mock_foreverdb.lua")


-- The page's rows in declaration order: path, tab, subsection (spec §4.7's table, every row; the
-- Item Search feedback spec §9's order and its Waypoints tab, ISF-DW-07 and ISF-DW-08). The arrow's
-- rows are LibKa0s-WaypointArrow-1.0's WaypointArrowSettings, in the library's order.
local ROWS = {
    { "tooltip.enabled",           "Item tooltip", "Tooltip block" },
    { "tooltip.comparison",        "Item tooltip", "Tooltip block" },
    { "tooltip.rows",              "Item tooltip", "Tooltip block" },
    { "tooltip.hint",              "Item tooltip", "Tooltip block" },
    { "tooltip.shiftOnly",         "Item tooltip", "Tooltip block" },
    { "tooltip.header",            "Item tooltip", "Tooltip block" },
    { "tooltip.badge",             "Item tooltip", "Tooltip block" },
    { "tooltip.reasons",           "Item tooltip", "Tooltip block" },
    { "tooltip.craftSkill",        "Item tooltip", "Tooltip block" },
    { "tooltip.labelSize",         "Item tooltip", "Text size" },
    { "tooltip.headingSize",       "Item tooltip", "Text size" },
    { "tooltip.bodySize",          "Item tooltip", "Text size" },
    { "tooltip.badgeSize",           "Item tooltip", "Badge" },
    { "tooltip.badgeFlags",          "Item tooltip", "Badge" },
    { "tooltip.badgeColorsFromSkin", "Item tooltip", "Badge" },
    { "tooltip.badgeColors.keep.text", "Item tooltip", "Badge" },
    { "tooltip.badgeColors.keep.background", "Item tooltip", "Badge" },
    { "tooltip.badgeColors.hold.text", "Item tooltip", "Badge" },
    { "tooltip.badgeColors.hold.background", "Item tooltip", "Badge" },
    { "tooltip.badgeColors.auction.text", "Item tooltip", "Badge" },
    { "tooltip.badgeColors.auction.background", "Item tooltip", "Badge" },
    { "tooltip.badgeColors.vendor.text", "Item tooltip", "Badge" },
    { "tooltip.badgeColors.vendor.background", "Item tooltip", "Badge" },
    { "tooltip.badgeColors.toss.text", "Item tooltip", "Badge" },
    { "tooltip.badgeColors.toss.background", "Item tooltip", "Badge" },
    { "auction.enabled",           "Item tooltip", "Auction prices" },
    { "auction.duration",          "Item tooltip", "Auction prices" },
    { "auction.cut",               "Item tooltip", "Auction prices" },
    { "auction.margin",            "Item tooltip", "Auction prices" },
    { "myProfessionsOnly",         "Item tooltip", "Tooltip and window" },
    { "hideOtherFaction",          "Item tooltip", "Tooltip and window" },
    { "tooltip.sections.drops",    "Item tooltip", "Sections" },
    { "tooltip.sections.gathered", "Item tooltip", "Sections" },
    { "tooltip.sections.vendors",  "Item tooltip", "Sections" },
    { "tooltip.sections.quests",   "Item tooltip", "Sections" },
    { "tooltip.sections.crafting", "Item tooltip", "Sections" },
    { "tooltip.sections.skinned",  "Item tooltip", "Sections" },
    { "tooltip.sections.also",     "Item tooltip", "Sections" },
    { "tooltip.hideCompleted",     "Item tooltip", "Sections" },
    { "tooltip.order",             "Item tooltip", "Sections" },
    { "window.enabled",            "Item Search window", "Window" },
    { "recordPrices",              "Item Search window", "Window" },
    { "fullDB",                    "Item Search window", "Window" },
    { "window.barColor",           "Item Search window", "Bars" },
    { "window.barClassColor",      "Item Search window", "Bars" },
    { "window.barFromSkin",        "Item Search window", "Bars" },
    { "waypoints",                 "Waypoints", "Waypoints" },
    { "window.pins",               "Waypoints", "Waypoints" },
    { "arrow.style",               "Waypoints", "Waypoint arrow" },
    { "arrow.useSkinColors",       "Waypoints", "Waypoint arrow" },
    { "arrow.farColor",            "Waypoints", "Waypoint arrow" },
    { "arrow.nearColor",           "Waypoints", "Waypoint arrow" },
    { "arrow.scale",               "Waypoints", "Waypoint arrow" },
    { "arrow.font",                "Waypoints", "Arrow text" },
    { "arrow.fontSize",            "Waypoints", "Arrow text" },
    { "arrow.fontColor",           "Waypoints", "Arrow text" },
    { "arrow.useClassColorFont",   "Waypoints", "Arrow text" },
    { "arrow.fontFlags",           "Waypoints", "Arrow text" },
    { "arrow.fontShadow",          "Waypoints", "Arrow text" },
    { "arrow.fontFromSkin",        "Waypoints", "Arrow text" },
    { "arrow.fontColorFromSkin",   "Waypoints", "Arrow text" },
    { "arrow.fontShadowFromSkin",  "Waypoints", "Arrow text" },
    { "arrow.textPosition",        "Waypoints", "Arrow text" },
    { "arrow.showLabel",           "Waypoints", "Arrow text" },
    { "arrow.distanceUnits",       "Waypoints", "Arrow text" },
    { "arrow.x",                   "Waypoints", "Arrow position" },
    { "arrow.y",                   "Waypoints", "Arrow position" },
    { "arrow.lock",                "Waypoints", "Arrow position" },
}
-- Gone in ISF-DW-05 (Item Search feedback spec §5.1, §5.2, §5.4; schema step 17): the window takes
-- Drop Watcher's main-window font and row height, draws every column, and keeps no recent searches.
-- Gone in ISF-DW-03 (feedback spec §7, schema step 16): dropsShown, replaced by Rows per section.
local RETIRED = { "window.density", "window.fontSize", "window.columns",
    "window.recent", "tooltip.dropsShown", "window.locked" }

local function profileDefault(NS, path)
    local node = NS.defaults.profile
    for seg in path:gmatch("[^.]+") do
        if type(node) ~= "table" then return nil end
        node = node[seg]
    end
    return node
end

local function enabled(opts)
    opts = opts or {}
    local fake
    local NS, _, m = T.enableAddon{ mock = function(mm) fake = FDB.install(mm, { preset = opts.preset or "present" }) end }
    return NS, m, fake
end

-- Show the Item Search page; answer its ctx (its first tab, Item tooltip, is drawn). The panel is
-- marked as the window's tree, so the mock records the list's raw text (tests/wow_mock.lua).
local function openPage(NS)
    local ctx = NS.Helpers.__panelFor("itemSearch")
    assertTrue(ctx ~= nil, "the Item Search page was built")
    ctx.panel.__isTree = true
    ctx.panel:Show()
    ctx.panel:__fire("OnShow")
    return ctx
end

local function labels(ctx)
    local out = {}
    for i, row in ipairs(ctx.isSectionOrder.rows) do out[i] = row.label:GetText() end
    return table.concat(out, ",")
end

-- ── the rows ────────────────────────────────────────────────────────────────────────────────

test("item search settings: every spec §4.7 row is on the page, in order, with its default", function()
    local NS = enabled()
    local rows = NS.SchemaForPage("itemSearch")
    -- red under: a row missing, moved to another tab, or declared for both clients
    assertEqual(#rows, #ROWS, "the page's rows")
    for i, want in ipairs(ROWS) do
        local row = rows[i]
        assertEqual(row.path, want[1], "row " .. i)
        assertEqual(row.group .. ">" .. row.subgroup, want[2] .. ">" .. want[3], want[1])
        assertNil(row.clients, want[1] .. ": no client gate (the addon loads on WoW Forever alone)")
        assertTrue(row.default ~= nil, want[1] .. " has a default")
        assertTrue(row.default == profileDefault(NS, want[1]), want[1] .. ": the default is defaults/Profile.lua's")
        assertTrue(type(row.label) == "string" and row.label ~= "" and type(row.tooltip) == "string", want[1])
    end
end)

test("item search settings: the defaults are the spec's (on, off, on, on, off; 3 rows, my professions; the window's)", function()
    local NS, m = enabled()
    local S = NS.GetSetting
    assertTrue(S("tooltip.enabled")); assertFalse(S("tooltip.shiftOnly"))
    assertTrue(S("tooltip.header")); assertTrue(S("tooltip.hint"))
    assertTrue(S("tooltip.craftSkill"), "the recipe rows' skill levels on (round 3 spec §4.2)")
    assertFalse(S("tooltip.comparison"), "comparison tooltips off (the owner)")
    for key, on in pairs({ drops = true, vendors = true, quests = true, crafting = true, also = false }) do
        assertEqual(S("tooltip.sections." .. key), on, key)
    end
    assertEqual(S("tooltip.rows"), 3, "3 rows (ISR3-DW-07)"); assertTrue(S("tooltip.hideCompleted"))
    assertTrue(S("myProfessionsOnly"), "only the professions you know (feedback spec §4)")
    assertTrue(S("hideOtherFaction"), "the other faction's vendors hidden (R4-DW-08, the owner)")
    assertEqual(table.concat(S("tooltip.order"), ","), table.concat(NS.ItemSearchTip.ORDER, ","))
    assertTrue(S("window.barFromSkin"))
    for _, key in ipairs({ "pins", "enabled" }) do assertTrue(S("window." .. key), key) end
    -- Item Search feedback spec §6, §9 (ISF-DW-07): Automatic, and the arrow at the library's DEFAULTS
    assertEqual(S("waypoints"), "auto")
    local Arrow = m.LibStub("LibKa0s-WaypointArrow-1.0")
    for key, v in pairs(Arrow.DEFAULTS) do
        local got = S("arrow." .. key)
        if type(v) == "table" then
            assertEqual(table.concat({ got.r, got.g, got.b, got.a }, ","), table.concat(v, ","), key)
        else
            assertEqual(got, v, key)
        end
    end
    -- red under: a retired row still declared, or still defaulted (a dead setting)
    for _, path in ipairs(RETIRED) do
        assertNil(NS.SchemaRuntime.FindRow(path), path .. " has no row")
        assertNil(profileDefault(NS, path), path .. " has no default")
    end
end)

test("item search settings: the seam refuses an out-of-range count, a fractional size and a bad order", function()
    local NS = enabled()
    local Set = NS.SchemaRuntime.Set
    assertFalse((Set("tooltip.rows", 21)), "past 20")
    assertFalse((Set("tooltip.rows", 0)), "below 1")
    assertFalse((Set("tooltip.rows", 2.5)), "a whole number")
    assertTrue((Set("tooltip.rows", 20)), "20, the top")
    -- the text sizes (the owner, 2026-11-28): whole points, 8 to 20, sliders stepping 1
    for _, key in ipairs({ "labelSize", "headingSize", "bodySize" }) do
        local row = NS.SchemaRuntime.FindRow("tooltip." .. key)
        assertEqual(row.type, "number"); assertEqual(row.min, 8, key); assertEqual(row.max, 20, key); assertEqual(row.step, 1)
        assertFalse((Set("tooltip." .. key, 7)), key .. " below 8")
        assertFalse((Set("tooltip." .. key, 21)), key .. " past 20")
        assertFalse((Set("tooltip." .. key, 12.5)), key .. " a whole number")
        assertTrue((Set("tooltip." .. key, 20)), key .. " 20, the top")
    end
    -- red under: an order with an unknown section or one twice
    assertFalse((Set("tooltip.order", { "drops", "drops" })), "a section twice")
    assertFalse((Set("tooltip.order", { "drops", "loot" })), "an unknown section")
    assertFalse((Set("tooltip.order", {})), "no section")
    assertTrue((Set("tooltip.order", { "quests", "drops" })), "a partial order: the rest follow")
    assertEqual(table.concat(NS.ItemSearchTip.Options().order, ","), "quests,drops,gathered,vendors,crafting,skinned,also")
end)

test("item search settings: a dimmed knob names what it needs; the block's switch dims its sub-rows", function()
    local NS = enabled()
    local R = NS.SchemaRuntime.FindRow
    assertFalse(R("tooltip.shiftOnly").disabledIf(), "on by default")
    NS.SchemaRuntime.Set("tooltip.enabled", false)
    for _, p in ipairs({ "shiftOnly", "header", "craftSkill", "hint", "comparison", "sections.drops", "rows", "hideCompleted",
        "labelSize", "headingSize", "bodySize" }) do
        assertTrue(R("tooltip." .. p).disabledIf(), p .. " dims with the block off")
    end
    -- the profession filter also sets the window's default (feedback spec §4): never dimmed by the block
    assertTrue(R("myProfessionsOnly").disabledIf == nil or not R("myProfessionsOnly").disabledIf())
    assertTrue(R("hideOtherFaction").disabledIf == nil or not R("hideOtherFaction").disabledIf(),
        "Hide the other faction's vendors also sets the window's default (R4-DW-08)")
    NS.SchemaRuntime.Set("tooltip.enabled", true)
    assertTrue(R("tooltip.rows").tooltip:find("Needs Add Item Search to item tooltips.", 1, true) ~= nil)
    -- anti-pattern #74: a color and its companion are never dimmed
    assertNil(R("window.barColor").disabledIf); assertNil(R("window.barFromSkin").disabledIf)
    assertNil(R("window.barClassColor").disabledIf)
end)

test("item search settings: Bar color declares the player's class, Use class color right after it, then the skin's (IS-18)", function()
    local NS = enabled()
    local R = NS.SchemaRuntime.FindRow
    -- red under: no class-color companion, or one placed off the swatch's line (options-ui-§17)
    local at
    for i, row in ipairs(NS.SchemaForPage("itemSearch")) do if row.path == "window.barColor" then at = i end end
    local rows = NS.SchemaForPage("itemSearch")
    assertEqual(rows[at + 1].path, "window.barClassColor", "the companion directly after the swatch")
    assertEqual(rows[at + 2].path, "window.barFromSkin", "the skin's color after it")
    assertEqual(R("window.barColor").classColorSource, "player", "the swatch names whose class it follows")
    assertEqual(R("window.barClassColor").type, "bool")
    assertEqual(R("window.barClassColor").label, "Use class color")
    assertFalse(NS.GetSetting("window.barClassColor"), "off by default (options-ui-§17)")
    assertTrue(R("window.barColor").tooltip:find("Use class color", 1, true) ~= nil, "the swatch's tooltip names it")
    assertTrue(R("window.barColor").tooltip:find("opacity", 1, true) ~= nil, "and that its opacity is still read")
end)

test("item search settings: the switches reach the load, and the window's switch closes an open window", function()
    local NS, m, fake = enabled()
    NS.SchemaRuntime.Set("tooltip.enabled", false)
    NS.SchemaRuntime.Set("window.enabled", false)
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    NS.ItemSearch.Ask()   -- a feature's first ask loads ForeverDB (clients-§11)
    -- red under: rows that write without the gate reading them (ForeverDB loaded with both off)
    assertEqual(fake.loads, 0, "both off: nothing loads ForeverDB")
    NS.SchemaRuntime.Set("tooltip.enabled", true)
    -- red under: a switch that loads ForeverDB with no feature asking (clients-§11)
    assertEqual(fake.loads, 0, "a switch is not an ask")
    assertEqual(NS.ItemSearch.State(), "loading", "the switch reached the gate")
    NS.SchemaRuntime.Set("window.enabled", true)
    assertTrue(NS.ItemSearchWindow.Open() ~= false)
    assertEqual(fake.loads, 1, "the window's open asks")
    assertTrue(NS.ItemSearchWindow.IsShown(), "open")
    NS.SchemaRuntime.Set("window.enabled", false)
    assertFalse(NS.ItemSearchWindow.IsShown(), "its switch off closes it")
end)

-- ── the page ────────────────────────────────────────────────────────────────────────────────

test("item search settings: the section order is a drag list in the stored order; a move writes it whole", function()
    local NS = enabled()
    local ISP = NS.addon.Settings.ItemSearchPage
    local ctx = openPage(NS)
    assertEqual(ctx.activeTab, "Item tooltip")
    -- red under: no afterGroup (no list), or a list in a fixed order
    assertEqual(labels(ctx), "Drops from,Gathered from,Sold by,Quests,Crafting,Skinned from,Reward from / starts quest")
    assertTrue(ctx.isSectionList ~= nil, "a ReorderList controller for this render")
    assertTrue(ISP.Move(1, 3))
    assertEqual(table.concat(NS.GetSetting("tooltip.order"), ","), "gathered,vendors,drops,quests,crafting,skinned,also")
    assertEqual(table.concat(NS.ItemSearchTip.Options().order, ","), "gathered,vendors,drops,quests,crafting,skinned,also",
        "the tooltip writes the sections in the new order")
    NS.Helpers.RefreshPanel(ctx, true)
    assertEqual(labels(ctx), "Gathered from,Sold by,Drops from,Quests,Crafting,Skinned from,Reward from / starts quest", "repainted")
    -- The page's Defaults puts the default order back.
    NS.Helpers.RestoreDefaults("itemSearch", ctx)
    assertEqual(table.concat(NS.ItemSearchTip.Options().order, ","), table.concat(NS.ItemSearchTip.ORDER, ","))
end)

test("item search settings: Moved is a pure splice, and an index outside the list changes nothing", function()
    local ISP = enabled().addon.Settings.ItemSearchPage
    local o = { "a", "b", "c", "d" }
    assertEqual(table.concat(ISP.Moved(o, 1, 4), ""), "bcda")
    assertEqual(table.concat(ISP.Moved(o, 4, 1), ""), "dabc")
    assertEqual(table.concat(ISP.Moved(o, 2, 9), ""), "acdb", "clamped to the end")
    assertEqual(table.concat(ISP.Moved(o, 7, 1), ""), "abcd")
    assertEqual(table.concat(o, ""), "abcd", "the input is not changed")
end)

test("item search settings: a render parks the list first; its host never rides a released placeholder", function()
    local NS = enabled()
    local ISP = NS.addon.Settings.ItemSearchPage
    local ctx = openPage(NS)
    local host = ctx.isSectionOrder.host
    assertTrue(host:IsShown())
    ISP.Park(ctx)
    -- red under: a Park that leaves the controller (its handles stay on the rows) or the host
    assertNil(ctx.isSectionList, "the controller canceled")
    assertFalse(host:IsShown()); assertTrue(host:GetParent() == ctx.panel, "parked on the panel")
    NS.Helpers.RefreshPanel(ctx, true)
    assertTrue(host:IsShown(), "re-hosted on the next render"); assertTrue(ctx.isSectionList ~= nil)
    assertTrue(ctx.isSectionOrder.host == host, "built once")
end)

test("item search settings: the Keybindings tab shows and changes the Item Search key alone", function()
    local NS, m = enabled()
    local ctx = openPage(NS)
    local buttons = ctx.__tabLayout.buttons
    buttons[#buttons]:__fire("OnClick")
    assertEqual(ctx.activeTab, "Keybindings")
    local lib = m.LibStub("LibKa0s-Options-1.0")
    local rows = {}
    for row, owner in pairs(lib.__keybindLive) do
        if owner == ctx then rows[#rows + 1] = row end
    end
    -- red under: the tab over NS.BINDINGS whole (the window toggle is General > Keybindings')
    assertEqual(#rows, 1)
    assertEqual(rows[1].command, NS.Constants.ITEM_SEARCH.BINDING)
    assertEqual(rows[1].label.text, "Item Search")
    -- the kit presses the key into the instance's own Options library (its exposed mock is the
    -- shared environment's, tests/run.lua): this case's mock stands in for the press
    local saved = rawget(T.kit, "__exposedMock")
    rawset(T.kit, "__exposedMock", m)
    local ok, line = pcall(T.keybindThroughTab, rows[1], 1, "F8")
    rawset(T.kit, "__exposedMock", saved)
    assertTrue(ok, tostring(line))
    assertEqual(line, m.KEY_BOUND)
    assertEqual(m.GetBindingKey(NS.Constants.ITEM_SEARCH.BINDING), "F8")
end)

test("item search settings: the Item Search window's gear opens the settings panel", function()
    local NS = enabled()
    local opened = 0
    NS.OpenOptionsPanel = function() opened = opened + 1 end
    NS.ItemSearchWindow.Open()
    local gear = NS.ItemSearchWindow.Frame().settingsButton
    assertTrue(gear ~= nil, "the window carries the gear")
    gear:__fire("OnClick")
    assertEqual(opened, 1, "the launcher's opener, the one `/is config` runs")
end)

-- ── the Comparison page (owner ruling R10: LibKa0s-Verdict-1.0's drop-in section) ────────────

test("comparison: the six rows are the library's, at comparison.*, on their own page, defaulted from defaults/Profile.lua", function()
    local NS = enabled()
    local VS = NS.Verdict.Settings
    local rows = NS.SchemaForPage("comparison")
    -- red under: no Comparison page, or rows of this addon's own instead of the library's section
    assertEqual(#rows, #VS.KEYS, "the six")
    local D = NS.defaults.profile.comparison
    for i, key in ipairs(VS.KEYS) do
        assertEqual(rows[i].path, "comparison." .. key, "row " .. i)
        assertTrue(rows[i].default == D[key], key .. ": the default is defaults/Profile.lua's")
    end
    -- a fresh install judges as Ka0s Drop Watcher does out of the box: the library's DEFAULTS
    for key, v in pairs(VS.DEFAULTS) do
        if type(v) == "table" then
            assertEqual(next(NS.GetSetting("comparison." .. key)), next(v), key)
        else
            assertEqual(NS.GetSetting("comparison." .. key), v, key)
        end
    end
    assertTrue(NS.Helpers.__panelFor("comparison") ~= nil, "the page is registered")
end)

test("comparison: a write through the seam reaches the verdict engine and makes every kept badge stale", function()
    local NS = enabled()
    local IVD = NS.ItemSearchVerdict
    local gen = IVD.Generation()
    assertTrue(NS.SetByPath("comparison.sidegradeBand", 5))
    -- red under: a config read once at load, or a change that leaves a stale badge on a hover
    assertEqual(NS.VerdictConfig().sidegradeBand, 5)
    assertEqual(NS.VerdictEngine:Config().sidegradeBand, 5, "the instance reads the host's config per judgment")
    assertTrue(IVD.Generation() > gen, "the badge memo moved on")
    -- WoW Forever's verdict mode stays the library's default for this client
    assertEqual(NS.VerdictEngine:Config().verdictMode, "scoreFirst")
    assertEqual(NS.VerdictEngine:Client(), "forever")
end)

test("comparison: the two editor tabs draw through this addon's Options instance, every write through the seam", function()
    local NS = enabled()
    local spec = NS.COMPARISON_SPEC
    assertEqual(spec.root, "comparison"); assertEqual(spec.client, "forever")
    local writes = {}
    local real = NS.SetByPath
    NS.SetByPath = function(path, v) writes[#writes + 1] = path; return real(path, v) end
    spec.set("comparison.weights", { ["MAGE:1"] = { INT = 1 } })
    NS.SetByPath = real
    assertEqual(writes[1], "comparison.weights", "the editor's write is the schema seam's")
    local tabs = NS.Verdict.Settings.Tabs(NS.Helpers, spec)
    assertEqual(#tabs, 2)
    assertEqual(tabs[1].key, "Weights"); assertEqual(tabs[2].key, "Unwanted types")
end)

test("comparison: the noStats import line names no addon (the library's string, in this addon's locale)", function()
    local NS = T.newAddon()
    local key = "That scale has no stat the verdict scores, so nothing was imported."
    assertEqual(rawget(NS.L, key), key, "the key is in locales/enUS.lua")
end)
