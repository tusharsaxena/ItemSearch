-- tests/test_item_search.lua — Search Master's model, ForeverDB's first-use load and the
-- profession-window learner (DropWatcher#17, Item Search spec §1, §2, §4.2 B, §4.3). Every
-- ForeverDB value here is the kit fake's invented data (tests/_kit/mock_foreverdb.lua) or invented
-- below; the shipped recipe table is Blizzard client DB2 data (LibKa0s-Recipes-1.0, NS.Recipes).

local T = _G.IS_TEST
local test, assertEqual, assertTrue, assertFalse, assertNil =
    T.test, T.assertEqual, T.assertTrue, T.assertFalse, T.assertNil

local FDB = dofile("tests/_kit/mock_foreverdb.lua")
local IDS = FDB.IDS


local function IS() return T.newAddon().ItemSearch end

-- ── the pure model ──────────────────────────────────────────────────────────────────────────

test("item search: the skill-up color is orange, yellow, green, gray at the classic breakpoints", function()
    local S = IS()
    assertEqual(S.Green(55, 95), 75, "floor((yellow + gray) / 2)")
    assertEqual(S.Green(30, 61), 45)
    local seen = {}
    for _, rank in ipairs({ 1, 54, 55, 74, 75, 94, 95, 300 }) do seen[#seen + 1] = S.SkillColor(rank, 55, 95) end
    -- red under: a green from yellow + 10, or a gray only past the gray rank
    assertEqual(table.concat(seen, ","), "orange,orange,yellow,yellow,green,green,gray,gray")
    assertNil(S.SkillColor(nil, 55, 95), "no rank: the player lacks the profession")
    assertNil(S.SkillColor(100, 0, 0), "no breakpoints in the table")
    assertNil(S.SkillColor(100, nil, nil), "a learned recipe has none")
end)

test("item search: a race or class mask lets in its bits, and nil or 0 means any", function()
    local S = IS()
    -- 5 = bits 1 and 3
    assertTrue(S.MaskAllows(5, 1)); assertFalse(S.MaskAllows(5, 2)); assertTrue(S.MaskAllows(5, 3))
    assertFalse(S.MaskAllows(5, 4))
    assertTrue(S.MaskAllows(nil, 2)); assertTrue(S.MaskAllows(0, 2)); assertTrue(S.MaskAllows(5, nil))
    assertTrue(S.MaskAllows(2 ^ 10, 11), "a high bit")
end)

-- FU-IS-RACEBIT: a quest's race mask is set by the client's playable-race bit, id - 1 for every
-- playable race but Skyborne's (95, Alliance, bit 32; 96, Horde, bit 33). The masks are bit patterns,
-- no ForeverDB row: 2^32 + 77 is races 1, 3, 4 and 7 with Alliance Skyborne, 2^33 + 178 races 2, 5,
-- 6 and 8 with Horde Skyborne.
test("item search: a race mask reads Skyborne's own bits, 32 and 33, past 2^32 exactly (FU-IS-RACEBIT)", function()
    local NS = T.newAddon()
    local S, Compat = NS.ItemSearch, NS.Compat
    local alliance, horde = 2 ^ 32 + 77, 2 ^ 33 + 178
    assertEqual(Compat.RaceBit(1), 0); assertEqual(Compat.RaceBit(37), 36)
    assertEqual(Compat.RaceBit(95), 32); assertEqual(Compat.RaceBit(96), 33)
    assertNil(Compat.RaceBit(nil)); assertNil(Compat.RaceBit(0)); assertNil(Compat.RaceBit("x"))
    -- red under: race 95 tested at bit 94
    assertTrue(S.RaceAllows(alliance, 1)); assertTrue(S.RaceAllows(alliance, 95))
    assertFalse(S.RaceAllows(alliance, 2)); assertFalse(S.RaceAllows(alliance, 96))
    assertTrue(S.RaceAllows(horde, 96)); assertTrue(S.RaceAllows(horde, 2))
    assertFalse(S.RaceAllows(horde, 95)); assertFalse(S.RaceAllows(horde, 1))
    assertTrue(S.RaceAllows(nil, 95)); assertTrue(S.RaceAllows(0, 95)); assertTrue(S.RaceAllows(alliance, nil))
    -- a class mask keeps bit id - 1, exact past 2^32
    assertTrue(S.MaskAllows(2 ^ 40 + 1, 41)); assertFalse(S.MaskAllows(2 ^ 40 + 1, 40)); assertTrue(S.MaskAllows(2 ^ 40 + 1, 1))
end)

test("item search: SF-DW-01's percent and source merge moved here, and the retired chip's module is gone", function()
    local NS = T.newAddon()
    local S = NS.ItemSearch
    assertEqual(S.Percent(0.25), "25%"); assertEqual(S.Percent(0.05), "5.0%"); assertNil(S.Percent(0))
    assertEqual(S.Percent(0.0002), "<0.1%")
    -- red under: modules/ItemSources.lua still loaded (the Sources chip is retired, spec §4.8)
    assertNil(NS.ItemSources, "no Sources chip module")
    local merged = S.MergeSources({ creatures = { { id = 5, chance = 0.25 }, { id = 6 } },
        objects = { { id = 7, chance = 1 } }, items = { { id = 9, chance = 0.25 } } })
    local ids = {}
    for i, s in ipairs(merged) do ids[i] = s.kind .. ":" .. s.id end
    -- red under: an unknown rate sorted before a known one, or a tie broken against creature first
    assertEqual(table.concat(ids, ","), "object:7,npc:5,item:9,npc:6")
    assertEqual(#S.MergeSources(nil), 0); assertEqual(#S.MergeSources("reshaped"), 0)
end)

-- An invented recipe reader in LibKa0s-Recipes-1.0's shape (Get, ByReagent in ascending spell
-- order): two recipes use reagent 900001.
local function recipes()
    local t = {
        recipes = {
            [800001] = { skillLine = 171, min = 1, yellow = 55, gray = 95, made = 900101, name = "Invented Draught",
                taught = 900201, taughtBy = { 900201, 900202 }, reagents = { [900001] = 2, [900002] = 1 } },
            [800002] = { skillLine = 129, min = 1, yellow = 30, gray = 60, made = 900102, name = "Invented Wrap",
                taught = 900203, reagents = { [900001] = 1 } },
        },
        byReagent = { [900001] = { 800001, 800002 }, [900002] = { 800001 } },
    }
    return {
        Get = function(spell) return t.recipes[spell] end,
        ByReagent = function(item) return t.byReagent[item] or {} end,
    }
end

test("item search: crafting rows are the table's recipes in ascending spell order, then the learned ones it lacks", function()
    local S = IS()
    local learned = {
        [800003] = { skillLine = 197, name = "Invented Cloak", made = 900103, reagents = { [900001] = 4 } },
        [800001] = { skillLine = 171, name = "Stale copy", reagents = { [900001] = 9 } },   -- the table has it
        [800004] = { skillLine = 197, name = "Unrelated", reagents = { [900009] = 1 } },
    }
    local rows = S.CraftingRows(900001, recipes(), learned)
    local got = {}
    for i, r in ipairs(rows) do got[i] = ("%d:%s:%s"):format(r.spell, r.name, tostring(r.count)) end
    -- red under: a learned entry the table covers shown twice, or one for another reagent shown
    assertEqual(table.concat(got, ","), "800001:Invented Draught:2,800002:Invented Wrap:1,800003:Invented Cloak:4")
    assertEqual(rows[1].yellow .. "/" .. rows[1].green .. "/" .. rows[1].gray, "55/75/95")
    assertEqual(rows[1].made, 900101); assertFalse(rows[1].learned); assertTrue(rows[3].learned)
    assertNil(rows[3].yellow, "a learned recipe has no breakpoints")
    -- ISR3-DW-08: the recipe items, every one when several teach it, else the table's one; none learned
    assertEqual(rows[1].taught, 900201); assertEqual(table.concat(rows[1].taughtBy, ","), "900201,900202")
    assertEqual(rows[2].taught, 900203); assertNil(rows[2].taughtBy, "one recipe item: no list")
    assertNil(rows[3].taught, "a recipe the profession window learned has no recipe item")
    assertEqual(#S.CraftingRows(900001, nil, nil), 0, "no table (Retail) and nothing learned")
end)

-- A reader in LibKa0s-ForeverDB-1.0's shape over invented answers, counting every call.
local function fakeDB()
    local db = { calls = 0 }
    local answers = {
        ItemSources = { creatures = { { id = 11, chance = 0.25 }, { id = 12 } }, objects = { { id = 13, chance = 1 } },
            items = { { id = 14, chance = 0.05 } }, vendors = { 15, 16 }, worldMinLevel = 8 },
        QuestsForItem = { { id = 21, title = "Q Any", level = 5 }, { id = 22, title = "Q Race 2", level = 6, races = 2 },
            { id = 23, title = "Q Class 1", level = 7, classes = 1, preQuests = { 21 } } },
        RewardFrom = { { id = 24, title = "Q Reward", level = 9 } },
        StartsQuest = { id = 25, title = "Q Start", level = 10 },
        SkinnedFrom = { { id = 11, name = "Invented Beast", chance = 0.5 }, { id = 17 } },
    }
    local npcs = { [11] = { name = "Invented Beast", minLevel = 10, maxLevel = 12 }, [15] = { name = "Invented Vendor" } }
    local objects = { [13] = { id = 13, name = "Invented Chest" } }
    local items = { [900001] = { id = 900001, name = "Invented Herb", quality = 1, icon = 7 }, [14] = { name = "Invented Box" } }
    local function count(fn) return function(...) db.calls = db.calls + 1; return fn(...) end end
    for name, answer in pairs(answers) do db[name] = count(function() return answer end) end
    db.NPC = count(function(id) return npcs[id] end)
    db.Item = count(function(id) return items[id] end)
    db.Object = count(function(id) return objects[id] end)
    db.VendorPrice = count(function() return 1200, 16 end)
    db.VendorPriceAt = count(function(npc) if npc == 16 then return 1200, "vp" end return nil, nil end)
    return db
end

local function staticCtx(db, over)
    local ctx = { fdb = "loaded", db = db, recipes = recipes(), race = 1, class = 2,
        clientItem = function(id) return { id = id, name = "Client Herb", link = "item:" .. id, quality = 2 } end }
    for k, v in pairs(over or {}) do ctx[k] = v end
    return ctx
end

test("item search: the static facts read ForeverDB's drops, vendors, quests and also-rows when loaded", function()
    local S = IS()
    local f = S.Static(900001, staticCtx(fakeDB()))
    local drops = {}
    for i, d in ipairs(f.drops) do drops[i] = ("%s=%s"):format(d.name, tostring(d.chance)) end
    assertEqual(table.concat(drops, ","), "Invented Chest=1,Invented Beast=0.25,Invented Box=0.05,Creature 12=nil")
    assertEqual(f.drops[2].minLevel .. "-" .. f.drops[2].maxLevel, "10-12", "a creature's level range")
    assertTrue(f.drops[2].named); assertTrue(f.drops[1].named, "an object named through Object(id)")
    assertEqual(f.worldMinLevel, 8)
    assertEqual(f.vendors[1].name .. "," .. f.vendors[2].name, "Invented Vendor,Creature 16")
    -- round 3 spec §4.4: each vendor row carries its own price (VendorPriceAt), none for the first
    assertNil(f.vendorPrice, "no item-wide price")
    assertNil(f.vendors[1].price); assertEqual(f.vendors[2].price .. "/" .. f.vendors[2].priceOrigin, "1200/vp")
    local quests = {}
    for i, q in ipairs(f.quests) do quests[i] = q.title end
    -- red under: the race-2 quest kept for a race-1 player, or the class-1 quest dropped for class 2
    assertEqual(table.concat(quests, ","), "Q Any")
    assertEqual(f.rewardFrom[1].title, "Q Reward"); assertEqual(f.startsQuest.title, "Q Start")
    assertEqual(f.skinnedFrom[1].name .. "," .. f.skinnedFrom[2].name, "Invented Beast,Creature 17")
    -- ForeverDB's item row first, the client's fills what it lacks
    assertEqual(f.item.name, "Invented Herb"); assertEqual(f.item.link, "item:900001"); assertEqual(f.item.quality, 1)
    assertEqual(#f.crafting, 2); assertEqual(f.fdb, "loaded")
end)

test("item search: before the load (or without ForeverDB) the reader is never asked; crafting still answers", function()
    local S = IS()
    for _, state in ipairs({ "loading", "missing", "failed", "off" }) do
        local db = fakeDB()
        local f = S.Static(900001, staticCtx(db, { fdb = state }))
        -- red under: a read that asks ForeverDB before Search Master loaded it (spec §2)
        assertEqual(db.calls, 0, state .. ": no ForeverDB read")
        assertEqual(#f.drops + #f.vendors + #f.quests + #f.rewardFrom + #f.skinnedFrom, 0, state)
        assertNil(f.startsQuest); assertEqual(f.fdb, state)
        assertEqual(#f.crafting, 2, state .. ": the shipped table needs no ForeverDB")
        assertEqual(f.item.name, "Client Herb", state .. ": the client's cached item")
    end
    assertNil(S.Static(nil, {})); assertNil(S.Static(0, {})); assertNil(S.Facts("x", {}))
end)

test("item search: the live half adds quest states, known marks, ranks, colors and the drops past the shown", function()
    local S = IS()
    local static = S.Static(900001, staticCtx(fakeDB(), { race = 2, class = 1 }))
    assertEqual(#static.quests, 3, "race 2, class 1: every quest")
    local states = { [21] = "done", [22] = "log" }
    local f = S.Live(static, {
        questState = function(id) return states[id] or "todo" end,
        knows = function(spell) return spell == 800002 end,
        ranks = { [171] = 80 },
    })
    local q = {}
    for i, row in ipairs(f.quests) do q[i] = row.id .. "=" .. row.state end
    assertEqual(table.concat(q, ","), "21=done,22=log,23=todo")
    assertEqual(f.quests[3].preQuests[1], 21)
    assertEqual(f.crafting[1].color, "green", "Alchemy 80 against 55/75/95"); assertEqual(f.crafting[1].rank, 80)
    assertFalse(f.crafting[1].known); assertTrue(f.crafting[2].known)
    assertNil(f.crafting[2].color, "no First Aid rank"); assertNil(f.crafting[2].rank)
    assertEqual(f.ranks[171], 80, "the ranks ride along for the ranking's context")
    assertNil(f.dropMore, "the cap is the tooltip's (IS.Cap, feedback spec §7)")
    -- red under: the live half writing into the cached static facts
    assertNil(static.quests[1].state); assertNil(static.crafting[1].color); assertNil(static.ranks)
end)

-- ── the profession window's learner (pure) ──────────────────────────────────────────────────

test("item search: the learner keeps only recipes the table lacks, and counts what it changed", function()
    local S = IS()
    local shipped = recipes()
    local learned = {}
    local rows = {
        { spell = 800001, skillLine = 171, reagents = { [900001] = 2 }, name = "In the table" },
        { spell = 800005, skillLine = 197, reagents = { [900001] = 3 }, made = 900105, name = "Invented Robe" },
        { spell = "x", reagents = {} }, { spell = 800006 },
    }
    -- red under: a recipe the shipped table carries written to the account-wide store
    assertEqual(S.Learn.Merge(learned, rows, shipped, "1.60.1.1"), 1)
    assertNil(learned[800001]); assertNil(learned[800006], "no reagents, no entry")
    local e = learned[800005]
    assertEqual(("%d|%d|%d|%s|%s"):format(e.skillLine, e.reagents[900001], e.made, e.name, e.build), "197|3|900105|Invented Robe|1.60.1.1")
    rows[2].reagents[900001] = 7
    assertEqual(e.reagents[900001], 3, "the stored reagents are a copy")
    assertEqual(S.Learn.Merge(learned, { { spell = 800005, skillLine = 197, reagents = { [900001] = 3 }, made = 900105,
        name = "Invented Robe" } }, shipped, "1.60.1.1"), 0, "the same entry again changes nothing")
    assertEqual(S.Learn.Merge(learned, rows, shipped, "1.60.1.1"), 1, "a changed count rewrites it")
    assertEqual(S.Learn.Merge(learned, nil, shipped, "b"), 0); assertEqual(S.Learn.Merge(nil, rows, shipped, "b"), 0)
end)

test("item search: an entry the shipped table now covers is dropped from the learned store", function()
    local S = IS()
    local learned = { [800001] = { reagents = {} }, [800009] = { reagents = {} } }
    assertEqual(S.PruneLearned(learned, recipes()), 1)
    assertNil(learned[800001]); assertTrue(learned[800009] ~= nil)
    assertEqual(S.PruneLearned(learned, nil), 0)
end)

-- ── the client reads (core/CompatSearch.lua) ────────────────────────────────────────────────

local function compat()
    local NS, _, m = T.newAddon()
    m.issecretvalue = function(v) return T.isSecret(v) end
    return NS.Compat, m
end

test("compat search: a quest's log and completion reads, nil for no API or a secret", function()
    local Compat, m = compat()
    m.C_QuestLog = {
        GetLogIndexForQuestID = function(id) if id == 1 then return 4 end if id == 3 then return T.secret(1) end end,
        IsQuestFlaggedCompleted = function(id) return id == 2 end,
    }
    assertTrue(Compat.QuestInLog(1)); assertFalse(Compat.QuestInLog(2)); assertNil(Compat.QuestInLog(3), "secret")
    assertTrue(Compat.QuestDone(2)); assertFalse(Compat.QuestDone(1))
    m.C_QuestLog.GetLogIndexForQuestID = nil
    m.C_QuestLog.IsOnQuest = function(id) return id == 2 end
    assertTrue(Compat.QuestInLog(2), "IsOnQuest's rung")
    m.C_QuestLog = nil
    assertNil(Compat.QuestInLog(1)); assertNil(Compat.QuestDone(1)); assertNil(Compat.QuestInLog(nil))
end)

test("compat search: QuestReady tries ReadyForTurnIn, then IsComplete, then the log title's flag; each guarded", function()
    local Compat, m = compat()
    local said = {}
    m.C_QuestLog = {
        ReadyForTurnIn = function(id) said[#said + 1] = "ready"; if id == 1 then return true end if id == 2 then return false end
            if id == 3 then return T.secret(true) end if id == 4 then error("boom") end end,
        IsComplete = function(id) said[#said + 1] = "complete"; if id == 3 then return true end end,
    }
    -- red under: a rung that answers false ignored (ReadyForTurnIn decides when it answers)
    assertTrue(Compat.QuestReady(1)); assertFalse(Compat.QuestReady(2))
    assertEqual(table.concat(said, ","), "ready,ready", "IsComplete not asked once ReadyForTurnIn answered")
    -- red under: a secret or a raising rung taken as the answer, or raising out of the read
    assertTrue(Compat.QuestReady(3), "a secret answer falls to IsComplete")
    assertNil(Compat.QuestReady(4), "an error, then no answer anywhere: unknown")
    m.C_QuestLog.ReadyForTurnIn = nil
    assertTrue(Compat.QuestReady(3), "IsComplete's rung")
    -- the third rung: GetQuestLogIndexByID, then GetQuestLogTitle's sixth answer (1 complete)
    m.C_QuestLog = nil
    m.GetQuestLogIndexByID = function(id) if id == 7 then return 3 end if id == 8 then return 5 end if id == 9 then return T.secret(2) end end
    m.GetQuestLogTitle = function(i)
        if i == 3 then return "Seven", 10, 0, false, false, 1 end
        if i == 5 then return "Eight", 10, 0, false, false, nil end
    end
    assertTrue(Compat.QuestReady(7), "the log title's complete flag"); assertFalse(Compat.QuestReady(8))
    assertNil(Compat.QuestReady(9), "a secret index"); assertNil(Compat.QuestReady(10), "not in the log")
    m.GetQuestLogTitle = function() return "Seven", 10, 0, false, false, T.secret(1) end
    assertNil(Compat.QuestReady(7), "a secret flag")
    m.GetQuestLogIndexByID, m.GetQuestLogTitle = nil, nil
    assertNil(Compat.QuestReady(7), "no API at all"); assertNil(Compat.QuestReady(nil)); assertNil(Compat.QuestReady(T.secret(7)))
end)

test("compat search: QuestObjectives tries GetQuestObjectives, then GetQuestObjectiveInfo, then the leader board; each guarded (IR-IS-T2)", function()
    local Compat, m = compat()
    m.C_QuestLog = {
        GetQuestObjectives = function(id)
            if id == 1 then
                return { { text = "Invented Fang: 3/10", type = "item", finished = false, numFulfilled = 3, numRequired = 10 },
                    { text = "4/4 Fixture Stalker slain", type = "monster", finished = true },
                    { text = T.secret("hidden"), type = "item" } }
            end
            if id == 2 then return T.secret({}) end
            if id == 3 then error("boom") end
            return {}
        end,
    }
    local list, rung = Compat.QuestObjectives(1)
    assertEqual(rung, "GetQuestObjectives")
    assertEqual(#list, 2, "the secret text left out")
    assertEqual(list[1].name, "Invented Fang"); assertEqual(list[1].type, "item")
    assertEqual(list[1].have, 3); assertEqual(list[1].need, 10); assertFalse(list[1].finished)
    -- red under: the modern "a/b Name" text not split, or counts read only from the fields
    assertEqual(list[2].name, "Fixture Stalker slain"); assertEqual(list[2].have, 4); assertEqual(list[2].need, 4)
    assertTrue(list[2].finished)
    -- red under: a secret list or a raising rung taken as the answer, or raising out of the read
    assertNil(Compat.QuestObjectives(2)); assertNil(Compat.QuestObjectives(3)); assertNil(Compat.QuestObjectives(4))
    -- the second rung: GetQuestObjectiveInfo per slot, GetNumQuestObjectives' count
    m.GetQuestObjectiveInfo = function(id, i)
        if id == 2 and i == 1 then return "Thick Yeti Fur: 0/10", "item", false, 0, 10 end
        if id == 2 and i == 2 then return "Yeti slain: 2/8", "monster", false, T.secret(2), 8 end
    end
    m.C_QuestLog.GetNumQuestObjectives = function() return 2 end
    list, rung = Compat.QuestObjectives(2)
    assertEqual(rung, "GetQuestObjectiveInfo")
    assertEqual(#list, 2); assertEqual(list[1].name, "Thick Yeti Fur"); assertEqual(list[1].need, 10)
    assertEqual(list[2].have, 2, "a secret count falls back to the text's"); assertEqual(list[2].name, "Yeti slain")
    m.C_QuestLog.GetNumQuestObjectives = nil
    assertEqual(#(Compat.QuestObjectives(2)), 2, "no count API: slots until one answers no text")
    -- the third rung: the leader board's text through the log index
    m.GetQuestObjectiveInfo = nil
    m.C_QuestLog = nil
    m.GetQuestLogIndexByID = function(id) if id == 7 then return 3 end if id == 9 then return T.secret(4) end end
    m.GetNumQuestLeaderBoards = function(index) return index == 3 and 1 or 0 end
    m.GetQuestLogLeaderBoard = function(i, index) if i == 1 and index == 3 then return "Linen Cloth: 6/6", "item", 1 end end
    list, rung = Compat.QuestObjectives(7)
    assertEqual(rung, "GetQuestLogLeaderBoard")
    assertEqual(list[1].name, "Linen Cloth"); assertEqual(list[1].have, 6); assertTrue(list[1].finished, "1 is finished")
    assertNil(Compat.QuestObjectives(9), "a secret index"); assertNil(Compat.QuestObjectives(8), "not in the log")
    m.GetNumQuestLeaderBoards, m.GetQuestLogLeaderBoard, m.GetQuestLogIndexByID = nil, nil, nil
    assertNil(Compat.QuestObjectives(7), "no API at all"); assertNil(Compat.QuestObjectives(nil))
    assertNil(Compat.QuestObjectives(T.secret(7)))
end)

test("item search: a quest's state is done, then ready, then in the log, else not picked up", function()
    local NS, m = T.enableAddon{ mock = function(mm)
        dofile("tests/_kit/mock_foreverdb.lua").install(mm, { preset = "present" })
    end }
    local log, ready, done = {}, {}, {}
    m.C_QuestLog = {
        GetLogIndexForQuestID = function(id) if log[id] then return 1 end end,
        IsQuestFlaggedCompleted = function(id) return done[id] == true end,
        ReadyForTurnIn = function(id) return ready[id] == true end,
    }
    local state = NS.ItemSearch.Me().questState
    assertEqual(state(1), "todo")
    log[1] = true
    assertEqual(state(1), "log")
    ready[1] = true
    -- red under: no ready state (round 3 item 13: complete but not turned in reads as in the log)
    assertEqual(state(1), "ready")
    done[1] = true
    assertEqual(state(1), "done", "turned in beats every log read")
    log[2], ready[2] = nil, true
    assertEqual(state(2), "todo", "ready only counts for a quest in the log")
end)

test("compat search: the skill-line ranks answer a child line under its parent, else the professions", function()
    local Compat, m = compat()
    local lines = {
        { name = "Professions", isHeader = true },
        { name = "Leatherworking", rank = 120, skillID = 2945, parentSkillLineID = 165 },
        { name = "First Aid", rank = 75, skillID = 129 },
        T.secret({}),
    }
    m.C_SkillInfo = { GetNumSkillLines = function() return #lines end, GetSkillLineInfo = function(i) return lines[i] end }
    local r = Compat.SkillLineRanks()
    -- red under: the shipped table's vanilla id 165 missing Forever's child line's rank
    assertEqual(r[165], 120); assertEqual(r[2945], 120); assertEqual(r[129], 75)
    m.C_SkillInfo = nil
    m.GetProfessions = function() return 3, nil, nil, nil, 5 end
    m.GetProfessionInfo = function(i)
        if i == 3 then return "Alchemy", 1, 60, 75, 0, 0, 171 end
        return "Cooking", 1, 10, 75, 0, 0, 185
    end
    r = Compat.SkillLineRanks()
    assertEqual(r[171], 60); assertEqual(r[185], 10)
    m.GetProfessions, m.GetProfessionInfo = nil, nil
    assertNil(Compat.SkillLineRanks(), "no API")
end)

test("compat search: a known spell reads IsPlayerSpell, then C_SpellBook, then IsSpellKnown", function()
    local Compat, m = compat()
    m.IsPlayerSpell, m.IsSpellKnown = nil, nil
    m.C_SpellBook = nil
    assertNil(Compat.SpellKnown(5), "no reader")
    m.IsSpellKnown = function(id) return id == 5 end
    assertTrue(Compat.SpellKnown(5)); assertFalse(Compat.SpellKnown(6))
    m.IsPlayerSpell = function(id) return id == 6 end
    assertTrue(Compat.SpellKnown(6)); assertTrue(Compat.SpellKnown(5), "a later rung still says yes")
    m.IsPlayerSpell = function() return T.secret(true) end
    assertNil(Compat.SpellKnown(7), "a secret answer")
    assertNil(Compat.SpellKnown(nil))
end)

test("compat search: a cached item by id, the build, and the player's race and class ids", function()
    local Compat, m = compat()
    m.C_Item.GetItemInfo = function(id)
        if id == 900001 then return "Invented Herb", "item:900001", 1, 5, 0, "", "", 20, "", 7, 0, 7, 9 end
    end
    local it = Compat.ItemInfoByID(900001)
    assertEqual(("%s|%s|%d|%d|%d|%d|%d"):format(it.name, it.link, it.quality, it.itemLevel, it.icon, it.classID, it.subclassID),
        "Invented Herb|item:900001|1|5|7|7|9")
    assertNil(Compat.ItemInfoByID(900002), "not cached"); assertNil(Compat.ItemInfoByID(0))
    m.GetBuildInfo = function() return "1.60.1", "70938", "Nov 1 2026", 16001 end
    assertEqual(Compat.ClientBuild(), "1.60.1.70938")
    m.GetBuildInfo = nil
    assertNil(Compat.ClientBuild())
    m.UnitRace = function() return "Invented", "Invented", 3 end
    m.UnitClass = function() return "Invented", "INVENTED", 8 end
    local race, class = Compat.PlayerRaceClassIDs()
    assertEqual(race .. "/" .. class, "3/8")
    m.UnitRace, m.UnitClass = nil, nil
    race, class = Compat.PlayerRaceClassIDs()
    assertNil(race); assertNil(class)
end)

-- C_TradeSkillUI over invented recipes: 990901 makes 990950 from two reagents, 990902 has only a
-- modifying slot, 990903 is the shipped Linen Bandage.
local function tradeSkillUI(m)
    m.Enum = m.Enum or {}
    m.Enum.CraftingReagentType = { Modifying = 0, Basic = 1 }
    local schematics = {
        [990901] = { outputItemID = 990950, reagentSlotSchematics = {
            { reagentType = 1, quantityRequired = 2, reagents = { { itemID = 2589 } } },
            { reagentType = 1, quantityRequired = 1, reagents = { { itemID = 990960 } } } } },
        [990902] = { reagentSlotSchematics = { { reagentType = 0, quantityRequired = 1, reagents = { { itemID = 990961 } } } } },
        [3275] = { outputItemID = 1251, reagentSlotSchematics = {
            { reagentType = 1, quantityRequired = 1, reagents = { { itemID = 2589 } } } } },
    }
    m.C_TradeSkillUI = {
        ids = { 990901, 990902, 3275 },
        GetAllRecipeIDs = function() return m.C_TradeSkillUI.ids end,
        GetRecipeSchematic = function(id) return schematics[id] end,
        GetRecipeInfo = function(id) return { name = "Invented Recipe " .. id } end,
        GetTradeSkillLineForRecipe = function(id) if id == 990901 then return 2950, "Child", 129 end return 129 end,
    }
end

test("compat search: the profession window's recipes and their basic reagents", function()
    local Compat, m = compat()
    assertNil(Compat.TradeSkillRecipes(), "no C_TradeSkillUI")
    tradeSkillUI(m)
    local rows = Compat.TradeSkillRecipes()
    assertEqual(#rows, 2, "the modifying-only recipe is left out")
    local r = rows[1]
    assertEqual(("%d|%s|%d|%d|%d|%d"):format(r.spell, r.name, r.skillLine, r.made, r.reagents[2589], r.reagents[990960]),
        "990901|Invented Recipe 990901|129|990950|2|1")
    m.C_TradeSkillUI.ids = {}
    assertEqual(#Compat.TradeSkillRecipes(), 0, "no window open")
end)

-- ── on WoW Forever: the load ────────────────────────────────────────────────────────────────

-- The addon enabled with the kit's ForeverDB fake (`opts`); answers NS, the mock, the fake.
local function enabled(opts)
    local fake
    local NS, _, m = T.enableAddon{ mock = function(mm) fake = FDB.install(mm, opts or { preset = "present" }) end }
    return NS, m, fake
end

test("item search: the scheduler loads ForeverDB at the idle moment after login, once; nothing at file load, OnEnable or in PLAYER_ENTERING_WORLD's frame (performance-§14)", function()
    local NS, m, fake = enabled()
    local S = NS.ItemSearch
    -- red under: a load at file load, OnInitialize, OnEnable or PLAYER_LOGIN
    assertEqual(fake.loads, 0); assertEqual(S.State(), "loading")
    -- the wish is Search Master's own: idle for the base, the window's ask for Full
    local st = NS.ForeverDB.LoadStats()
    assertEqual(st.requests[NS.Constants.BRAND], "idle"); assertEqual(st.fullRequests[NS.Constants.BRAND], "use")
    m.fireLoadEvent("PLAYER_ENTERING_WORLD", true, false)
    -- red under: a load stacked in the login/PEW frame
    assertEqual(fake.loads, 0, "not in PLAYER_ENTERING_WORLD's frame")
    m.advance(NS.ForeverDB.LOAD_DELAY - 1)
    assertEqual(fake.loads, 0, "not before the idle moment")
    m.advance(2)
    assertEqual(fake.loads, 1, "the idle moment loads it"); assertEqual(S.State(), "loaded")
    m.fireLoadEvent("PLAYER_ENTERING_WORLD", false, false)
    m.advance(60)
    assertEqual(fake.loads, 1, "one load a session")
end)

test("item search: an ask before the idle moment asks the scheduler: the load lands on a later frame, never in the ask's own", function()
    local NS, m, fake = enabled()
    local S = NS.ItemSearch
    assertFalse(S.Ask(), "the ask never loads in its own frame")
    assertFalse(S.Ask(true))
    -- red under: IS.Ask loading ForeverDB synchronously (the window's open, a hover's post call)
    assertEqual(fake.loads, 0, "not inside the asking call")
    assertTrue((S.LoadPending()), "the ask waits for the scheduler's next frame")
    m.advance(0)
    assertEqual(fake.loads, 1, "two asks, one load"); assertEqual(S.State(), "loaded")
    assertFalse((S.LoadPending()))
    assertTrue(S.Ask(), "loaded already: the answer is true")
    m.advance(10)
    assertEqual(fake.loads, 1, "one load a session")
end)

test("item search: an ask in combat waits for the combat's end, and loads on a frame after the regen frame", function()
    local NS, m, fake = enabled()
    m.inCombat = true
    assertFalse(NS.ItemSearch.Ask())
    m.advance(0)
    -- red under: ForeverDB's 12 MB load in combat
    assertEqual(fake.loads, 0); assertEqual(NS.ItemSearch.State(), "loading")
    assertTrue(select(2, NS.ItemSearch.LoadPending()), "it waits for the combat's end")
    m.inCombat = false
    m.fireLoadEvent("PLAYER_REGEN_ENABLED")
    -- red under: a load stacked in the regen frame (performance-§14)
    assertEqual(fake.loads, 0, "not in the regen frame")
    m.advance(0)
    assertEqual(fake.loads, 1); assertEqual(NS.ItemSearch.State(), "loaded")
end)

test("item search: a read before the load never loads, and shows no ForeverDB facts", function()
    local NS, m, fake = enabled()
    local f = NS.ItemSearch.Get(IDS.blade)
    assertEqual(fake.loads, 0, "IS.Get never loads (spec §2)")
    assertEqual(f.fdb, "loading"); assertEqual(#f.drops, 0)
    NS.ItemSearch.Ask()
    m.advance(0)
    f = NS.ItemSearch.Get(IDS.blade)
    assertEqual(f.fdb, "loaded"); assertTrue(#f.drops > 0, "the cache was emptied when the state moved")
end)

test("item search: switched off entirely, nothing loads, not even at the idle moment; switched back on, the wish returns", function()
    local NS, m, fake = enabled()
    local p = NS.db.profile
    p.tooltip.enabled, p.window.enabled = false, false
    NS.ItemSearch.Refresh()
    assertEqual(NS.ForeverDB.LoadStats().requests[NS.Constants.BRAND], "never", "off: Search Master wants no load")
    m.fireLoadEvent("PLAYER_ENTERING_WORLD", true, false)
    -- red under: a load for a player who turned Search Master off
    assertFalse(NS.ItemSearch.Ask())
    m.advance(10)
    assertEqual(fake.loads, 0); assertEqual(NS.ItemSearch.State(), "off")
    p.window.enabled = true
    assertEqual(NS.ItemSearch.State(), "loading", "the window alone wants it")
    NS.ItemSearch.Refresh()
    assertEqual(NS.ForeverDB.LoadStats().requests[NS.Constants.BRAND], "idle", "on: the idle wish again")
    -- red under: a switch that loads ForeverDB in its own frame (clients-§11)
    assertEqual(fake.loads, 0, "a switch is not a load")
    m.advance(NS.ForeverDB.LOAD_DELAY + 1)
    assertEqual(fake.loads, 1, "the wish arms the idle delay from now: it loads a few seconds later")
end)

test("item search: test mode's canned reader stands in, so an ask under it asks nothing", function()
    local NS, m, fake = enabled()
    NS.ToggleTestMode()
    assertTrue(NS.IsTestMode(), "precondition: test mode on")
    -- red under: an ask that loads ForeverDB the canned reader does not need
    NS.ItemSearch.Ask()
    m.advance(0)
    assertEqual(fake.loads, 0)
    NS.ToggleTestMode()
    NS.ItemSearch.Ask()
    m.advance(0)
    assertEqual(fake.loads, 1, "test mode off: the next ask loads it")
end)

test("item search: without ForeverDB the state says so, nothing loads, and crafting still answers", function()
    for _, case in ipairs({ { preset = "missing", before = "missing", after = "failed", loads = 0 },
        { preset = "loadfails", before = "loading", after = "failed", loads = 1 },
        { preset = "reshaped", before = "loading", after = "failed", loads = 1 } }) do
        local NS, m, fake = enabled({ preset = case.preset })
        assertEqual(NS.ItemSearch.State(), case.before, case.preset)
        NS.ItemSearch.Ask()
        m.advance(0)
        assertEqual(fake.loads, case.loads, case.preset); assertEqual(NS.ItemSearch.State(), case.after, case.preset)
        NS.ItemSearch.Ask()
        m.advance(0)
        assertEqual(fake.loads, case.loads, case.preset .. ": a failed load is not tried again")
        -- Linen Cloth (2589) is a First Aid reagent in the shipped table
        local f = NS.ItemSearch.Get(2589)
        assertEqual(#f.drops, 0, case.preset); assertTrue(#f.crafting > 0, case.preset .. ": crafting from the table")
    end
end)

test("item search: before the load the state asks the adapter's Status() once a session, not once a hover (IS-SD-6)", function()
    for _, case in ipairs({ { preset = "present", state = "loading" }, { preset = "missing", state = "missing" } }) do
        local NS = enabled({ preset = case.preset })
        local FDBLib, status, calls = NS.ForeverDB, NS.ForeverDB.Status, 0
        FDBLib.Status = function(...) calls = calls + 1; return status(...) end
        for _ = 1, 5 do assertEqual(NS.ItemSearch.PeekState(), case.state, case.preset) end
        FDBLib.Status = status
        -- red under: stateNow calling Status() on every read (a new table each pre-load hover)
        assertTrue(calls <= 1, case.preset .. ": Status() read " .. calls .. " times in five")
    end
end)

test("item search: a stand-down withdraws the idle wish: no idle load, and the stand-up records it again", function()
    local NS, m, fake = enabled()
    NS.SchemaRuntime.Set("enabled", false)
    assertEqual(NS.ForeverDB.LoadStats().requests[NS.Constants.BRAND], "never", "stood down: no wish")
    m.fireLoadEvent("PLAYER_ENTERING_WORLD", true, false)
    m.advance(10)
    -- red under: an idle load for a stood-down Search Master
    assertEqual(fake.loads, 0, "stood down: no load")
    NS.SchemaRuntime.Set("enabled", true)
    assertEqual(NS.ForeverDB.LoadStats().requests[NS.Constants.BRAND], "idle", "stood up: the wish again")
    m.advance(NS.ForeverDB.LOAD_DELAY + 1)
    assertEqual(fake.loads, 1, "the wish arms the idle delay from the stand-up")
end)

test("item search: a stand-down withdraws Search Master's pending ask, so the armed load does not land; the stand-up asks again (IR-IS-ADOPT, #155)", function()
    local NS, m, fake = enabled()
    assertFalse(NS.ItemSearch.Ask())
    assertTrue((NS.ItemSearch.LoadPending()), "armed for the scheduler's next frame")
    NS.SchemaRuntime.Set("enabled", false)
    m.advance(0)
    -- red under: no WithdrawLoad at the stand-down (the 12 MB load lands for a stood-down Search Master)
    assertEqual(fake.loads, 0, "withdrawn: nothing loaded")
    NS.SchemaRuntime.Set("enabled", true)
    assertFalse(NS.ItemSearch.Ask(), "the stand-up's ask arms it again")
    m.advance(0)
    assertEqual(fake.loads, 1); assertEqual(NS.ItemSearch.State(), "loaded")
end)

-- Audit §5 item 2 (STEP, the audit's row 6): the indexes over the load are never built in the load's
-- frame nor beside each other. The item -> quests index is part of the library's stepped order (the
-- creature stepper's PrepareIndexesStep); the item-name index (no stepped form in the library) is
-- warmed once, in a frame of its own after the stepper is done, so a first search pays for neither.
test("item search: after the load the creature steps run first, then the item-name warm alone in a later frame, once", function()
    local NS, m, fake = enabled()
    local F = NS.ForeverDB
    local log, frameNo = {}, 0
    local step, search = F.PrepareIndexesStep, F.SearchItems
    F.PrepareIndexesStep = function(budget, ...)
        if (budget or 0) > 0 then log[#log + 1] = { frame = frameNo, what = "step" } end
        return step(budget, ...)
    end
    F.SearchItems = function(...)
        log[#log + 1] = { frame = frameNo, what = "names" }
        return search(...)
    end
    local loadedIn
    NS.ItemSearch.Ask()
    for i = 1, 40 do
        frameNo = i
        local before = fake.loads
        m.__fireTimers()
        if fake.loads > before then loadedIn = i end
    end
    assertTrue(loadedIn ~= nil, "loaded")
    local names, lastStep = {}, 0
    for _, e in ipairs(log) do
        if e.what == "names" then names[#names + 1] = e.frame else lastStep = math.max(lastStep, e.frame) end
        -- red under: an index build in the load's frame
        assertTrue(e.frame ~= loadedIn, e.what .. " in the load's frame")
    end
    -- red under: no warm (a first search builds the name index), or one per ask
    assertEqual(#names, 1, "the item-name index is warmed once")
    assertTrue(lastStep > 0, "the creature indexes stepped")
    -- red under: the warm beside a step (two builds stacked in one frame)
    assertTrue(names[1] > lastStep, ("the warm (frame %d) after the last step (frame %d)"):format(names[1], lastStep))
    NS.ItemSearch.Ask(); for _ = 1, 5 do m.__fireTimers() end
    assertEqual(#names, 1, "once a session")
end)

-- PL-R-ItemSearch review: the after-load work (the creature index steps, the item-name warm) is Search
-- Master's, so a load another addon made never runs it while Search Master is switched off or stood down;
-- a switch turned on, or the stand-up, runs it then.
local function countBuilds(NS)
    local F, n = NS.ForeverDB, { steps = 0, names = 0 }
    local step, search = F.PrepareIndexesStep, F.SearchItems
    F.PrepareIndexesStep = function(budget, ...)
        if (budget or 0) > 0 then n.steps = n.steps + 1 end
        return step(budget, ...)
    end
    F.SearchItems = function(...) n.names = n.names + 1; return search(...) end
    return n
end

local function otherAddonLoads(m)
    m.C_AddOns.LoadAddOn("ForeverDB")   -- another addon (TradeCraft, or the scheduler for another host)
    m.fireEvent("ADDON_LOADED", "ForeverDB")
end

test("item search: switched off, another addon's ForeverDB load builds no index; switched on, the after-load work runs", function()
    local NS, m = enabled()
    local n = countBuilds(NS)
    local p = NS.db.profile
    p.tooltip.enabled, p.window.enabled = false, false
    NS.ItemSearch.Refresh()
    otherAddonLoads(m)
    for _ = 1, 60 do m.__fireTimers() end
    -- red under: afterLoad with no Wanted check (the creature indexes and the name index built for a
    -- feature the player turned off)
    assertEqual(n.steps, 0, "no creature index step while off")
    assertEqual(n.names, 0, "no item-name warm while off")
    assertFalse(NS.NPCSearch.Prepared(), "no index build while off")
    p.window.enabled = true
    NS.ItemSearch.Refresh()
    for _ = 1, 60 do m.__fireTimers() end
    assertTrue(n.steps > 0, "switched on: the creature indexes step")
    assertEqual(n.names, 1, "switched on: the item-name index warmed once")
end)

test("item search: ForeverDB loaded by another addon while stood down: the stand-up runs the after-load work", function()
    local NS, m = enabled()
    local n = countBuilds(NS)
    NS.SchemaRuntime.Set("enabled", false)
    otherAddonLoads(m)
    for _ = 1, 10 do m.__fireTimers() end
    NS.SchemaRuntime.Set("enabled", true)
    for _ = 1, 60 do m.__fireTimers() end
    -- red under: STAND_UP queuing afterLoad only when load.done was already set (no notice() while
    -- stood down), so nothing ever arms the stepper or the name warm
    assertTrue(n.steps > 0, "the creature indexes step after the stand-up")
    assertEqual(n.names, 1, "the item-name index warmed after the stand-up")
end)

-- ── on WoW Forever: the facts against the kit fake ──────────────────────────────────────────

local function loaded(setup)
    local NS, m, fake = enabled()
    if setup then setup(m) end
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    NS.ForeverDB.Available()   -- ForeverDB loaded (the scheduler loads it; a lookup loads in the harness)
    return NS, m, fake
end

test("item search: the facts read the fake: drops, vendors, each vendor's price, the quest it rewards", function()
    local NS = loaded()
    local f = NS.ItemSearch.Get(IDS.blade)
    local drops = {}
    for i, d in ipairs(f.drops) do drops[i] = d.name .. "=" .. tostring(d.chance) end
    assertEqual(table.concat(drops, ","), "Fixture Crate=1,Fixture Gnoll=0.25,Fixture Coffer=0.05,Fixture Kobold=nil")
    assertEqual(f.drops[2].minLevel .. "-" .. f.drops[2].maxLevel, "10-12")
    assertEqual(f.worldMinLevel, 8)
    assertEqual(f.vendors[1].name .. "," .. f.vendors[2].name, "Fixture Vendor,Fixture Trainer")
    -- the kit's vendx price at the vendor, its vp price at the trainer (round 3 spec §4.4)
    assertEqual(f.vendors[1].price .. "/" .. f.vendors[1].priceOrigin, "1400/vendx")
    assertEqual(f.vendors[2].price .. "/" .. f.vendors[2].priceOrigin, "1200/vp")
    assertEqual(f.rewardFrom[1].title, "Fixture Errand"); assertEqual(f.item.name, "Fixture Blade")
    assertEqual(NS.ItemSearch.Get(IDS.letter).startsQuest.title, "Fixture Summons")
end)

test("item search: every quest the item ties to, once, with its relation (IS-9)", function()
    local S = IS()
    local links = S.QuestLinks({
        startsQuest = { id = 3, title = "Summons" },
        quests = { { id = 1, title = "Errand", minLevel = 8 }, { id = 3, minLevel = 12, state = "log" } },
        rewardFrom = { { id = 2, title = "Hunt" }, { id = 1 } },
    })
    local got = {}
    for i, q in ipairs(links) do got[i] = q.id .. "=" .. q.relation end
    -- red under: a quest listed twice, or the later relation winning over the earlier one
    assertEqual(table.concat(got, ","), "3=starts,1=used,2=reward")
    assertEqual(links[1].minLevel, 12, "the objective's fields merged into the started quest's row")
    assertEqual(links[1].state, "log"); assertEqual(links[1].title, "Summons")
    -- an objective a creature drops: Drop for quest
    assertEqual(S.QuestLinks({ drops = { { name = "Wolf" } }, quests = { { id = 5 } } })[1].relation, "drop")
    assertEqual(#S.QuestLinks(nil), 0)
    assertEqual(table.concat(S.RELATIONS, ","), "starts,drop,used,reward")
    assertTrue(S.IsQuestItem({ classID = 12 })); assertTrue(S.IsQuestItem({ bindType = 4 }))
    assertFalse(S.IsQuestItem({ classID = 7, bindType = 1 })); assertFalse(S.IsQuestItem(nil))
end)

test("item search: a reward's and a started quest's rows carry the quest's giver and minimum level (IS-9)", function()
    local NS = loaded()
    local f = NS.ItemSearch.Get(IDS.blade)
    -- red under: the reader's bare { id, title, level } (no mark by the minimum, no giver on the right)
    assertEqual(f.rewardFrom[1].minLevel, 8)
    assertEqual(f.rewardFrom[1].giver and f.rewardFrom[1].giver.name, "Fixture Gnoll")
    assertEqual(f.questLinks[1].relation, "reward"); assertTrue(f.questLinks[1].state ~= nil, "a live state")
    local letter = NS.ItemSearch.Get(IDS.letter)
    assertEqual(letter.startsQuest.minLevel, 12)
    assertEqual(letter.questLinks[1].relation, "starts")
end)

test("item search: the quests are filtered by the player's race and class, each with its live state", function()
    local states = {}
    local NS, m = loaded(function(mm)
        mm.UnitRace = function() return "R", "R", 1 end
        mm.UnitClass = function() return "C", "C", 4 end   -- class 4: the hunt's mask 9 (bits 1 and 4) lets it in
        mm.C_QuestLog = {
            GetLogIndexForQuestID = function(id) if states[id] == "log" then return 2 end end,
            IsQuestFlaggedCompleted = function(id) return states[id] == "done" end,
        }
    end)
    local f = NS.ItemSearch.Get(IDS.leather)
    local q = {}
    for i, row in ipairs(f.quests) do q[i] = row.title .. "=" .. row.state end
    assertEqual(table.concat(q, ","), "Fixture Errand=todo,Fixture Hunt=todo")
    states[IDS.errand], states[IDS.hunt] = "done", "log"
    f = NS.ItemSearch.Get(IDS.leather)
    q = {}
    for i, row in ipairs(f.quests) do q[i] = row.title .. "=" .. row.state end
    -- red under: the quest state cached with the item's facts (spec §4.3: read live)
    assertEqual(table.concat(q, ","), "Fixture Errand=done,Fixture Hunt=log")
    m.UnitRace = function() return "R", "R", 2 end
    NS.ItemSearch.Invalidate()
    q = {}
    for i, row in ipairs(NS.ItemSearch.Get(IDS.leather).quests) do q[i] = row.title end
    -- the errand's race mask 5 (bits 1 and 3) leaves race 2 out
    assertEqual(table.concat(q, ","), "Fixture Hunt")
    local skins = {}
    for i, s in ipairs(f.skinnedFrom) do skins[i] = s.name .. "=" .. tostring(s.chance) end
    assertEqual(table.concat(skins, ","), "Fixture Kobold=0.75,Fixture Gnoll=0.25")
end)

-- FU-IS-RACEBIT's safety net: a quest in your log is yours, whatever its race or class mask says. The
-- static facts keep the refused rows apart, so a quest accepted after the item was first read shows
-- without the cache emptied.
test("item search: a quest in your log shows though its race mask refuses you (FU-IS-RACEBIT)", function()
    local inLog = {}
    local NS = loaded(function(mm)
        mm.UnitRace = function() return "R", "R", 2 end
        mm.UnitClass = function() return "C", "C", 4 end
        mm.C_QuestLog = {
            GetLogIndexForQuestID = function(id) if inLog[id] then return 2 end end,
            IsQuestFlaggedCompleted = function() return false end,
        }
    end)
    local function quests()
        local f, q, links = NS.ItemSearch.Get(IDS.leather), {}, {}
        for i, row in ipairs(f.quests) do q[i] = row.title .. "=" .. row.state end
        for i, row in ipairs(f.questLinks) do links[i] = row.title .. "=" .. row.relation end
        return table.concat(q, ","), table.concat(links, ",")
    end
    local q = quests()
    assertEqual(q, "Fixture Hunt=todo", "the errand's race mask 5 (bits 1 and 3) leaves race 2 out")
    inLog[IDS.errand] = true
    local links
    q, links = quests()
    -- red under: a refused quest dropped from the cached static facts for good
    assertEqual(q, "Fixture Hunt=todo,Fixture Errand=log")
    assertTrue(links:find("Fixture Errand=", 1, true) ~= nil, links)
end)

test("item search: an item's facts are kept for the session; a repeat read asks ForeverDB nothing", function()
    local NS = loaded()
    NS.ItemSearch.Get(IDS.blade)
    local lib, calls = NS.ForeverDB, 0
    local orig = lib.ItemSources
    lib.ItemSources = function(...) calls = calls + 1; return orig(...) end
    NS.ItemSearch.Get(IDS.blade); NS.ItemSearch.Get(IDS.blade)
    lib.ItemSources = orig
    -- red under: every hover reading the database again
    assertEqual(calls, 0)
end)

test("item search: crafting from the shipped table, known through IsPlayerSpell, colored by the rank", function()
    local NS = loaded(function(mm)
        mm.C_SkillInfo = { GetNumSkillLines = function() return 1 end,
            GetSkillLineInfo = function() return { name = "First Aid", rank = 45, skillID = 129 } end }
        mm.IsPlayerSpell = function(id) return id == 3275 end
    end)
    local f = NS.ItemSearch.Get(2589)
    local bandage
    for _, r in ipairs(f.crafting) do if r.spell == 3275 then bandage = r end end
    -- Linen Bandage: First Aid, yellow 30, gray 60 in the shipped table, so green from 45
    assertEqual(bandage.skillLine, 129); assertEqual(bandage.color, "green"); assertEqual(bandage.rank, 45)
    assertTrue(bandage.known)
end)

-- ── on WoW Forever: the learner ─────────────────────────────────────────────────────────────

test("item search: the profession window teaches a recipe the table lacks, out of combat, after the burst", function()
    local NS, m = loaded(function(mm)
        tradeSkillUI(mm)
        mm.GetBuildInfo = function() return "1.60.1", "70938" end
    end)
    local S = NS.ItemSearch
    local before = #S.Get(2589).crafting
    m.fireEvent("TRADE_SKILL_SHOW"); m.fireEvent("TRADE_SKILL_LIST_UPDATE")
    assertTrue((S.Learn.Pending()), "one read queued for the burst")
    m.advance(1)
    local store = NS.db.global.learnedRecipes
    assertEqual(store[990901].build, "1.60.1.70938"); assertEqual(store[990901].reagents[2589], 2)
    -- red under: the shipped Linen Bandage written to the account-wide store
    assertNil(store[3275])
    local f = S.Get(2589)
    assertEqual(#f.crafting, before + 1, "the cache was emptied")
    assertTrue(f.crafting[#f.crafting].learned); assertEqual(f.crafting[#f.crafting].spell, 990901)
end)

test("item search: a profession read in combat waits for its end; switched off, nothing is read", function()
    local NS, m = loaded(tradeSkillUI)
    local S = NS.ItemSearch
    m.inCombat = true
    m.fireEvent("TRADE_SKILL_SHOW")
    m.advance(1)
    assertNil(NS.db.global.learnedRecipes and NS.db.global.learnedRecipes[990901])
    assertTrue(select(2, S.Learn.Pending()))
    m.inCombat = false
    m.fireEvent("PLAYER_REGEN_ENABLED")
    assertTrue(NS.db.global.learnedRecipes[990901] ~= nil)
    local p = NS.db.profile
    p.tooltip.enabled, p.window.enabled = false, false
    NS.db.global.learnedRecipes[990901] = nil
    m.fireEvent("TRADE_SKILL_SHOW")
    m.advance(1)
    -- red under: the window read while Search Master is off (spec §4.2 B)
    assertNil(NS.db.global.learnedRecipes[990901])
end)

test("item search: the first read of a session drops learned entries the shipped table covers", function()
    local NS = T.newAddon()
    _G.SearchMasterDB = { global = { learnedRecipes = {
        [3275] = { skillLine = 129, reagents = { [2589] = 1 } },
        [990901] = { skillLine = 129, reagents = { [2589] = 2 } },
    } } }
    NS.addon:OnInitialize()
    local store = NS.ItemSearch.Learned()
    assertNil(store[3275], "Linen Bandage is in the table now"); assertTrue(store[990901] ~= nil)
end)

-- ── objects with names (Item Search feedback spec §2, W15) ──────────────────────────────────

test("item search: same-named objects merge into one row: the highest chance, every id, creatures untouched", function()
    local S = IS()
    local merged = S.MergeNamedObjects({
        { kind = "object", id = 31, chance = 0.4, name = "Invented Chest", ids = { 31 } },
        { kind = "npc", id = 32, chance = 0.5, name = "Invented Chest" },
        { kind = "object", id = 33, chance = 0.6, name = "Invented Chest", ids = { 33 } },
        { kind = "object", id = 34, name = "Invented Chest", ids = { 34 } },
        { kind = "object", id = 35, chance = 0.1, name = "Invented Urn", ids = { 35 } },
    })
    local got = {}
    for i, r in ipairs(merged) do got[i] = ("%s:%d=%s"):format(r.kind, r.id, tostring(r.chance)) end
    -- red under: chances summed (1.0), the lowest kept (0.4), a creature of the same name folded in,
    -- or each spawn id its own row (the owner's six Large Solid Chests)
    assertEqual(table.concat(got, ","), "object:31=0.6,npc:32=0.5,object:35=0.1")
    assertEqual(table.concat(merged[1].ids, ","), "31,33,34", "every part's id, in list order")
    assertNil(merged[2].ids, "a creature carries no ids")
    assertEqual(#S.MergeNamedObjects(nil), 0)
end)

test("item search: an object with no name is dropped and counted, never an Object <id> row", function()
    local S = IS()
    local db = fakeDB()
    db.ItemSources = function()
        return { creatures = {}, objects = { { id = 13, chance = 1 }, { id = 41, chance = 0.9 }, { id = 42 } }, items = {} }
    end
    local f = S.Static(900001, staticCtx(db))
    local names = {}
    for i, d in ipairs(f.drops) do names[i] = d.name end
    -- red under: the stand-in "Object 41" (the owner's W15)
    assertEqual(table.concat(names, ","), "Invented Chest")
    assertEqual(f.unnamedObjects, 2)
    db.Object = nil
    assertEqual(#S.Static(900001, staticCtx(db)).drops, 0, "a reader without Object (minor 2) names none")
end)

test("item search: the fake's strongboxes are one row at the higher chance; the husk and the scrap go", function()
    local NS = loaded()
    local f = NS.ItemSearch.Get(IDS.relic)
    -- red under: the nameless husk (0.9) or scrap (0.8) shown, or two Fixture Strongbox rows
    assertEqual(#f.drops, 1)
    assertEqual(f.drops[1].name, "Fixture Strongbox"); assertEqual(f.drops[1].chance, 0.6)
    assertEqual(table.concat(f.drops[1].ids, ","), IDS.boxB .. "," .. IDS.boxA, "likeliest part first")
    assertEqual(f.unnamedObjects, 2)
end)

test("item search: an item's unnamed objects are logged once, when its facts are kept", function()
    local NS = loaded()
    local logged, real = 0, NS.Debug
    NS.Debug = function(cat, fmt, ...)
        if cat == "SEARCH" and tostring(fmt):find("unnamed object", 1, true) then logged = logged + 1 end
        return real(cat, fmt, ...)
    end
    for _ = 1, 3 do NS.ItemSearch.Get(IDS.relic) end
    NS.Debug = real
    -- red under: a log line per hover (the facts re-read while the item is not kept)
    assertEqual(logged, 1)
end)

test("item search: a merged object's window row unions its parts' spots and counts its kinds", function()
    local NS = T.newAddon()
    local ISC = NS.ItemSearchCells
    local spots = { [51] = { [7] = { { x = 0.1, y = 0.2 } } }, [52] = { [8] = { { x = 0.3, y = 0.4 }, { x = 0.5, y = 0.6 } } } }
    local rows = ISC.Drops({ drops = {
        { kind = "object", id = 51, ids = { 51, 52 }, name = "Invented Chest", named = true, chance = 0.5 },
    } }, {}, { spots = function(kind, id) return kind == "object" and spots[id] or nil end,
        mapName = function(map) return "Map " .. map end })
    -- red under: the first part's spots alone (map 7, one spot)
    assertEqual(rows[1].spot.map, 8, "the map with the most spots across both parts")
    assertEqual(rows[1].cells.zone.text, "Map 8 +1 zone")
    assertEqual(rows[1].cells.type.text, "Object ×2")
    local merged
    for _, r in ipairs(rows[1].tip.rows) do if r[1] == "Merged" then merged = r[2] end end
    assertEqual(merged, "2 kinds of Invented Chest")
end)
