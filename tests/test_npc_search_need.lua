-- tests/test_npc_search_need.lua — the creature tooltip's Still need (ItemSearch#16, the owner's rulings of
-- 2026-12-24). Still need lists what the player lacks among a creature's drops past the rows Top drops
-- shows: the verdict engine's collection part judges at most C.ITEM_SEARCH.STILL_NEED_SCAN candidates a
-- hover. The candidates are recipes, companion pets and mounts (IS16-1); a world-drop recipe (a world
-- drop many creatures drop) is left out unless creatures.stillNeedWorld is on (IS16-2); and an uncached
-- candidate it judged is asked of the client, once a session, its arrival refreshing the open tooltip
-- (IS16-3). Every name and id here is invented over the kit fake (tests/_kit/mock_foreverdb.lua); no
-- ForeverDB row is copied.

local T = _G.IS_TEST
local test, assertEqual, assertTrue, assertFalse, assertNil =
    T.test, T.assertEqual, T.assertTrue, T.assertFalse, T.assertNil

local FDB = dofile("tests/_kit/mock_foreverdb.lua")
local TDP = dofile("tests/mock_tooltip_data.lua")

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

-- ── world-drop recipes (IS16-2) ────────────────────────────────────────────────────────────

-- Invented drop counts: 50 a pattern 25 creatures drop, 51 one 20 drop, 52 one 19 drop, 53 a pet 500 drop.
local COUNTS = { [50] = 25, [51] = 20, [52] = 19, [53] = 500, [54] = 600 }
local function counter(asked)
    return function(id)
        if asked then asked[#asked + 1] = id end
        return COUNTS[id]
    end
end

test("npc need: the world-drop threshold is 20 creatures (IS16-2)", function()
    local NS = T.newAddon()
    assertEqual(NS.Constants.ITEM_SEARCH.WORLD_DROPPERS, 20)
end)

test("npc need: a world-drop recipe is a world drop 20 or more creatures drop (IS16-2)", function()
    local NPC = model()
    local me = { dropCount = counter() }
    -- red under: no rule (NPC.WorldRecipe missing), or one that ignores the class, the chance or the count
    assertTrue(NPC.WorldRecipe(drop(50, 0.0002, 9, 0), me), "25 creatures, under the floor")
    assertTrue(NPC.WorldRecipe(drop(51, nil, 9, 0), me), "exactly 20, no chance")
    assertFalse(NPC.WorldRecipe(drop(52, 0.0002, 9, 0), me), "19 creatures: the creature's own find")
    assertFalse(NPC.WorldRecipe(drop(50, 0.001, 9, 0), me), "at the floor: not a world drop")
    assertFalse(NPC.WorldRecipe(drop(50, nil, 9, 0, { quests = { 7 } }), me), "a quest wants it")
    assertFalse(NPC.WorldRecipe(drop(53, nil, 15, 2), me), "a pet, however widely it drops")
    assertFalse(NPC.WorldRecipe(drop(99, nil, 9, 0), me), "a count nobody knows keeps it")
    assertFalse(NPC.WorldRecipe(drop(50, nil, 9, 0), {}), "no counts at all (test mode's reader)")
end)

test("npc need: world-drop recipes are left out by default, after the creature's own with the switch on (IS16-2)", function()
    local NPC = model()
    local static = { id = 9, quests = {}, vendor = {}, skins = {}, drops = {
        drop(1, 0.5, 9, 0), drop(50, 0.0004, 9, 0), drop(52, 0.0003, 9, 0), drop(53, 0.0002, 15, 2),
        drop(51, nil, 9, 0) } }
    local asked, counted = {}, {}
    local me = { worldDrops = false, rows = 0, collect = judge(asked), dropCount = counter(counted) }
    local f = NPC.Live(static, me)
    -- red under: the War Reaver's patterns listed (50 and 51, 25 and 20 creatures drop them)
    assertEqual(ids(f.stillNeed), "1,52,53")
    assertEqual(table.concat(asked, ","), "1,52,53", "a world-drop recipe left out spends no ask")
    table.sort(counted)
    assertEqual(table.concat(counted, ","), "50,51,52", "counts read for the world-drop recipes alone")
    me.stillNeedWorld = true
    asked = {}
    me.collect = judge(asked)
    assertEqual(ids(NPC.Live(static, me).stillNeed), "1,52,53,50,51", "the switch on: today's list, own finds first")
    me.worldDrops = true
    asked = {}
    me.collect = judge(asked)
    assertEqual(ids(NPC.Live(static, me).stillNeed), "1,52,53,50,51", "the same with the world drops shown")
    me.stillNeedWorld = nil
    assertEqual(ids(NPC.Live(static, me).stillNeed), "1,52,53", "shown or not, off leaves them out")
end)

test("npc need: the creature's own finds are judged before any world recipe, whatever the order (IS16-2)", function()
    local NPC = model()
    -- by quality a world pattern (54, epic) sorts before the creature's own pet past the shown rows
    local static = { id = 9, quests = {}, vendor = {}, skins = {}, drops = {
        drop(1, 0.5, 7, nil, { quality = 5 }), drop(54, 0.0002, 9, 0, { quality = 4 }), drop(2, 0.05, 15, 2, { quality = 1 }) } }
    local asked = {}
    local me = { worldDrops = true, order = "quality", rows = 1, stillNeedWorld = true, stillNeedScan = 1,
        collect = judge(asked), dropCount = counter() }
    local f = NPC.Live(static, me)
    -- red under: the one ask spent on the epic world pattern sorted first
    assertEqual(ids(f.stillNeed), "2")
    assertEqual(table.concat(asked, ","), "2")
end)

-- The needer: Invented Hide at 50% (a trade good), Invented Own Pattern at 20%, Invented
-- Rare Pattern at 0.05% (3 creatures drop it: the creature's own find), Invented Wide Pattern at 0.02%
-- (WIDE_DROPPERS creatures drop it: a world-drop recipe) and Invented Pup at 5% (a companion pet).
local NEEDER, HIDE, OWN, RARE, WIDE, PUP = 990980, 9860001, 9860002, 9860003, 9860004, 9860005
local DROPPERS, WIDE_DROPPERS = 9870000, 25

local function needData()
    local D = FDB.fixture()
    D.npc[NEEDER] = { "Fixture Needer", nil, 40, 41, 0 }
    local function item(id, name, class, sub) D.item[id] = { name, 2, 0, 40, class, sub, 0, 9990001 } end
    item(HIDE, "Invented Hide", 7, 0); item(OWN, "Invented Own Pattern", 9, 0)
    item(RARE, "Invented Rare Pattern", 9, 0); item(WIDE, "Invented Wide Pattern", 9, 0)
    item(PUP, "Invented Pup", 15, 2)
    local function droppers(n, chance)
        local row = { NEEDER, chance }
        for i = 1, n - 1 do row[#row + 1], row[#row + 2] = DROPPERS + i, 2 end
        return row
    end
    D.drop[HIDE] = droppers(1, 5000); D.drop[OWN] = droppers(1, 2000); D.drop[RARE] = droppers(3, 5)
    D.drop[WIDE] = droppers(WIDE_DROPPERS, 2); D.drop[PUP] = droppers(1, 500)
    return D
end

local NAMES = { [HIDE] = "Invented Hide", [OWN] = "Invented Own Pattern", [RARE] = "Invented Rare Pattern",
    [WIDE] = "Invented Wide Pattern", [PUP] = "Invented Pup" }

-- The addon enabled over the needer, ForeverDB loaded and the creature indexes built, every drop cached in
-- the client unless `opts.uncached` names it (loaded after that many load requests), the verdict engine's
-- collection judge answering "new" for every item it reads. `opts.setup(NS)` runs before the load.
local function enabled(opts)
    opts = opts or {}
    local tdp
    local NS, _, m = T.enableAddon{ mock = function(mm)
        FDB.install(mm, { preset = "present", data = needData() })
        tdp = TDP.install(mm, { fonts = true })
        mm.GetCoinTextureString = function(copper) return ("%dc"):format(copper) end
        for id, name in pairs(NAMES) do
            mm.addItem("item:" .. id, { name = name, quality = 2, ilvl = 40, classID = 15, subClassID = 0,
                loadsNeeded = opts.uncached and opts.uncached[id] or nil })
        end
        local info = mm.C_Item.GetItemInfo
        mm.C_Item.GetItemInfo = function(x)
            if type(x) == "number" then x = "item:" .. x end
            return info(x)
        end
        mm.C_Item.IsItemDataCachedByID = function(id)
            local d = mm.items["item:" .. id]
            return d ~= nil and (d.loadsNeeded or 0) == 0
        end
    end }
    NS.db.char = NS.db.char or {}
    NS.db.profile.tooltip.badge = false
    NS.db.profile.tooltip.rows = 5   -- Top drops shows the three own drops; Still need the world drops' finds
    if opts.setup then opts.setup(NS) end
    NS.ItemSearchVerdict.PeekJudge = function() return { collect = true, verdict = "newCollect" } end
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    NS.ForeverDB.Available()   -- ForeverDB loaded (the scheduler loads it; a lookup loads in the harness)
    assertTrue(NS.NPCSearch.Prepare(), "the indexes build")
    m.__now = (m.__now or 0) + 1   -- a later frame: the load's frame is over
    m.__fireTimers()
    return NS, m, tdp
end

local GUID = ("Creature-0-1234-0-12-%d-0000ABCDEF"):format(NEEDER)

local function hoverText(tdp, tip)
    tip = tip or tdp.tooltip("GameTooltip")
    tdp.hide(tip)
    tdp.showUnit(tip, GUID)
    return table.concat(tdp.texts(tip), "\n"), tip
end

local function has(text, name) return text:find(name, 1, true) ~= nil end

test("npc need: the creature tooltip leaves the world-drop recipe out until Include world-drop recipes is on (IS16-2)", function()
    local NS, _, tdp = enabled()
    assertFalse(NS.GetSetting("creatures.stillNeedWorld"), "off by default")
    local text = hoverText(tdp)
    assertTrue(has(text, "Invented Rare Pattern"), "3 creatures drop it: the creature's own find: " .. text)
    -- red under: the wide pattern listed whatever the switch
    assertNil(text:find("Invented Wide Pattern", 1, true), text)
    assertTrue(NS.SetByPath("creatures.stillNeedWorld", true))
    text = hoverText(tdp)
    -- red under: the held lines kept (the switch not in the lines cache's key)
    assertTrue(has(text, "Invented Wide Pattern"), "the switch on lists it, the lines rebuilt: " .. text)
    NS.SetByPath("creatures.stillNeedWorld", false)
    assertNil(hoverText(tdp):find("Invented Wide Pattern", 1, true), "off again")
end)
