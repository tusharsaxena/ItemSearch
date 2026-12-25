-- tests/test_item_search_browse.lua — the window as one browser (NPC Search, ItemSearch#10, NS-IS-03; the
-- run's spec §5): the history (modules/ItemSearchHistory.lua), the search over creatures and quests
-- (modules/ItemSearchBrowse.lua), the left pane's search tabs (modules/ItemSearchGroups.lua and
-- modules/ItemSearchWindowSearch.lua; R6, LibKa0s#156, IR-IS-W2), the creature and
-- quest pane and the back and forward marks (modules/ItemSearchSubject.lua), the cross-links from an
-- item's creature sources, and the Search Master key over a creature tooltip. Every ForeverDB value is the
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
        NS.ForeverDB.Available()   -- ForeverDB loaded (the scheduler loads it; a lookup loads in the harness)
        -- the creature indexes built, as the stepper builds them a frame at a time (NS-FIX-3)
        NS.NPCSearch.Prepare()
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
    assertEqual(B.NameText("quests", { id = 4 }), "Quest 4"); assertEqual(B.NameText("creatures", { id = 4 }), "Creature 4")
end)

test("browse words: the creature and quest panes' lines", function()
    local NS = T.newAddon()
    local B = NS.ItemSearchBrowse
    local facts = { id = 7, npc = { name = "Wolf", minLevel = 5, maxLevel = 6 }, rankWord = "Elite", spawns = 3 }
    assertEqual(B.CreatureLine(facts), "Level 5–6 · Elite · 3 spawns · id 7")
    assertEqual(B.CreatureLine({ id = 7 }), "id 7", "nothing known: the id alone")
    local q = { id = 8, level = 12, minLevel = 8, inLog = true }
    assertEqual(B.QuestLine(q), "Level 12 · Requires level 8 · In your log · id 8")
end)

test("browse tabs: which tab a new query opens, each tab's label and note, and Indexing", function()
    local NS = T.newAddon()
    local B = NS.ItemSearchBrowse
    -- red under: a pick that leaves an empty open tab, or that jumps before the tabs ahead have answered
    assertEqual(B.PickTab("items", { items = 3, creatures = 0, quests = 2 }), "items", "the open tab has rows: it stays")
    assertEqual(B.PickTab("items", { items = 0, creatures = 0, quests = 2 }), "quests", "the first with rows")
    assertEqual(B.PickTab("quests", { items = 0, creatures = 4 }), "creatures", "in order, not the open one's")
    assertNil(B.PickTab("items", { items = 0 }), "the NPCs' search still to run: wait")
    assertEqual(B.PickTab("items", { items = 0, creatures = false, quests = 1 }), "quests", "a switched-off tab is passed")
    assertEqual(B.PickTab("creatures", { items = 0, creatures = 0, quests = 0 }), "creatures", "none has rows: it stays")
    assertEqual(B.PickTab("items", { items = 0, creatures = 2, quests = 0 }, { items = true }), "items",
        "a tab whose index is building holds")
    assertEqual(B.TabLabel("creatures", 8), "NPCs 8"); assertEqual(B.TabLabel("quests", nil), "Quests")
    local ctx = { state = "loaded", on = true }
    assertEqual(B.GroupNote("creatures", {}, "wolf", ctx), "noCreature")
    assertEqual(B.GroupNote("quests", {}, "990201", ctx), "noQuest")
    assertNil(B.GroupNote("quests", { {} }, "wolf", ctx), "rows: no note")
    assertEqual(B.GroupNote("quests", {}, "w", ctx), "short")
    assertEqual(B.GroupNote("creatures", {}, "wolf", { state = "loading" }), "loading")
    assertEqual(B.GroupNote("creatures", {}, "wolf", { state = "loaded", indexing = true }), "indexing")
    assertNil(B.GroupNote("creatures", {}, "wolf", { state = "loaded", on = false }), "switched off")
    assertEqual(NS.ItemSearchView.NoteText("indexing"), "Indexing…")
    assertEqual(NS.ItemSearchView.NoteText("noQuest"), "No quest by that title or id.")
    local pending = { IndexReady = function(name) return false, name == "npcNames" and "pending" or "unbuilt" end }
    assertTrue(B.Indexing(pending, "creatures")); assertFalse(B.Indexing(pending, "items"), "unbuilt: the lookup builds")
    assertFalse(B.Indexing({}, "items"), "a reader without IndexReady never waits")
end)

-- ── the window: the search tabs ─────────────────────────────────────────────────────────────

local function tabText(f, group) return f.searchTabs.tabs[group].label:GetText() end

test("browse window: tabs under the box count each group; the list shows the open tab's matches alone", function()
    local NS = enabled()
    local W = NS.ItemSearchWindow
    W.SlashSearch("fixture")
    local g = W.Groups()
    local f = W.Frame()
    -- red under: the fold-away groups (every group's rows under its own header in one list)
    assertEqual(tabText(f, "items"), "Items " .. #g.items)
    assertEqual(tabText(f, "creatures"), "NPCs 8", "every Fixture creature")
    assertEqual(tabText(f, "quests"), "Quests 5", "every Fixture quest")
    assertTrue(f.searchTabs:IsShown()); assertNil(f.groupHeads, "no group headers")
    assertEqual(NS.ItemSearchGroups.OpenTab(), "items")
    assertEqual(#W.MatchRows(), #g.items); assertEqual(#NS.ItemSearchGroups.Rows(f), 0, "the open tab's rows alone")
    assertEqual(f.matchHead.title:GetText(), "Matches"); assertEqual(f.matchHead.count:GetText(), "· " .. #g.items)
    f.searchTabs.tabs.creatures:__fire("OnClick", "LeftButton")
    assertEqual(NS.ItemSearchGroups.OpenTab(), "creatures")
    assertEqual(#W.MatchRows(), 0); assertEqual(#NS.ItemSearchGroups.Rows(f), 8)
    assertEqual(f.matchHead.count:GetText(), "· 8")
    local rows = NS.ItemSearchGroups.Rows(f)
    assertEqual(rows[1].cells.right.text:GetText(), NS.ItemSearchBrowse.RightText("creatures", g.creatures[1]))
    local tip = NS.Chrome.TooltipOf(rows[1])
    assertEqual(tip[1], g.creatures[1].name)
    assertTrue(table.concat(tip, "\n"):find("Click: show this creature", 1, true) ~= nil)
    assertEqual(NS.Chrome.TooltipOf(f.searchTabs.tabs.quests)[1], "Quests")
end)

test("browse window: a new query keeps the open tab while it has rows, else the first with rows; an empty tab is dimmed and still opens", function()
    local NS = enabled()
    local W = NS.ItemSearchWindow
    local GR = NS.ItemSearchGroups
    W.SlashSearch("blade")
    local f = W.Frame()
    assertEqual(GR.OpenTab(), "items")
    -- red under: an empty tab drawn like the others, or one that takes no click
    assertEqual(f.searchTabs.tabs.creatures.label:GetAlpha(), GR.DIM_ALPHA, "no creature: dimmed")
    assertEqual(f.searchTabs.tabs.items.label:GetAlpha(), 1)
    f.searchTabs.tabs.creatures:__fire("OnClick", "LeftButton")
    assertEqual(GR.OpenTab(), "creatures")
    assertEqual(f.matchNote:GetText(), "No creature by that name or id.")
    W.SlashSearch("fixture gnoll")
    assertEqual(GR.OpenTab(), "creatures", "it has rows: it stays")
    W.SlashSearch("blade")
    -- red under: an open tab kept empty while another lists the query's rows
    assertEqual(GR.OpenTab(), "items", "no creature: the first tab with rows")
    W.SlashSearch("fixture hunt")
    assertEqual(GR.OpenTab(), "quests")
    W.Close(); W.Open()
    assertEqual(GR.OpenTab(), "quests", "kept for the session")
end)

test("browse window: a keystroke searches the open tab alone; the other tabs follow, a frame each", function()
    local NS, m = enabled()
    local W = NS.ItemSearchWindow
    local db = NS.ForeverDB
    local asked = { npc = 0, quest = 0 }
    local npcs, quests = db.SearchNPCs, db.SearchQuests
    db.SearchNPCs = function(...) asked.npc = asked.npc + 1; return npcs(...) end
    db.SearchQuests = function(...) asked.quest = asked.quest + 1; return quests(...) end
    W.Open()
    W.SetQuery("fixture")
    m.__fireTimers()   -- the debounce's frame
    local f = W.Frame()
    -- red under: a keystroke frame that runs all three searches
    assertTrue(#W.Groups().items > 0, "the open tab's rows")
    assertEqual(asked.npc, 0); assertEqual(asked.quest, 0)
    assertEqual(tabText(f, "creatures"), "NPCs", "no count before its search")
    m.__fireTimers()
    assertEqual(asked.npc, 1); assertEqual(asked.quest, 0, "one tab a frame")
    assertEqual(tabText(f, "creatures"), "NPCs 8")
    m.__fireTimers()
    assertEqual(asked.quest, 1); assertEqual(tabText(f, "quests"), "Quests 5")
    m.__fireTimers()
    assertEqual(asked.npc, 1, "nothing more"); assertEqual(asked.quest, 1)
    W.SetQuery("fixture hunt")
    m.__fireTimers(); m.__fireTimers(); m.__fireTimers()
    assertEqual(NS.ItemSearchGroups.OpenTab(), "quests", "the pick waits for the tabs ahead, then opens Quests")
    W.SetQuery("fixture")
    m.__fireTimers()   -- the open tab's (Quests) search; Items and NPCs to follow
    W.ToggleFold()
    m.__fireTimers()
    assertEqual(asked.npc, 2, "a fold stops the later searches too")
    W.ToggleFold()
end)

-- IR-IS-REV: a key typed while the last query's other tabs still wait their frame drops those
-- searches; they never search the new text into the old text's matches and pick its tab from them.
test("browse window: a keystroke drops the last query's later tab searches; the new query picks its own tab", function()
    local NS, m = enabled()
    local W, GR = NS.ItemSearchWindow, NS.ItemSearchGroups
    W.Open()
    assertEqual(GR.OpenTab(), "items")
    W.SetQuery("fixture")
    m.__fireTimers()   -- the debounce: the Items search; NPCs and Quests wait a frame each
    assertTrue(#W.Groups().items > 0)
    W.SetQuery("fixture hunt")   -- typed before the NPCs search's frame
    for _ = 1, 4 do m.__fireTimers() end
    -- red under: the NPCs search for "fixture hunt" run into "fixture"'s matches, Items kept on their stale
    -- count and the pick locked for the new query, so its own search never picks again
    assertEqual(#W.Groups().items, 0, "no item by that name")
    assertEqual(GR.OpenTab(), "quests", "the first tab with rows opens")
end)

test("browse window: each tab sorts on its own; the Matches mark sorts the open tab", function()
    local NS = enabled()
    local W = NS.ItemSearchWindow
    W.SlashSearch("fixture")
    local items = ids(W.Groups().items)
    W.SortMatches("id", "creatures")
    assertEqual(W.Groups().creatures[1].id, IDS.gnoll, "the creatures by id")
    assertEqual(ids(W.Groups().items), items, "the items keep their order")
    local f = W.Frame()
    f.searchTabs.tabs.quests:__fire("OnClick", "LeftButton")
    -- red under: a Matches mark that sorts the items whatever tab is open
    assertEqual(f.matchHead.note:GetText(), "Best match")
    W.SortMatches("name", NS.ItemSearchGroups.OpenTab())
    assertEqual(W.Groups().quests[1].name, "Fixture Errand")
    assertEqual(ids(W.Groups().items), items, "the items still keep theirs")
    assertEqual(f.matchHead.note:GetText(), "Name")
end)

test("browse window: Enter shows the first row of the open tab, the tab a new query picks", function()
    local NS = enabled()
    local W = NS.ItemSearchWindow
    W.Open()
    W.SetQuery("fixture gnoll")
    W.ShowFirst()
    -- red under: an Enter that only ever shows items
    assertEqual(W.Subject().kind, "npc"); assertEqual(W.Subject().id, IDS.gnoll)
    assertNil(W.ShownItem())
    W.SetQuery("fixture")
    W.ShowFirst()
    -- red under: an Enter that shows the first item while the NPCs tab is open
    assertEqual(W.Subject().kind, "npc", "the NPCs tab stays open and has rows")
    W.SetQuery("fixture hunt")
    W.ShowFirst()
    assertEqual(W.Subject().kind, "quest")
end)

test("browse window: a search typed while the item-name index builds says Indexing, and runs again once it is ready", function()
    local NS, m = enabled()
    local W = NS.ItemSearchWindow
    local db = NS.ForeverDB
    local building = true
    local ready, search = db.IndexReady, db.SearchItems
    db.IndexReady = function(name)
        if building and name == "itemNames" then return false, "pending" end
        return ready(name)
    end
    db.SearchItems = function(...) if building then return {} end return search(...) end
    W.Open()
    W.SetQuery("blade")
    m.__fireTimers(); m.__fireTimers(); m.__fireTimers()
    local f = W.Frame()
    -- red under: "No item by that name." for an item the index has not reached yet
    assertEqual(W.Matches().note, "indexing")
    assertEqual(f.matchNote:GetText(), "Indexing…")
    assertEqual(NS.ItemSearchGroups.OpenTab(), "items", "the tab waits for its index")
    assertFalse(NS.ItemSearchWindowSearch.IndexStep(), "still building: nothing runs")
    building = false
    -- red under: a search that stays empty once the index is built
    assertTrue(NS.ItemSearchWindowSearch.IndexStep(), "the index is ready: the search runs again")
    assertEqual(#W.Matches().rows, 3)
    assertFalse(f.matchNote:IsShown())
end)

-- IR-IS-REV: the stepped work stops with the window. An index that is ready while the window is closed runs
-- no search on the hidden window; the next open runs it (the frame after), so the tab is not left on
-- "Indexing...".
test("browse window: an index ready while the window is closed searches on the next open, never hidden", function()
    local NS, m = enabled()
    local W = NS.ItemSearchWindow
    local db = NS.ForeverDB
    local building, searched = true, 0
    local ready, search = db.IndexReady, db.SearchItems
    db.IndexReady = function(name)
        if building and name == "itemNames" then return false, "pending" end
        return ready(name)
    end
    db.SearchItems = function(...)
        searched = searched + 1
        if building then return {} end
        return search(...)
    end
    W.Open()
    W.SetQuery("blade")
    m.__fireTimers(); m.__fireTimers(); m.__fireTimers()
    assertEqual(W.Matches().note, "indexing")
    W.Close(); m.__fireTimers()
    building = false
    local before = searched
    -- red under: the hidden window's search run again, its other tabs' searches chained after it
    assertFalse(NS.ItemSearchWindowSearch.IndexStep(), "the window is closed: nothing runs")
    assertFalse(NS.ItemSearchWindowSearch.Pending(), "no later tab's search armed")
    assertEqual(searched, before)
    W.Open()
    m.__fireTimers()
    assertEqual(#W.Matches().rows, 3, "the open runs the search the index waited on")
    assertFalse(W.Frame().matchNote:IsShown())
end)

test("browse window: the Search finds switches leave a tab out", function()
    local NS = enabled()
    local W = NS.ItemSearchWindow
    NS.db.profile.window.searchNPCs = false
    NS.db.profile.window.searchQuests = false
    W.SlashSearch("fixture")
    local f = W.Frame()
    assertEqual(#W.Groups().creatures, 0); assertEqual(#W.Groups().quests, 0)
    -- red under: a tab drawn for a search that is switched off
    assertFalse(f.searchTabs.tabs.creatures:IsShown()); assertFalse(f.searchTabs.tabs.quests:IsShown())
    assertTrue(f.searchTabs.tabs.items:IsShown())
    NS.db.profile.window.searchQuests = true
    W.SlashSearch("errand")
    assertEqual(ids(W.Groups().quests), IDS.errand .. "," .. IDS.gone)
    assertEqual(NS.ItemSearchGroups.OpenTab(), "quests")
    NS.db.profile.window.searchQuests = false
    W.SlashSearch("blade")
    assertEqual(NS.ItemSearchGroups.OpenTab(), "items", "the open tab switched off: the first still on opens")
end)

-- ── the window: the subject, the history and the pane ───────────────────────────────────────

test("browse window: a creature match shows the creature pane; back and forward walk the history", function()
    local NS = enabled()
    local W = NS.ItemSearchWindow
    W.ShowItem(IDS.blade)
    W.SlashSearch("fixture gnoll")   -- no item: the NPCs tab opens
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
    assertTrue(f.subjectPane.tabs.npcDrops:IsShown(), "the creature's tabs (NS-IS-04)")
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
    local people = {}
    for _, r in ipairs(NS.NPCSearchPane.TableRows()) do people[#people + 1] = r._row.cells.name.text end
    assertEqual(table.concat(people, ","), "Fixture Gnoll,Fixture Crate,Fixture Vendor", "who gives it and takes it in")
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
    m.SearchMasterKey:__fire("OnClick", "LeftButton", true)
    assertTrue(W.IsShown()); assertEqual(W.Subject().kind, "npc"); assertEqual(W.Subject().id, IDS.kobold)
    m.SearchMasterKey:__fire("OnClick", "LeftButton", true)
    assertTrue(W.IsShown(), "over the creature it shows, it stays open")
    assertEqual(W.History().count, 1, "and pushes nothing")
    m.UnitGUID = function() return "Player-1234-0ABCDEF0" end
    tdp.hide(tip)
    tdp.showUnit(tip, "Player-1234-0ABCDEF0")
    m.SearchMasterKey:__fire("OnClick", "LeftButton", true)
    assertFalse(W.IsShown(), "over a player: no creature, the key toggles")
end)
