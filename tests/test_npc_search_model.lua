-- tests/test_npc_search_model.lua — NPC Search's creature model (ItemSearch#10, NS-IS-01; the run's
-- spec §4 and §5): the pure model (modules/NPCSearchModel.lua) over invented readers and the kit's
-- ForeverDB fake, the quest-log read (core/CompatSearch.lua) and the cached glue
-- (modules/NPCSearch.lua). Every name and id here is invented; no ForeverDB row is copied.

local T = _G.IS_TEST
local test, assertEqual, assertTrue, assertFalse, assertNil =
    T.test, T.assertEqual, T.assertTrue, T.assertFalse, T.assertNil

local FDB = dofile("tests/_kit/mock_foreverdb.lua")
local IDS = FDB.IDS

local function model() return T.newAddon().NPCSearch end

local function ids(rows)
    local out = {}
    for i, r in ipairs(rows) do out[i] = tostring(r.id) end
    return table.concat(out, ",")
end

-- ── the small rules ─────────────────────────────────────────────────────────────────────────

test("npc model: the rank word, a rare's rank over the npc row's", function()
    local NPC = model()
    assertEqual(NPC.RankWord(0), "Normal"); assertEqual(NPC.RankWord(1), "Elite")
    assertEqual(NPC.RankWord(3), "Boss"); assertEqual(NPC.RankWord(nil), "Normal")
    assertEqual(NPC.RankWord(7), "Normal", "an unknown rank")
    -- red under: the npc row's rank winning over rarenpc's
    assertEqual(NPC.RankWord(0, 4), "Rare"); assertEqual(NPC.RankWord(1, 2), "Rare Elite")
    assertEqual(NPC.RankWord(1, 9), "Elite", "an unknown rare rank falls back to the npc row's")
end)

test("npc model: the classic skinning rule, floored at 1", function()
    local NPC = model()
    assertEqual(NPC.SkinSkill(5), 1); assertEqual(NPC.SkinSkill(10), 1); assertEqual(NPC.SkinSkill(11), 10)
    assertEqual(NPC.SkinSkill(20), 100); assertEqual(NPC.SkinSkill(21), 105); assertEqual(NPC.SkinSkill(60), 300)
    assertNil(NPC.SkinSkill(nil)); assertNil(NPC.SkinSkill(0)); assertNil(NPC.SkinSkill("x"))
end)

test("npc model: spawn counts per map, bad entries skipped", function()
    local NPC = model()
    local n, zones = NPC.SpawnCount({ [1] = { {}, {} }, [2] = { {} }, x = { {} }, [3] = "junk", [4] = {} })
    assertEqual(n, 3); assertEqual(zones[1], 2); assertEqual(zones[2], 1); assertNil(zones[4]); assertNil(zones.x)
    assertEqual((NPC.SpawnCount(nil)), 0)
end)

test("npc model: worth per kill sums chance x sell price plus the money average", function()
    local NPC = model()
    local w = NPC.Worth({ { perKill = 12.4 }, { perKill = 0.3 }, {} }, { average = 99 })
    assertEqual(w.drops, 13); assertEqual(w.money, 99); assertEqual(w.total, 112)
    w = NPC.Worth(nil, nil)
    assertEqual(w.total, 0)
end)

test("npc model: worth per kill keeps the vendor-only sum and says when a drop counted at Auction (FU-IS-WORTH)", function()
    local NPC = model()
    local w = NPC.Worth({ { perKill = 12, chance = 0.6, sell = 8, auction = 20 },
        { perKill = 0.3, chance = 0.1, sell = 3, auction = 2 } }, { average = 99 })
    assertEqual(w.drops, 12); assertEqual(w.vendor, 5); assertTrue(w.best); assertEqual(w.total, 111)
    w = NPC.Worth({ { perKill = 4.8, chance = 0.6, sell = 8, auction = 3 },
        { chance = 0.5, sell = 1, auction = 999 } }, nil)
    assertNil(w.best, "an uncounted drop (a quest item) never raises it")
    assertNil(w.vendor, "no drop counted at Auction: the drops' sum is the vendor's"); assertEqual(w.drops, 5)
    -- red under: a net over the vendor price but short of the margin (the verdict says Vendor) raising it
    w = NPC.Worth({ { perKill = 600, chance = 0.6, sell = 1000, auction = 1092 } }, nil)
    assertNil(w.best, "an auction net the verdict calls Vendor never raises it"); assertEqual(w.drops, 600)
    assertTrue(NPC.AtAuction({ perKill = 12, chance = 0.6, sell = 8, auction = 20 }))
    assertFalse(NPC.AtAuction({ perKill = 600, chance = 0.6, sell = 1000, auction = 1092 }), "the net short of the margin")
    assertFalse(NPC.AtAuction({ perKill = 12, chance = 0.6, sell = 8 }), "no net compared")
    assertFalse(NPC.AtAuction({ chance = 0.6, sell = 8, auction = 20 }), "not counted")
    assertNil(NPC.Worth(nil, nil).best)
end)

-- ── the static half on the kit's fake ───────────────────────────────────────────────────────

-- The live reader with ForeverDB loaded (the kit's fake), its indexes built.
-- `opts.auction`: an Auctionator double's prices by item id (its public API v1's id read, invented).
local function loaded(opts)
    local NS, _, m = T.enableAddon{ mock = function(mm)
        FDB.install(mm, { preset = "present" })
        local prices = opts and opts.auction
        if prices then
            mm.Auctionator = { API = { v1 = { GetAuctionPriceByItemID = function(_, id) return prices[id] end } } }
        end
    end }
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    NS.ForeverDB.Available()   -- ForeverDB loaded (the scheduler loads it; a lookup loads in the harness)
    if not (opts and opts.unprepared) then assertTrue(NS.NPCSearch.Prepare(), "the indexes build") end
    return NS, m
end

local function ctxOf(NS)
    return { fdb = "loaded", db = NS.ForeverDB, clientItem = function() return nil end, recipes = NS.Recipes }
end

test("npc model: a rare's static facts: header, rank word, spawns from rarenpc, money, drops, skins", function()
    local NS = loaded()
    local s = NS.NPCSearch.StaticFacts(IDS.stalker, ctxOf(NS))
    assertEqual(s.npc.name, "Fixture Stalker"); assertEqual(s.npc.minLevel, 30); assertEqual(s.npc.maxLevel, 31)
    assertEqual(s.rankWord, "Rare Elite")
    -- red under: a rare with no spots reading 0 spawns
    assertEqual(s.spawns, 4, "rarenpc's per-map counts stand in for spots")
    assertEqual(s.money.average, 900)
    assertEqual(ids(s.drops), IDS.fang .. "," .. IDS.tonic, "most likely first, then id")
    local fang = s.drops[1]
    assertEqual(fang.classID, 12, "the fang is a quest item"); assertNil(fang.perKill, "a quest item counts 0")
    assertEqual(#fang.quests, 1); assertEqual(fang.quests[1], IDS.fangs)
    local tonic = s.drops[2]
    assertEqual(tonic.sell, 8); assertEqual(tonic.sellOrigin, "iprice")
    assertEqual(tonic.perKill, 0.6 * 8)
    assertEqual(s.worth.drops, 5); assertEqual(s.worth.total, 905)
    assertEqual(ids(s.skins), tostring(IDS.pelt))
    assertFalse(s.partial)
end)

test("npc model: the client's sell price comes before iprice's", function()
    local NS = loaded()
    local ctx = ctxOf(NS)
    ctx.clientItem = function(id) if id == IDS.tonic then return { sellPrice = 20 } end end
    local s = NS.NPCSearch.StaticFacts(IDS.stalker, ctx)
    assertEqual(s.drops[2].sell, 20); assertEqual(s.drops[2].sellOrigin, "client")
end)

-- The verdict's default rule (IAU.Rule's: on, 8 hours, a 5% cut, a 10% margin) and an auctionFacts
-- over invented prices, bind types and stack sizes (FU-IS-WORTH).
local RULE = { on = true, duration = 8, cut = 5, margin = 10 }
local function factsOf(prices, binds, stacks)
    return function(id, sell, info)
        return { sellPrice = sell, bindType = binds and binds[id], stackCount = stacks and stacks[id],
            auctionPrice = prices[id], info = info }
    end
end

test("npc model: a drop counts at its auction net only when the verdict's rule says Auction (FU-IS-WORTH, C4)", function()
    local NS = loaded()
    local ctx = ctxOf(NS)
    ctx.auctionRule = RULE
    ctx.auctionFacts = factsOf({ [IDS.tonic] = 2000, [IDS.fang] = 99999 })
    local s = NS.NPCSearch.StaticFacts(IDS.stalker, ctx)
    local tonic = s.drops[2]
    -- 2000 less the 5% cut less the deposit (8 h: 20% of 8c, at least 100c a stack of 1) = 1800
    assertEqual(tonic.sell, 8); assertEqual(tonic.auction, 1800); assertTrue(NS.NPCSearch.AtAuction(tonic))
    -- red under: the raw price (2000) counted, before the cut and the deposit
    assertEqual(tonic.perKill, 0.6 * 1800)
    assertNil(s.drops[1].perKill, "a quest item counts 0 whatever its auction price")
    assertNil(s.drops[1].auction, "and is never judged")
    assertEqual(s.worth.drops, 1080); assertEqual(s.worth.vendor, 5); assertTrue(s.worth.best)
    assertEqual(s.worth.total, 1980)
    -- a small price the deposit eats (20c less 5% less 100c): the vendor's, the net kept for the hover
    ctx.auctionFacts = factsOf({ [IDS.tonic] = 20 })
    s = NS.NPCSearch.StaticFacts(IDS.stalker, ctx)
    assertEqual(s.drops[2].auction, 20 * 0.95 - 100); assertFalse(NS.NPCSearch.AtAuction(s.drops[2]))
    assertEqual(s.drops[2].perKill, 0.6 * 8); assertNil(s.worth.best); assertEqual(s.worth.drops, 5)
    -- a bound drop (bind on pickup): the vendor's whatever the price, and no net compared
    ctx.auctionFacts = factsOf({ [IDS.tonic] = 2000 }, { [IDS.tonic] = 1 })
    s = NS.NPCSearch.StaticFacts(IDS.stalker, ctx)
    assertNil(s.drops[2].auction); assertFalse(NS.NPCSearch.AtAuction(s.drops[2])); assertEqual(s.drops[2].perKill, 0.6 * 8)
    assertNil(s.worth.best)
    -- over the vendor price but under the margin (W1): sell 1000, 1360 less 5% less 200c = 1092 <= 1100
    ctx.clientItem = function(id) if id == IDS.tonic then return { sellPrice = 1000 } end end
    ctx.auctionFacts = factsOf({ [IDS.tonic] = 1360 })
    s = NS.NPCSearch.StaticFacts(IDS.stalker, ctx)
    assertEqual(s.drops[2].auction, 1360 * 0.95 - 200); assertFalse(NS.NPCSearch.AtAuction(s.drops[2]), "short of the margin: Vendor")
    assertEqual(s.drops[2].perKill, 0.6 * 1000); assertNil(s.worth.best)
    -- past it (1400 less 5% less 200c = 1130 > 1100): Auction
    ctx.auctionFacts = factsOf({ [IDS.tonic] = 1400 })
    s = NS.NPCSearch.StaticFacts(IDS.stalker, ctx)
    assertTrue(NS.NPCSearch.AtAuction(s.drops[2])); assertEqual(s.drops[2].perKill, 0.6 * (1400 * 0.95 - 200))
    -- the comparison off: the vendor's, nothing compared
    ctx.auctionRule = { on = false, duration = 8, cut = 5, margin = 10 }
    s = NS.NPCSearch.StaticFacts(IDS.stalker, ctx)
    assertNil(s.drops[2].auction); assertEqual(s.drops[2].perKill, 0.6 * 1000); assertNil(s.worth.best)
    -- no vendor buys it: the net alone, the client's item handed on (no second read)
    ctx.auctionRule = RULE
    ctx.clientItem = function(id) if id == IDS.tonic then return { sellPrice = 0 } end end
    ctx.auctionFacts = function(id, sell, info)
        if id == IDS.tonic then assertEqual(info and info.sellPrice, 0) end
        return { sellPrice = sell, auctionPrice = id == IDS.tonic and 500 or nil }
    end
    s = NS.NPCSearch.StaticFacts(IDS.stalker, ctx)
    assertEqual(s.drops[2].perKill, 0.6 * (500 * 0.95 - 100)); assertEqual(s.worth.vendor, 0); assertTrue(s.worth.best)
    -- no auction read at all: vendor only, as before
    ctx.auctionFacts = nil
    ctx.clientItem = function() return nil end
    s = NS.NPCSearch.StaticFacts(IDS.stalker, ctx)
    assertNil(s.drops[2].auction); assertEqual(s.drops[2].perKill, 0.6 * 8); assertNil(s.worth.best)
end)

test("npc glue: the kept static facts price drops at their auction net, worked out again once the house closes (R5, IR-IS-T4)", function()
    local prices = { [IDS.tonic] = 2000 }
    local NS, m = loaded({ auction = prices })
    local NPC = NS.NPCSearch
    local s = NPC.Static(IDS.stalker)
    assertEqual(s.drops[2].auction, 1800); assertEqual(s.worth.drops, 1080); assertTrue(s.worth.best)
    prices[IDS.tonic] = 5000
    assertTrue(NPC.Static(IDS.stalker) == s, "kept while the house is open (a scan in progress)")
    m.fireEvent("AUCTION_HOUSE_CLOSED")
    local again = NPC.Static(IDS.stalker)
    -- red under: the session's kept facts never priced again
    assertTrue(again ~= s, "a new table, so the tooltip's lines cache misses on it")
    assertEqual(again.worth.drops, 2790)   -- 0.6 x (5000 less 5% less 100c)
    assertTrue(NPC.Kept(IDS.stalker) == again, "and kept in its place")
    assertTrue(NPC.Static(IDS.stalker) == again, "kept until the next close")
end)

test("npc glue: a Prices tab change prices the kept worth again at once (FU-IS-WORTH, C4)", function()
    local prices = { [IDS.tonic] = 2000 }
    local NS = loaded({ auction = prices })
    local NPC, Set = NS.NPCSearch, NS.SchemaRuntime.Set
    local s = NPC.Static(IDS.stalker)
    assertEqual(s.worth.drops, 1080)
    -- red under: the switch off left the kept worth at its auction net until the house closed
    Set("auction.enabled", false)
    local off = NPC.Static(IDS.stalker)
    assertTrue(off ~= s, "a new table under the new rule")
    assertNil(off.drops[2].auction, "the comparison off: no auction read"); assertEqual(off.worth.drops, 5)
    assertNil(off.worth.best)
    Set("auction.enabled", true)
    local on = NPC.Static(IDS.stalker)
    assertEqual(on.worth.drops, 1080)
    Set("auction.cut", 50)   -- 2000 less 50% less 100c = 900
    local cut = NPC.Static(IDS.stalker)
    assertTrue(cut ~= on); assertEqual(cut.drops[2].auction, 900); assertEqual(cut.worth.drops, 540)
    Set("auction.margin", 200)
    local margin = NPC.Static(IDS.stalker)
    assertTrue(margin ~= cut, "a margin change moves the stamp")
    Set("auction.margin", 10)
    Set("auction.duration", 24)   -- the deposit at 60% of 8c is still the 100c floor: the same net
    local long = NPC.Static(IDS.stalker)
    assertTrue(long ~= margin, "a length change moves the stamp"); assertEqual(long.worth.drops, 540)
end)

-- The Prices tab's settings are the profile's (defaults/Profile.lua `auction.*`): a profile switch, copy
-- or reset changes them as a row's change does, with no row reaction running (FU-IS-REV).
test("npc glue: a profile switch or reset prices the kept worth again under the new profile's rule (FU-IS-REV, C4)", function()
    local NS = loaded({ auction = { [IDS.tonic] = 2000 } })
    local NPC, db = NS.NPCSearch, NS.db
    local home = db:GetCurrentProfile()
    db:SetProfile("NoAuction")
    db:CopyProfile(home)   -- the same settings but the one below
    db.profile.auction.enabled = false   -- written straight to the store: no row reaction
    db:SetProfile(home)
    local s = NPC.Static(IDS.stalker)
    assertEqual(s.worth.drops, 1080, "the comparison on: the tonic at its auction net")
    db:SetProfile("NoAuction")
    local off = NPC.Static(IDS.stalker)
    -- red under: the kept creature priced under the old profile's rule until the house next closed
    assertTrue(off ~= s, "a new table under the new profile's rule")
    assertEqual(off.worth.drops, 5, "the comparison off in this profile: vendor prices alone")
    db:ResetProfile()   -- the defaults: the comparison on again
    local reset = NPC.Static(IDS.stalker)
    assertTrue(reset ~= off and reset.worth.best, "a reset prices it again, at the auction net")
end)

test("npc glue: without Auctionator the house closing keeps the static facts", function()
    local NS, m = loaded()
    local NPC = NS.NPCSearch
    local s = NPC.Static(IDS.stalker)
    assertNil(s.worth.best)
    m.fireEvent("AUCTION_HOUSE_CLOSED")
    assertTrue(NPC.Static(IDS.stalker) == s, "no prices to move: nothing worked out again")
end)

test("npc model: the static facts are empty until ForeverDB is loaded, and with a reader lacking the members", function()
    local NS = loaded()
    local NPC = NS.NPCSearch
    local s = NPC.StaticFacts(IDS.stalker, { fdb = "loading", db = NS.ForeverDB })
    assertNil(s.npc); assertEqual(#s.drops, 0); assertEqual(s.spawns, 0); assertEqual(s.rankWord, "Normal")
    -- red under: an older reader (test mode's canned one) raising on a missing member
    s = NPC.StaticFacts(IDS.stalker, { fdb = "loaded", db = { NPC = function() return { name = "Odd" } end } })
    assertEqual(s.npc.name, "Odd"); assertEqual(#s.quests, 0); assertFalse(s.partial)
    assertNil(NPC.StaticFacts("x", {})); assertNil(NPC.StaticFacts(0, {})); assertNil(NPC.StaticFacts(1.5, {}))
end)

test("npc model: a lookup refused in combat leaves the static facts partial", function()
    local NS, m = loaded{ unprepared = true }
    m.inCombat = true
    local s = NS.NPCSearch.StaticFacts(IDS.stalker, ctxOf(NS))
    -- red under: an empty drop table in combat kept as the creature's answer
    assertTrue(s.partial)
end)

-- ── quests, live ────────────────────────────────────────────────────────────────────────────

local function q(id, relation, extra)
    local row = { id = id, title = "Quest " .. id, level = 10, minLevel = 5, relation = relation, items = {}, flags = {} }
    for k, v in pairs(extra or {}) do row[k] = v end
    return row
end

test("npc model: quests leave out gone, unobtainable and other side's, and say why", function()
    local NPC = model()
    local me = { race = 1, class = 1, faction = "A", level = 10 }
    assertEqual(NPC.QuestExcluded(q(1, "kill", { flags = { gone = true } }), me), "gone")
    assertEqual(NPC.QuestExcluded(q(1, "kill", { flags = { unobtainable = true } }), me), "unobtainable")
    assertEqual(NPC.QuestExcluded(q(1, "kill", { races = 2 }), me), "other", "race 2 only")
    assertEqual(NPC.QuestExcluded(q(1, "kill", { classes = 4 }), me), "other", "class 3 only")
    assertEqual(NPC.QuestExcluded(q(1, "kill", { flags = { hordeOnly = true } }), me), "other")
    assertNil(NPC.QuestExcluded(q(1, "kill", { races = 1, flags = { allianceOnly = true } }), me))
    local rows, hidden = NPC.LiveQuests({ q(1, "kill", { races = 2 }), q(2, "kill"), q(3, "kill", { flags = { gone = true } }) }, me)
    assertEqual(ids(rows), "2"); assertEqual(hidden, 2)
    me.otherFaction = true
    rows, hidden = NPC.LiveQuests({ q(1, "kill", { races = 2 }), q(2, "kill"), q(3, "kill", { flags = { gone = true } }) }, me)
    assertEqual(ids(rows), "1,2", "the other faction's shown on ask, marked"); assertEqual(hidden, 1)
    assertTrue(rows[1].other); assertFalse(rows[2].other)
end)

-- FU-IS-RACEBIT: Skyborne's race bits (95 -> 32, 96 -> 33; invented bit patterns, no ForeverDB row),
-- and a quest in your log never left out as another race's, class's or faction's.
test("npc model: a Skyborne player's race bit, and a quest in your log never left out as another's (FU-IS-RACEBIT)", function()
    local NPC = model()
    local me = { race = 95, class = 1, faction = "A", level = 10 }
    -- red under: race 95 tested at bit 94
    assertNil(NPC.QuestExcluded(q(1, "drop", { races = 2 ^ 32 + 77 }), me), "races 1, 3, 4, 7 and Alliance Skyborne")
    assertEqual(NPC.QuestExcluded(q(1, "drop", { races = 2 ^ 33 + 178 }), me), "other", "the Horde's")
    me.race, me.faction = 96, "H"
    assertNil(NPC.QuestExcluded(q(1, "drop", { races = 2 ^ 33 + 178 }), me), "races 2, 5, 6, 8 and Horde Skyborne")
    assertEqual(NPC.QuestExcluded(q(1, "drop", { races = 2 ^ 32 + 77 }), me), "other")
    local state = { [2] = "log", [3] = "ready" }
    me = { race = 1, class = 1, faction = "A", level = 10, questState = function(id) return state[id] or "todo" end }
    assertEqual(NPC.QuestExcluded(q(1, "kill", { races = 2 }), me), "other", "not in the log: still left out")
    -- red under: an in-log quest hidden by its mask
    assertNil(NPC.QuestExcluded(q(2, "kill", { races = 2 }), me))
    assertNil(NPC.QuestExcluded(q(3, "drop", { classes = 4, flags = { hordeOnly = true } }), me))
    local rows, hidden = NPC.LiveQuests({ q(1, "kill", { races = 2 }), q(2, "kill", { races = 2 }), q(3, "drop", { classes = 4 }) }, me)
    local kept = {}
    for i, r in ipairs(rows) do kept[i] = r.id .. (r.other and "!" or "") .. "=" .. r.status end
    table.sort(kept)
    assertEqual(table.concat(kept, ","), "2=log,3=ready"); assertEqual(hidden, 1)
end)

test("npc model: quest status and order: in your log first, then available, later, done, repeatables last", function()
    local NPC = model()
    local state = { [4] = "log", [5] = "done", [6] = "ready" }
    local me = { level = 10, questState = function(id) return state[id] or "todo" end }
    local rows = NPC.LiveQuests({
        q(1, "gives"), q(2, "kill", { minLevel = 20 }), q(3, "ends", { flags = { repeatable = true } }),
        q(4, "kill", { level = 12 }), q(5, "gives"), q(6, "drop", { level = 11 }),
    }, me)
    -- red under: the in-log quests not first, or a repeatable not last
    assertEqual(ids(rows), "6,4,1,2,5,3")
    assertEqual(rows[1].status, "ready"); assertTrue(rows[1].inLog); assertEqual(rows[2].status, "log")
    assertEqual(rows[3].status, "available"); assertEqual(rows[4].status, "later"); assertEqual(rows[5].status, "done")
    assertTrue(rows[6].repeatable); assertTrue(rows[6].grouped)
end)

test("npc model: one row per quest, its relations merged, kill before drop before gives", function()
    local NPC = model()
    local rows = NPC.LiveQuests({ q(1, "gives"), q(1, "drop", { items = { { id = 9, chance = 0.5 } } }), q(1, "kill") }, {})
    assertEqual(#rows, 1); assertEqual(rows[1].relation, "kill")
    assertEqual(table.concat(rows[1].relations, ","), "kill,drop,gives"); assertEqual(rows[1].items[1].id, 9)
end)

test("npc model: a quest's progress from this creature: its kill and loot objectives matched by name (IR-IS-T2, R2)", function()
    local NPC = model()
    local names = { creature = "Yeti", items = { [9] = "Thick Yeti Fur", [8] = "Yeti Horn" } }
    local objectives = {
        { name = "Thick Yeti Fur", type = "item", have = 3, need = 10, finished = false },
        { name = "Yeti Matriarch slain", type = "monster", have = 0, need = 1, finished = false },
        { name = "Yeti slain", type = "monster", have = 8, need = 8, finished = true },
        { name = "Frost Leopard Pelt", type = "item", have = 1, need = 4 },
    }
    local quest = { relations = { "kill", "drop", "gives" }, items = { { id = 9 }, { id = 7 } } }
    local p = NPC.QuestProgress(quest, objectives, names)
    -- red under: another creature's kill ("Yeti Matriarch slain") or another item's loot matched
    assertEqual(#p, 2)
    assertEqual(p[1].relation, "kill"); assertEqual(p[1].have, 8); assertEqual(p[1].need, 8); assertTrue(p[1].finished)
    assertEqual(p[2].relation, "drop"); assertEqual(p[2].have, 3); assertEqual(p[2].need, 10); assertFalse(p[2].finished)
    -- the plain creature name, any case; no objective matched is an empty list
    assertEqual(#NPC.QuestProgress({ relations = { "kill" } }, { { name = "yeti", type = "monster", have = 1, need = 2 } }, names), 1)
    assertEqual(#NPC.QuestProgress({ relations = { "gives" } }, objectives, names), 0)
    assertEqual(#NPC.QuestProgress(quest, nil, names), 0)
    assertEqual(#NPC.QuestProgress(quest, objectives, nil), 0)
end)

test("npc model: LiveQuests reads the objectives of a quest in your log only, and a grouped repeatable keeps them", function()
    local NPC = model()
    local state = { [1] = "log", [2] = "ready", [11] = "log" }
    local asked = {}
    local me = { questState = function(id) return state[id] or "todo" end,
        objectives = function(id)
            asked[#asked + 1] = id
            return { { name = "Thick Yeti Fur", type = "item", have = id, need = 10 } }
        end }
    local names = { creature = "Yeti", items = { [9] = "Thick Yeti Fur" } }
    local fur = { { id = 9, chance = 0.5 } }
    local rows = NPC.LiveQuests({ q(1, "drop", { items = fur }), q(2, "drop", { items = fur }), q(3, "drop", { items = fur }),
        q(11, "drop", { title = "Fur", items = fur, flags = { repeatable = true } }),
        q(12, "drop", { title = "Fur", items = fur, flags = { repeatable = true } }) }, me, names)
    local byId = {}
    for _, r in ipairs(rows) do byId[r.id] = r end
    -- red under: the log asked for a quest you have not taken, or one ready to turn in
    assertEqual(table.concat(asked, ","), "1,11")
    assertEqual(byId[1].progress[1].have, 1); assertNil(byId[2].progress); assertNil(byId[3].progress)
    assertEqual(byId[11].progress[1].have, 11, "the grouped row carries its in-log quest's progress")
end)

test("npc model: repeatables with one title become one row, every id kept; on ask each its own", function()
    local NPC = model()
    local function silk(id) return q(id, "ends", { title = "A Donation", flags = { repeatable = true } }) end
    local state = { [12] = "log" }
    local me = { questState = function(id) return state[id] or "todo" end }
    local rows = NPC.LiveQuests({ silk(13), silk(11), silk(12), q(1, "gives") }, me)
    -- a grouped repeatable in your log sorts with the in-log quests (NS-IS-02: in your log first)
    assertEqual(#rows, 2); assertEqual(rows[1].count, 3); assertEqual(table.concat(rows[1].ids, ","), "11,12,13")
    assertEqual(rows[1].id, 11); assertEqual(rows[1].status, "log", "the best status among them")
    state[12] = nil
    rows = NPC.LiveQuests({ silk(13), silk(11), silk(12), q(1, "gives") }, me)
    -- red under: a grouped repeatable not in your log sorted before the rest
    assertEqual(rows[2].count, 3, "not in your log: last")
    me.groupRepeat = false
    assertEqual(#NPC.LiveQuests({ silk(13), silk(11), silk(12) }, me), 3)
end)

test("npc model: the kit's gnoll: its gone quest left out, its giver and drop quests kept", function()
    local NS = loaded()
    local s = NS.NPCSearch.StaticFacts(IDS.gnoll, ctxOf(NS))
    local rows, hidden = NS.NPCSearch.LiveQuests(s.quests, { level = 30, faction = "A", race = 1, class = 1 })
    assertEqual(hidden, 1, "the lost errand (qgone)")
    local byId = {}
    for _, r in ipairs(rows) do byId[r.id] = r end
    assertEqual(byId[IDS.errand].relation, "gives"); assertEqual(byId[IDS.fangs].relation, "drop")
    assertTrue(byId[IDS.fangs].repeatable)
end)

-- ── drops, live ─────────────────────────────────────────────────────────────────────────────

local function drop(id, chance, extra)
    local row = { id = id, chance = chance, quality = 1, quests = {} }
    for k, v in pairs(extra or {}) do row[k] = v end
    return row
end

test("npc model: in-log quest drops always first and their quest named, then by chance", function()
    local NPC = model()
    local quests = { { id = 50, title = "Fangs", inLog = true }, { id = 51, title = "Other", inLog = false } }
    local drops = { drop(1, 0.9), drop(2, 0.1, { quests = { 50 } }), drop(3, 0.5, { quests = { 51 } }), drop(4, nil),
        drop(5, 0.2, { quests = { 99 } }) }
    local rows = NPC.LiveDrops(drops, quests, {})
    -- red under: the in-log drop ranked by its chance alone
    assertEqual(ids(rows), "2,1,3,5,4")
    assertEqual(rows[1].forQuest.title, "Fangs"); assertTrue(rows[1].questDrop)
    assertTrue(rows[3].questDrop); assertNil(rows[3].forQuest)
    assertFalse(rows[4].questDrop, "a quest the player does not see is no quest drop")
end)

test("npc model: the drop orders: quality, value, quests first", function()
    local NPC = model()
    local drops = { drop(1, 0.9, { quality = 1, perKill = 1 }), drop(2, 0.1, { quality = 4, perKill = 50 }),
        drop(3, 0.5, { quality = 2, perKill = 5, quests = { 7 } }) }
    local quests = { { id = 7, inLog = false } }
    assertEqual(ids(NPC.LiveDrops(drops, quests, { order = "quality" })), "2,3,1")
    assertEqual(ids(NPC.LiveDrops(drops, quests, { order = "value" })), "2,3,1")
    assertEqual(ids(NPC.LiveDrops(drops, quests, { order = "quests" })), "3,1,2")
    assertEqual(ids(NPC.LiveDrops(drops, quests, { order = "nonsense" })), "1,3,2", "an unknown order is chance")
end)

test("npc model: gray drops left out on ask unless a quest wants them; badges on the shown rows only", function()
    local NPC = model()
    local asked = {}
    local drops = { drop(1, 0.9, { quality = 0 }), drop(2, 0.5, { quality = 0, quests = { 7 } }), drop(3, 0.4), drop(4, 0.3) }
    local rows = NPC.LiveDrops(drops, { { id = 7 } }, { hideGray = true, rows = 2,
        badge = function(id) asked[#asked + 1] = id; return { verdict = "keep" } end })
    assertEqual(ids(rows), "2,3,4")
    -- red under: a badge worked out for every drop on a hover
    assertEqual(table.concat(asked, ","), "2,3"); assertEqual(rows[1].badge.verdict, "keep"); assertNil(rows[3].badge)
end)

test("npc model: still need: collectibles past the shown rows, any chance", function()
    local NPC = model()
    local rows = { drop(1, 0.9, { classID = 9 }), drop(2, 0.5, { classID = 15, subclassID = 2 }), drop(3, 0.01, { classID = 9 }),
        drop(4, 0.01, { classID = 2 }), drop(5, nil, { classID = 15, subclassID = 5 }) }
    local new = { [1] = true, [3] = true, [4] = true, [5] = true }
    local need = NPC.StillNeed(rows, { rows = 1, collect = function(id) return new[id] == true end })
    -- red under: a weapon (class 2) asked of the collection part, or a shown row listed again
    assertEqual(ids(need), "3,5")
    assertEqual(#NPC.StillNeed(rows, {}), 0, "no collection read: nothing")
end)

-- ── vendor, trainer, skinning ───────────────────────────────────────────────────────────────

test("npc model: the vendor's best three: a recipe you lack, a reagent you use, supplies for your level", function()
    local NPC = model()
    local stock = {
        { id = 1, name = "Junk", classID = 15 },
        { id = 2, name = "Arrow", classID = 6, requiredLevel = 10 },
        { id = 3, name = "Big Arrow", classID = 6, requiredLevel = 40 },
        { id = 4, name = "Thread", classID = 7, reagentOf = { 100 } },
        { id = 5, name = "Pattern", classID = 9, limited = true },
        { id = 6, name = "Bread", classID = 0, subclassID = 5, requiredLevel = 15 },
    }
    local me = { level = 20, knows = function(s) return s == 100 end, collect = function(id) return id == 5 end }
    local v = NPC.LiveVendor(stock, me)
    assertEqual(v.count, 6)
    -- red under: the higher-level arrow as a supply, or the recipe not first
    assertEqual(ids(v.rows), "5,4,6,2,3,1")
    assertEqual(ids(v.best), "5,4,6"); assertTrue(v.best[1].limited); assertEqual(v.best[1].tier, 1)
    assertEqual(v.rows[6].tier, 4)
end)

test("npc model: a trainer's counts: learnable now, and the next one", function()
    local NPC = model()
    local trains = { kind = "professions", spells = {
        { id = 1, level = 5, skillLine = 990, skill = 1 }, { id = 2, level = 10, skillLine = 990, skill = 50 },
        { id = 3, level = 10, skillLine = 990, skill = 75 }, { id = 4, level = 40, skillLine = 990, skill = 1 } } }
    local me = { level = 20, ranks = { [990] = 60 }, knows = function(id) return id == 1 end }
    local t = NPC.TrainerCounts(trains, me)
    assertEqual(t.total, 4); assertEqual(t.now, 1); assertEqual(t.next.id, 3)
    me.ranks = {}
    assertEqual(NPC.TrainerCounts(trains, me).now, 0, "no profession: nothing learnable")
    -- a class trainer of another class teaches you nothing
    local class = { kind = "class", class = 2, spells = { { id = 9, level = 1 } } }
    assertEqual(NPC.TrainerCounts(class, { level = 10, class = 1 }).now, 0)
    assertEqual(NPC.TrainerCounts(class, { level = 10, class = 2 }).now, 1)
    assertNil(NPC.TrainerCounts(nil, me)); assertNil(NPC.TrainerCounts({ spells = {} }, me))
end)

test("npc model: the kit's artisan and mentor through Trains", function()
    local NS = loaded()
    local NPC = NS.NPCSearch
    local s = NPC.StaticFacts(IDS.artisan, ctxOf(NS))
    local t = NPC.TrainerCounts(s.trains, { level = 15, ranks = { [990] = 60 }, knows = function() return false end })
    assertEqual(t.total, 2); assertEqual(t.now, 1); assertEqual(t.next.id, IDS.brewTwo)
end)

test("npc model: skinning facts from the creature's levels and your rank", function()
    local NPC = model()
    local sk = NPC.Skinning({ skins = { { id = 1 } }, npc = { minLevel = 30, maxLevel = 31 } }, { ranks = { [393] = 140 } })
    assertEqual(sk.need, 150); assertEqual(sk.needMax, 155); assertEqual(sk.yours, 140)
    assertNil(NPC.Skinning({ skins = {}, npc = {} }, {}))
end)

test("npc model: Live adds every live part and leaves the static facts alone", function()
    local NS = loaded()
    local NPC = NS.NPCSearch
    local s = NPC.StaticFacts(IDS.stalker, ctxOf(NS))
    local before = s.drops
    local f = NPC.Live(s, { level = 30, ranks = { [393] = 150 }, faction = "A", race = 1, class = 1 })
    assertTrue(f.drops ~= before); assertTrue(s.drops == before, "the kept table untouched")
    assertEqual(#f.drops, 2); assertEqual(f.skinning.yours, 150)
    assertNil(f.vendorLive); assertNil(f.trainer)
end)

-- ── related and the quest view ──────────────────────────────────────────────────────────────

test("npc model: related: others dropping its quest items, the family in its zone, the same name", function()
    local NS = loaded()
    local NPC = NS.NPCSearch
    local s = NPC.StaticFacts(IDS.stalker, ctxOf(NS))
    local r = NPC.Related(s, NS.ForeverDB)
    -- the gnoll drops the fang too, and is a "Fixture" with a spot on mapA, one of the stalker's maps
    assertEqual(ids(r.questItems), tostring(IDS.gnoll)); assertEqual(r.questItems[1].item, IDS.fang)
    assertEqual(ids(r.family), tostring(IDS.gnoll))
    assertEqual(#r.sameName, 0)
    -- the same name at another level, on an invented reader
    local db = {
        SearchNPCs = function() return { { id = 1, name = "Odd Wolf", minLevel = 5 }, { id = 3, name = "odd wolf", minLevel = 9 },
            { id = 2, name = "Odd Wolf", minLevel = 1 }, { id = 4, name = "Odd Bear" } } end,
    }
    r = NPC.Related({ id = 1, npc = { name = "Odd Wolf" }, zones = {} }, db)
    assertEqual(ids(r.sameName), "2,3"); assertEqual(#r.family, 0, "no zone of its own: no family")
    assertEqual(#NPC.Related({ id = 1 }, db).sameName, 0)
end)

test("npc model: the quest view: faction, named givers and enders, objective droppers", function()
    local NS = loaded()
    local NPC = NS.NPCSearch
    local v = NPC.QuestStatic(IDS.fangs, ctxOf(NS))
    assertEqual(v.title, "Fixture Fangs"); assertEqual(v.faction, "A")
    assertEqual(v.givers[1].name, "Fixture Vendor"); assertEqual(v.enders[1].id, IDS.vendor)
    assertEqual(#v.objectives.items, 1)
    assertEqual(ids(v.objectives.items[1].droppers), IDS.stalker .. "," .. IDS.gnoll)
    assertEqual(NPC.QuestStatus(v, { level = 20 }), "later"); assertEqual(NPC.QuestStatus(v, { level = 30 }), "available")
    assertNil(NPC.QuestStatic(1, ctxOf(NS))); assertNil(NPC.QuestStatic(IDS.fangs, { fdb = "missing" }))
end)

-- ── the quest-log read ──────────────────────────────────────────────────────────────────────

test("compat search: QuestLogIDs reads C_QuestLog's entries, else the 1.12-style log; headers and secrets skipped", function()
    local NS, _, m = T.newAddon()
    m.issecretvalue = function(v) return T.isSecret(v) end
    local Compat = NS.Compat
    m.C_QuestLog = { GetNumQuestLogEntries = function() return 4 end, GetInfo = function(i)
        if i == 1 then return { isHeader = true, questID = 0 } end
        if i == 2 then return { questID = 11 } end
        if i == 3 then return { questID = T.secret(12) } end
        if i == 4 then error("boom") end
    end }
    local set = Compat.QuestLogIDs()
    assertTrue(set[11]); assertNil(set[12]); assertNil(set[0])
    m.C_QuestLog = nil
    m.GetNumQuestLogEntries = function() return 3 end
    m.GetQuestLogTitle = function(i)
        if i == 1 then return "Zone", nil, nil, 1 end
        if i == 2 then return "Seven", 10, nil, nil, nil, nil, nil, 7 end
        if i == 3 then return "Eight", 10, nil, false, nil, nil, nil, "x" end
    end
    set = Compat.QuestLogIDs()
    assertTrue(set[7]); assertEqual(next(set, next(set)), nil, "one id")
    m.GetNumQuestLogEntries = nil
    -- red under: an empty set answered when nothing reads (every quest would read as not in the log)
    assertNil(Compat.QuestLogIDs())
end)

-- ── the cached glue ─────────────────────────────────────────────────────────────────────────

test("npc search: Get keeps the static facts per creature; the item cache's Invalidate empties them", function()
    local NS, m = loaded()
    local NPC = NS.NPCSearch
    local f = NPC.Get(IDS.stalker, { badge = false })
    assertEqual(f.npc.name, "Fixture Stalker")
    local kept = NPC.Kept(IDS.stalker)
    assertTrue(kept ~= nil)
    NPC.Get(IDS.stalker, { badge = false })
    assertTrue(NPC.Kept(IDS.stalker) == kept, "the same static table")
    -- the badge is the item tooltip's verdict (IVD.For), on the shown rows only; never for an item
    -- the client has not loaded (NS-FIX-10: it would read a Hold its tooltip contradicts)
    f = NPC.Get(IDS.stalker, { rows = 1 })
    assertNil(f.drops[1].badge, "the client has not loaded the drop: no badge yet")
    assertTrue(f.drops[1].badgePending == true)
    m.addItem("item:" .. f.drops[1].id, { name = "Fixture Fang", quality = 1, ilvl = 30, classID = 12, subClassID = 0 })
    local info = m.C_Item.GetItemInfo
    m.C_Item.GetItemInfo = function(x) return info(type(x) == "number" and "item:" .. x or x) end
    f = NPC.Get(IDS.stalker, { rows = 1 })
    assertTrue(type(f.drops[1].badge) == "table" and type(f.drops[1].badge.verdict) == "string", "a verdict badge")
    assertNil(f.drops[2].badge)
    -- red under: a Full load (IS.Invalidate) leaving creature facts read without Full's rows
    NS.ItemSearch.Invalidate()
    -- the indexes built stay to answer from while a rebuild steps (NS-FIX-3)
    assertNil(NPC.Kept(IDS.stalker)); assertTrue(NPC.Prepared())
    assertNil(NPC.Get("x"))
end)

test("npc search: nothing is kept before ForeverDB loads, or when a lookup was refused in combat", function()
    local NS, m = loaded{ unprepared = true }
    local NPC = NS.NPCSearch
    m.inCombat = true
    assertFalse(NPC.Prepare(), "never in combat")
    local f = NPC.Get(IDS.stalker, { badge = false })
    assertTrue(f ~= nil)
    assertNil(NPC.Kept(IDS.stalker), "a partial answer is not kept")
    m.inCombat = false
    assertTrue(NPC.Prepare())
    NPC.Get(IDS.stalker, { badge = false })
    assertTrue(NPC.Kept(IDS.stalker) ~= nil)
end)

test("npc search: the quest log set is read once per QUEST_LOG_UPDATE and decides in-log", function()
    local NS, m = loaded()
    local NPC = NS.NPCSearch
    local reads, log = 0, { [IDS.fangs] = true }
    m.C_QuestLog = {
        GetNumQuestLogEntries = function() reads = reads + 1; return 1 end,
        GetInfo = function() local id = next(log); return id and { questID = id } or nil end,
        IsQuestFlaggedCompleted = function() return false end,
    }
    m.fireEvent("QUEST_LOG_UPDATE")
    assertEqual(NPC.QuestState(IDS.fangs), "log"); assertEqual(NPC.QuestState(IDS.errand), "todo")
    assertEqual(reads, 1, "one read for both asks")
    log = {}
    assertEqual(NPC.QuestState(IDS.fangs), "log", "no update heard yet")
    m.fireEvent("QUEST_LOG_UPDATE")
    assertEqual(NPC.QuestState(IDS.fangs), "todo"); assertEqual(reads, 2)
    -- the stalker's fang is the in-log quest's drop: first, its quest named
    log = { [IDS.fangs] = true }
    m.fireEvent("QUEST_LOG_UPDATE")
    m.UnitFactionGroup = function() return "Alliance" end
    local f = NPC.Get(IDS.stalker, { badge = false })
    assertEqual(f.drops[1].id, IDS.fang); assertEqual(f.drops[1].forQuest.id, IDS.fangs)
    local v = NPC.Quest(IDS.fangs)
    assertEqual(v.status, "log"); assertTrue(v.inLog)
    assertNil(NPC.Quest(1)); assertNil(NPC.Quest("x"))
end)

test("npc search: the related groups are kept per creature", function()
    local NS = loaded()
    local NPC = NS.NPCSearch
    local r = NPC.RelatedOf(IDS.stalker)
    assertEqual(ids(r.questItems), tostring(IDS.gnoll))
    assertTrue(NPC.RelatedOf(IDS.stalker) == r)
    assertNil(NPC.RelatedOf("x"))
end)
