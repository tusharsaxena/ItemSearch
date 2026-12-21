-- tests/test_npc_search_lazy.lua — a tab's rows built only when the tab is shown (IS13-8). ItemSearch#13's
-- measurement found most of a creature show's `rows` part in the Related tab: its "Drops your quest items"
-- lists every creature that drops a quest item the creature drops, 1,540 to 2,209 rows for Winterspring's
-- creatures, built on every show though one tab shows. A show now builds the shown tab's rows alone;
-- another tab's are built the first time it is selected and kept for that subject build, and each tab's
-- label counts from the raw lists (NS.NPCSearchCells.CreatureCounts, QuestCounts) without a build.
-- Every name and id here is invented over the kit fake (tests/_kit/mock_foreverdb.lua).

local T = _G.IS_TEST
local test, assertEqual, assertTrue, assertNil = T.test, T.assertEqual, T.assertTrue, T.assertNil

local FDB = dofile("tests/_kit/mock_foreverdb.lua")
local IDS = FDB.IDS

-- The lazy creature drops one item of its own and a quest item that RELATED other creatures drop too
-- (its Related tab's "Drops your quest items"); the loner drops one item and has no Related row.
local LAZY, LONER, QUEST, OWN_ITEM, QITEM, FIRST_OTHER = 990970, 990971, 990975, 9820001, 9820002, 990980
local RELATED = 30

local function lazyData()
    local D = FDB.fixture()
    D.npc[LAZY] = { "Fixture Lazy Hound", nil, 20, 21, 0 }
    D.npc[LONER] = { "Fixture Loner", nil, 20, 21, 0 }
    D.item[OWN_ITEM] = { "Invented Hound Tooth", 1, 0, 20, 15, 0, 0, 9990001 }
    D.item[QITEM] = { "Invented Hound Collar", 1, 0, 20, 12, 0, 0, 9990002 }
    D.quest[QUEST] = { "Invented Collar Hunt", 20, 15 }
    D.qx[QUEST] = { nil, nil, nil, nil, nil, nil, nil, nil, nil, { QITEM } }
    D.qg[QUEST] = { "c" .. LAZY }
    D.drop[OWN_ITEM] = { LAZY, 5000, LONER, 4000 }
    local q = { LAZY, 2000 }
    for i = 1, RELATED do
        local id = FIRST_OTHER + i - 1
        D.npc[id] = { ("Fixture Collar Thief %d"):format(i), nil, 20, 22, 0 }
        q[#q + 1] = id
        q[#q + 1] = 1000 + i
    end
    D.drop[QITEM] = q
    return D
end

-- The addon enabled over the fixture, ForeverDB loaded and the creature indexes built. `spy.built`
-- counts the rows built per tab (NC.CreatureTab and NC.QuestTab's calls).
local function enabled()
    local NS, _, m = T.enableAddon{ mock = function(mm)
        FDB.install(mm, { preset = "present", data = lazyData() })
        mm.GetCoinTextureString = function(copper) return ("%dc"):format(copper) end
    end }
    NS.db.char = NS.db.char or {}
    NS.db.profile.tooltip.badge = false
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    NS.ForeverDB.Available()   -- ForeverDB loaded (the scheduler loads it; a lookup loads in the harness)
    assertTrue(NS.NPCSearch.Prepare(), "the indexes build")
    m.__now = (m.__now or 0) + 1
    m.__fireTimers()
    local NC = NS.NPCSearchCells
    local spy = { built = {} }
    for _, name in ipairs({ "CreatureTab", "QuestTab" }) do
        local real = NC[name]
        if real then
            NC[name] = function(key, ...)
                spy.built[key] = (spy.built[key] or 0) + 1
                return real(key, ...)
            end
        end
    end
    function spy.zero() spy.built = {} end
    function spy.list()
        local out = {}
        for key, n in pairs(spy.built) do out[#out + 1] = key .. "=" .. n end
        table.sort(out)
        return table.concat(out, ",")
    end
    return NS, m, spy
end

local function label(NS, key)
    local tab = NS.NPCSearchPane.frame.tabs[key]
    return tab:IsShown() and tab.label:GetText() or nil
end

-- ── the counts, pure ────────────────────────────────────────────────────────────────────────

-- Invented creature facts reaching every tab, with the edges a count must agree with the build on:
-- a zone entry that is not a number pair, a related group missing, a repeatable grouped.
local function invented()
    local facts = {
        id = 7, npc = { name = "Wolf" },
        drops = { { id = 101, name = "Pelt", chance = 0.5 }, { id = 102, name = "Fang" }, { id = 103, worldDrop = true } },
        quests = { { id = 301, title = "Pelts", status = "log" }, { id = 302, ids = { 302, 303 }, grouped = true, count = 2 } },
        zones = { [1] = 2, [2] = 5, x = 3, [3] = "many" },
        vendorLive = { rows = { { id = 401, name = "Salt" }, { id = 402 } } },
        trains = { kind = "trade", spells = { { id = 501 }, { id = 502 }, { id = 503 } } },
        skins = { { id = 601, chance = 0.9 } },
    }
    local ctx = { related = { questItems = { { id = 8, name = "Fox" }, { id = 10, name = "Cub" } },
        family = { { id = 9, name = "Wolf Pup" } } } }
    return facts, { level = 20, ranks = {} }, ctx
end

test("npc lazy: a creature's tab counts from the raw lists match the rows a full build makes, tab by tab", function()
    local NS = T.newAddon()
    local NC = NS.NPCSearchCells
    local facts, me, ctx = invented()
    -- red under: no count without the build
    local counts = NC.CreatureCounts(facts, ctx)
    local rows = NC.Creature(facts, me, ctx)
    for _, key in ipairs(NS.NPCSearchTabs.ORDER.npc) do
        assertEqual(counts[key], #rows[key], key)
        assertEqual(#NC.CreatureTab(key, facts, me, ctx), #rows[key], key .. ", built alone")
    end
    assertEqual(counts.npcRelated, 3); assertEqual(counts.npcWhere, 2, "only number pairs are zones")
    local none = NC.CreatureCounts(nil, {})
    for _, key in ipairs(NS.NPCSearchTabs.ORDER.npc) do assertEqual(none[key], 0, key .. " with no facts") end
    facts.vendorLive, facts.trains, facts.zones = nil, nil, nil
    counts, rows = NC.CreatureCounts(facts, {}), NC.Creature(facts, me, {})
    for _, key in ipairs(NS.NPCSearchTabs.ORDER.npc) do assertEqual(counts[key], #rows[key], key .. " (no stock, no spells, no zones)") end
end)

test("npc lazy: a quest's tab counts match its rows, money and experience counted only when there", function()
    local NS = T.newAddon()
    local NC = NS.NPCSearchCells
    local q = { id = 30, givers = { { kind = "npc", id = 7 }, { kind = "object", id = 8 } }, enders = { { kind = "npc", id = 9 } },
        objectives = { creatures = { { id = 5 } }, objects = { { id = 6 } }, items = { { id = 101, droppers = {} } } },
        rewards = { money = 500, xp = 0, choice = { { id = 201 } }, fixed = { { id = 202 }, { id = 203 } } } }
    local function same(label0)
        local counts, rows = NC.QuestCounts(q, {}), NC.Quest(q, {}, {})
        for _, key in ipairs(NS.NPCSearchTabs.ORDER.quest) do
            assertEqual(counts[key], #rows[key], key .. " " .. label0)
            assertEqual(#NC.QuestTab(key, q, {}, {}), #rows[key], key .. ", built alone, " .. label0)
        end
    end
    same("(money, no experience)")
    q.rewards.money, q.rewards.xp = 0, 300
    same("(experience, no money)")
    q.rewards, q.objectives, q.enders = nil, nil, nil
    same("(no rewards, no objectives)")
    assertEqual(NC.QuestCounts(nil, {}).questPeople, 0)
end)

-- ── the window ──────────────────────────────────────────────────────────────────────────────

test("npc lazy: a show builds the shown tab's rows alone; every tab's label still has its count", function()
    local NS, m, spy = enabled()
    local W = NS.ItemSearchWindow
    spy.zero()
    local relatedReads, relatedOf = 0, NS.NPCSearch.RelatedOf
    NS.NPCSearch.RelatedOf = function(...) relatedReads = relatedReads + 1; return relatedOf(...) end
    assertTrue(W.ShowCreature(LAZY))
    assertEqual(NS.NPCSearchPane.ShownTab(), "npcDrops")
    -- red under: every tab's rows built on the show
    assertEqual(spy.list(), "npcDrops=1", "only the Drops tab's rows")
    assertEqual(label(NS, "npcDrops"), "Drops 2")
    -- PL-R-ItemSearch (audit §5 item 5): the related groups are never read in the show's frame
    -- red under: NPC.RelatedOf in buildFor (the show's frame pays for every related group)
    assertEqual(relatedReads, 0, "no related read in the show's frame")
    assertEqual(label(NS, "npcRelated"), "Related ...", "the count not read yet")
    m.__fireTimers()   -- the Related groups, read on the frame after the show (PL-R-ItemSearch)
    assertEqual(relatedReads, 1, "read on the next frame, once")
    assertEqual(spy.list(), "npcDrops=1", "the read builds no Related row")
    NS.NPCSearch.RelatedOf = relatedOf
    assertEqual(label(NS, "npcRelated"), ("Related %d"):format(RELATED), "the Related count with no Related row built")
    assertEqual(label(NS, "npcQuests"), "Quests 1")
    W.Close()
end)

test("npc lazy: Related builds once when selected, is reused on a reselect and a sort, and its count holds", function()
    local NS, m, spy = enabled()
    local W, NP = NS.ItemSearchWindow, NS.NPCSearchPane
    assertTrue(W.ShowCreature(LAZY))
    m.__fireTimers()   -- the Related groups, read on the frame after the show (PL-R-ItemSearch)
    spy.zero()
    NP.SelectTab("npcRelated")
    assertEqual(NP.ShownTab(), "npcRelated")
    assertEqual(spy.list(), "npcRelated=1", "built on its first selection")
    assertEqual(NP.frame.section.count:GetText(), ("· %d creatures"):format(RELATED), "the rows match the count")
    assertEqual(label(NS, "npcRelated"), ("Related %d"):format(RELATED))
    NP.SelectTab("npcDrops")
    NP.SelectTab("npcRelated")
    NP.SortBy("npcRelated", "creature")
    -- red under: a reselect or a sort building the rows again
    assertEqual(spy.list(), "npcRelated=1", "kept for this subject build")
    NP.SelectTab("npcDrops")
    W.Close()
end)

test("npc lazy: the remembered tab opens built; an empty one falls back; history and a World drops flip rebuild", function()
    local NS, m, spy = enabled()
    local W, NP = NS.ItemSearchWindow, NS.NPCSearchPane
    assertTrue(W.ShowCreature(LAZY))
    m.__fireTimers()   -- the Related groups, read on the frame after the show (PL-R-ItemSearch)
    NP.SelectTab("npcRelated")
    spy.zero()
    -- the loner has no Related row: the remembered tab falls back to the first (TABS.Pick), once its
    -- related groups are read (the frame after the show: "Related ..." until then)
    assertTrue(W.ShowCreature(LONER))
    assertEqual(label(NS, "npcRelated"), "Related ...")
    m.__fireTimers()   -- the Related groups, read on the frame after the show (PL-R-ItemSearch)
    assertEqual(NP.ShownTab(), "npcDrops")
    assertNil(label(NS, "npcRelated"), "no Related tab with no Related row")
    assertEqual(spy.list(), "npcDrops=1")
    spy.zero()
    assertTrue(W.Back())
    assertEqual(NP.ShownTab(), "npcRelated", "back: the remembered tab, built for the show")
    assertEqual(spy.list(), "npcRelated=1")
    assertEqual(NP.frame.section.count:GetText(), ("· %d creatures"):format(RELATED))
    spy.zero()
    assertTrue(W.Forward())
    assertEqual(spy.list(), "npcDrops=1", "forward: the loner's Drops again, as a new show")
    assertTrue(W.Back())
    NP.SelectTab("npcDrops")
    spy.zero()
    -- the World drops flip builds the facts afresh: the shown tab once, the rest when selected again
    NP.SetFilter("npcDrops", "world", true)
    assertEqual(spy.list(), "npcDrops=1")
    NP.SelectTab("npcRelated")
    assertEqual(spy.list(), "npcDrops=1,npcRelated=1", "a new subject build builds Related again on selection")
    NP.SelectTab("npcDrops")
    NP.ResetView("npcDrops")
    W.Close()
end)

test("npc lazy: NP.Kept answers the last build's facts while only one tab is built", function()
    local NS = enabled()
    local W, NP = NS.ItemSearchWindow, NS.NPCSearchPane
    assertTrue(W.ShowCreature(LAZY))
    local kept = NP.Kept({ kind = "npc", id = LAZY })
    assertTrue(type(kept) == "table" and #kept.drops == 2)
    NP.SortBy("npcDrops", "chance")
    assertTrue(NP.Kept({ kind = "npc", id = LAZY }) == kept, "a view-only repaint keeps the build")
    NP.ResetView("npcDrops")
    W.Close()
end)

test("npc lazy: a quest's view builds the shown tab alone and the rest on selection, with their counts", function()
    local NS, _, spy = enabled()
    local W, NP = NS.ItemSearchWindow, NS.NPCSearchPane
    spy.zero()
    assertTrue(W.ShowQuest(IDS.errand))
    assertEqual(NP.ShownTab(), "questPeople")
    -- red under: the three quest tabs built on the show
    assertEqual(spy.list(), "questPeople=1")
    assertEqual(label(NS, "questPeople"), "Start and end 3")
    assertEqual(label(NS, "questObjectives"), "Objectives 2")
    assertEqual(label(NS, "questRewards"), "Rewards 5")
    NP.SelectTab("questRewards")
    NP.SelectTab("questPeople")
    NP.SelectTab("questRewards")
    assertEqual(spy.list(), "questPeople=1,questRewards=1")
    assertEqual(NP.frame.section.count:GetText(), "· 5 rewards")
    NP.SelectTab("questPeople")
    W.Close()
end)
