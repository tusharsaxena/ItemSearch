-- tests/test_item_search_settings.lua — the Items settings page (DropWatcher#17, Item Search
-- spec §4.7, mockup board 3), WoW Forever's alone: its rows (settings/ItemSearchRows.lua), their
-- defaults (defaults/Profile.lua) and reactions, the page's five tabs, the Contents tab's section
-- order drag list (settings/ItemSearchPage.lua), the Keep or Sell page, and the window's gear
-- opening the settings panel.

local T = _G.IS_TEST
local test, assertEqual, assertTrue, assertFalse, assertNil =
    T.test, T.assertEqual, T.assertTrue, T.assertFalse, T.assertNil

local FDB = dofile("tests/_kit/mock_foreverdb.lua")


-- The page's rows in declaration order: path, tab, subsection ("" for the unheaded master switch).
-- Spec §4.7's rows, in the settings reorg's layout (2026-11-29) as the settings rework of 2026-12-09
-- relabeled it (docs/settings-rework/2026-12-09/); the Waypoints tab is the feedback spec's
-- (ISF-DW-07, ISF-DW-08). The arrow's rows are LibKa0s-WaypointArrow-1.0's
-- WaypointArrowSettings, in the library's order. The auction rows are the Keep or Sell page's.
local ROWS = {
    { "tooltip.enabled",           "Item tooltip", "" },
    { "tooltip.comparison",        "Item tooltip", "Display" },
    { "tooltip.rows",              "Item tooltip", "Display" },
    { "tooltip.hint",              "Item tooltip", "Display" },
    { "tooltip.shiftOnly",         "Item tooltip", "Display" },
    { "tooltip.header",            "Item tooltip", "Display" },
    { "tooltip.craftSkill",        "Item tooltip", "Display" },
    { "tooltip.labelSize",         "Item tooltip", "Text size" },
    { "tooltip.headingSize",       "Item tooltip", "Text size" },
    { "tooltip.bodySize",          "Item tooltip", "Text size" },
    { "tooltip.sections.drops",    "Contents", "Sections" },
    { "tooltip.sections.gathered", "Contents", "Sections" },
    { "tooltip.sections.vendors",  "Contents", "Sections" },
    { "tooltip.sections.quests",   "Contents", "Sections" },
    { "tooltip.sections.crafting", "Contents", "Sections" },
    { "tooltip.sections.skinned",  "Contents", "Sections" },
    { "tooltip.order",             "Contents", "Sections" },
    { "tooltip.hideCompleted",     "Contents", "Details" },
    { "tooltip.icons",             "Contents", "Section icons" },
    { "tooltip.iconColors",        "Contents", "Section icons" },
    { "myProfessionsOnly",         "Contents", "Filters and data" },
    { "hideOtherFaction",          "Contents", "Filters and data" },
    { "recordPrices",              "Contents", "Filters and data" },
    { "tooltip.badge",             "Badge", "In the tooltip" },
    { "tooltip.reasons",           "Badge", "In the tooltip" },
    { "tooltip.badgeSize",           "Badge", "Look" },
    { "tooltip.badgeFlags",          "Badge", "Look" },
    { "tooltip.badgeColorsFromSkin", "Badge", "Look" },
    { "tooltip.badgeColors.keep.text", "Badge", "Look" },
    { "tooltip.badgeColors.keep.background", "Badge", "Look" },
    { "tooltip.badgeColors.hold.text", "Badge", "Look" },
    { "tooltip.badgeColors.hold.background", "Badge", "Look" },
    { "tooltip.badgeColors.auction.text", "Badge", "Look" },
    { "tooltip.badgeColors.auction.background", "Badge", "Look" },
    { "tooltip.badgeColors.vendor.text", "Badge", "Look" },
    { "tooltip.badgeColors.vendor.background", "Badge", "Look" },
    { "tooltip.badgeColors.toss.text", "Badge", "Look" },
    { "tooltip.badgeColors.toss.background", "Badge", "Look" },
    { "window.enabled",            "Search Master window", "Opening and data" },
    { "fullDB",                    "Search Master window", "Opening and data" },
    { "window.barColor",           "Search Master window", "Bars" },
    { "window.barClassColor",      "Search Master window", "Bars" },
    { "window.barFromSkin",        "Search Master window", "Bars" },
    { "window.pins",               "Waypoints", "Map pins" },
    { "waypoints",                 "Waypoints", "Map pins" },
    { "arrow.style",               "Waypoints", "Arrow look" },
    { "arrow.useSkinColors",       "Waypoints", "Arrow look" },
    { "arrow.farColor",            "Waypoints", "Arrow look" },
    { "arrow.nearColor",           "Waypoints", "Arrow look" },
    { "arrow.scale",               "Waypoints", "Arrow look" },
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

-- Show the Items page; answer its ctx (its first tab, Item tooltip, is drawn, or `tab`). The panel is
-- marked as the window's tree, so the mock records the list's raw text (tests/wow_mock.lua).
local function openPage(NS, tab)
    local ctx = NS.Helpers.__panelFor("itemSearch")
    assertTrue(ctx ~= nil, "the Items page was built")
    ctx.panel.__isTree = true
    ctx.panel:Show()
    ctx.panel:__fire("OnShow")
    if tab then
        ctx.activeTab = tab
        NS.Helpers.RefreshPanel(ctx, true)
        assertEqual(ctx.activeTab, tab)
    end
    return ctx
end

-- The list's rows top to bottom: each row's checkbox label (FU-IS-SECTLIST: the label is the box's).
local function labels(ctx)
    local out = {}
    for i, row in ipairs(ctx.isSectionOrder.rows) do
        if row:IsShown() then out[i] = row.check.labelText end
    end
    return table.concat(out, ",")
end

-- The list's ticks top to bottom, "1" a ticked row's, "0" an unticked one's.
local function ticks(ctx)
    local out = {}
    for i, row in ipairs(ctx.isSectionOrder.rows) do
        if row:IsShown() then out[i] = row.check:GetValue() and "1" or "0" end
    end
    return table.concat(out)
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
        assertEqual(row.group .. ">" .. (row.subgroup or ""), want[2] .. ">" .. want[3], want[1])
        assertNil(row.clients, want[1] .. ": no client gate (the addon loads on WoW Forever alone)")
        assertTrue(row.default ~= nil, want[1] .. " has a default")
        assertTrue(row.default == profileDefault(NS, want[1]), want[1] .. ": the default is defaults/Profile.lua's")
        -- a function tooltip (LibKa0s v1.129.0, Options 40: Waypoints names its pick) answers a string
        local tip = row.tooltip
        if type(tip) == "function" then tip = tip(row) end
        assertTrue(type(row.label) == "string" and row.label ~= "" and type(tip) == "string" and tip ~= "", want[1])
    end
end)

test("item search settings: the defaults are the spec's (on, off, on, on, off; 3 rows, my professions; the window's)", function()
    local NS, m = enabled()
    local S = NS.GetSetting
    assertTrue(S("tooltip.enabled")); assertFalse(S("tooltip.shiftOnly"))
    assertTrue(S("tooltip.header")); assertTrue(S("tooltip.hint"))
    assertTrue(S("tooltip.craftSkill"), "the recipe rows' skill levels on (round 3 spec §4.2)")
    assertFalse(S("tooltip.comparison"), "comparison tooltips off (the owner)")
    for key, on in pairs({ drops = true, vendors = true, quests = true, crafting = true }) do
        assertEqual(S("tooltip.sections." .. key), on, key)
    end
    -- red under: the old "also" section's switch (IS-9: Reward from and Starts quest live in Quests)
    assertNil(S("tooltip.sections.also"), "no also section")
    assertEqual(S("tooltip.rows"), 3, "3 rows (ISR3-DW-07)"); assertTrue(S("tooltip.hideCompleted"))
    assertTrue(S("myProfessionsOnly"), "only the professions you know (feedback spec §4)")
    assertTrue(S("hideOtherFaction"), "the other faction's vendors hidden (R4-DW-08, the owner)")
    assertEqual(table.concat(S("tooltip.order"), ","), table.concat(NS.ItemSearchTip.ORDER, ","))
    assertTrue(S("window.barFromSkin"))
    for _, key in ipairs({ "pins", "enabled" }) do assertTrue(S("window." .. key), key) end
    -- Item Search feedback spec §6, §9 (ISF-DW-07): Automatic, and the arrow at the library's DEFAULTS
    assertEqual(S("waypoints"), "auto")
    local Arrow = m.LibStub("LibKa0s-WaypointArrow-1.0")
    local PATHS = NS.ItemSearchWaypoint.PATHS
    for key, v in pairs(Arrow.DEFAULTS) do
        -- Only the settings Search Master names a path for (a "FromSkin" companion rides its base's
        -- path): a library key with no path, such as v1.142.0's `alpha`, has no row and no default.
        local base = key:match("^(.-)FromSkin$")
        local got = S("arrow." .. key)
        if not (PATHS[key] or (base and PATHS[base])) then
            assertNil(S("arrow." .. key), key .. " has no path, so no default")
        elseif type(v) == "table" then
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
    assertEqual(table.concat(NS.ItemSearchTip.Options().order, ","), "quests,drops,gathered,vendors,crafting,skinned")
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
    assertTrue(R("tooltip.rows").tooltip:find("Needs Add Search Master to item tooltips.", 1, true) ~= nil)
    -- anti-pattern #74: a color and its companion are never dimmed
    assertNil(R("window.barColor").disabledIf); assertNil(R("window.barFromSkin").disabledIf)
    assertNil(R("window.barClassColor").disabledIf)
end)

-- FU-IS-STALETEXT: since the scheduler's idle load (LibKa0s#150) ForeverDB loads a few seconds after
-- login while Search Master is wanted, so the block's switch no longer says "never at login" or "the first
-- time you hover". red under: the stale wording.
test("item search settings: the block's switch says ForeverDB loads at the idle moment after login, not on the first hover", function()
    local NS = enabled()
    local tip = NS.SchemaRuntime.FindRow("tooltip.enabled").tooltip
    assertTrue(tip:find("never at login", 1, true) == nil, tip)
    assertTrue(tip:find("the first time you hover", 1, true) == nil, tip)
    assertTrue(tip:find("a few seconds after you log in", 1, true) ~= nil, tip)
    assertTrue(tip:find("never in combat", 1, true) ~= nil, tip)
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
    m.fireLoadEvent("PLAYER_ENTERING_WORLD", true, false)
    NS.ItemSearch.Ask()
    m.advance(10)   -- past the idle moment too
    -- red under: rows that write without the gate reading them (ForeverDB loaded with both off)
    assertEqual(fake.loads, 0, "both off: nothing loads ForeverDB")
    NS.SchemaRuntime.Set("tooltip.enabled", true)
    -- red under: a switch that loads ForeverDB with no feature asking (clients-§11)
    assertEqual(fake.loads, 0, "a switch is not an ask")
    assertEqual(NS.ItemSearch.State(), "loading", "the switch reached the gate")
    NS.SchemaRuntime.Set("window.enabled", true)
    assertTrue(NS.ItemSearchWindow.Open() ~= false)
    m.advance(0)
    assertEqual(fake.loads, 1, "the window's open asks (or the idle wish the switch brought back)")
    assertTrue(NS.ItemSearchWindow.IsShown(), "open")
    NS.SchemaRuntime.Set("window.enabled", false)
    assertFalse(NS.ItemSearchWindow.IsShown(), "its switch off closes it")
end)

-- ── the page ────────────────────────────────────────────────────────────────────────────────

-- FU-IS-SECTLIST (the owner, 2026-12-23, two screenshots: "Make both of these just the drag and drop
-- container with an enabled checkbox for each row"): Sections shown and Section order are one Sections
-- list, a row a section, each row the drag handle and an enabled checkbox with the section's label.
test("item search settings: Sections is one drag list, a row a section with its checkbox, in the stored order", function()
    local NS = enabled()
    local ISP = NS.addon.Settings.ItemSearchPage
    local ctx = openPage(NS, "Contents")
    -- red under: the old Sections shown checkbox grid and a separate Section order list
    local found, boxes = {}, {}
    local function walk(w)
        if type(w) ~= "table" then return end
        if w.type == "Heading" then found[#found + 1] = w.text end
        if w.type == "CheckBox" and w.labelText then boxes[w.labelText] = true end
        for _, c in ipairs(w.children or {}) do walk(c) end
    end
    walk(NS.Helpers.EnsureScroll(ctx))
    local heads = table.concat(found, ",")
    assertTrue(heads:find("Sections,Details", 1, true) == 1, "Sections then Details lead the tab: " .. heads)
    assertTrue(not heads:find("Sections shown", 1, true) and not heads:find("Section order", 1, true), heads)
    assertTrue(boxes["Hide completed quests"], "Hide completed quests stays a plain checkbox under the list")
    assertNil(boxes["Drops from"], "no section switch drawn in the flow: the list's rows are its checkboxes")
    assertEqual(labels(ctx), "Drops from,Gathered from,Sold by,Quests,Crafting,Skinned from")
    assertEqual(ticks(ctx), "111111")
    local list = ctx.isSectionList
    -- red under: a ReorderList controller made afresh each render (LibKa0s#161)
    assertTrue(list ~= nil and type(list.Stats) == "function", "the library's pooled ReorderPool")
    assertFalse((list:IsDragging()), "no drag in flight")
    local built = list:Stats().built
    assertTrue(ISP.Move(1, 3))
    assertEqual(table.concat(NS.GetSetting("tooltip.order"), ","), "gathered,vendors,drops,quests,crafting,skinned")
    assertEqual(table.concat(NS.ItemSearchTip.Options().order, ","), "gathered,vendors,drops,quests,crafting,skinned",
        "the tooltip writes the sections in the new order")
    NS.Helpers.RefreshPanel(ctx, true)
    assertEqual(labels(ctx), "Gathered from,Sold by,Drops from,Quests,Crafting,Skinned from", "repainted")
    assertTrue(ctx.isSectionList == list, "the same list across renders")
    assertEqual(list:Stats().built, built, "a render makes no row")
    assertEqual(list:Stats().count, 6)
    -- The page's Defaults puts the default order back.
    NS.Helpers.RestoreDefaults("itemSearch", ctx)
    assertEqual(table.concat(NS.ItemSearchTip.Options().order, ","), table.concat(NS.ItemSearchTip.ORDER, ","))
end)

test("item search settings: a row's checkbox switches its own section, and follows the row through a move", function()
    local NS = enabled()
    local ISP = NS.addon.Settings.ItemSearchPage
    local ctx = openPage(NS, "Contents")
    local rows = ctx.isSectionOrder.rows
    -- untick the second row, Gathered from
    rows[2].check:__fire("OnValueChanged", false)
    -- red under: no checkbox in the row, or one that writes another key
    assertFalse(NS.GetSetting("tooltip.sections.gathered"), "the same saved key as the old switch")
    assertFalse(NS.ItemSearchTip.Options().sections.gathered, "the tooltip reads it")
    assertEqual(ticks(ctx), "101111")
    -- move Gathered from to the end: its box goes with it, unticked
    assertTrue(ISP.Move(2, 6))
    NS.Helpers.RefreshPanel(ctx, true)
    assertEqual(labels(ctx), "Drops from,Sold by,Quests,Crafting,Skinned from,Gathered from")
    assertEqual(ticks(ctx), "111110", "the tick is the section's, not the row's")
    -- a write from elsewhere (/sm set, a profile switch) reaches the box through the refresher
    assertTrue(NS.SchemaRuntime.Set("tooltip.sections.drops", false))
    NS.Helpers.RefreshPanel(ctx)
    assertEqual(ticks(ctx), "011110")
    -- every box dims with the tooltip block off (each section's row did, options-ui-§21)
    NS.SchemaRuntime.Set("tooltip.enabled", false)
    NS.Helpers.RefreshPanel(ctx)
    assertTrue(rows[1].check.disabled, "dimmed with the block off")
    NS.SchemaRuntime.Set("tooltip.enabled", true)
    NS.Helpers.RefreshPanel(ctx)
    assertFalse(rows[1].check.disabled)
    -- the page's Defaults ticks every section again and puts the order back
    NS.Helpers.RestoreDefaults("itemSearch", ctx)
    NS.Helpers.RefreshPanel(ctx)
    assertEqual(ticks(ctx), "111111")
    assertEqual(labels(ctx), "Drops from,Gathered from,Sold by,Quests,Crafting,Skinned from")
end)

test("item search settings: in combat a row's checkbox and a move are refused, nothing written (options-ui-§2)", function()
    local NS, m = enabled()
    local ISP = NS.addon.Settings.ItemSearchPage
    local ctx = openPage(NS, "Contents")
    local rows = ctx.isSectionOrder.rows
    local real = m.InCombatLockdown
    m.InCombatLockdown = function() return true end
    rows[1].check:__fire("OnValueChanged", false)
    local moved = ISP.Move(1, 3)
    m.InCombatLockdown = real
    -- red under: a host write that skips the combat lock
    assertTrue(NS.GetSetting("tooltip.sections.drops"), "the switch is not written")
    assertTrue(rows[1].check:GetValue(), "the box goes back to the stored value")
    assertFalse(moved, "the move is refused")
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

test("item search settings: a render parks the list first; its host never rides a released placeholder; the pooled list is kept", function()
    local NS = enabled()
    local ISP = NS.addon.Settings.ItemSearchPage
    local ctx = openPage(NS, "Contents")
    local host = ctx.isSectionOrder.host
    assertTrue(host:IsShown())
    local list = ctx.isSectionList
    ISP.Park(ctx)
    -- red under: a Park that leaves the host on its placeholder, or a drag left in flight
    assertFalse((list:IsDragging()), "no drag survives the park")
    assertFalse(host:IsShown()); assertTrue(host:GetParent() == ctx.panel, "parked on the panel")
    NS.Helpers.RefreshPanel(ctx, true)
    assertTrue(host:IsShown(), "re-hosted on the next render")
    assertTrue(ctx.isSectionList == list, "the pooled list is kept, not rebuilt (LibKa0s#161)")
    assertTrue(ctx.isSectionOrder.host == host, "built once")
end)

test("item search settings: the strip is Item tooltip, Contents, Badge, Search Master window, Waypoints; no Keybindings tab", function()
    local NS = enabled()
    local ctx = openPage(NS)
    -- red under: the old three tabs and the page's own Keybindings tab (the key is General's alone)
    assertEqual(#ctx.__tabLayout.buttons, 5, "five tabs")
    local groups = NS.Helpers.RenderTabbedSchema(ctx, "itemSearch", nil, nil, {})
    -- red under: the tab still labeled Sections (the settings rework of 2026-12-09, D-2)
    assertEqual(table.concat(groups, ","), "Item tooltip,Contents,Badge,Search Master window,Waypoints")
    local saw = false
    for _, b in ipairs(NS.BINDINGS) do saw = saw or b.command == NS.Constants.ITEM_SEARCH.BINDING end
    assertTrue(saw, "the Search Master key is still bound through General > Keybindings")
end)

-- The subsections each tab draws, in strip order: one heading per contiguous subgroup run, so a
-- subgroup split by another would show up twice here. The arrow's three blocks are the library's,
-- headed by this addon's words (settings/ItemSearchArrowRows.lua).
local SUBSECTIONS = {
    { "Item tooltip", ",Display,Text size" },
    { "Contents", "Sections,Details,Section icons,Filters and data" },
    { "Badge", "In the tooltip,Look" },
    { "Search Master window", "Opening and data,Bars" },
    { "Waypoints", "Map pins,Arrow look,Arrow text,Arrow position" },
}

test("item search settings: each tab's subsections in strip order; none restates its tab's name or a stem", function()
    local NS = enabled()
    local runs, order, last = {}, {}, {}
    for _, row in ipairs(NS.SchemaForPage("itemSearch")) do
        local g, sg = row.group, row.subgroup or ""
        if not runs[g] then runs[g] = {}; order[#order + 1] = g end
        if last[g] ~= sg then runs[g][#runs[g] + 1] = sg; last[g] = sg end
    end
    -- red under: the rework undone (Sections / Window / Waypoints / Waypoint arrow headings), the
    -- pins switch declared after the Waypoints choice it gates, or a subgroup drawn twice
    assertEqual(#order, #SUBSECTIONS, "five schema tabs")
    for i, want in ipairs(SUBSECTIONS) do
        assertEqual(order[i], want[1], "tab " .. i)
        assertEqual(table.concat(runs[want[1]], ","), want[2], want[1])
    end
    local at = {}
    for i, row in ipairs(NS.SchemaForPage("itemSearch")) do at[row.path] = i end
    assertTrue(at["window.pins"] < at["waypoints"], "Waypoint pins leads the Waypoints choice that needs it")
    -- options-ui-§7: a subgroup MUST NOT restate its tab's name, stems included. A stem is a word of
    -- the tab's name of four letters or more, cut back to its first five (Waypoints -> waypo,
    -- Sections -> secti, Window -> windo).
    -- red under: Sections shown / Section order under Sections, Window under Search Master window,
    -- Waypoints or Waypoint arrow under Waypoints
    for g, subs in pairs(runs) do
        for _, sg in ipairs(subs) do
            local low = sg:lower()
            for word in g:lower():gmatch("%a+") do
                if #word >= 4 then
                    local stem = word:sub(1, 5)
                    assertTrue(not low:find(stem, 1, true), ("%q restates %q (stem %q)"):format(sg, g, stem))
                end
            end
        end
    end
end)

test("item search settings: the pins and the Waypoints choice each name the row they need (options-ui-§21)", function()
    local NS = enabled()
    local R = NS.SchemaRuntime.FindRow
    -- red under: a dependent row whose tooltip does not say what it needs, or a parent on another
    -- tab named with no location
    local pins = R("window.pins").tooltip
    local tail = " Needs Enable the Search Master window (Items > Search Master window)."
    assertEqual(pins:sub(-#tail), tail, "Waypoint pins names the window's switch and where it is")
    local tip = R("waypoints").tooltip
    tip = tip(R("waypoints"))
    tail = " Needs Waypoint pins."
    assertEqual(tip:sub(-#tail), tail, "Waypoints names the pins, on its own subsection")
end)

-- Every label and text a rendered page put in its scroll, depth first.
local function drawnWords(NS, ctx)
    local seen = {}
    local function walk(w)
        if type(w) ~= "table" then return end
        if type(w.labelText) == "string" then seen[w.labelText] = true end
        if type(w.text) == "string" then seen[w.text] = true end
        for _, c in ipairs(w.children or {}) do walk(c) end
    end
    walk(NS.Helpers.EnsureScroll(ctx))
    return seen
end

test("item search settings: the arrow's blocks show while Waypoints can pick the arrow, hidden under TomTom (options-ui-§22)", function()
    local NS = enabled()
    for _, row in ipairs(NS.SchemaForPage("itemSearch")) do
        if row.path:find("^arrow%.") then
            local sw = row.shownWhen
            assertTrue(sw ~= nil and sw.path == "waypoints", row.path .. " is switched by Waypoints")
            assertEqual(table.concat(sw.equals, ","), "auto,arrow", row.path)
        elseif row.group == "Waypoints" then
            assertNil(row.shownWhen, row.path .. ": the selector and the pins always show")
        end
    end
    local ctx = openPage(NS, "Waypoints")
    local words = drawnWords(NS, ctx)
    assertTrue(words["Arrow style"] and words["Reset position"], "Automatic: the arrow's blocks and Reset position")
    assertTrue((NS.SchemaRuntime.Set("waypoints", "tomtom")))
    NS.Helpers.RefreshPanel(ctx, true)
    words = drawnWords(NS, ctx)
    -- red under: the arrow's rows drawn (dimmed) while TomTom is the choice
    assertNil(words["Arrow style"], "TomTom: the arrow's rows are hidden")
    assertNil(words["Reset position"], "and its Reset position with its block")
    assertTrue(words["Waypoint pins"] ~= nil, "the pins' row stays")
    assertTrue((NS.SchemaRuntime.Set("waypoints", "arrow")))
    NS.Helpers.RefreshPanel(ctx, true)
    assertTrue(drawnWords(NS, ctx)["Arrow style"], "Search Master's arrow: shown again")
end)

test("item search settings: the Search Master window's gear opens the settings panel", function()
    local NS = enabled()
    local opened = 0
    NS.OpenOptionsPanel = function() opened = opened + 1 end
    NS.ItemSearchWindow.Open()
    local gear = NS.ItemSearchWindow.Frame().settingsButton
    assertTrue(gear ~= nil, "the window carries the gear")
    gear:__fire("OnClick")
    assertEqual(opened, 1, "the launcher's opener, the one `/sm config` runs")
end)

-- ── the Comparison page (owner ruling R10: LibKa0s-Verdict-1.0's drop-in section) ────────────

test("keep or sell: the Prices rows lead, then the library's six at comparison.*, defaulted from defaults/Profile.lua", function()
    local NS = enabled()
    local VS = NS.Verdict.Settings
    local rows = NS.SchemaForPage("comparison")
    -- The Keep or Sell page: the four Prices rows lead (this addon's), then the library's six.
    -- red under: no page, rows of this addon's own instead of the library's section, or Prices after them
    local PRICES = { "auction.enabled", "auction.duration", "auction.cut", "auction.margin" }
    assertEqual(#rows, #PRICES + #VS.KEYS, "the four and the six")
    for i, path in ipairs(PRICES) do
        assertEqual(rows[i].path, path, "row " .. i); assertEqual(rows[i].group, "Prices", path)
    end
    local D = NS.defaults.profile.comparison
    for i, key in ipairs(VS.KEYS) do
        assertEqual(rows[#PRICES + i].path, "comparison." .. key, "row " .. (#PRICES + i))
        assertTrue(rows[#PRICES + i].default == D[key], key .. ": the default is defaults/Profile.lua's")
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

-- LibKa0s#127 (Options 40: O.TextRow's gapBelow): Section order's one-line help sat flush on the drag
-- list's holder under it, with no row gap between them.
test("item search settings: no tab has a note flush on the control under it (LibKa0s#127)", function()
    local NS, m = enabled()
    -- this instance's own Options copy recorded the spacers it drew, so ask it, not the run's
    local O = m.LibStub("LibKa0s-Options-1.0")
    local isSpacer = function(w) return O.__isSpacer(w) end
    for _, tab in ipairs({ "Item tooltip", "Contents", "Badge", "Search Master window", "Waypoints" }) do
        local ctx = openPage(NS, tab)
        local flush = T.flushNotes(NS.Helpers.EnsureScroll(ctx), nil, isSpacer)
        local names = {}
        for _, f in ipairs(flush) do names[#names + 1] = tostring(f.text) .. " > " .. tostring(f.next) end
        -- red under: Section order's help drawn by a bare TextRow over the drag list's holder
        assertEqual(#flush, 0, tab .. ": " .. table.concat(names, "; "))
    end
end)

-- ── Waypoints names its pick (LibKa0s#133, Options 40: a row's tooltip may be a function) ─────

local WAYPOINTS_TIP = "Who shows a waypoint pin's way. Automatic uses TomTom when it is loaded, and Search Master's arrow otherwise. TomTom needs the TomTom addon: while it is not loaded, Search Master's arrow is used instead. Chat only names the place in one chat line and draws no arrow. Search Master's arrow's settings below show while this is Automatic or Search Master's arrow."

-- The dependent-row tail (options-ui-§21), after who draws now: only a pin's click sets a waypoint.
local NEEDS_PINS = " Needs Waypoint pins."

local function waypointsTip(NS)
    for _, row in ipairs(NS.SchemaForPage("itemSearch")) do
        if row.path == "waypoints" then
            -- red under: a fixed string tooltip, which cannot say what Automatic picked
            assertEqual(type(row.tooltip), "function", "the Waypoints tooltip is read on each hover")
            return row.tooltip(row)
        end
    end
    error("no waypoints row")
end

local function withTomTom(m)
    m.TomTom = { AddWaypoint = function() return {} end }
    m.loadedAddons.TomTom = true   -- told by its folder name (LibKa0s#141)
end

test("item search settings: Waypoints offers the library's shared list, Chat only included (LibKa0s#141)", function()
    local NS = enabled()
    local row = NS.SchemaRuntime.FindRow("waypoints")
    local out = {}
    for i, v in ipairs(row.values) do out[i] = v.value .. "=" .. v.text end
    -- red under: Search Master's own three choices (no chat)
    assertEqual(table.concat(out, ","), "auto=Automatic,tomtom=TomTom,arrow=Search Master's arrow,chat=Chat only")
    assertTrue((NS.SchemaRuntime.Set("waypoints", "chat")))
    assertEqual(waypointsTip(NS), WAYPOINTS_TIP .. " Now: Chat only." .. NEEDS_PINS)
end)

test("item search settings: Waypoints names TomTom while Automatic resolves to it", function()
    local NS, m = enabled()
    withTomTom(m)
    assertEqual(NS.GetSetting("waypoints"), "auto", "the default is Automatic")
    assertEqual(waypointsTip(NS), WAYPOINTS_TIP .. " Now: TomTom." .. NEEDS_PINS, "the sentence, then who draws now")
end)

test("item search settings: Waypoints names Search Master's arrow without TomTom", function()
    local NS = enabled()
    assertEqual(waypointsTip(NS), WAYPOINTS_TIP .. " Now: Search Master's arrow." .. NEEDS_PINS, "Automatic without TomTom")
    assertTrue((NS.SchemaRuntime.Set("waypoints", "tomtom")))
    assertEqual(waypointsTip(NS), WAYPOINTS_TIP .. " Now: Search Master's arrow." .. NEEDS_PINS,
        "TomTom picked while it is not loaded: the arrow draws, and the tooltip says so")
end)

test("item search settings: Waypoints names the forced choice under TomTom or arrow", function()
    local NS, m = enabled()
    withTomTom(m)
    assertTrue((NS.SchemaRuntime.Set("waypoints", "arrow")))
    assertEqual(waypointsTip(NS), WAYPOINTS_TIP .. " Now: Search Master's arrow." .. NEEDS_PINS, "the arrow, with TomTom loaded")
    assertTrue((NS.SchemaRuntime.Set("waypoints", "tomtom")))
    assertEqual(waypointsTip(NS), WAYPOINTS_TIP .. " Now: TomTom." .. NEEDS_PINS, "TomTom picked and loaded")
end)

-- ── kept bodies (LibKa0s#160, the owner's R17) ─────────────────────────────────────────────

-- The scroll's widgets, in order (a kept body re-shown is the same objects).
local function scrollKids(NS, ctx)
    local out = {}
    for i, w in ipairs(NS.Helpers.EnsureScroll(ctx).children or {}) do out[i] = w end
    return out
end

test("item search settings: a tab click and a profile switch re-show the kept Contents body, refreshed (IR-IS-ADOPT, #160)", function()
    local NS = enabled()
    local home = NS.db:GetCurrentProfile()
    NS.db:SetProfile("IR160 Other")
    assertTrue(NS.SchemaRuntime.Set("tooltip.order", { "quests", "drops", "gathered", "vendors", "crafting", "skinned" }))
    NS.db:SetProfile(home)
    local ctx = openPage(NS, "Contents")
    local kids = scrollKids(NS, ctx)
    NS.Helpers.SelectTab("itemSearch", "Item tooltip")
    NS.Helpers.SelectTab("itemSearch", "Contents")
    -- red under: no `keep` on the page (every tab click builds the body anew)
    assertTrue(scrollKids(NS, ctx)[1] == kids[1], "the tab click re-showed the kept body")
    assertEqual(labels(ctx), "Drops from,Gathered from,Sold by,Quests,Crafting,Skinned from")
    NS.db:SetProfile("IR160 Other")
    -- red under: a profile switch outside a view switch (the body released and built anew)
    assertTrue(scrollKids(NS, ctx)[1] == kids[1], "the profile switch re-showed the kept body")
    assertEqual(labels(ctx), "Quests,Drops from,Gathered from,Sold by,Crafting,Skinned from", "refreshed to the profile's order")
    NS.db:SetProfile(home)
end)

test("item search settings: a profile whose Waypoints choice hides the arrow's rows builds the tab anew (IR-IS-ADOPT, #160 probe)", function()
    local NS = enabled()
    local home = NS.db:GetCurrentProfile()
    NS.db:SetProfile("IR160 Tom")
    assertTrue((NS.SchemaRuntime.Set("waypoints", "tomtom")))
    NS.db:SetProfile(home)
    local ctx = openPage(NS, "Waypoints")
    assertTrue(drawnWords(NS, ctx)["Arrow style"], "Automatic: the arrow's rows")
    NS.db:SetProfile("IR160 Tom")
    -- red under: a kept body re-shown with the arrow's rows a TomTom profile hides (no probe)
    assertNil(drawnWords(NS, ctx)["Arrow style"], "TomTom: the arrow's rows are hidden")
    NS.db:SetProfile(home)
    assertTrue(drawnWords(NS, ctx)["Arrow style"], "back: shown again")
end)
