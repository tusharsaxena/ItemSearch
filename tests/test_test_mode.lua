-- tests/test_test_mode.lua — test mode (preview-mode; owner ruling R7, modules/TestMode.lua): with no
-- ForeverDB at all, turning it on opens the Search Master window on the canned item set, the strip
-- under the title bar, and shows the first canned item's tooltip beside the window with Search
-- Master's block read from the canned facts; turning it off clears the window and the tooltip and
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
    NS.ItemSearch.Ask()   -- the first ask: without ForeverDB the scheduler refuses it at once ("missing")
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
    assertEqual(W.Frame().title:GetText(), "Search Master")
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
    assertTrue(texts:find("Search Master", 1, true) ~= nil, "the block's label: " .. texts)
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
    -- ItemVendors (NS-FIX-14): the canned sources' vendors alone, nil for an item no vendor sells
    assertEqual(table.concat(R.ItemVendors(2678).vendors, ","), table.concat(R.ItemSources(2678).vendors, ","))
    assertTrue(R.ItemVendors(2589) == nil and R.ItemVendors(1) == nil, "no vendor: nil")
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
    for _, id in ipairs({ 990001, 990002, 990003, 990004, 990005, 990006, 990007, 990011, 990012, 990013, 990021,
        990022, 990023 }) do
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
    NS.ForeverDB.Available()   -- ForeverDB loaded (the scheduler loads it; a lookup loads in the harness)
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
    local refusal = NS.L["Search Master's window is switched off."]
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

-- TS-1 (docs/test-sim/2026-12-09): test mode holds its own canned items, so the verdict panel's count
-- reads them on a character with none (the panel shows for every item since R7, IR-IS-W3).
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
    assertEqual(f.verdict.head.note:GetText(), NS.L["You have %d"]:format(0), "off: the client's count again, and it holds none")
end)

-- ── the canned set's coverage (docs/test-sim/2026-12-09, TS-2 to TS-7, TS-9, TS-13) ──────────────

-- Every canned item's facts, read through test mode's switch.
local function cannedFacts(NS)
    local out = {}
    for _, it in ipairs(NS.TestMode.ITEMS) do out[it.id] = NS.ItemSearch.Get(it.id) end
    return out
end

-- A character as the verdict reads one: its skill ranks, its known recipes, its quest log and
-- Auctionator's price, all stubbed on this instance's Compat.
local SKILL_LINES = { 129, 164, 165, 171, 182, 185, 186, 197, 202, 333, 356, 393 }
local function character(NS, c)
    local Compat = NS.Compat
    local ranks = {}
    if c.rank then for _, line in ipairs(SKILL_LINES) do ranks[line] = c.rank end end
    Compat.SkillLineRanks = function() return ranks end
    Compat.SpellKnown = function() return c.known == true end
    Compat.QuestInLog = function() return c.log == true end
    Compat.QuestDone = function() return false end
    Compat.QuestReady = function() return false end
    Compat.AuctionatorLoaded = function() return c.price ~= nil end
    Compat.AuctionPrice = function() return c.price end
end

-- TS-2: one canned item per badge word, and the word is the same on every character: the verdict reads
-- the canned set's client facts and quest states for a canned item, never the live client's.
test("test mode: the canned set draws Keep, Hold, Auction, Vendor and Toss, whatever the character", function()
    local WORDS = { [2318] = "keep", [117] = "hold", [13459] = "auction", [4865] = "vendor", [7073] = "toss" }
    local CHARACTERS = {
        { name = "a new character: no professions, an empty quest log, no Auctionator" },
        { name = "every profession at 1, every recipe known, every quest in the log, Auctionator at 50g",
          rank = 1, known = true, log = true, price = 500000 },
        { name = "every profession at 150, no recipe known, Auctionator at 1c", rank = 150, price = 1 },
    }
    for _, c in ipairs(CHARACTERS) do
        local NS = enabled()
        character(NS, c)
        NS.ToggleTestMode()
        local IS, IVD, IAU = NS.ItemSearch, NS.ItemSearchVerdict, NS.ItemSearchAuction
        for id, want in pairs(WORDS) do
            local facts = IS.Get(id)
            assertTrue(facts ~= nil, c.name .. ": canned item " .. id)
            local v = IVD.For(id, facts, IS.Me(facts.ranks))
            -- red under: a verdict that reads the live client (its sell price, quest log, ranks or
            -- Auctionator) for a canned item
            assertEqual(IAU.Look(v), want, c.name .. ": item " .. id)
        end
        assertEqual(IVD.For(7073, IS.Get(7073), IS.Me()).tier, "high", c.name .. ": the Toss is said at High")
    end
end)

-- TS-3: a canned item skinned from canned creatures.
test("test mode: a canned item is skinned from canned creatures: the Skinned from tab and the tooltip's section", function()
    local NS = enabled()
    local W, IS, IST = NS.ItemSearchWindow, NS.ItemSearch, NS.ItemSearchTip
    NS.ToggleTestMode()
    local facts = IS.Get(2318)
    -- red under: SkinnedFrom answering {}
    assertEqual(#facts.skinnedFrom, 2, "two canned beasts")
    for _, s in ipairs(facts.skinnedFrom) do
        assertTrue(s.name:find("^Sample ") ~= nil, "an invented name: " .. s.name)
    end
    W.ShowItem(2318)
    W.SelectTab("skinned")
    assertEqual(W.ShownTab(), "skinned")
    assertEqual(#W.TableRows(), 2)
    local found = false
    for _, l in ipairs(IST.Lines(facts, IST.Options(), nil, IS.Me())) do
        if l.text:gsub("^|T[^|]*|t ", "") == NS.L["Skinned from"] then found = true end
    end
    assertTrue(found, "the tooltip block's Skinned from heading")
end)

-- TS-4: the Quests tab's other roles, too high; IS-9: every relation labeled, in the tab and the block.
test("test mode: the Quests tab and the block label every relation: starts, drop for, used in, reward (IS-9)", function()
    local NS = enabled()
    local W, IS, IST = NS.ItemSearchWindow, NS.ItemSearch, NS.ItemSearchTip
    NS.ToggleTestMode()
    local facts = IS.Get(2318)
    -- red under: RewardFrom {} or StartsQuest nil
    assertEqual(#facts.rewardFrom, 1, "a quest rewards it")
    assertTrue(facts.startsQuest ~= nil, "it starts a quest")
    local high = false
    for _, q in ipairs(facts.quests) do high = high or (q.minLevel or 0) >= 60 end
    assertTrue(high, "a quest too high for every character under the cap")
    W.ShowItem(2318)
    W.SelectTab("quests")
    assertEqual(W.ShownTab(), "quests")
    assertEqual(#W.TableRows(), #facts.quests + 2, "the used-in rows, the reward and the start")
    -- the block's Quests section (on by default) labels each line; rows 20 so none is capped
    local o = IST.Options()
    o.rows = 20
    local seen = {}
    for _, l in ipairs(IST.Lines(facts, o, nil, IS.Me())) do
        for _, label in ipairs({ "Starts quest:", "Used in quest:", "Reward from:", "Drop for quest:" }) do
            if l.text:find(label, 1, true) then seen[label] = (seen[label] or 0) + 1 end
        end
    end
    -- red under: the old Also section (off by default) hiding the reward and the start
    assertEqual(seen["Starts quest:"], 1, "Light Leather starts The Stitched Hide")
    assertEqual(seen["Used in quest:"], 2, "and is used in two")
    assertEqual(seen["Reward from:"], 1, "and is A Tanner's Thanks' reward")
    -- Tough Jerky: an objective a creature drops
    local jerky = false
    for _, l in ipairs(IST.Lines(IS.Get(117), o, nil, IS.Me())) do
        jerky = jerky or l.text:find("Drop for quest:", 1, true) ~= nil
    end
    assertTrue(jerky, "Tough Jerky drops for Rations for the Watch")
end)

-- TS-5: Mild Spices has a vendor only the other side can use, whichever side plays.
test("test mode: Mild Spices has a vendor only the other side can use", function()
    local NS = enabled()
    local IS = NS.ItemSearch
    NS.ToggleTestMode()
    local vendors = IS.Get(2678).vendors
    -- red under: every canned vendor AH
    for _, side in ipairs({ "A", "H" }) do
        local other = 0
        for _, v in ipairs(vendors) do
            assertTrue(v.name:find("^Sample ") ~= nil, "an invented name: " .. v.name)
            if IS.OtherSide(v, { faction = side }) then other = other + 1 end
        end
        assertEqual(other, 1, side .. ": one vendor is the other side's")
    end
    assertTrue(#vendors >= NS.Constants.ITEM_SEARCH.VERDICT.REBUY_VENDORS, "enough vendors for the easy-to-buy damper")
end)

-- TS-6: every drop and gathering kind the tabs filter on, and a node above a new character's skill.
test("test mode: the canned drops and nodes hold every kind the tabs filter on", function()
    local NS = enabled()
    local TABS = NS.ItemSearchTabs.DEF
    NS.ToggleTestMode()
    local drops, gathered, ranks, skill = {}, {}, {}, 0
    for _, f in pairs(cannedFacts(NS)) do
        for _, r in ipairs(f.drops) do
            drops[#drops + 1] = r
            if r.kind == "npc" and r.rank then ranks[r.rank] = true end
        end
        for _, r in ipairs(f.gathered) do
            gathered[#gathered + 1] = r
            skill = math.max(skill, r.skill or 0)
        end
    end
    local function drops1(rows, filter)
        for _, r in ipairs(rows) do if not filter.keep(r) then return true end end
        return false
    end
    -- red under: a set with no row of that kind
    for tab, rows in pairs({ drops = drops, gathered = gathered }) do
        for _, filter in ipairs(TABS[tab].filters) do
            if not filter.narrows then
                assertTrue(drops1(rows, filter), tab .. ": the " .. filter.key .. " filter drops a row")
            end
        end
    end
    for _, rank in ipairs({ 1, 2, 3, 4 }) do assertTrue(ranks[rank], "a creature of rank " .. rank) end
    assertTrue(skill > 100, "a node above a new character's skill: " .. skill)
end)

-- TS-7: the Matches list full and overflowing, in four qualities, with a long name.
test("test mode: the canned matches overflow the list and span four qualities", function()
    local NS = enabled()
    local W, TM = NS.ItemSearchWindow, NS.TestMode
    NS.ToggleTestMode()
    local rows = W.Matches().rows
    -- red under: four white items
    -- the list's rows above the verdict panel (FU-IS-PANE: 60% of the column) in the shortest window
    local f, SPL, PANEL = W.Frame(), NS.ItemSearchPaneSplit, NS.Constants.ITEM_SEARCH.PANEL
    f:SetSize(NS.Constants.ITEM_SEARCH.WINDOW.MIN_W, NS.Constants.ITEM_SEARCH.WINDOW.MIN_H)
    local rowH = NS.Rows.Metrics().height
    local list = SPL.Column(f) - NS.ItemSearchVerdictPanel.Height(f, rowH) - PANEL.GAP - NS.ItemSearchGrid.HEADER_H - 2
    assertTrue(#rows > math.floor(list / rowH), ("more matches than the list's rows: %d of %d"):format(#rows, math.floor(list / rowH)))
    local qualities, n, longest = {}, 0, 0
    for _, it in ipairs(TM.ITEMS) do
        if not qualities[it.quality] then qualities[it.quality], n = true, n + 1 end
        longest = math.max(longest, #it.name)
    end
    assertEqual(n, 4, "gray, white, green and blue")
    assertTrue(longest >= 30, "a long name: " .. longest)
end)

-- TS-9: the title bar's fallback marker when no strip can be built.
test("test mode: with no Widgets library the title carries the mode word", function()
    local NS = enabled()
    NS.Widgets.TestStrip = function() return nil end   -- core/WidgetsSetup.lua's stand-in
    NS.ToggleTestMode()
    local f = NS.ItemSearchWindow.Frame()
    assertTrue(f.strip == nil, "precondition: no strip")
    -- red under: the fallback at modules/ItemSearchWindow.lua's paint dropped
    assertEqual(f.title:GetText(), NS.L["%s - %s"]:format("Search Master", NS.L["Test mode"]))
end)

-- TS-13: what Reset all settings leaves test mode in. The reset re-arms the first-run skin picker,
-- whose preview is test mode: test mode stays on (or comes on) on the canned set while the picker
-- shows. From LibKa0s v1.130.0 (OptionsComposeMaster 2) the composed Test mode row declares
-- default = false, so the reset itself ends test mode first (options-ui-§15), and the picker's close
-- hands back that post-reset state: off, whatever the state before the reset.
test("test mode: Reset all settings previews it through the re-armed picker; the picker's close leaves it off", function()
    for _, wasOn in ipairs({ true, false }) do
        local NS = enabled()
        local W, TM = NS.ItemSearchWindow, NS.TestMode
        if wasOn then NS.ToggleTestMode() end
        NS.Helpers.RestoreAllDefaults()
        local label = wasOn and "on before the reset" or "off before the reset"
        assertFalse(NS.GetSetting("skin.pickerSeen"), label .. ": the picker is re-armed")
        -- red under: a reset that leaves test mode in another state than the picker's preview
        assertTrue(NS.IsTestMode(), label .. ": the picker's preview is test mode")
        assertEqual(W.ShownItem(), TM.FIRST, label .. ": the window on the canned set")
        NS.HideSkinPicker()
        -- red under: OptionsComposeMaster minor 1 (no default on the row, so the reset never ended it)
        assertFalse(NS.IsTestMode(), label .. ": the reset ended it, so the picker's close leaves it off")
        assertFalse(W.IsShown(), label .. ": and the window with it")
    end
end)

-- G-11 (LibKa0s v1.130.0, OptionsComposeMaster 2): the composed Test mode row declares default = false,
-- so Reset all settings' per-row walk (NS.ApplyDefault) ends test mode (options-ui-§15). The bound set
-- takes a value: set(false) while off does nothing and prints nothing.
test("test mode: Reset all settings ends test mode (the composed row's default, a value-taking set)", function()
    local NS, m = enabled()
    local row
    for _, r in ipairs(NS.Schema) do if r.path == "state.testMode" then row = r end end
    assertTrue(row ~= nil, "the composed Test mode row is registered")
    -- red under: OptionsComposeMaster minor 1 (no default, so ApplyDefault restores nothing)
    assertEqual(row.default, false, "the row declares default = false")
    assertTrue(row.sessionOnly == true, "and is session-only, so the reset-all walk reaches it")
    local before = #m.prints
    row.set(false)
    assertFalse(NS.IsTestMode(), "set(false) while off leaves it off")
    assertEqual(#m.prints, before, "and prints nothing")
    NS.ToggleTestMode()
    assertTrue(NS.IsTestMode() and NS.ItemSearchWindow.IsShown(), "precondition: on, the window up")
    NS.ApplyDefault(row)
    assertFalse(NS.IsTestMode(), "the reset's walk ended test mode")
    assertFalse(NS.ItemSearchWindow.IsShown(), "and took down the window test mode put up")
end)

-- RV-IS (LibKa0s#138, kit revision 75): test mode stages screenshots, so nothing it draws names the
-- player. Search Master's canned set has no player row, so there is nothing to swap for Sim.SampleYouAs;
-- this case keeps it that way. The guard answers a sentinel for the player's name and realm and
-- records every string the window, the sample tooltip and chat are told while test mode turns on.
test("test mode: never draws the player's real name or realm", function()
    local NS, m = enabled()
    T.assertNoRealName(m, function()
        assertEqual(m.UnitName("player"), T.REAL_NAME.name, "precondition: the guard answers the sentinel")
        assertTrue(NS.ToggleTestMode(), "on")
        assertTrue(NS.ItemSearchWindow.IsShown() and m.GameTooltip:IsShown(), "the window and the sample are up")
    end)
    NS.ToggleTestMode()
end)

-- ── the 2026-12-13 batch's features in the canned set (docs/test-sim/2026-12-14, TS-1 to TS-4) ──

-- A block line's text with its heading icon and the bullet's color escape taken off.
local function plainLine(s)
    return (s:gsub("^|T[^|]*|t ", ""):gsub("|cff%x%x%x%x%x%x·|r", "·"))
end

local function blockTexts(NS, itemID, o)
    local IST, IS = NS.ItemSearchTip, NS.ItemSearch
    local out = {}
    for _, l in ipairs(IST.Lines(IS.Get(itemID), o or IST.Options(), nil, IS.Me())) do out[#out + 1] = plainLine(l.text) end
    return out
end

local function indexOf(lines, text)
    for i, s in ipairs(lines) do if s == text then return i end end
    return nil
end

-- TS-1: IS-9's unknown-quest line. A canned quest item (class 12, bind type 4) the canned reader ties
-- to no quest, as ForeverDB ties Wanted Notice to none (IS-44).
test("test mode: a canned quest item tied to no quest reads Quest item (quest unknown) in the block and the Quests tab (IS-9)", function()
    local NS = enabled()
    local W, IS, TM, L = NS.ItemSearchWindow, NS.ItemSearch, NS.TestMode, NS.L
    local id = 221314
    local listed = false
    for _, it in ipairs(TM.ITEMS) do listed = listed or it.id == id end
    -- red under: no canned item of class 12 or bind type 4 with no quest
    assertTrue(listed, "Wanted Notice is a canned match")
    NS.ToggleTestMode()
    local facts = IS.Get(id)
    assertTrue(IS.IsQuestItem(facts.item), "the client's quest item")
    assertEqual(#facts.quests + #facts.rewardFrom, 0, "no quest uses or rewards it")
    assertTrue(facts.startsQuest == nil, "and it starts none")
    local b = blockTexts(NS, id)
    local at = indexOf(b, L["Quests"])
    assertTrue(at ~= nil, "the block's Quests heading: " .. table.concat(b, " / "))
    assertEqual(b[at + 2], "  · " .. L["Quest item (quest unknown)"])   -- under the heading's gap (FU-IS-HEADGAP)
    assertTrue(indexOf(b, L["Drops from"]) < at, "a section above Quests, as the live item has")
    W.ShowItem(id)
    W.SelectTab("quests")
    assertEqual(W.ShownTab(), "quests")
    local rows = W.TableRows()
    assertEqual(#rows, 1, "one row")
    assertTrue(rows[1]._row.unknown == true, "the unknown-quest row")
    assertEqual(rows[1]._tip.title, L["Quest item (quest unknown)"])
    assertEqual(TM.HELD[id], 1, "held, so the verdict panel shows")
    NS.ToggleTestMode()
end)

-- TS-2: IS-9's Hide completed quests on every relation line, and the window's Completed row. Tigerseye is
-- an objective of one quest you could pick up (a creature drops it, so the line reads Drop for quest) and
-- is the reward of one you turned in (canned states).
test("test mode: a completed Reward from line hides under Hide completed quests and shows with it off; the Quests tab reads Completed (IS-9)", function()
    local NS = enabled()
    local W, IST, L = NS.ItemSearchWindow, NS.ItemSearchTip, NS.L
    NS.ToggleTestMode()
    local function count(lines, label)
        local n, last = 0, nil
        for i, s in ipairs(lines) do if s:find(label, 1, true) then n, last = n + 1, i end end
        return n, last
    end
    local o = IST.Options()
    assertTrue(o.hideCompleted, "precondition: Hide completed quests is on by default")
    o.rows = 20
    local b = blockTexts(NS, 818, o)
    assertEqual((count(b, "Drop for quest:")), 1, "the quest you could pick up: " .. table.concat(b, " / "))
    -- red under: no canned quest in state done (the reward line would show)
    assertEqual((count(b, "Reward from:")), 0, "the completed reward is hidden")
    o.hideCompleted = false
    b = blockTexts(NS, 818, o)
    local used, usedAt = count(b, "Drop for quest:")
    local reward, rewardAt = count(b, "Reward from:")
    assertEqual(used + reward, 2, "with the setting off, both lines")
    assertTrue(rewardAt > usedAt, "the completed reward last")
    W.ShowItem(818)
    W.SelectTab("quests")
    local done = 0
    for _, row in ipairs(W.TableRows()) do
        if row._row.state == "done" then
            done = done + 1
            assertEqual(row._row.cells.status.text, L["Completed"], "the reward row's status")
        end
    end
    assertEqual(#W.TableRows(), 2, "the Quests tab lists both")
    assertEqual(done, 1, "one Completed row")
    NS.ToggleTestMode()
end)

-- TS-3: IS-7's six heading icons on one hover. Tigerseye ties to all six sections, so its block draws every
-- heading, each with its section's icon, and the window has all six tabs, each header with the same icon.
test("test mode: one canned item ties to all six sections: its block draws six headings, each with its icon (IS-7)", function()
    local NS = enabled()
    local W, IST, IS, C = NS.ItemSearchWindow, NS.ItemSearchTip, NS.ItemSearch, NS.Constants
    NS.ToggleTestMode()
    local o = IST.Options()
    o.hideCompleted = false
    local headings = {}
    for _, l in ipairs(IST.Lines(IS.Get(818), o, nil, IS.Me())) do
        if l.heading then headings[#headings + 1] = l.text end
    end
    -- red under: no canned item with all six sections (Tigerseye without Sold by and Skinned from)
    assertEqual(#headings, #IST.ORDER, "six headings: " .. table.concat(headings, " / "))
    for i, key in ipairs(IST.ORDER) do
        local icon = C.ITEM_SEARCH.HEAD_ICONS[key]
        assertEqual(headings[i]:sub(1, 2 + #icon), "|T" .. icon, key .. ": its shipped icon first: " .. headings[i])
    end
    W.ShowItem(818)
    local f = W.Frame()
    for _, key in ipairs(NS.ItemSearchTabs.ORDER) do
        assertTrue(f.tabs[key]:IsShown(), "the " .. key .. " tab")
    end
    for _, v in ipairs(IS.Get(818).vendors) do
        assertTrue(v.name:find("^Sample ") ~= nil, "an invented vendor: " .. v.name)
    end
    NS.ToggleTestMode()
end)

-- TS-4: IS-9's precedence, one line per quest. Tough Jerky drops for Rations for the Watch and is also its
-- reward; the block and the Quests tab name the quest once, as Drop for quest (the relation first in
-- IS.RELATIONS), never a second Reward from line.
test("test mode: Tough Jerky drops for and is the reward of one quest: one line, Drop for quest (IS-9)", function()
    local NS = enabled()
    local W, IST, IS = NS.ItemSearchWindow, NS.ItemSearchTip, NS.ItemSearch
    NS.ToggleTestMode()
    local facts = IS.Get(117)
    local rewarded = false
    for _, q in ipairs(facts.rewardFrom) do rewarded = rewarded or q.id == 990206 end
    -- red under: no canned item tied to one quest twice
    assertTrue(rewarded, "Rations for the Watch rewards it too")
    local o = IST.Options()
    o.rows = 20
    local named = {}
    for _, s in ipairs(blockTexts(NS, 117, o)) do
        if s:find("Rations for the Watch", 1, true) then named[#named + 1] = s end
    end
    assertEqual(#named, 1, "one line: " .. table.concat(named, " / "))
    assertTrue(named[1]:find("Drop for quest:", 1, true) ~= nil, named[1])
    W.ShowItem(117)
    W.SelectTab("quests")
    local rows = W.TableRows()
    assertEqual(#rows, 1, "one row in the Quests tab")
    assertEqual(rows[1]._row.role, "drop")
    NS.ToggleTestMode()
end)
