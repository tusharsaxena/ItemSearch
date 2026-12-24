-- tests/test_npc_search_common.lua — a creature's common turn-in quests (ItemSearch#15, the owner's live
-- rule of 2026-12-24). A quest reaches a creature that is not its giver, ender or kill target only
-- through the drops it wants, and when every one of those is a trade good many creatures drop (the
-- cloth donations' Runecloth, some 785 creatures with ForeverDB_Full) the creature tooltip's Quests
-- listed a dozen turn-ins that say nothing about the creature. The rule: every relation `drop`, every
-- linking item not a quest item and dropped by C.ITEM_SEARCH.COMMON_DROPPERS or more creatures
-- (ForeverDB.ItemSourceCounts' `creatures`). Every name and id here is invented over the kit fake
-- (tests/_kit/mock_foreverdb.lua); no ForeverDB row is copied.

local T = _G.IS_TEST
local test, assertEqual, assertTrue, assertFalse, assertNil =
    T.test, T.assertEqual, T.assertTrue, T.assertFalse, T.assertNil

local FDB = dofile("tests/_kit/mock_foreverdb.lua")
local TDP = dofile("tests/mock_tooltip_data.lua")

local function model() return T.newAddon().NPCSearch end

local function ids(rows)
    local out = {}
    for i, r in ipairs(rows) do out[i] = tostring(r.id) end
    table.sort(out)
    return table.concat(out, ",")
end

local function q(id, relation, items, extra)
    local row = { id = id, title = "Quest " .. id, level = 10, minLevel = 5, relation = relation, items = items or {},
        flags = {} }
    for k, v in pairs(extra or {}) do row[k] = v end
    return row
end

-- Invented counts: 7 a trade good 120 creatures drop, 8 one at 99, 9 a quest item 150 drop, 6 one 11 drop.
local COUNTS = { [7] = 120, [8] = 99, [9] = 150, [6] = 11 }
local function counter(asked)
    return function(id)
        if asked then asked[#asked + 1] = id end
        return COUNTS[id]
    end
end
local NAMES = { creature = "Bootlegger", items = {}, classes = { [7] = 7, [8] = 7, [9] = 12, [6] = 15 } }

-- ── the rule ────────────────────────────────────────────────────────────────────────────────

test("npc common: the threshold is 100 creatures (IS15-1)", function()
    local NS = T.newAddon()
    assertEqual(NS.Constants.ITEM_SEARCH.COMMON_DROPPERS, 100)
end)

test("npc common: a drop-only quest whose items 100 or more creatures drop is left out; the rest kept (IS15-1)", function()
    local NPC = model()
    local me = { level = 10, dropCount = counter() }
    local rows = NPC.LiveQuests({
        q(1, "drop", { { id = 7 } }),                    -- the trade good alone: common
        q(2, "drop", { { id = 8 } }),                    -- 99 creatures: kept
        q(3, "drop", { { id = 9 } }),                    -- a quest item, however widely it drops: kept
        q(4, "drop", { { id = 7 }, { id = 6 } }),        -- one item of its own: kept
        q(5, "gives"), q(5, "drop", { { id = 7 } }),     -- the creature gives it: kept
        q(10, "drop", { { id = 99 } }),                  -- a count nobody knows: kept
        q(11, "drop", {}),                               -- no linking item: kept
    }, me, NAMES)
    -- red under: no rule (1 listed), or a rule that ignores the giver, the class or the floor
    assertEqual(ids(rows), "10,11,2,3,4,5")
    -- the class comes from the creature's own drop rows; without them the count alone decides
    rows = NPC.LiveQuests({ q(3, "drop", { { id = 9 } }) }, me, nil)
    assertEqual(#rows, 0, "no class known: 150 creatures make it common")
end)

test("npc common: a quest in your log always shows; the rule off or no counts hides nothing (IS15-1)", function()
    local NPC = model()
    local state = { [1] = "log", [2] = "ready" }
    local me = { level = 10, dropCount = counter(), questState = function(id) return state[id] or "todo" end }
    local list = { q(1, "drop", { { id = 7 } }), q(2, "drop", { { id = 7 } }), q(3, "drop", { { id = 7 } }) }
    local rows, hidden, aside = NPC.LiveQuests(list, me, NAMES)
    -- red under: an in-log or ready quest hidden as a common turn-in
    assertEqual(ids(rows), "1,2"); assertEqual(hidden, 0, "the excluded count is the other rule's")
    assertEqual(ids(aside), "3", "the left-out common turn-ins come back aside")
    me.hideCommon = false
    assertEqual(#NPC.LiveQuests(list, me, NAMES), 3, "the switch off")
    me.hideCommon, me.dropCount = nil, nil
    assertEqual(#NPC.LiveQuests(list, me, NAMES), 3, "no counts to judge by (test mode's reader)")
end)

test("npc common: the window keeps them, marked, and a grouped repeatable is common only when every one is (IS15-1)", function()
    local NPC = model()
    local state = { [22] = "log" }
    local me = { level = 10, dropCount = counter(), keepCommon = true,
        questState = function(id) return state[id] or "todo" end }
    local function donate(id) return q(id, "drop", { { id = 7 } }, { title = "A Donation", flags = { repeatable = true } }) end
    local rows, _, aside = NPC.LiveQuests({ donate(21), donate(22), q(1, "drop", { { id = 7 } }), q(2, "drop", { { id = 8 } }) }, me, NAMES)
    local byId = {}
    for _, r in ipairs(rows) do byId[r.id] = r end
    assertEqual(#rows, 3); assertEqual(#aside, 0, "kept rows are not aside")
    assertTrue(byId[1].common); assertFalse(byId[2].common)
    -- red under: the group taking its first member's mark while another member is in your log
    assertTrue(byId[21].grouped); assertFalse(byId[21].common, "one of them in your log")
    state[22] = nil
    rows = NPC.LiveQuests({ donate(21), donate(22) }, me, NAMES)
    assertTrue(rows[1].grouped); assertTrue(rows[1].common)
    me.keepCommon = nil
    rows, _, aside = NPC.LiveQuests({ donate(21), donate(22) }, me, NAMES)
    assertEqual(#rows, 0); assertEqual(#aside, 2, "each left-out repeatable aside")
end)

test("npc common: the precedence: in your log, then Never hide, then Always hide, then the rule (IS15-2)", function()
    local NPC = model()
    local state = { [4] = "log" }
    local me = { level = 10, dropCount = counter(), questState = function(id) return state[id] or "todo" end,
        questShow = { [1] = true, [3] = true }, questHide = { [2] = true, [3] = true, [4] = true } }
    local rows, _, aside = NPC.LiveQuests({
        q(1, "drop", { { id = 7 } }),   -- common, but on Never hide: listed
        q(2, "gives"),                  -- not common, but on Always hide: left out
        q(3, "kill"),                   -- on both lists: Never hide wins
        q(4, "drop", { { id = 7 } }),   -- on Always hide and common, but in your log: listed
        q(5, "drop", { { id = 7 } }),   -- the rule alone
    }, me, NAMES)
    -- red under: a list ignored, Always hide over Never hide, or an in-log quest hidden by a list
    assertEqual(ids(rows), "1,3,4"); assertEqual(ids(aside), "2,5")
    me.hideCommon = false
    rows = NPC.LiveQuests({ q(2, "gives"), q(5, "drop", { { id = 7 } }) }, me, NAMES)
    assertEqual(ids(rows), "5", "the switch off: the rule off, Always hide still hides")
    me.keepCommon = true
    rows = NPC.LiveQuests({ q(2, "gives"), q(5, "drop", { { id = 7 } }) }, me, NAMES)
    assertEqual(rows[2].id, 5); assertFalse(rows[2].common)
    assertEqual(rows[1].id, 2); assertTrue(rows[1].common); assertEqual(rows[1].commonWhy, "always")
end)

test("npc common: the counts are read once per item while a hover judges its quests (IS15-1)", function()
    local NPC = model()
    local asked = {}
    local me = { level = 10, dropCount = counter(asked) }
    NPC.LiveQuests({ q(1, "kill"), q(2, "gives"), q(3, "drop", { { id = 9 } }), q(4, "drop", { { id = 6 } }) }, me, NAMES)
    -- red under: a count read for a quest the creature gives or is killed for, or for a quest item
    assertEqual(table.concat(asked, ","), "6")
end)

-- ── the creature, live ──────────────────────────────────────────────────────────────────────

-- The bootlegger: drops Invented Cloth at 30% (a trade good 120 creatures drop), Invented Page at 5% (a
-- quest item 150 creatures drop) and Invented Parts at 40% (11 creatures drop them). Two cloth donations
-- reach it through the cloth alone; the page quest, the parts quest and one it gives (which wants cloth too)
-- stay.
local BOOT, CLOTH, PAGE, PARTS = 990970, 9820001, 9820002, 9820003
local DONATE_A, DONATE_B, PAGES, PARTS_Q, GIVEN = 990971, 990972, 990973, 990974, 990975
local OTHERS = 9830000

local function bootData()
    local D = FDB.fixture()
    D.npc[BOOT] = { "Fixture Bootlegger", nil, 55, 56, 0 }
    D.item[CLOTH] = { "Invented Cloth", 1, 0, 50, 7, 5, 0, 9990001 }
    D.item[PAGE] = { "Invented Page", 1, 0, 40, 12, 0, 0, 9990002 }
    D.item[PARTS] = { "Invented Parts", 1, 0, 50, 15, 0, 0, 9990003 }
    local function droppers(row, n, chance)
        row[#row + 1], row[#row + 2] = BOOT, chance
        for i = 1, n - 1 do row[#row + 1], row[#row + 2] = OTHERS + i, 100 end
        return row
    end
    D.drop[CLOTH] = droppers({}, 120, 3000)
    D.drop[PAGE] = droppers({}, 150, 500)
    D.drop[PARTS] = droppers({}, 11, 4000)
    D.iprice[CLOTH] = { 0, 40 }
    D.quest[DONATE_A] = { "Invented Donation", 50, 50 }
    D.quest[DONATE_B] = { "Invented Further Donation", 55, 55 }
    D.quest[PAGES] = { "Invented Pages", 40, 35 }
    D.quest[PARTS_Q] = { "Invented Parts Run", 55, 50 }
    D.quest[GIVEN] = { "Invented Smuggler's Errand", 55, 50 }
    for _, id in ipairs({ DONATE_A, DONATE_B, GIVEN }) do
        D.qx[id] = { nil, nil, nil, nil, nil, nil, nil, nil, nil, { CLOTH } }
    end
    D.qx[PAGES] = { nil, nil, nil, nil, nil, nil, nil, nil, nil, { PAGE } }
    D.qx[PARTS_Q] = { nil, nil, nil, nil, nil, nil, nil, nil, nil, { PARTS } }
    D.qg[GIVEN] = { "c" .. BOOT }
    return D
end

local function enabled()
    local tdp
    local NS, _, m = T.enableAddon{ mock = function(mm)
        FDB.install(mm, { preset = "present", data = bootData() })
        tdp = TDP.install(mm, { fonts = true })
        mm.GetCoinTextureString = function(copper) return ("%dc"):format(copper) end
    end }
    NS.db.char = NS.db.char or {}
    NS.db.profile.tooltip.badge = false
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    NS.ForeverDB.Available()   -- ForeverDB loaded (the scheduler loads it; a lookup loads in the harness)
    assertTrue(NS.NPCSearch.Prepare(), "the indexes build")
    m.__now = (m.__now or 0) + 1   -- a later frame: the load's frame is over
    m.__fireTimers()
    return NS, m, tdp
end

local function hoverText(tdp)
    local tip = tdp.tooltip("GameTooltip")
    tdp.hide(tip)
    tdp.showUnit(tip, ("Creature-0-1234-0-12-%d-0000ABCDEF"):format(BOOT))
    return table.concat(tdp.texts(tip), "\n")
end

-- ItemSourceCounts counted per item (the memo's evidence).
local function spyCounts(NS)
    local calls = {}
    local real = NS.ForeverDB.ItemSourceCounts
    NS.ForeverDB.ItemSourceCounts = function(id)
        calls[#calls + 1] = id
        return real(id)
    end
    return calls
end

test("npc common: the bootlegger's cloth donations are left out by default; its other quests stay (IS15-1)", function()
    local NS = enabled()
    local f = NS.NPCSearch.Get(BOOT, { badge = false })
    local got = {}
    for _, r in ipairs(f.quests) do got[#got + 1] = r.id end
    table.sort(got)
    -- red under: the donations listed (no rule), or the given quest or the page quest hidden with them
    assertEqual(table.concat(got, ","), table.concat({ PAGES, PARTS_Q, GIVEN }, ","))
    assertEqual(f.commonHidden, 2)
end)

test("npc common: hidden quests change no drop: Top drops' quest marks, order and Worth per kill (IS15-1)", function()
    local NS = enabled()
    local NPC = NS.NPCSearch
    local static = NPC.Static(BOOT)
    local function cloth(f)
        for _, d in ipairs(f.drops) do if d.id == CLOTH then return d end end
    end
    local on = NPC.Live(static, { level = 55, dropCount = function(id) return id == CLOTH and 120 or 1 end, order = "quests" })
    local off = NPC.Live(static, { level = 55, order = "quests" })
    assertEqual(on.commonHidden, 2); assertEqual(off.commonHidden, 0)
    -- red under: the cloth's quests narrowed to the ones still listed
    assertEqual(#cloth(on).questIDs, #cloth(off).questIDs); assertEqual(#cloth(on).questIDs, 3)
    assertTrue(cloth(on).questDrop)
    assertEqual(ids(on.drops), ids(off.drops))
    for i, d in ipairs(off.drops) do assertEqual(on.drops[i].id, d.id, "the quests-first order, row " .. i) end
    assertEqual(on.worth.total, off.worth.total)
end)

test("npc common: the counts are memoized for the session and read again once ForeverDB_Full is in (IS15-1)", function()
    local NS = enabled()
    local NPC = NS.NPCSearch
    local calls = spyCounts(NS)
    NPC.Get(BOOT, { badge = false })
    local first = #calls
    assertTrue(first >= 1, "the cloth's count read")
    NS.ItemSearch.Invalidate()   -- a recipe learned: the static facts again, the counts kept
    NPC.Get(BOOT, { badge = false })
    -- red under: a count read on every hover
    assertEqual(#calls, first, "no count read again")
    local fullIn = NS.ItemSearch.FullIn
    NS.ItemSearch.FullIn = function() return true end
    NPC.Get(BOOT, { badge = false })
    -- red under: base counts kept after Full landed (Full's are larger: Runecloth 279 -> 785)
    assertEqual(#calls, first * 2, "Full in: read again")
    NS.ItemSearch.FullIn = fullIn
end)

-- ── the settings (IS15-2) ───────────────────────────────────────────────────────────────────

test("npc common: the switch and the two lists: rows under Contents > Quests, on by default, empty lists (IS15-2)", function()
    local NS = enabled()
    local G = NS.GetSetting
    assertTrue(G("creatures.hideCommon")); assertEqual(#G("creatures.questHide"), 0); assertEqual(#G("creatures.questShow"), 0)
    for _, path in ipairs({ "creatures.hideCommon", "creatures.questHide", "creatures.questShow" }) do
        local row = NS.FindSchemaRow(path)
        assertTrue(row ~= nil, path .. " is a schema row")
        assertEqual(row.group, "Contents"); assertEqual(row.subgroup, "Quests")
    end
    -- red under: a list that takes anything (the CLI could store junk the model reads as ids)
    assertFalse((NS.SetByPath("creatures.questHide", { "x" })))
    assertFalse((NS.SetByPath("creatures.questHide", { DONATE_A, DONATE_A })))
    assertFalse((NS.SetByPath("creatures.questHide", { 1.5 })))
    assertTrue((NS.SetByPath("creatures.questHide", { DONATE_A })))
    assertTrue((NS.SetByPath("creatures.questHide", {})))
end)

test("npc common: the creature tooltip follows the switch and the lists, its kept lines rebuilt (IS15-2)", function()
    local NS, _, tdp = enabled()
    NS.db.profile.tooltip.rows = 10
    local text = hoverText(tdp)
    assertTrue(text:find("Invented Pages", 1, true) ~= nil, text)
    -- red under: the donations on the tooltip, or a count line for them (the owner's option A says nothing)
    assertNil(text:find("Invented Donation", 1, true), text)
    assertNil(text:find("hidden", 1, true), "no line about hidden quests")
    NS.SetByPath("creatures.hideCommon", false)
    text = hoverText(tdp)
    assertTrue(text:find("Invented Donation", 1, true) ~= nil, "the switch off: the kept lines rebuilt")
    NS.SetByPath("creatures.hideCommon", true)
    NS.SetByPath("creatures.questShow", { DONATE_A })
    text = hoverText(tdp)
    assertTrue(text:find("Invented Donation", 1, true) ~= nil, "Never hide lists it")
    assertNil(text:find("Invented Further Donation", 1, true))
    NS.SetByPath("creatures.questHide", { PAGES })
    text = hoverText(tdp)
    assertNil(text:find("Invented Pages", 1, true), "Always hide leaves it out")
end)

test("npc common: the lists' writers keep a quest on one list only and write a new list each time (IS15-2)", function()
    local NS = enabled()
    local CP = NS.addon.Settings.CreaturePage
    local before = NS.GetSetting("creatures.questHide")
    assertTrue(CP.AddQuest("questHide", DONATE_A))
    local after = NS.GetSetting("creatures.questHide")
    assertTrue(after ~= before, "a new table (the lines cache compares it by identity)")
    assertEqual(table.concat(after, ","), tostring(DONATE_A))
    -- red under: a quest on both lists
    local ok, why = CP.AddQuest("questShow", DONATE_A)
    assertFalse(ok); assertTrue(type(why) == "string" and why:find("Always hide", 1, true) ~= nil, tostring(why))
    assertFalse((CP.AddQuest("questHide", DONATE_A)), "already there")
    assertTrue(CP.RemoveQuest("questHide", DONATE_A))
    assertEqual(#NS.GetSetting("creatures.questHide"), 0)
    assertTrue(CP.AddQuest("questShow", DONATE_A))
    local entries = CP.Entries("questShow")
    assertEqual(#entries, 1); assertEqual(entries[1].id, DONATE_A)
    -- the quest's name from ForeverDB, read only once it is loaded
    local name = CP.QUEST_KIND.info(DONATE_A)
    assertEqual(name, "Invented Donation")
end)

test("npc common: the page draws both lists under Quests (IS15-2)", function()
    local NS = enabled()
    local ctx = NS.Helpers.__panelFor("creatures")
    ctx.panel.__isTree = true
    ctx.panel:Show()
    ctx.panel:__fire("OnShow")
    ctx.activeTab = "Contents"
    NS.Helpers.RefreshPanel(ctx, true)
    NS.SetByPath("creatures.questHide", { DONATE_A })
    NS.Helpers.RefreshPanel(ctx, true)
    local heads, boxes, texts = {}, {}, {}
    local function walk(w)
        if type(w) ~= "table" then return end
        if w.type == "Heading" then heads[#heads + 1] = w.text end
        if w.type == "CheckBox" and w.labelText then boxes[w.labelText] = true end
        if type(w.text) == "string" then texts[#texts + 1] = w.text end
        if type(w.labelText) == "string" then texts[#texts + 1] = w.labelText end
        for _, c in ipairs(w.children or {}) do walk(c) end
    end
    walk(NS.Helpers.EnsureScroll(ctx))
    local all = table.concat(texts, "\n")
    assertTrue(boxes["Hide common turn-in quests"], "the switch")
    -- red under: no lists drawn (the rows are skipRender maps)
    assertTrue(all:find("Always hide these quests", 1, true) ~= nil, all)
    assertTrue(all:find("Never hide these quests", 1, true) ~= nil, all)
    assertTrue(all:find("Invented Donation", 1, true) ~= nil, "the entry named")
end)

-- ── the window's Quests tab (IS15-3) ────────────────────────────────────────────────────────

local function marked(facts)
    local out = {}
    for _, r in ipairs(facts.quests) do if r.common then out[#out + 1] = r.id end end
    table.sort(out)
    return table.concat(out, ",")
end

test("npc common: the window keeps every quest and marks the ones the tooltip leaves out, as the settings say (IS15-3)", function()
    local NS = enabled()
    local NP = NS.NPCSearchPane
    local f = NP.CreatureFacts(BOOT)
    assertEqual(#f.quests, 5, "every quest kept")
    -- red under: the window hiding them outright, or marking none
    assertEqual(marked(f), table.concat({ DONATE_A, DONATE_B }, ","))
    NS.SetByPath("creatures.questShow", { DONATE_B })
    NS.SetByPath("creatures.questHide", { PAGES })
    assertEqual(marked(NP.CreatureFacts(BOOT)), table.concat({ DONATE_A, PAGES }, ","), "the lists' precedence")
    NS.SetByPath("creatures.hideCommon", false)
    assertEqual(marked(NP.CreatureFacts(BOOT)), tostring(PAGES), "the switch off: Always hide alone")
end)

test("npc common: the Quests tab's filter hides the marked rows until it is ticked, and a row says why (IS15-3)", function()
    local NS = enabled()
    local NP, NC, TABS = NS.NPCSearchPane, NS.NPCSearchCells, NS.ItemSearchTabs
    local f = NP.CreatureFacts(BOOT)
    local rows = NC.Creature(f, { level = 55 }, {}).npcQuests
    assertEqual(#rows, 5)
    local st = TABS.DefaultState("npcQuests")
    -- red under: no filter, so the common turn-ins listed with the rest by default
    assertEqual(#TABS.View("npcQuests", rows, st), 3, "the filter off leaves them out")
    assertTrue(TABS.Narrowed("npcQuests", st), "the funnel filled")
    st.filters.common = true
    st.filters.other = true
    assertEqual(#TABS.View("npcQuests", rows, st), 5, "ticked, they show")
    local tip
    for _, r in ipairs(rows) do if r.id == DONATE_A then tip = r.tip end end
    local said = {}
    for _, row in ipairs(tip.rows) do said[#said + 1] = tostring(row[1]) .. "=" .. tostring(row[2]) end
    assertTrue(table.concat(said, ";"):find("Creature tooltip=Hidden: a common turn-in", 1, true) ~= nil,
        table.concat(said, ";"))
    local W = NS.ItemSearchWindow
    assertTrue(W.ShowCreature(BOOT))
    NP.SetFilter("npcQuests", "common", true)
    assertTrue(NP.ViewState("npcQuests").filters.common)
    W.Close()
end)
