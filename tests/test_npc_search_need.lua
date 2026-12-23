-- tests/test_npc_search_need.lua — the creature tooltip's Still need (ItemSearch#16, the owner's rulings of
-- 2026-12-24). Still need lists what the player lacks among a creature's drops past the rows Top drops
-- shows: the verdict engine's collection part judges at most C.ITEM_SEARCH.STILL_NEED_SCAN candidates a
-- hover. The candidates are recipes, companion pets and mounts (IS16-1); a world-drop recipe (a world
-- drop many creatures drop) is left out unless creatures.stillNeedWorld is on (IS16-2); and an uncached
-- candidate it judged is asked of the client, once a session, its arrival refreshing the open tooltip
-- (IS16-3). Every name and id here is invented over the kit fake (tests/_kit/mock_foreverdb.lua); no
-- ForeverDB row is copied.

local T = _G.IS_TEST
local test, assertEqual = T.test, T.assertEqual

local function model() return T.newAddon().NPCSearch end

local function ids(rows)
    local out = {}
    for i, r in ipairs(rows) do out[i] = tostring(r.id) end
    return table.concat(out, ",")
end

local function drop(id, chance, classID, subclassID, extra)
    local row = { id = id, chance = chance, quality = 1, quests = {}, classID = classID, subclassID = subclassID }
    for k, v in pairs(extra or {}) do row[k] = v end
    return row
end

-- A collect read that answers true for every item and records what it was asked.
local function judge(asked)
    return function(id)
        asked[#asked + 1] = id
        return true
    end
end

-- ── the model ───────────────────────────────────────────────────────────────────────────────

test("npc need: the candidates are recipes, companion pets and mounts only (IS16-1)", function()
    local NPC = model()
    -- a trade good, a recipe, a lockbox (misc junk), a companion pet, a mount, an item of unknown class, a
    -- weapon and a misc "other"
    local drops = { drop(1, 0.9, 7), drop(2, 0.5, 9, 0), drop(3, 0.4, 15, 0), drop(4, 0.3, 15, 2),
        drop(5, 0.2, 15, 5), drop(6, 0.1, nil), drop(7, 0.05, 2, 7), drop(8, 0.04, 15, 4) }
    local asked = {}
    local need = NPC.StillNeed(drops, { rows = 1, collect = judge(asked) })
    -- red under: today's candidates (2,3,4,5,6,8: any misc item and an unknown class judged too)
    assertEqual(ids(need), "2,4,5")
    assertEqual(table.concat(asked, ","), "2,4,5", "nothing else is judged")
end)

test("npc need: lockboxes and junk no longer spend the scan's asks, so it reaches further (IS16-1)", function()
    local NPC = model()
    local drops = { drop(1, 0.9, 7) }
    for i = 1, 20 do drops[#drops + 1] = drop(100 + i, 0.5 - i / 100, 15, 0) end
    drops[#drops + 1] = drop(200, 0.1, 9, 2)
    drops[#drops + 1] = drop(201, 0.05, 15, 2)
    local asked = {}
    local need = NPC.StillNeed(drops, { rows = 1, stillNeedScan = 12, collect = judge(asked) })
    -- red under: the twenty lockboxes spending the twelve asks before the recipe and the pet
    assertEqual(ids(need), "200,201")
    assertEqual(#asked, 2)
end)

test("npc need: the world drops set aside keep only the candidates, after the creature's own (IS16-1)", function()
    local NPC = model()
    local static = { id = 9, quests = {}, vendor = {}, skins = {}, drops = {
        drop(1, 0.5, 9, 0), drop(2, nil, 15, 0), drop(3, 0.0004, 9, 0), drop(4, nil, 15, 5), drop(5, 0.0002, nil) } }
    local asked = {}
    local f = NPC.Live(static, { worldDrops = false, rows = 0, collect = judge(asked) })
    -- red under: the lockbox (2) and the unknown class (5) kept aside and judged
    assertEqual(ids(f.stillNeed), "1,3,4")
    assertEqual(table.concat(asked, ","), "1,3,4")
end)

test("npc need: at most the scan's asks, past the rows shown, in the drops' order (characterization)", function()
    local NPC = model()
    local drops = {}
    for i = 1, 30 do drops[i] = drop(i, 1 - i / 100, 9, 0) end
    local asked = {}
    local need = NPC.StillNeed(drops, { rows = 3, stillNeedScan = 12, collect = judge(asked) })
    assertEqual(#asked, 12)
    assertEqual(need[1].id, 4, "past the three rows shown")
    assertEqual(need[12].id, 15)
end)
