-- tests/test_npc_search_world.lua — a creature's world drops hidden by default (ItemSearch#13). ForeverDB
-- lists every recipe, ore and gem of a level band under 0.1% for each creature of it, and every world
-- epic and set green with no chance at all, so a creature's Drops tab buried its dozen own drops under
-- some 500 others, and building their rows and badges was most of the window's open. A drop is the
-- creature's own when its chance is known and at least C.ITEM_SEARCH.DROP_FLOOR (0.1%), or a quest
-- wants it whatever its chance; every other drop is a world drop, hidden until the Drops tab's filter
-- (or creatures.worldDrops) shows it, in the window and on the creature tooltip alike. Every name and
-- id here is invented over the kit fake (tests/_kit/mock_foreverdb.lua); no ForeverDB row is copied.

local T = _G.IS_TEST
local test, assertEqual, assertTrue, assertFalse, assertNil =
    T.test, T.assertEqual, T.assertTrue, T.assertFalse, T.assertNil

local FDB = dofile("tests/_kit/mock_foreverdb.lua")
local TDP = dofile("tests/mock_tooltip_data.lua")

-- The tailer: three drops of its own (50%, exactly the 0.1% floor, and a quest drop at 0.03%) and a
-- tail of WORLD world drops (half with no chance, half under the floor).
local TAILER, QUEST, FIRST = 990960, 990961, 9810001
local OWN = { FIRST, FIRST + 1, FIRST + 2 }
local WORLD = 40

local function tailData()
    local D = FDB.fixture()
    D.npc[TAILER] = { "Fixture Tailer", nil, 30, 31, 0 }
    local function item(id, name)
        -- class 15 subclass 2 (a companion pet): a Still need candidate (ItemSearch#16, IS16-1)
        D.item[id] = { name, 2, 0, 30, 15, 2, 0, 9990001 }
    end
    item(OWN[1], "Invented Tail Hide"); D.drop[OWN[1]] = { TAILER, 5000 }
    item(OWN[2], "Invented Tail Bead"); D.drop[OWN[2]] = { TAILER, 10 }
    item(OWN[3], "Invented Tail Charm"); D.drop[OWN[3]] = { TAILER, 3 }
    D.quest[QUEST] = { "Invented Charm Hunt", 30, 25 }
    D.qx[QUEST] = { nil, nil, nil, nil, nil, nil, nil, nil, nil, { OWN[3] } }
    for i = 1, WORLD do
        local id = FIRST + 2 + i
        item(id, ("Invented Wide Trinket %d"):format(i))
        -- the first half no chance at all (0: unknown), the rest 0.01% to 0.09%
        D.drop[id] = { TAILER, i <= WORLD / 2 and 0 or 1 + (i % 9) }
    end
    return D
end

local function allIDs()
    local out = {}
    for i = 1, 3 + WORLD do out[i] = FIRST + i - 1 end
    return out
end

local function isOwn(id) return id == OWN[1] or id == OWN[2] or id == OWN[3] end

-- The addon enabled over the tail, ForeverDB loaded and the creature indexes built, every invented drop
-- cached in the client. `spy.items` lists the items a verdict was worked out for (IVD.For);
-- `opts.setup(NS)` runs before the load (a setting a case starts from).
local function enabled(opts)
    opts = opts or {}
    local tdp
    local NS, _, m = T.enableAddon{ mock = function(mm)
        FDB.install(mm, { preset = "present", data = tailData() })
        tdp = TDP.install(mm, { fonts = true })
        mm.GetCoinTextureString = function(copper) return ("%dc"):format(copper) end
        for _, id in ipairs(allIDs()) do
            mm.addItem("item:" .. id, { name = ("Invented %d"):format(id), quality = 2, ilvl = 30, classID = 15,
                subClassID = 0 })
        end
        local info = mm.C_Item.GetItemInfo
        mm.C_Item.GetItemInfo = function(x)
            if type(x) == "number" then x = "item:" .. x end
            return info(x)
        end
    end }
    NS.db.char = NS.db.char or {}
    NS.db.profile.tooltip.badge = opts.badge == true
    if opts.setup then opts.setup(NS) end
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    NS.ForeverDB.Available()   -- ForeverDB loaded (the scheduler loads it; a lookup loads in the harness)
    assertTrue(NS.NPCSearch.Prepare(), "the indexes build")
    m.__now = (m.__now or 0) + 1   -- a later frame: the load's frame is over
    m.__fireTimers()
    local spy = { items = {}, rows = 0 }
    local IVD, NC = NS.ItemSearchVerdict, NS.NPCSearchCells
    local vFor, tab = IVD.For, NC.CreatureTab
    IVD.For = function(id, ...)
        spy.items[#spy.items + 1] = id
        return vFor(id, ...)
    end
    -- the window builds one tab's rows at a time (IS13-8): the Drops tab's are counted
    NC.CreatureTab = function(key, ...)
        local out = tab(key, ...)
        if key == "npcDrops" then spy.rows = spy.rows + #out end
        return out
    end
    function spy.zero() spy.items, spy.rows = {}, 0 end
    function spy.anyWorld()
        for _, id in ipairs(spy.items) do if not isOwn(id) then return id end end
        return nil
    end
    return NS, m, spy, tdp
end

local function drain(m)
    for _ = 1, 400 do
        m.__now = (m.__now or 0) + 0.016
        m.__fireTimers()
    end
end

local function tabLabel(NS, key)
    local tab = NS.NPCSearchPane.frame.tabs[key]
    return tab:IsShown() and tab.label:GetText() or nil
end

local function note(NS) return NS.NPCSearchPane.frame.section.note:GetText() end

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

local function ids(rows)
    local out = {}
    for i, r in ipairs(rows) do out[i] = r.id end
    return table.concat(out, ",")
end

test("npc world: Live counts the hidden ones; Worth per kill stays over every drop; Still need keeps the world recipes (IS13-7)", function()
    local NPC = T.newAddon().NPCSearch
    local static = { id = 9, quests = {}, vendor = {}, skins = {}, worth = { drops = 77, money = 3, total = 80 },
        drops = { { id = 1, chance = 0.5, classID = 9, quests = {} }, { id = 2, chance = nil, classID = 9, quests = {} },
            { id = 3, chance = 0.0004, classID = 9, quests = {} }, { id = 4, chance = 0.0002, classID = 4, quests = {} } } }
    local me = { worldDrops = false, rows = 0, collect = function() return true end }
    local f = NPC.Live(static, me)
    assertEqual(#f.drops, 1); assertEqual(f.worldHidden, 3); assertFalse(f.worldShown)
    assertEqual(f.worth.total, 80, "the worth is the static facts', over every drop")
    -- the owner's ruling (IS13-7): world recipes stay in Still need whatever the World drops setting;
    -- red under: the world recipes cut from Still need with the drop lines
    assertEqual(ids(f.stillNeed), "1,3,2", "own first, then the world recipes, most likely first")
    me.worldDrops = true
    f = NPC.Live(static, me)
    assertEqual(#f.drops, 4); assertEqual(f.worldHidden, 0); assertTrue(f.worldShown)
    assertEqual(ids(f.stillNeed), "1,3,2", "the same list with the world drops shown")
    me.rows = 1
    assertEqual(ids(NPC.Live(static, me).stillNeed), "3,2", "past the shown rows")
    me.worldDrops = false
    assertEqual(ids(NPC.Live(static, me).stillNeed), "3,2", "past the shown rows, the world ones too")
    me.stillNeed = false
    assertEqual(#NPC.Live(static, me).stillNeed, 0, "the window asks none")
end)

test("npc world: Still need's world recipes stay inside the scan cap and never reach the drop lines (IS13-7)", function()
    local NPC = T.newAddon().NPCSearch
    local drops = { { id = 1, chance = 0.5, classID = 2, quests = {} } }
    for i = 1, 60 do drops[#drops + 1] = { id = 100 + i, chance = i % 2 == 0 and i / 1000000 or nil, classID = 9, quests = {} } end
    local asked = 0
    local me = { worldDrops = false, rows = 3, stillNeedScan = 12, hideGray = false,
        collect = function(id) asked = asked + 1; return id % 3 == 0 end }
    local f = NPC.Live({ id = 9, quests = {}, vendor = {}, skins = {}, drops = drops }, me)
    assertEqual(asked, 12, "at most the scan's 12 asks")
    assertEqual(#f.drops, 1, "the drop lines keep following the cut")
    -- the most likely world recipes asked first (0.006% down to 0.0038%), the unknown ones never reached
    assertEqual(ids(f.stillNeed), "156,150,144,138")
end)

-- ── the window ──────────────────────────────────────────────────────────────────────────────

test("npc world: the Drops tab opens on the creature's own drops; the tab, header and note count them", function()
    local NS, m, spy = enabled()
    local W, NP = NS.ItemSearchWindow, NS.NPCSearchPane
    spy.zero()
    assertTrue(W.ShowCreature(TAILER))
    -- red under: "Drops 43", every world drop given a row
    assertEqual(tabLabel(NS, "npcDrops"), "Drops 3")
    assertEqual(spy.rows, 3, "a hidden world drop builds no row")
    assertEqual(#NP.TableRows(), 3)
    assertEqual(NP.frame.section.count:GetText(), "· 3 items")
    assertTrue(note(NS):find("40 world drops hidden", 1, true) ~= nil, note(NS))
    assertTrue(note(NS):find("sorted: ", 1, true) == 1, "the sort note keeps its place")
    drain(m)
    assertNil(spy.anyWorld(), "no badge for a hidden drop")
    assertTrue(#spy.items > 0, "the shown drops get their badges")
    W.Close()
end)

test("npc world: the filter shows them, built then and once, and hides them again; the counts follow", function()
    local NS, m, spy = enabled()
    local W, NP = NS.ItemSearchWindow, NS.NPCSearchPane
    assertTrue(W.ShowCreature(TAILER))
    drain(m)
    assertFalse(NP.ViewState("npcDrops").filters.world == true, "off by default")
    spy.zero()
    NP.SetFilter("npcDrops", "world", true)
    -- red under: the toggle a view-only repaint over rows never built
    assertEqual(tabLabel(NS, "npcDrops"), "Drops 43")
    assertEqual(spy.rows, 43, "the world rows are built when the toggle turns on")
    assertEqual(NP.frame.section.count:GetText(), "· 43 items")
    assertNil(note(NS):find("world drop", 1, true), "nothing hidden: the note says nothing extra")
    spy.zero()
    NP.SortBy("npcDrops", "chance")
    assertEqual(spy.rows, 0, "a view-only repaint builds nothing again")
    NP.SetFilter("npcDrops", "world", false)
    assertEqual(tabLabel(NS, "npcDrops"), "Drops 3")
    assertTrue(note(NS):find("40 world drops hidden", 1, true) ~= nil)
    NP.ResetView("npcDrops")
    assertFalse(NP.ViewState("npcDrops").filters.world == true, "Reset hides them again")
    W.Close()
end)

test("npc world: the filter menu names the floor; the funnel and Reset read the toggle", function()
    local NS = enabled()
    local W, NP = NS.ItemSearchWindow, NS.NPCSearchPane
    assertTrue(W.ShowCreature(TAILER))
    local labels = {}
    for _, f in ipairs(NS.ItemSearchTabs.DEF.npcDrops.filters) do labels[#labels + 1] = f.label end
    assertTrue(table.concat(labels, ","):find("World drops", 1, true) ~= nil, "the menu has the toggle")
    local tip = table.concat({ NP.FilterTip("npcDrops") }, "\n")
    assertTrue(tip:find("0.1%", 1, true) ~= nil, "the filter tooltip names the floor: " .. tip)
    assertTrue(tip:find("quest", 1, true) ~= nil, "and the quest exception")
    assertTrue(NP.frame.section.marks.filter:GetBadge() ~= nil, "hidden world drops narrow the view: the funnel is filled")
    W.Close()
end)

-- A reader over the tailer with its world tail taken away: only its own three drops.
local function ownOnly(NS)
    local D = NS.ForeverDB
    local dropsOf = D.DropsOf
    D.DropsOf = function(id)
        local rows, origin = dropsOf(id)
        if id ~= TAILER then return rows, origin end
        local out = {}
        for _, r in ipairs(rows) do if isOwn(r.id) then out[#out + 1] = r end end
        return out, origin
    end
    NS.ItemSearch.Invalidate()
end

test("npc world: the funnel is plain on a creature with no world drop hidden, filled once one is (IS13-R)", function()
    local NS = enabled()
    local W, NP, TABS = NS.ItemSearchWindow, NS.NPCSearchPane, NS.ItemSearchTabs
    ownOnly(NS)
    assertTrue(W.ShowCreature(TAILER))
    assertEqual(tabLabel(NS, "npcDrops"), "Drops 3")
    assertFalse(NP.ViewState("npcDrops").filters.world == true, "the filter is at its default, off")
    -- red under: the funnel filled while nothing is hidden
    assertNil(NP.frame.section.marks.filter:GetBadge(), "nothing hidden: the funnel is plain")
    assertFalse(TABS.Narrowed("npcDrops", NP.ViewState("npcDrops"), 0), "no world drop hidden: not narrowed")
    assertTrue(TABS.Narrowed("npcDrops", NP.ViewState("npcDrops"), 40), "world drops hidden: narrowed")
    NP.SetFilter("npcDrops", "gray", true)
    assertTrue(NP.frame.section.marks.filter:GetBadge() ~= nil, "another filter still fills it")
    W.Close()
    -- the Quests tab's Other faction's quests keeps its precedent: off by default, it narrows
    local st = TABS.DefaultState("npcQuests")
    assertTrue(TABS.Narrowed("npcQuests", st), "the other faction's quests hidden fill the funnel")
end)

test("npc world: a row built with the world drops shown carries the mark, and the filter off hides it from a reused build (IS13-R)", function()
    local NS = enabled()
    local W, NP, NC, TABS = NS.ItemSearchWindow, NS.NPCSearchPane, NS.NPCSearchCells, NS.ItemSearchTabs
    local rows = NC.Creature({ id = 1, drops = { { id = 1, chance = 0.5 }, { id = 2, worldDrop = true } } }, {}, {})
    -- red under: dropRow never copied the drop's mark, so `keep` kept every row
    assertNil(rows.npcDrops[1].worldDrop == true or nil); assertTrue(rows.npcDrops[2].worldDrop)
    local off = TABS.DefaultState("npcDrops", { worldDrops = false })
    assertEqual(#TABS.View("npcDrops", rows.npcDrops, off), 1, "the filter off leaves the world row out")
    assertTrue(W.ShowCreature(TAILER))
    NP.SetFilter("npcDrops", "world", true)
    assertEqual(tabLabel(NS, "npcDrops"), "Drops 43")
    local subject = { kind = "npc", id = TAILER }
    local kept = NP.Kept(subject)
    -- the filter turned off under a build that is reused anyway (its facts handed back as they were)
    NP.ViewState("npcDrops").filters.world = false
    NP.Paint(NP.frame, subject, kept, NS.Rows.Metrics(), true)
    assertEqual(NP.frame.section.count:GetText(), "· 3 of 43 items", "the reused build's world rows are filtered out")
    W.Close()
end)

test("npc world: a profile switch, copy or reset puts the World drops filter at the new profile's setting (IS13-R)", function()
    local NS = enabled({ setup = function(NS0) NS0.db.profile.creatures.worldDrops = true end })
    local W, NP = NS.ItemSearchWindow, NS.NPCSearchPane
    local home = NS.db:GetCurrentProfile()
    -- the other profile made once with the first-run skin picker seen, so no picker preview takes the
    -- window over on the switch
    NS.db:SetProfile("IS13R Other")
    NS.db.profile.skin.pickerSeen = true
    NS.HideSkinPicker()
    NS.db:SetProfile(home)
    NS.HideSkinPicker()
    assertTrue(W.ShowCreature(TAILER))
    assertEqual(tabLabel(NS, "npcDrops"), "Drops 43")
    -- red under: the old profile's value kept
    NS.db:SetProfile("IS13R Other")
    assertFalse(NP.ViewState("npcDrops").filters.world == true, "a switch: the new profile's default, off")
    assertEqual(tabLabel(NS, "npcDrops"), "Drops 3", "the open window follows")
    NS.db:CopyProfile(home)
    assertTrue(NP.ViewState("npcDrops").filters.world == true, "a copy: the copied profile's setting, on")
    assertEqual(tabLabel(NS, "npcDrops"), "Drops 43")
    NS.db:ResetProfile()
    assertFalse(NP.ViewState("npcDrops").filters.world == true, "a reset: the default, off")
    NS.db.profile.skin.pickerSeen = true
    NS.HideSkinPicker()
    assertTrue(W.ShowCreature(TAILER))
    assertEqual(tabLabel(NS, "npcDrops"), "Drops 3")
    W.Close()
end)

test("npc world: a profile switch restarts the Drops tab in the new profile's sort and World drops filter, Reset hidden (IS13-R2)", function()
    local NS = enabled({ setup = function(NS0)
        NS0.db.profile.creatures.worldDrops = true
        NS0.db.profile.window.dropsSort = "value"
    end })
    local W, NP = NS.ItemSearchWindow, NS.NPCSearchPane
    local home = NS.db:GetCurrentProfile()
    NS.db:SetProfile("IS13R2 Other")
    NS.db.profile.skin.pickerSeen = true
    NS.db.profile.window.dropsSort = "quality"
    NS.db.profile.creatures.worldDrops = false
    NS.HideSkinPicker()
    NS.db:SetProfile(home)
    NS.HideSkinPicker()
    assertTrue(W.ShowCreature(TAILER))
    assertEqual(NP.ViewState("npcDrops").sort.col, "perKill", "the first profile's start sort")
    assertEqual(tabLabel(NS, "npcDrops"), "Drops 43")
    NS.db:SetProfile("IS13R2 Other")
    -- red under: the first profile's Per kill sort kept, so the view is off its start and Reset shows
    assertEqual(NP.ViewState("npcDrops").sort.col, "quality", "the new profile's start sort")
    assertFalse(NP.ViewState("npcDrops").filters.world == true, "the new profile's World drops filter")
    assertEqual(tabLabel(NS, "npcDrops"), "Drops 3", "the open window follows")
    assertFalse(NP.frame.section.marks.reset:IsShown(), "the new profile's start state: Reset hidden")
    W.Close()
end)

test("npc world: the Badge sort's fill covers the shown rows only", function()
    local NS, m, spy = enabled()
    local W, NP = NS.ItemSearchWindow, NS.NPCSearchPane
    NS.ItemSearch.Invalidate()
    assertTrue(W.ShowCreature(TAILER))
    spy.zero()
    NP.SortBy("npcDrops", "badge")
    drain(m)
    -- red under: the fill working out the 40 hidden drops' badges
    assertNil(spy.anyWorld(), "the fill worked out a hidden drop's badge")
    assertEqual(NS.NPCSearchBadges.State().left or 0, 0, "every shown badge is in")
    W.Close()
end)

test("npc world: a creature with world drops alone still has its Drops tab, empty, with the note", function()
    local NS = enabled({ setup = function(NS0)
        NS0.db.profile.creatures.worldDrops = false
    end })
    local W, NP = NS.ItemSearchWindow, NS.NPCSearchPane
    local D = NS.ForeverDB
    -- the tailer's own three taken away: a reader over the same creature with the world tail alone
    local dropsOf = D.DropsOf
    D.DropsOf = function(id)
        local rows, origin = dropsOf(id)
        if id ~= TAILER then return rows, origin end
        local out = {}
        for _, r in ipairs(rows) do if not isOwn(r.id) then out[#out + 1] = r end end
        return out, origin
    end
    NS.ItemSearch.Invalidate()
    assertTrue(W.ShowCreature(TAILER))
    -- red under: no Drops tab, so the world drops are out of reach
    assertEqual(tabLabel(NS, "npcDrops"), "Drops 0")
    assertTrue(note(NS):find("40 world drops hidden", 1, true) ~= nil)
    NP.SetFilter("npcDrops", "world", true)
    assertEqual(tabLabel(NS, "npcDrops"), "Drops 40")
    W.Close()
end)

test("npc world: the filter tooltip names no world drops filter while nothing is hidden, as the funnel (IS13-R2)", function()
    local NS = enabled()
    local W, NP = NS.ItemSearchWindow, NS.NPCSearchPane
    ownOnly(NS)
    assertTrue(W.ShowCreature(TAILER))
    assertNil(NP.frame.section.marks.filter:GetBadge(), "nothing hidden: the funnel is plain")
    local _, showing = NP.FilterTip("npcDrops")
    -- red under: "Showing: no world drops" beside a plain funnel
    assertNil(showing:find("world drops", 1, true), "the tooltip agrees with the funnel: " .. showing)
    assertTrue(showing:find("everything", 1, true) ~= nil, showing)
    W.Close()
end)

test("npc world: the filter tooltip names the world drops filter while some are hidden (IS13-R2)", function()
    local NS = enabled()
    local W, NP = NS.ItemSearchWindow, NS.NPCSearchPane
    assertTrue(W.ShowCreature(TAILER))
    local _, showing = NP.FilterTip("npcDrops")
    assertTrue(showing:find("no world drops", 1, true) ~= nil, showing)
    W.Close()
end)

-- ── the setting ─────────────────────────────────────────────────────────────────────────────

test("npc world: Show world drops is off by default, on the Creatures page, and stored in the profile", function()
    local NS = enabled()
    assertEqual(NS.GetSetting("creatures.worldDrops"), false)
    local row = NS.FindSchemaRow("creatures.worldDrops")
    assertTrue(row ~= nil, "the row is in the schema")
    assertEqual(row.page, "creatures"); assertEqual(row.default, false)
    assertTrue(row.tooltip:find("0.1%", 1, true) ~= nil, "its tooltip names the floor")
    assertTrue(row.tooltip:find("quest", 1, true) ~= nil, "and the quest exception")
    NS.SetByPath("creatures.worldDrops", true)
    assertEqual(NS.db.profile.creatures.worldDrops, true, "persisted in the profile")
    NS.SetByPath("creatures.worldDrops", false)
end)

test("npc world: the setting is the filter's default, and its change applies to the open window", function()
    local NS = enabled({ setup = function(NS0) NS0.db.profile.creatures.worldDrops = true end })
    local W, NP = NS.ItemSearchWindow, NS.NPCSearchPane
    assertTrue(W.ShowCreature(TAILER))
    -- red under: a filter that starts off whatever the setting says
    assertEqual(tabLabel(NS, "npcDrops"), "Drops 43")
    assertTrue(NP.ViewState("npcDrops").filters.world)
    NS.SetByPath("creatures.worldDrops", false)
    assertFalse(NP.ViewState("npcDrops").filters.world == true, "the setting's change moved the filter")
    assertEqual(tabLabel(NS, "npcDrops"), "Drops 3")
    W.Close()
end)

-- ── the creature tooltip ────────────────────────────────────────────────────────────────────

local function hoverLines(tdp)
    local tip = tdp.tooltip("GameTooltip")
    tdp.hide(tip)
    tdp.showUnit(tip, ("Creature-0-1234-0-12-%d-0000ABCDEF"):format(TAILER))
    return table.concat(tdp.texts(tip), "\n")
end

test("npc world: the creature tooltip's drop lines follow the same rule and setting", function()
    local NS, _, _, tdp = enabled()
    NS.db.profile.tooltip.rows = 50
    local text = hoverLines(tdp)
    assertTrue(text:find("Invented Tail Hide", 1, true) ~= nil, text)
    assertTrue(text:find("Invented Tail Charm", 1, true) ~= nil, "a quest drop under the floor shows")
    -- red under: the world tail on the tooltip
    assertNil(text:find("Invented Wide Trinket", 1, true), "no world drop on the tooltip")
    NS.SetByPath("creatures.worldDrops", true)
    text = hoverLines(tdp)
    assertTrue(text:find("Invented Wide Trinket", 1, true) ~= nil, "the setting shows them, its lines rebuilt")
    NS.SetByPath("creatures.worldDrops", false)
end)

test("npc world: the Still need section off asks no collection read on a cold hover; on, it does (IS13-R2)", function()
    local NS, _, _, tdp = enabled()
    local IVD = NS.ItemSearchVerdict
    local peek, asked = IVD.PeekJudge, 0
    IVD.PeekJudge = function(...) asked = asked + 1; return peek(...) end
    NS.db.profile.creatures.sections = NS.db.profile.creatures.sections or {}
    NS.db.profile.creatures.sections.stillNeed = false
    hoverLines(tdp)
    -- red under: Still need's scan (the world recipes kept aside, IS13-7) run for a section never drawn
    assertEqual(asked, 0, "the section off: no collect read")
    NS.db.profile.creatures.sections.stillNeed = true
    hoverLines(tdp)
    assertTrue(asked > 0, "the section on: Still need asks its collect reads")
    IVD.PeekJudge = peek
end)
