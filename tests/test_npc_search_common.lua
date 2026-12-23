-- tests/test_npc_search_common.lua — a creature's common turn-in quests (ItemSearch#15, the owner's live
-- rule of 2026-12-24). A quest reaches a creature that is not its giver, ender or kill target only
-- through the drops it wants, and when every one of those is a trade good many creatures drop (the
-- cloth donations' Runecloth, some 785 creatures with ForeverDB_Full) the creature tooltip's Quests
-- listed a dozen turn-ins that say nothing about the creature. The rule: every relation `drop`, every
-- linking item not a quest item and dropped by C.ITEM_SEARCH.COMMON_DROPPERS or more creatures
-- (ForeverDB.ItemSourceCounts' `creatures`). Every name and id here is invented over the kit fake
-- (tests/_kit/mock_foreverdb.lua); no ForeverDB row is copied.

local T = _G.IS_TEST
local test, assertEqual, assertTrue, assertFalse =
    T.test, T.assertEqual, T.assertTrue, T.assertFalse

local FDB = dofile("tests/_kit/mock_foreverdb.lua")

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
    local NS, _, m = T.enableAddon{ mock = function(mm)
        FDB.install(mm, { preset = "present", data = bootData() })
    end }
    NS.db.char = NS.db.char or {}
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    NS.ForeverDB.Available()   -- ForeverDB loaded (the scheduler loads it; a lookup loads in the harness)
    assertTrue(NS.NPCSearch.Prepare(), "the indexes build")
    return NS, m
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
