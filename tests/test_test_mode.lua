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
    m.advance(5)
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
    assertTrue(texts:find("Riverpaw Scout", 1, true) ~= nil, "a canned source: " .. texts)
    NS.ToggleTestMode()
    assertFalse(tip:IsShown(), "off: the sample tooltip is down")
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
