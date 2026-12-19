-- tests/test_npc_search_world.lua — a creature's world drops hidden by default (ItemSearch#13). ForeverDB
-- lists every recipe, ore and gem of a level band under 0.1% for each creature of it, and every world
-- epic and set green with no chance at all, so a creature's Drops tab buried its dozen own drops under
-- some 500 others, and building their rows and badges was most of the window's open. A drop is the
-- creature's own when its chance is known and at least C.ITEM_SEARCH.DROP_FLOOR (0.1%), or a quest
-- wants it whatever its chance; every other drop is a world drop, hidden until the Drops tab's filter
-- (or creatures.worldDrops) shows it, in the window and on the creature tooltip alike. Every name and
-- id here is invented over the kit fake (tests/_kit/mock_foreverdb.lua); no ForeverDB row is copied.

local T = _G.IS_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

-- ── the rule ────────────────────────────────────────────────────────────────────────────────

test("npc world: the split: a known chance at the 0.1% floor or more, or a quest drop at any chance, is the creature's own", function()
    local NS = T.newAddon()
    local NPC = NS.NPCSearch
    assertEqual(NS.Constants.ITEM_SEARCH.DROP_FLOOR, 0.001, "the floor is 0.1%")
    -- red under: no rule at all, or the floor itself hidden
    assertFalse(NPC.IsWorldDrop({ id = 1, chance = 0.001, quests = {} }), "exactly the floor shows")
    assertFalse(NPC.IsWorldDrop({ id = 1, chance = 10 / 10000, quests = {} }), "ForeverDB's 10 per 10000 is the floor")
    assertFalse(NPC.IsWorldDrop({ id = 1, chance = 0.5, quests = {} }))
    assertTrue(NPC.IsWorldDrop({ id = 1, chance = 9 / 10000, quests = {} }), "under the floor")
    assertTrue(NPC.IsWorldDrop({ id = 1, chance = nil, quests = {} }), "an unknown chance")
    assertTrue(NPC.IsWorldDrop({ id = 1, quests = nil }), "no chance and no quest rows")
    assertFalse(NPC.IsWorldDrop({ id = 1, chance = 0.0001, quests = { 7 } }), "a quest drop under the floor")
    assertFalse(NPC.IsWorldDrop({ id = 1, chance = nil, quests = { 7 } }), "a quest drop with no chance")
end)

test("npc world: LiveDrops leaves the world drops out on ask, counts them, and works out no badge for one", function()
    local NPC = T.newAddon().NPCSearch
    local drops = {
        { id = 1, chance = 0.5, quests = {} }, { id = 2, chance = nil, quests = {} },
        { id = 3, chance = 0.0005, quests = {} }, { id = 4, chance = 0.0002, quests = { 7 } },
        { id = 5, chance = 0.001, quests = {} },
    }
    local asked = {}
    local me = { worldDrops = false, badge = function(id) asked[#asked + 1] = id; return { verdict = "keep" } end }
    local rows, hidden = NPC.LiveDrops(drops, { { id = 7 } }, me)
    local ids = {}
    for i, r in ipairs(rows) do ids[i] = r.id end
    -- red under: every drop listed and badged
    assertEqual(table.concat(ids, ","), "1,5,4"); assertEqual(hidden, 2)
    table.sort(asked)
    assertEqual(table.concat(asked, ","), "1,4,5", "badges for the shown rows only")
    rows, hidden = NPC.LiveDrops(drops, {}, { worldDrops = true })
    assertEqual(#rows, 5); assertEqual(hidden, 0)
    local marked = 0
    for _, r in ipairs(rows) do if r.worldDrop then marked = marked + 1 end end
    assertEqual(marked, 2, "a shown world drop is marked")
    assertEqual(#NPC.LiveDrops(drops, {}, {}), 5, "a caller that does not ask keeps every drop")
end)

test("npc world: Live counts the hidden ones; Worth per kill stays over every drop; Still need lists own drops only", function()
    local NPC = T.newAddon().NPCSearch
    local static = { id = 9, quests = {}, vendor = {}, skins = {}, worth = { drops = 77, money = 3, total = 80 },
        drops = { { id = 1, chance = 0.5, classID = 9, quests = {} }, { id = 2, chance = nil, classID = 9, quests = {} },
            { id = 3, chance = 0.0004, classID = 9, quests = {} } } }
    local me = { worldDrops = false, rows = 0, collect = function() return true end }
    local f = NPC.Live(static, me)
    assertEqual(#f.drops, 1); assertEqual(f.worldHidden, 2); assertFalse(f.worldShown)
    assertEqual(f.worth.total, 80, "the worth is the static facts', over every drop")
    -- red under: a world recipe listed under Still need
    assertEqual(#f.stillNeed, 1); assertEqual(f.stillNeed[1].id, 1)
    me.worldDrops = true
    f = NPC.Live(static, me)
    assertEqual(#f.drops, 3); assertEqual(f.worldHidden, 0); assertTrue(f.worldShown); assertEqual(#f.stillNeed, 3)
end)
