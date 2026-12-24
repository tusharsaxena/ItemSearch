-- tests/test_npc_search_need.lua — the creature tooltip's Still need (ItemSearch#16, the owner's rulings of
-- 2026-12-24). Still need lists what the player lacks among a creature's drops past the rows Top drops
-- shows: the verdict engine's collection part judges at most C.ITEM_SEARCH.STILL_NEED_SCAN candidates a
-- hover. The candidates are recipes, companion pets, mounts (IS16-1) and toys (IS-TOY-2); a world-drop
-- recipe (a world drop many creatures drop) is left out unless creatures.stillNeedWorld is on (IS16-2);
-- and an uncached candidate it judged is asked of the client, once a session, its arrival refreshing the
-- open tooltip (IS16-3). Every name and id here is invented over the kit fake (tests/_kit/mock_foreverdb.lua); no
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

test("npc need: by class the candidates are recipes, companion pets and mounts only (IS16-1)", function()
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

-- ── toys (IS-TOY-2, the owner's rulings of 2026-12-24) ─────────────────────────────────────

-- A hand reader over invented drops: `toys` the ids its IsToy names (nil: a reader with no IsToy, as test
-- mode's and an older payload's), `asked` the ids IsToy was asked.
local function toyReader(rows, classes, toys, asked)
    local db = {
        DropsOf = function() return rows, "base" end,
        Item = function(id)
            local c = classes[id]
            return c and { classID = c[1], subclassID = c[2] } or nil
        end,
    }
    if toys then
        db.IsToy = function(id)
            if asked then asked[#asked + 1] = id end
            return toys[id] == true
        end
    end
    return db
end

test("npc need: a drop ForeverDB names a toy is marked a toy in the static facts, through the reader (IS-TOY-2)", function()
    local NPC = model()
    local rows = { { id = 61, chance = 0.2 }, { id = 62, chance = 0.1 }, { id = 63, chance = 0.05 },
        { id = 64, chance = 0.04 }, { id = 65, chance = 0.03 }, { id = 66, chance = 0.02 } }
    -- misc junk, misc other, a trade good, armor (a toy's class too), a recipe and a companion pet
    local classes = { [61] = { 15, 0 }, [62] = { 15, 4 }, [63] = { 7, 0 }, [64] = { 4, 0 }, [65] = { 9, 0 },
        [66] = { 15, 2 } }
    local asked = {}
    local toys = { [61] = true, [62] = true, [64] = true }
    local s = NPC.StaticFacts(9, { fdb = "loaded", db = toyReader(rows, classes, toys, asked) })
    local toy = {}
    for _, d in ipairs(s.drops) do toy[d.id] = d.toy end
    -- red under: no toy mark at all (Still need could not tell a toy from a lockbox)
    assertTrue(toy[61] == true, "a misc junk toy")
    assertTrue(toy[62] == true, "a misc other toy")
    assertTrue(toy[64] == true, "an armor toy")
    assertFalse(toy[63] == true, "a trade good is no toy")
    table.sort(asked)
    -- a recipe, pet or mount is a candidate already, so it costs no ask (perf: the 200 pets' hover)
    assertEqual(table.concat(asked, ","), "61,62,63,64", "each other drop asked once, at the static build")
    -- a reader without IsToy (test mode's, an older payload) answers no toy, and nothing raises
    s = NPC.StaticFacts(9, { fdb = "loaded", db = toyReader(rows, classes, nil) })
    for _, d in ipairs(s.drops) do assertFalse(d.toy == true, "no IsToy: no toy") end
end)

test("npc need: a toy is a candidate the verdict engine judges; an owned one is not listed (IS-TOY-2)", function()
    local NPC = model()
    -- a lockbox, a toy filed as misc junk, a toy filed as misc other, a trade good
    local drops = { drop(1, 0.9, 7), drop(2, 0.5, 15, 0), drop(3, 0.4, 15, 0, { toy = true }),
        drop(4, 0.3, 15, 4, { toy = true }), drop(5, 0.2, 7) }
    local asked = {}
    local collect = function(id)
        asked[#asked + 1] = id
        return id ~= 4   -- the verdict engine says the player has toy 4
    end
    local need = NPC.StillNeed(drops, { rows = 1, collect = collect })
    -- red under: no toy judged (IS16-1's candidates: recipes, pets and mounts alone)
    assertEqual(table.concat(asked, ","), "3,4", "both toys judged, the lockbox and the goods not")
    assertEqual(ids(need), "3", "the toy the player lacks; the owned one left out")
end)

test("npc need: a toy has no world-drop rule: listed at any chance, kept aside with the world drops (IS-TOY-2)", function()
    local NPC = model()
    -- 54 is dropped by 600 creatures with no chance, 53 a pet by 500: neither a world-drop recipe
    local static = { id = 9, quests = {}, vendor = {}, skins = {}, drops = {
        drop(1, 0.5, 7), drop(54, nil, 15, 0, { toy = true }), drop(55, 0.0001, 15, 4, { toy = true }) } }
    local asked = {}
    local me = { worldDrops = false, rows = 1, collect = judge(asked), dropCount = counter() }
    -- red under: the world toys never kept aside (not candidates), so never listed
    assertEqual(ids(NPC.Live(static, me).stillNeed), "55,54", "kept aside and listed, Include world-drop recipes off")
    me.worldDrops, asked = true, {}
    me.collect = judge(asked)
    assertEqual(ids(NPC.Live(static, me).stillNeed), "55,54", "the same with the world drops shown")
end)

-- The needer: Invented Hide at 50% (a trade good), Invented Own Pattern at 20%, Invented
-- Rare Pattern at 0.05% (3 creatures drop it: the creature's own find), Invented Wide Pattern at 0.02%
-- (WIDE_DROPPERS creatures drop it: a world-drop recipe) and Invented Pup at 5% (a companion pet). And two
-- toys at 0.03%, each dropped by WIDE_DROPPERS creatures (IS-TOY-2): Invented Toy, filed as misc junk, which
-- the player lacks, and Invented Owned Toy, filed as misc other, which they have.
local NEEDER, HIDE, OWN, RARE, WIDE, PUP = 990980, 9860001, 9860002, 9860003, 9860004, 9860005
local TOY, OWNED_TOY = 9860006, 9860007
local DROPPERS, WIDE_DROPPERS = 9870000, 25
-- The hoard (IS16-3): a creature with many drops past the rows shown, every one of them uncached in a case
-- that says so. Only its PATTERNS are Still need candidates.
local HOARD, FIRST_HOARD, GOODS, BOXES, PATTERNS = 990981, 9861001, 15, 10, 20
local HOARD_NAMES = {}

-- The hoard's i-th drop: its id and kind ("good", "box" or "pattern").
local function hoardItem(i)
    local kind = i <= GOODS and "good" or i <= GOODS + BOXES and "box" or "pattern"
    return FIRST_HOARD + i - 1, kind
end

for i = 1, GOODS + BOXES + PATTERNS do
    local id, kind = hoardItem(i)
    local n = kind == "good" and i or kind == "box" and i - GOODS or i - GOODS - BOXES
    HOARD_NAMES[id] = ("Invented Hoard %s %d"):format(kind == "good" and "Good" or kind == "box" and "Box" or "Pattern", n)
end

-- The hoard's n-th pattern's id.
local function pattern(n) return FIRST_HOARD + GOODS + BOXES + n - 1 end

local function needData()
    local D = FDB.fixture()
    D.npc[NEEDER] = { "Fixture Needer", nil, 40, 41, 0 }
    local function item(id, name, class, sub) D.item[id] = { name, 2, 0, 40, class, sub, 0, 9990001 } end
    item(HIDE, "Invented Hide", 7, 0); item(OWN, "Invented Own Pattern", 9, 0)
    item(RARE, "Invented Rare Pattern", 9, 0); item(WIDE, "Invented Wide Pattern", 9, 0)
    item(PUP, "Invented Pup", 15, 2)
    item(TOY, "Invented Toy", 15, 0); item(OWNED_TOY, "Invented Owned Toy", 15, 4)
    D.toy = { [TOY] = 1, [OWNED_TOY] = 1 }
    local function droppers(n, chance)
        local row = { NEEDER, chance }
        for i = 1, n - 1 do row[#row + 1], row[#row + 2] = DROPPERS + i, 2 end
        return row
    end
    D.drop[HIDE] = droppers(1, 5000); D.drop[OWN] = droppers(1, 2000); D.drop[RARE] = droppers(3, 5)
    D.drop[WIDE] = droppers(WIDE_DROPPERS, 2); D.drop[PUP] = droppers(1, 500)
    D.drop[TOY] = droppers(WIDE_DROPPERS, 3); D.drop[OWNED_TOY] = droppers(WIDE_DROPPERS, 3)
    -- the hoard (IS16-3): GOODS trade goods (40% down), BOXES lockboxes (20% down) and PATTERNS own recipes
    -- (9% down), and the wide pattern at 0.02%
    D.npc[HOARD] = { "Fixture Pattern Hoard", nil, 40, 41, 0 }
    for i = 1, GOODS + BOXES + PATTERNS do
        local id, kind = hoardItem(i)
        local class, sub, chance = 7, 0, 4000 - 100 * i
        if kind == "box" then class, sub, chance = 15, 0, 2000 - 100 * (i - GOODS)
        elseif kind == "pattern" then class, chance = 9, 900 - 25 * (i - GOODS - BOXES) end
        item(id, HOARD_NAMES[id], class, sub)
        D.drop[id] = { HOARD, chance }
    end
    D.drop[WIDE][#D.drop[WIDE] + 1], D.drop[WIDE][#D.drop[WIDE] + 2] = HOARD, 2
    return D
end

local NAMES = { [HIDE] = "Invented Hide", [OWN] = "Invented Own Pattern", [RARE] = "Invented Rare Pattern",
    [WIDE] = "Invented Wide Pattern", [PUP] = "Invented Pup", [TOY] = "Invented Toy",
    [OWNED_TOY] = "Invented Owned Toy" }

-- The addon enabled over the needer, ForeverDB loaded and the creature indexes built, every drop cached in
-- the client unless `opts.coldHoard` (the hoard's drops and the wide pattern then loaded only after a load
-- request, on the next timer pass), the verdict engine's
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
                loadsNeeded = opts.coldHoard and id == WIDE and 1 or nil })
        end
        for id, name in pairs(HOARD_NAMES) do
            mm.addItem("item:" .. id, { name = name, quality = 2, ilvl = 40, classID = 15, subClassID = 0,
                loadsNeeded = opts.coldHoard and 1 or nil })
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

test("npc need: the creature tooltip lists the toy the player lacks and not the one they have (IS-TOY-2)", function()
    local NS, _, tdp = enabled()
    local judged = {}
    NS.ItemSearchVerdict.PeekJudge = function(link)
        local id = tonumber(tostring(link):match("item:(%d+)"))
        judged[#judged + 1] = id
        if id == OWNED_TOY then return { collect = true, verdict = "keep" } end
        return { collect = true, verdict = "newCollect" }
    end
    NS.ItemSearch.Invalidate()
    local text = hoverText(tdp)
    -- red under: no toy in Still need (IS16-1's candidates), whatever the verdict engine says
    assertTrue(has(text, "Invented Toy"), "the lacking toy, a world drop of many creatures: " .. text)
    assertNil(text:find("Invented Owned Toy", 1, true), text)
    local seen = {}
    for _, id in ipairs(judged) do seen[id] = true end
    assertTrue(seen[OWNED_TOY] == true, "the owned toy was judged by the verdict engine, not skipped")
end)

-- ── the uncached candidates (IS16-3) ───────────────────────────────────────────────────────

local HOARD_GUID = ("Creature-0-1234-0-12-%d-0000ABCDEF"):format(HOARD)

-- A hover over the hoard on GameTooltip, the tooltip's unit read back as the client does (GetUnit's token
-- through UnitGUID), and a RefreshData that refills it as the client's does (`spy.refreshed` counts them).
local function hoardTip(m, tdp, spy)
    local tip = tdp.tooltip("GameTooltip")
    tip.__unitToken = "mouseover"
    m.UnitGUID = function(unit) return unit == "mouseover" and HOARD_GUID or nil end
    tip.RefreshData = function(self)
        spy.refreshed = spy.refreshed + 1
        tdp.showUnit(self, HOARD_GUID)
    end
    return tip
end

local function hover(tdp, tip)
    tdp.hide(tip)
    tdp.showUnit(tip, HOARD_GUID)
    return table.concat(tdp.texts(tip), "\n")
end

local function joined(list)
    local out = {}
    for i, v in ipairs(list) do out[i] = tostring(v) end
    return table.concat(out, ",")
end

local function firstPatterns(n)
    local out = {}
    for i = 1, n do out[i] = pattern(i) end
    return joined(out)
end

test("npc need: a hover asks the client for the uncached candidates it judged alone, each once a session (IS16-3)", function()
    local NS, m, tdp = enabled({ coldHoard = true })
    local scan = NS.Constants.ITEM_SEARCH.STILL_NEED_SCAN
    local spy = { refreshed = 0 }
    local tip = hoardTip(m, tdp, spy)
    local text = hover(tdp, tip)
    assertNil(text:find("Invented Hoard Pattern", 1, true), "nothing cached yet, so no Still need row")
    -- red under: no request at all (the uncached candidates asked again on every hover, never loaded), or a
    -- request for a trade good, a lockbox, the world-drop pattern or a pattern past the scan's twelve
    assertEqual(joined(m.loadRequests), firstPatterns(scan), "the twelve judged patterns, in the scan's order")
    NS.ItemSearch.Invalidate()   -- the lines built again before anything arrived
    hover(tdp, tip)
    assertEqual(#m.loadRequests, scan, "each id asked once a session")
    -- the window's model and a Still need switched off ask for nothing
    NS.NPCSearch.Get(HOARD, { stillNeed = false, badge = false })
    assertEqual(#m.loadRequests, scan)
end)

test("npc need: their arrival refreshes the open creature tooltip once, which then lists them (IS16-3)", function()
    local NS, m, tdp = enabled({ coldHoard = true })
    local scan = NS.Constants.ITEM_SEARCH.STILL_NEED_SCAN
    local spy = { refreshed = 0 }
    local tip = hoardTip(m, tdp, spy)
    hover(tdp, tip)
    m.__fireTimers()   -- the client loads the asked items (the mock's next timer pass)
    for i = 1, scan do
        m.fireEvent("GET_ITEM_INFO_RECEIVED", pattern(i), true)
        m.fireEvent("ITEM_DATA_LOAD_RESULT", pattern(i), true)
    end
    assertEqual(spy.refreshed, 0, "a frame later, never inside the event")
    m.__fireTimers()
    -- red under: the held lines kept until the next hover (no refresh), or one refresh per arrival
    assertEqual(spy.refreshed, 1, "one refresh for the frame's arrivals")
    local text = table.concat(tdp.texts(tip), "\n")
    assertTrue(text:find("Invented Hoard Pattern 1", 1, true) ~= nil, text)
    assertEqual(#m.loadRequests, scan, "the refresh asks for nothing more")
    m.__fireTimers()
    assertEqual(spy.refreshed, 1, "no loop")
end)

test("npc need: an arrival in combat, for an item not asked or after the tooltip moved on refreshes nothing (IS16-3)", function()
    local NS, m, tdp = enabled({ coldHoard = true })
    local spy = { refreshed = 0 }
    local tip = hoardTip(m, tdp, spy)
    hover(tdp, tip)
    m.__fireTimers()
    m.fireEvent("GET_ITEM_INFO_RECEIVED", pattern(20), true)   -- never asked (past the scan)
    m.fireEvent("GET_ITEM_INFO_RECEIVED", FIRST_HOARD, true)   -- a trade good, never asked
    m.__fireTimers()
    assertEqual(spy.refreshed, 0, "not asked: nothing")
    m.inCombat = true
    m.fireEvent("GET_ITEM_INFO_RECEIVED", pattern(1), true)
    m.__fireTimers()
    -- red under: a tooltip refilled from addon code in combat
    assertEqual(spy.refreshed, 0, "in combat: no refresh")
    m.inCombat = false
    -- the held lines were let go all the same: the client's next refill lists the arrival
    local text = hover(tdp, tip)
    assertTrue(text:find("Invented Hoard Pattern 1", 1, true) ~= nil, text)
    tdp.hide(tip)
    m.fireEvent("GET_ITEM_INFO_RECEIVED", pattern(2), true)
    m.__fireTimers()
    assertEqual(spy.refreshed, 0, "the tooltip hidden: nothing")
    assertFalse(NS.NPCSearchTip.RefreshOpen(), "nothing open to refresh")
end)

-- ── the Sections row's tooltip (IS-REV, TDS-01) ──────────────────────────────────────────────

test("npc need: the Still need section's tooltip names what it judges, toys too, world recipes behind their switch (IS-TOY-2)", function()
    local NS = T.newAddon()
    local tip
    for _, s in ipairs(NS.Settings.CREATURE_SECTIONS) do
        if s.key == "stillNeed" then tip = s.tip end
    end
    assertTrue(type(tip) == "string", "the stillNeed row has a tooltip")
    -- red under: IS-REV's tooltip, which named no toy (IS16-1's recipes, pets and mounts alone)
    assertTrue(tip:find("toy", 1, true) ~= nil, tip)
    assertNil(tip:find("whatever their chance", 1, true), tip)
    assertTrue(tip:find("Include world-drop recipes in Still need", 1, true) ~= nil, tip)
end)
