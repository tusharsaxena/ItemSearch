-- tests/test_item_search_browse.lua — the window as one browser (NPC Search, ItemSearch#10, NS-IS-03; the
-- run's spec §5): the history (modules/ItemSearchHistory.lua), the search over creatures and quests
-- (modules/ItemSearchBrowse.lua), the left pane's groups (modules/ItemSearchGroups.lua), the creature and
-- quest pane and the back and forward marks (modules/ItemSearchSubject.lua), the cross-links from an
-- item's creature sources, and the Item Search key over a creature tooltip. Every ForeverDB value is the
-- kit fake's invented data (tests/_kit/mock_foreverdb.lua).

local T = _G.IS_TEST
local test, assertEqual, assertTrue, assertFalse, assertNil =
    T.test, T.assertEqual, T.assertTrue, T.assertFalse, T.assertNil

local FDB = dofile("tests/_kit/mock_foreverdb.lua")
local TDP = dofile("tests/mock_tooltip_data.lua")
local IDS = FDB.IDS

local function guid(id, kind) return ("%s-0-1234-0-12-%d-0000ABCDEF"):format(kind or "Creature", id) end

-- The addon enabled with the ForeverDB fake (and the tooltip double), ForeverDB loaded unless `load`
-- is false. Answers NS, the mock, the tooltip double.
local function enabled(opts)
    opts = opts or {}
    local tdp
    local NS, _, m = T.enableAddon{ mock = function(mm)
        FDB.install(mm, { preset = opts.preset or "present" })
        tdp = TDP.install(mm)
        mm.GetCoinTextureString = function(copper) return ("%dc"):format(copper) end
        if opts.setup then opts.setup(mm) end
    end }
    NS.db.char = NS.db.char or {}
    if opts.load ~= false then
        m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
        NS.ItemSearch.Ask()
    end
    return NS, m, tdp
end

local function ids(rows)
    local out = {}
    for i, r in ipairs(rows) do out[i] = r.id end
    return table.concat(out, ",")
end

-- ── the history (pure) ──────────────────────────────────────────────────────────────────────

test("browse history: a push drops the forward, a repeat is not pushed, back and forward walk it", function()
    local NS = T.newAddon()
    local H = NS.ItemSearchHistory
    local h = H.New()
    assertFalse(H.CanBack(h)); assertFalse(H.CanForward(h)); assertNil(H.Current(h))
    assertTrue(H.Push(h, H.Subject("item", 1)))
    assertTrue(H.Push(h, H.Subject("npc", 2)))
    -- red under: the same subject shown twice in a row stacked twice
    assertFalse(H.Push(h, H.Subject("npc", 2)), "the one at the place is not pushed again")
    assertTrue(H.Push(h, H.Subject("quest", 3)))
    assertEqual(H.Count(h), 3)
    assertEqual(H.Back(h).kind, "npc"); assertEqual(H.Back(h).kind, "item")
    assertNil(H.Back(h), "nothing before the first")
    assertEqual(H.Forward(h).id, 2)
    -- red under: a new link after a walk back that keeps the old forward
    H.Push(h, H.Subject("item", 9))
    assertFalse(H.CanForward(h), "a new subject after a walk back forgets the old forward")
    assertEqual(H.Count(h), 3); assertEqual(H.Current(h).id, 9)
    assertNil(H.Subject("npc", 0)); assertNil(H.Subject("thing", 1)); assertNil(H.Subject("item", 1.5))
end)

test("browse history: it keeps 50 subjects, the oldest dropped first", function()
    local NS = T.newAddon()
    local H = NS.ItemSearchHistory
    assertEqual(H.LIMIT, 50)
    local h = H.New()
    for i = 1, 60 do H.Push(h, H.Subject("item", i)) end
    -- red under: an unbounded history
    assertEqual(H.Count(h), 50)
    assertEqual(h.list[1].id, 11, "the ten oldest went")
    assertEqual(H.Current(h).id, 60)
end)

-- ── the search over creatures and quests (pure) ─────────────────────────────────────────────

test("browse search: creatures and quests are searched only once ForeverDB is loaded, and each can be off", function()
    local NS = T.newAddon()
    local B = NS.ItemSearchBrowse
    local asked = {}
    local db = {
        SearchNPCs = function(q, limit)
            asked[#asked + 1] = "npc:" .. q .. ":" .. tostring(limit)
            return { { id = 7, name = "Wolf", subname = "Pack", minLevel = 5, maxLevel = 6, rank = 0 }, { name = "no id" } }
        end,
        SearchQuests = function(q) asked[#asked + 1] = "quest:" .. q; return { { id = 8, title = "Wolves", level = 6 } } end,
    }
    -- red under: a creature search that reads (so loads) ForeverDB before its load (spec §2)
    assertEqual(#B.Creatures("wolf", { state = "loading", db = db }), 0)
    assertEqual(#asked, 0)
    local c = B.Creatures(" wolf ", { state = "loaded", db = db, limit = 50 })
    assertEqual(asked[1], "npc:wolf:50"); assertEqual(#c, 1, "a row with no id is dropped")
    assertEqual(c[1].name, "Wolf"); assertEqual(B.RightText("creatures", c[1]), "5–6")
    local q = B.Quests("wolf", { state = "loaded", db = db })
    assertEqual(q[1].name, "Wolves", "a quest row's name is its title"); assertEqual(B.RightText("quests", q[1]), "6")
    assertEqual(#B.Creatures("wolf", { state = "loaded", db = db, on = false }), 0, "the switch off")
    assertEqual(#B.Creatures("w", { state = "loaded", db = db }), 0, "one letter is short")
    B.Creatures("990001", { state = "loaded", db = db })
    assertEqual(asked[#asked], "npc:990001:nil", "an id is asked for too")
    -- red under: a reader without the members (test mode's canned one) raising
    assertEqual(#B.Quests("wolf", { state = "loaded", db = {} }), 0)
    assertFalse(B.Grouped({ items = { {} } })); assertTrue(B.Grouped({ items = {}, quests = { {} } }))
    assertEqual(B.NameText("quests", { id = 4 }), "Quest 4"); assertEqual(B.NameText("creatures", { id = 4 }), "Creature 4")
end)

test("browse words: the creature and quest panes' lines and summaries", function()
    local NS = T.newAddon()
    local B = NS.ItemSearchBrowse
    local facts = { id = 7, npc = { name = "Wolf", minLevel = 5, maxLevel = 6 }, rankWord = "Elite", spawns = 3,
        drops = { {}, {} }, quests = { {} }, vendor = {}, skins = { {} } }
    assertEqual(B.CreatureLine(facts), "Level 5–6 · Elite · 3 spawns · id 7")
    assertEqual(B.CreatureLine({ id = 7 }), "id 7", "nothing known: the id alone")
    assertEqual(B.CreatureSummary(facts), "Drops 2 · Quests 1 · Skinned into 1")
    assertNil(B.CreatureSummary({ id = 7 }))
    local q = { id = 8, level = 12, minLevel = 8, inLog = true, givers = { { name = "Ann" } },
        enders = { { name = "Bob" }, { name = "Cy" } } }
    assertEqual(B.QuestLine(q), "Level 12 · Requires level 8 · In your log · id 8")
    assertEqual(B.QuestSummary(q), "Given by Ann · Turned in to Bob, Cy")
    assertNil(B.QuestSummary({ id = 8 }))
end)

-- ── the window: the grouped search ──────────────────────────────────────────────────────────

test("browse window: one box finds items, creatures and quests, each under its own header", function()
    local NS = enabled()
    local W = NS.ItemSearchWindow
    W.SlashSearch("fixture")
    local g = W.Groups()
    assertTrue(#g.items > 0, "items")
    -- red under: a search box that finds items alone
    assertEqual(#g.creatures, 8, "every Fixture creature"); assertEqual(#g.quests, 5, "every Fixture quest")
    local f = W.Frame()
    assertEqual(f.matchHead.title:GetText(), "Matches")
    assertEqual(f.matchHead.count:GetText(), "· " .. (#g.items + 13), "the header counts every group")
    for _, group in ipairs({ "items", "creatures", "quests" }) do
        local h = f.groupHeads[group]
        assertTrue(h ~= nil and h:IsShown(), group .. "'s header")
        assertEqual(h.title:GetText(), NS.ItemSearchBrowse.TITLE[group])
        assertEqual(h.count:GetText(), "· " .. #g[group])
        assertTrue(h.marks.sort:IsShown(), group .. "'s Sort mark")
    end
    assertEqual(f.groupHeads.creatures.title:GetText(), "Creatures")
    assertEqual(#W.MatchRows(), #g.items, "the item rows are the grid's match rows")
    local rows = NS.ItemSearchGroups.Rows(f)
    assertEqual(#rows, 13, "the creature and quest rows")
    assertEqual(rows[1].cells.right.text:GetText(), NS.ItemSearchBrowse.RightText("creatures", g.creatures[1]))
    local tip = NS.Chrome.TooltipOf(rows[1])
    assertEqual(tip[1], g.creatures[1].name)
    assertTrue(table.concat(tip, "\n"):find("Click: show this creature", 1, true) ~= nil)
end)

test("browse window: a search that finds items alone looks as it always did; the switches leave a group out", function()
    local NS = enabled()
    local W = NS.ItemSearchWindow
    W.SlashSearch("blade")
    local f = W.Frame()
    -- red under: group headers over a list of items alone
    assertEqual(f.matchHead.count:GetText(), "· 3")
    assertTrue(f.groupHeads == nil or not f.groupHeads.items:IsShown(), "no Items header")
    NS.db.profile.window.searchNPCs = false
    NS.db.profile.window.searchQuests = false
    W.SlashSearch("fixture")
    assertEqual(#W.Groups().creatures, 0); assertEqual(#W.Groups().quests, 0)
    assertTrue(f.groupHeads == nil or not f.groupHeads.creatures:IsShown(), "no Creatures header with the switch off")
    NS.db.profile.window.searchQuests = true
    W.SlashSearch("errand")
    assertEqual(ids(W.Groups().quests), IDS.errand .. "," .. IDS.gone)
end)

test("browse window: a group folds away and back; each group sorts on its own", function()
    local NS = enabled()
    local W = NS.ItemSearchWindow
    W.SlashSearch("fixture")
    local f = W.Frame()
    local before = #NS.ItemSearchGroups.Rows(f)
    f.groupHeads.creatures.foldButton:__fire("OnClick", "LeftButton")
    -- red under: a fold click that leaves the rows listed
    assertEqual(#NS.ItemSearchGroups.Rows(f), before - 8, "the creatures folded away")
    assertEqual(f.groupHeads.creatures.count:GetText(), "· 8", "the header still counts them")
    f.groupHeads.creatures.foldButton:__fire("OnClick", "LeftButton")
    assertEqual(#NS.ItemSearchGroups.Rows(f), before)
    local items = ids(W.Groups().items)
    W.SortMatches("id", "creatures")
    local c = W.Groups().creatures
    assertEqual(c[1].id, IDS.gnoll, "the creatures by id")
    assertEqual(ids(W.Groups().items), items, "the items keep their order")
    W.SortMatches("name")
    assertEqual(W.Groups().quests[1].name, "Fixture Errand", "the Matches mark sorts every group")
end)

test("browse window: Enter shows the first item, else the first creature, else the first quest", function()
    local NS = enabled()
    local W = NS.ItemSearchWindow
    W.Open()
    W.SetQuery("fixture gnoll")
    W.ShowFirst()
    -- red under: an Enter that only ever shows items
    assertEqual(W.Subject().kind, "npc"); assertEqual(W.Subject().id, IDS.gnoll)
    assertNil(W.ShownItem())
    W.SetQuery("fixture hunt")
    W.ShowFirst()
    assertEqual(W.Subject().kind, "quest")
end)

-- ── the window: the subject, the history and the pane ───────────────────────────────────────

test("browse window: a creature match shows the creature pane; back and forward walk the history", function()
    local NS = enabled()
    local W = NS.ItemSearchWindow
    W.ShowItem(IDS.blade)
    W.SlashSearch("fixture gnoll")
    local f = W.Frame()
    assertFalse(f.forwardButton._can); assertFalse(f.backButton._can, "one subject: nowhere to go")
    local row = NS.ItemSearchGroups.Rows(f)[1]
    row:__fire("OnClick", "LeftButton")
    assertEqual(W.Subject().kind, "npc"); assertEqual(W.Subject().id, IDS.gnoll)
    -- red under: the item's header and tabs left on screen under a creature
    assertTrue(f.subjectPane:IsShown()); assertFalse(f.name:IsShown()); assertFalse(f.tabStrip:IsShown())
    assertFalse(f.empty:IsShown())
    assertEqual(f.subjectPane.name:GetText(), "Fixture Gnoll")
    assertTrue(f.subjectPane.line:GetText():find("Level 10–12", 1, true) ~= nil)
    assertTrue(f.subjectPane.summary:GetText():find("Drops", 1, true) ~= nil)
    assertTrue(NS.ItemSearchGroups.Rows(f)[1].selected:IsShown(), "the creature's row wears the selection")
    assertTrue(f.backButton._can)
    assertEqual(NS.Chrome.TooltipOf(f.backButton)[1], "Back")
    assertTrue(table.concat(NS.Chrome.TooltipOf(f.backButton), "\n"):find("Fixture Blade", 1, true) ~= nil,
        "the back mark names what it shows")
    f.backButton:__fire("OnClick", "LeftButton")
    assertEqual(W.ShownItem(), IDS.blade, "back to the item")
    assertFalse(f.subjectPane:IsShown()); assertTrue(f.name:IsShown())
    assertEqual(W.History().count, 2, "a step back pushes nothing")
    assertTrue(f.forwardButton._can)
    f.forwardButton:__fire("OnClick", "LeftButton")
    assertEqual(W.Subject().id, IDS.gnoll)
    assertFalse(W.Forward(), "nothing after the last")
    W.Close()
    assertTrue(W.Back(), "the history lives for the session, across a close")
    assertTrue(W.IsShown())
end)

test("browse window: a quest shows the quest pane, its title in the in-log color while it is in your log", function()
    local NS, m = enabled()
    local W = NS.ItemSearchWindow
    m.C_QuestLog = m.C_QuestLog or {}
    assertTrue(W.ShowQuest(IDS.errand))
    local p = W.Frame().subjectPane
    assertEqual(p.name:GetText(), "Fixture Errand")
    assertTrue(p.line:GetText():find("Level 12 · Requires level 8", 1, true) ~= nil)
    assertTrue(p.summary:GetText():find("Given by Fixture Gnoll", 1, true) ~= nil)
    assertTrue(p.summary:GetText():find("Turned in to Fixture Vendor", 1, true) ~= nil)
    assertFalse(W.ShowQuest(0), "no quest id")
    assertFalse(W.ShowCreature("x"), "no creature id")
end)

test("browse window: without ForeverDB a creature shows by its id, with the notice, and no error", function()
    local NS = enabled({ preset = "missing" })
    local W = NS.ItemSearchWindow
    assertTrue(W.ShowCreature(IDS.gnoll))
    local f = W.Frame()
    -- red under: a creature pane that reads ForeverDB's facts before it is loaded
    assertEqual(f.subjectPane.name:GetText(), "Creature " .. IDS.gnoll)
    assertEqual(f.subjectPane.line:GetText(), "id " .. IDS.gnoll)
    assertTrue(f.notice:IsShown())
    assertTrue(W.ShowQuest(IDS.errand))
    assertEqual(f.subjectPane.name:GetText(), "Quest " .. IDS.errand)
end)

-- ── cross-links ─────────────────────────────────────────────────────────────────────────────

local function rowFor(W, npcID)
    for _, row in ipairs(W.TableRows()) do
        if row._npc == npcID then return row end
    end
end

test("browse links: a creature source row (Drops from, Sold by, Skinned from) opens that creature", function()
    local NS, m = enabled()
    local W = NS.ItemSearchWindow
    W.ShowItem(IDS.blade)
    W.SelectTab("drops")
    local row = rowFor(W, IDS.gnoll)
    assertTrue(row ~= nil, "the gnoll's drop row")
    assertTrue(table.concat(NS.Chrome.TooltipOf(row), "\n"):find("Click: show this creature", 1, true) ~= nil)
    m.shift = true
    row:__fire("OnClick", "LeftButton")
    assertEqual(W.ShownItem(), IDS.blade, "a shift-click does not open it")
    m.shift = false
    row:__fire("OnClick", "LeftButton")
    -- red under: a source row whose click does nothing
    assertEqual(W.Subject().kind, "npc"); assertEqual(W.Subject().id, IDS.gnoll)
    W.Back()
    W.SelectTab("vendors")
    rowFor(W, IDS.vendor):__fire("OnClick", "LeftButton")
    assertEqual(W.Subject().id, IDS.vendor, "Sold by")
    W.ShowItem(IDS.leather)
    W.SelectTab("skinned")
    rowFor(W, IDS.kobold):__fire("OnClick", "LeftButton")
    assertEqual(W.Subject().id, IDS.kobold, "Skinned from")
    W.ShowItem(IDS.blade)
    W.SelectTab("drops")
    for _, r in ipairs(W.TableRows()) do
        if r._row.kind ~= "npc" then assertNil(r._npc, "an object or container row opens no creature") end
    end
end)

-- ── the key ─────────────────────────────────────────────────────────────────────────────────

test("browse key: over a creature tooltip the key opens the window on that creature", function()
    local NS, m, tdp = enabled()
    local W = NS.ItemSearchWindow
    local tip = tdp.tooltip("GameTooltip")
    tip.__unitToken = "mouseover"
    m.UnitGUID = function(unit) return unit == "mouseover" and guid(IDS.kobold) or nil end
    tdp.showUnit(tip, guid(IDS.kobold))
    assertEqual(NS.ItemSearchKey.Decide(false, nil, nil, 5), "creature")
    assertEqual(NS.ItemSearchKey.Decide(true, nil, 7, 5), "show", "an item first")
    -- red under: a key that toggles the window over a creature
    m.ItemSearchKey:__fire("OnClick", "LeftButton", true)
    assertTrue(W.IsShown()); assertEqual(W.Subject().kind, "npc"); assertEqual(W.Subject().id, IDS.kobold)
    m.ItemSearchKey:__fire("OnClick", "LeftButton", true)
    assertTrue(W.IsShown(), "over the creature it shows, it stays open")
    assertEqual(W.History().count, 1, "and pushes nothing")
    m.UnitGUID = function() return "Player-1234-0ABCDEF0" end
    tdp.hide(tip)
    tdp.showUnit(tip, "Player-1234-0ABCDEF0")
    m.ItemSearchKey:__fire("OnClick", "LeftButton", true)
    assertFalse(W.IsShown(), "over a player: no creature, the key toggles")
end)
