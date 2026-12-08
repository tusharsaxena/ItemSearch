-- tests/test_test_mode.lua — test mode (preview-mode; owner ruling R7, modules/TestMode.lua): with no
-- ForeverDB at all, turning it on opens the Item Search window on the canned item set, the strip
-- under the title bar, and shows the first canned item's tooltip beside the window with Item
-- Search's block read from the canned facts; turning it off clears the window and the tooltip and
-- hands ForeverDB's own state back. The canned reader answers the ForeverDB reader's shapes, and its
-- sources are invented (never a ForeverDB row). Session-only: nothing is stored.

local T = _G.IS_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

local FDB = dofile("tests/_kit/mock_foreverdb.lua")
local TDP = dofile("tests/mock_tooltip_data.lua")

-- The addon enabled with NO ForeverDB, the tooltip double standing in for GameTooltip.
local function enabled()
    local tdp, fake
    local NS, _, m = T.enableAddon{ mock = function(mm)
        fake = FDB.install(mm, { preset = "missing" })
        tdp = TDP.install(mm)
        -- the client fills a tooltip from a hyperlink and runs the Item post calls, as on a hover
        local tip = tdp.tooltip("GameTooltip")
        tip.SetHyperlink = function(self, link) tdp.show(self, tonumber(link:match("item:(%d+)"))) end
        mm.GameTooltip = tip
    end }
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    NS.ItemSearch.Ask()   -- a feature's first ask loads ForeverDB (clients-§11)
    return NS, m, tdp, fake
end

test("test mode: without ForeverDB the window shows the canned set and the strip", function()
    local NS, _, _, fake = enabled()
    local W, IS, TM = NS.ItemSearchWindow, NS.ItemSearch, NS.TestMode
    assertEqual(IS.FailReason(), "missing", "precondition: no ForeverDB")
    -- red under: a test mode that needs ForeverDB, or one that loads it
    assertTrue(NS.ToggleTestMode(), "on")
    assertTrue(W.IsShown(), "the window opened")
    assertTrue(W.Frame().strip:IsShown(), "the strip under the title bar")
    -- the strip says Test mode, so the title stays the bare addon name
    assertEqual(W.Frame().title:GetText(), "Item Search")
    assertEqual(IS.State(), "loaded", "the canned reader stands in")
    assertEqual(W.ShownItem(), TM.FIRST)
    assertEqual(#W.Matches().rows, #TM.ITEMS, "every canned item listed")
    assertEqual(W.ShownTab(), "drops", "the first canned item drops from its canned creatures")
    assertTrue(#W.TableRows() >= 3, "its canned sources are rows")
    assertEqual(fake.loads, 0, "ForeverDB was never asked for")
    assertEqual(NS.db.global.prices, nil, "nothing stored")
end)

test("test mode: the sample tooltip is the first canned item's, beside the window, with the canned block", function()
    local NS, m, tdp = enabled()
    NS.ToggleTestMode()
    local tip = m.GameTooltip
    assertTrue(tip:IsShown(), "a sample tooltip shows")
    local texts = table.concat(tdp.texts(tip), " / ")
    -- red under: no sample block, or one read from ForeverDB rather than the canned set
    assertTrue(texts:find("Item Search", 1, true) ~= nil, "the block's label: " .. texts)
    assertTrue(texts:find("Sample Gnoll Scout", 1, true) ~= nil, "a canned source: " .. texts)
    -- red under: a block of made-up sources with no text saying so (preview-mode, v2.86.0 marker)
    assertTrue(texts:find(NS.L["Test data: these sources are made up"], 1, true) ~= nil,
        "the block's test-data marker: " .. texts)
    NS.ToggleTestMode()
    assertFalse(tip:IsShown(), "off: the sample tooltip is down")
end)

-- RV124A-IS (Tooltip minor 2, HideFor): turning test mode off takes its sample tooltip down only
-- while the window still owns it.
test("test mode: off leaves up a tooltip another frame took from the sample", function()
    local NS, m = enabled()
    NS.ToggleTestMode()
    local tip = m.GameTooltip
    assertTrue(tip:GetOwner() == NS.ItemSearchWindow.Frame(), "the sample is the window's")
    tip:SetOwner(m.CreateFrame("Frame"), "ANCHOR_NONE")
    tip:Show()
    NS.ToggleTestMode()
    -- red under: an unconditional Hide of whatever the game tooltip shows
    assertTrue(tip:IsShown(), "another frame's tooltip stays up")
end)

test("test mode: off clears the window and hands ForeverDB's own state back; the cache holds nothing canned", function()
    local NS = enabled()
    local W, IS, TM = NS.ItemSearchWindow, NS.ItemSearch, NS.TestMode
    NS.ToggleTestMode()
    assertTrue(IS.Get(TM.FIRST).drops[1] ~= nil, "on: canned drops")
    NS.ToggleTestMode()
    assertFalse(W.IsShown(), "the window test mode opened is down")
    assertEqual(W.ShownItem(), nil)
    assertEqual(IS.State(), "failed", "ForeverDB's own state: its load said missing")
    -- red under: a per-item cache that kept the canned facts past test mode
    assertEqual(#IS.Get(TM.FIRST).drops, 0, "off: no canned drop survives")
end)

test("test mode: the canned reader answers the ForeverDB reader's shapes", function()
    local NS = T.newAddon()
    local R, TM = NS.TestMode.Reader, NS.TestMode
    for _, it in ipairs(TM.ITEMS) do
        assertEqual(R.Item(it.id).name, it.name)
        assertTrue(type(R.ItemSources(it.id)) == "table", it.name .. ": its sources")
    end
    assertEqual(#R.SearchItems("cop"), 1, "a name search, case-insensitive")
    assertEqual(#R.SearchItems("", 2), 2, "the limit")
    assertTrue(R.Item(1) == nil and R.ItemSources(1) == nil, "an item it does not hold: nil")
    assertEqual(#R.QuestsForItem(1), 0); assertEqual(#R.RewardFrom(1), 0); assertEqual(#R.SkinnedFrom(1), 0)
    local p, origin = R.VendorPriceAt(990011, 2678)
    assertEqual(p, 10); assertEqual(origin, "vendx")
    assertTrue(R.Item(TM.FIRST) ~= R.Item(TM.FIRST), "a fresh table each call, as the library's")
end)

test("test mode: every canned creature is plainly invented, its name marked Sample (ItemSearch#2)", function()
    local NS = T.newAddon()
    local R = NS.TestMode.Reader
    -- red under: a canned source named after a real creature (a name the game itself uses), or one
    -- IS.IsTestSource would drop from the lists
    for _, id in ipairs({ 990001, 990002, 990003, 990011 }) do
        local npc = R.NPC(id)
        assertTrue(npc ~= nil, "canned creature " .. id)
        assertTrue(npc.name:find("^Sample ") ~= nil, "an invented name: " .. npc.name)
        assertFalse(NS.ItemSearch.IsTestSource(npc.name), "kept in the lists: " .. npc.name)
    end
end)

test("test mode: three surfaces, one handler; combat and a stand-down end it", function()
    local NS, m = enabled()
    NS.Slash:OnSlash("test")
    assertTrue(NS.IsTestMode(), "the verb")
    NS.SetByPath("state.testMode", false)
    assertFalse(NS.IsTestMode(), "the Master controls row")
    NS.ToggleTestMode()
    m.inCombat = true
    NS.addon:OnEnterCombat()
    m.inCombat = false
    assertFalse(NS.IsTestMode(), "combat ends it")
    assertFalse(NS.ItemSearchWindow.IsShown(), "and takes down the window it opened")
    NS.ToggleTestMode()
    NS.SetByPath("enabled", false)
    assertFalse(NS.IsTestMode(), "a stand-down ends it")
    assertEqual(NS.ItemSearchWindow.ShownItem(), nil, "nothing canned on screen")
end)

test("test mode: the tooltip block carries its test-data marker only while test mode is on", function()
    local NS = enabled()
    local IST, IS, TM = NS.ItemSearchTip, NS.ItemSearch, NS.TestMode
    local marker = NS.L["Test data: these sources are made up"]
    local function has(lines)
        for _, l in ipairs(lines) do if l.text == marker then return true end end
        return false
    end
    assertFalse(IST.Options().test, "off: no test flag")
    NS.ToggleTestMode()
    local o = IST.Options()
    assertTrue(o.test, "on: the options carry test mode")
    -- red under: a hovered item's block of canned sources with no marker
    assertTrue(has(IST.Lines(IS.Get(TM.FIRST), o, nil, {})), "on: the marker line")
    o.test = false
    assertFalse(has(IST.Lines(IS.Get(TM.FIRST), o, nil, {})), "not in test mode: no marker")
    NS.ToggleTestMode()
end)

test("test mode: a stand-down with the window switched off leaves no canned fact in the cache (review F-001)", function()
    local fake
    local NS, _, m = T.enableAddon{ mock = function(mm) fake = FDB.install(mm, { preset = "present" }) end }
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    NS.ItemSearch.Ask()   -- a feature's first ask loads ForeverDB (clients-§11)
    local IS, TM = NS.ItemSearch, NS.TestMode
    assertTrue(fake.loads > 0, "precondition: ForeverDB loaded")
    local real = #IS.Get(TM.FIRST).drops
    NS.ToggleTestMode()
    NS.SetByPath("window.enabled", false)
    assertTrue(NS.IsTestMode(), "on, the window switched off under it")
    assertFalse(NS.ItemSearchWindow.IsShown(), "precondition: no window shows the set")
    assertEqual(#IS.Get(TM.FIRST).drops, 3, "a hover reads the canned drops")
    NS.SetByPath("enabled", false)
    NS.SetByPath("enabled", true)
    assertFalse(NS.IsTestMode(), "the stand-down ended test mode")
    -- red under: a stand-down that empties the cache only when the window showed the canned set
    assertEqual(#IS.Get(TM.FIRST).drops, real, "the item reads ForeverDB's facts again")
end)

test("test mode: with the window switched off every surface refuses, once, and stays off (review F-008)", function()
    local NS, m = enabled()
    NS.SetByPath("window.enabled", false)
    local refusal = NS.L["Item Search's window is switched off."]
    -- The launcher's Test mode entry, through its menu as a click reaches it.
    local function launcherEntry()
        local found
        local root = {}
        local function row(label, a, b) local e = { label = label, isSelected = a, onSelect = b or a }
            function e.SetEnabled() end
            if label == NS.L["Test mode"] then found = e end
            return e
        end
        function root.CreateTitle(_, label) return row(label) end
        function root.CreateCheckbox(_, label, isSelected, onSelect) return row(label, isSelected, onSelect) end
        function root.CreateButton(_, label, onClick) return row(label, onClick) end
        local realMU = m.MenuUtil
        m.MenuUtil = { CreateContextMenu = function(owner, gen) gen(owner, root) end }
        NS.Launcher:Object().OnClick(nil, "RightButton")
        m.MenuUtil = realMU
        return found
    end
    local box = NS.FindSchemaRow("state.testMode")
    local surfaces = {
        { "the handler", function() assertFalse(NS.ToggleTestMode(), "answers off") end },
        { "the verb", function() NS.Slash:OnSlash("test") end },
        { "the launcher entry", function() launcherEntry().onSelect() end },
        { "the Master-controls box", function() NS.SetByPath("state.testMode", true) end },
    }
    for _, s in ipairs(surfaces) do
        m.__resetPrinted()
        s[2]()
        -- red under: the flip before the refusal (the window's line printed, then test mode on)
        assertFalse(NS.IsTestMode(), s[1] .. ": test mode stays off")
        assertFalse(box.get(), s[1] .. ": the box re-reads unticked")
        local out = m.__printed()
        assertEqual(#out, 1, s[1] .. ": one line: " .. table.concat(out, " / "))
        assertTrue(out[1]:find(refusal, 1, true) ~= nil, s[1] .. ": the window's own refusal: " .. out[1])
    end
    assertFalse(NS.ItemSearchWindow.IsShown(), "no window opened")
end)

-- TS-1 (docs/test-sim/2026-12-09): the verdict panel shows only while you hold the item, so test mode
-- holds its own canned items; a character with none of them still sees the window's second region.
test("test mode: the verdict panel shows for the first canned item with none held", function()
    local NS = enabled()
    local W, TM = NS.ItemSearchWindow, NS.TestMode
    assertEqual(select(2, NS.Compat.ItemCount(TM.FIRST)), 0, "precondition: the client holds none")
    NS.ToggleTestMode()
    local f = W.Frame()
    -- red under: a panel that reads only the client's count
    assertTrue(f.verdict:IsShown(), "the verdict panel shows")
    assertEqual(f.verdict.head.note:GetText(), NS.L["You have %d"]:format(TM.HELD[TM.FIRST]))
    assertEqual(TM.HELD[TM.FIRST], 12)
    NS.ToggleTestMode()
    -- red under: a held count that outlives test mode
    W.ShowItem(TM.FIRST)
    assertFalse(f.verdict:IsShown(), "off: the client's count again, and it holds none")
end)
