-- tests/test_item_search_window.lua — the Search Master window (DropWatcher#17, Item Search spec §4.5;
-- Item Search feedback spec §5, ISF-DW-05 and ISF-DW-06): its pure search half
-- (modules/ItemSearchView.lua) and its frame edge (modules/ItemSearchWindow.lua,
-- modules/ItemSearchGrid.lua): the ways in (the Search Master key, `/sm search`, the launcher's Show window), the
-- debounced search (an id without ForeverDB, a name through SearchItems), the frame (title, footer,
-- no lock, the resize and the saved size), the matches (their header, sort, selection, hover and
-- shift-click), the item header's shift-click, the tabs and their tables, the section headers'
-- marks and every tooltip, and the waypoint pins. The tabs' pure rows and columns are
-- tests/test_item_search_tabs.lua's. Every ForeverDB value is the kit fake's invented data
-- (tests/_kit/mock_foreverdb.lua); the Crafting rows read the shipped recipe table (Blizzard client
-- DB2 data). The map names and spots below are invented too.

local T = _G.IS_TEST
local test, assertEqual, assertTrue, assertFalse, assertNil =
    T.test, T.assertEqual, T.assertTrue, T.assertFalse, T.assertNil

local FDB = dofile("tests/_kit/mock_foreverdb.lua")
local IDS = FDB.IDS


local LINEN = 2589   -- Linen Cloth: a First Aid and Tailoring reagent in the shipped table
local BOLT = 2996    -- Bolt of Linen Cloth: a Tailoring reagent of recipes taught by patterns (ISR3-DW-08)

-- The client's map names and waypoint API, invented: `waypoints` records each user waypoint.
local function installMap(mm, opts)
    opts = opts or {}
    mm.waypoints = {}
    mm.C_Map = {
        GetMapInfo = function(id) return ({ [IDS.mapA] = { name = "Fixture Vale" }, [IDS.mapB] = { name = "Fixture Hills" } })[id] end,
    }
    if opts.waypoint ~= false then
        mm.C_Map.CanSetUserWaypointOnMap = function() return true end
        mm.C_Map.SetUserWaypoint = function(p) mm.waypoints[#mm.waypoints + 1] = p end
        mm.UiMapPoint = { CreateFromCoordinates = function(map, x, y) return { map = map, x = x, y = y } end }
    end
end

-- The addon enabled with the ForeverDB fake; `load` makes the first ask (IS.Ask; default on).
local function enabled(opts)
    opts = opts or {}
    local fake
    local NS, _, m = T.enableAddon{ mock = function(mm)
        fake = FDB.install(mm, { preset = opts.preset or "present" })
        mm.GetCoinTextureString = function(copper) return ("%dc"):format(copper) end
        installMap(mm, opts)
        if opts.setup then opts.setup(mm) end
    end }
    if opts.load ~= false then
        m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
        NS.ForeverDB.Available()   -- ForeverDB loaded (the scheduler loads it; a lookup loads in the harness)
        -- the indexes built, the item names included: from LibKa0s v1.138.0 (ForeverDB 10.3.2) a host
        -- that steps never has SearchItems build on first use (IndexReady("itemNames"))
        NS.ForeverDB.PrepareIndexes()
    end
    return NS, m, fake
end

-- ── the pure rows ───────────────────────────────────────────────────────────────────────────

test("item search view: the box's text is an id (all digits), a name (two letters or more), short or empty", function()
    local NS = T.newAddon()
    local V = NS.ItemSearchView
    assertEqual(V.Classify("  990101 ").kind, "id"); assertEqual(V.Classify("990101").id, 990101)
    assertEqual(V.Classify("bl").kind, "name"); assertEqual(V.Classify(" blade ").query, "blade")
    assertEqual(V.Classify("b").kind, "short")
    assertEqual(V.Classify("").kind, "none"); assertEqual(V.Classify(nil).kind, "none")
    -- red under: "0" read as an item id
    assertEqual(V.Classify("0").kind, "none")
end)

test("item search view: an id is looked up directly, without ForeverDB from the client's cache, else a bare row", function()
    local NS = T.newAddon()
    local V = NS.ItemSearchView
    local client = function(id) return id == LINEN and { id = id, name = "Linen Cloth", quality = 1 } or nil end
    local rows, note = V.Matches(tostring(LINEN), { state = "missing", clientItem = client })
    -- red under: an id search that needs ForeverDB (spec §4.5: it works without it)
    assertEqual(#rows, 1); assertEqual(rows[1].id, LINEN); assertEqual(rows[1].name, "Linen Cloth"); assertNil(note)
    rows = V.Matches("123456", { state = "missing", clientItem = client })
    assertEqual(rows[1].id, 123456, "an item the client has not cached still has a row")
    assertNil(rows[1].name)
end)

test("item search view: a name searches ForeverDB only once it is loaded; before it says loading, without it the spec line", function()
    local NS = T.newAddon()
    local V = NS.ItemSearchView
    local asked = 0
    local db = { SearchItems = function(q, limit)
        asked = asked + 1
        assertEqual(q, "blade"); assertEqual(limit, 50)
        return { { id = 1, name = "Bladed", quality = 3 }, { id = 2, name = "Blade" } }
    end }
    local rows, note = V.Matches("blade", { state = "loading", db = db, limit = 50 })
    -- red under: a name search that reads (so loads) ForeverDB before its load (spec §2)
    assertEqual(#rows, 0); assertEqual(note, "loading"); assertEqual(asked, 0)
    rows, note = V.Matches("blade", { state = "missing", db = db, limit = 50 })
    assertEqual(#rows, 0); assertEqual(note, "missing"); assertEqual(asked, 0)
    assertEqual(V.NoteText("missing"), "ForeverDB not installed: drop sources, quests and name search are unavailable")
    assertEqual(V.NoteText("loading"), "ForeverDB: loading…")
    rows, note = V.Matches("blade", { state = "loaded", db = db, limit = 50 })
    assertEqual(asked, 1); assertNil(note)
    assertEqual(rows[1].id, 1); assertEqual(rows[2].name, "Blade")
    db.SearchItems = function() return {} end
    assertEqual(select(2, V.Matches("zzz", { state = "loaded", db = db })), "none")
end)

test("item search view: a source's map is the one with the most spots (the lower id on a tie), its first spot the pin", function()
    local NS = T.newAddon()
    local V = NS.ItemSearchView
    local s = V.SpotOf({ [20] = { { x = 0.1, y = 0.2 } }, [10] = { { x = 0.3, y = 0.4 }, { x = 0.5, y = 0.6 } } })
    assertEqual(s.map, 10); assertEqual(s.x, 0.3); assertEqual(s.y, 0.4)
    s = V.SpotOf({ [20] = { { x = 0.1, y = 0.2 } }, [10] = { { x = 0.3, y = 0.4 } } })
    assertEqual(s.map, 10, "a tie: the lower id")
    assertNil(V.SpotOf(nil)); assertNil(V.SpotOf({}))
end)

test("item search view: the item line names quality, class, subclass, level and id; the footer names ForeverDB's state", function()
    local NS = T.newAddon()
    local V = NS.ItemSearchView
    local line = V.ItemLine({ id = 7, quality = 2, classID = 2, subclassID = 7, requiredLevel = 10 }, {
        qualityName = function(q) return q == 2 and "Uncommon" or nil end,
        classNames = function() return "Weapon", "One-Handed Swords" end })
    assertEqual(line, "Uncommon · Weapon · One-Handed Swords · Requires level 10 · id 7")
    assertEqual(V.ItemLine({ id = 7 }), "id 7")
    assertEqual(V.FooterText("loaded", "2099.01.01.1"), "ForeverDB 2099.01.01.1 · loaded")
    assertEqual(V.FooterText("loading", "2099.01.01.1"), "ForeverDB 2099.01.01.1 · loading…")
    assertEqual(V.FooterText("missing"), "ForeverDB · not installed")
    assertNil(V.Notice("loaded"))
    assertEqual(V.Notice("missing"), "ForeverDB not installed: drop sources, quests and name search are unavailable")
end)

test("item search view: the matches sort by Best match (SearchItems' order), Name or Item id", function()
    local NS = T.newAddon()
    local V = NS.ItemSearchView
    local rows = { { id = 30, name = "beta" }, { id = 10 }, { id = 20, name = "Alpha" } }
    local function ids(list)
        local out = {}
        for i, r in ipairs(list) do out[i] = r.id end
        return table.concat(out, ",")
    end
    assertEqual(ids(V.SortMatches(rows, "best")), "30,10,20", "Best match keeps the database's order")
    -- red under: a case-sensitive sort ("Alpha" after "beta" only by byte) or an unnamed row first
    assertEqual(ids(V.SortMatches(rows, "name")), "20,30,10")
    assertEqual(ids(V.SortMatches(rows, "id")), "10,20,30")
    assertEqual(ids(rows), "30,10,20", "the input is never sorted in place")
    assertEqual(V.LevelText(33, 35), "33–35", "an en dash between the levels (feedback spec §5.4)")
end)

-- ── the window: Retail ──────────────────────────────────────────────────────────────────────

-- ── the window: ways in ─────────────────────────────────────────────────────────────────────

test("item search window: the Show window key opens it, with the search box focused, and closes it", function()
    local NS, m = enabled()
    local b = NS.Window.__toggleButton
    assertTrue(b ~= nil, "the Show window key's button")
    local focused = 0
    local real = NS.ItemSearchWindow.Open
    NS.ItemSearchWindow.Open = function(...)
        local ok = real(...)
        local box = NS.ItemSearchWindow.Frame().searchBox
        if rawget(box, "_focusSpy") == nil then
            box._focusSpy = true
            box.SetFocus = function() focused = focused + 1 end
        end
        return ok
    end
    b:__fire("OnClick", "LeftButton")
    assertTrue(NS.ItemSearchWindow.IsShown())
    b:__fire("OnClick", "LeftButton")
    assertFalse(NS.ItemSearchWindow.IsShown(), "a second click closes it")
    b:__fire("OnClick", "LeftButton")
    assertEqual(focused, 1, "the box is focused on an empty open")
    assertTrue(m.UISpecialFrames[#m.UISpecialFrames] == "SearchMasterWindow", "Escape closes it")
end)

test("item search window: `/sm search <id>` shows the item, `/sm search <name>` lists the matches, bare opens it", function()
    local NS = enabled()
    local at
    for i, c in ipairs(NS.COMMANDS) do if c[1] == "search" then at = i end end
    assertTrue(at ~= nil, "the verb is in NS.COMMANDS (and the help)")
    NS.Slash:OnSlash("search " .. IDS.blade)
    assertTrue(NS.ItemSearchWindow.IsShown()); assertEqual(NS.ItemSearchWindow.ShownItem(), IDS.blade)
    NS.Slash:OnSlash("search blade")
    local list = NS.ItemSearchWindow.Matches()
    -- red under: a slash search that waits for the debounce, or one that skips SearchItems
    assertEqual(#list.rows, 3)
    assertEqual(list.rows[1].id, IDS.shard, "a prefix match first")
    NS.ItemSearchWindow.Close()
    NS.Slash:OnSlash("search")
    assertTrue(NS.ItemSearchWindow.IsShown())
end)

-- ── the window: the search ──────────────────────────────────────────────────────────────────

test("item search window: the search runs 0.25 s after the last key, and Enter shows the first match", function()
    local NS, m = enabled()
    local W = NS.ItemSearchWindow
    W.Open()
    W.SetQuery("bla")
    m.advance(0.2)
    W.SetQuery("blade")
    m.advance(0.2)
    -- red under: no debounce (a search per key)
    assertEqual(#W.Matches().rows, 0, "still typing")
    m.advance(0.1)
    assertEqual(#W.Matches().rows, 3, "0.25 s after the last key")
    W.SetQuery("fixture blade")
    W.ShowFirst()
    assertEqual(W.ShownItem(), IDS.blade, "Enter: the first match at once")
end)

test("item search window: without ForeverDB an id still shows the item, with Crafting and the spec §1 line", function()
    local NS, m = enabled({ preset = "missing" })
    local W = NS.ItemSearchWindow
    W.Open()
    W.SetQuery(tostring(LINEN))
    m.advance(0.25)
    assertEqual(W.Matches().rows[1].id, LINEN)
    W.SetQuery("linen")
    m.advance(0.25)
    assertEqual(W.Matches().note, "missing", "a name needs ForeverDB")
    assertTrue(W.ShowItem(LINEN))
    local f = W.Frame()
    -- red under: a notice-less pane without ForeverDB, or no Crafting from the shipped table
    assertEqual(f.notice:GetText(), "ForeverDB not installed: drop sources, quests and name search are unavailable")
    assertEqual(NS.ItemSearchWindow.ShownTab(), "crafting", "the one tab: Crafting")
    assertEqual(f.foot.left:GetText(), "ForeverDB · not installed")
end)

test("item search window: ForeverDB installed but not loading: the matches note agrees with the notice", function()
    for _, preset in ipairs({ "loadfails", "reshaped" }) do
        local NS, m = enabled({ preset = preset })
        local W = NS.ItemSearchWindow
        W.Open()
        W.SetQuery("linen")
        m.advance(0.25)
        -- red under: an installed ForeverDB called "not installed" by the matches list
        assertEqual(W.Matches().note, "failed", preset)
        assertEqual(NS.ItemSearchView.NoteText(W.Matches().note),
            "ForeverDB did not load: drop sources, quests and name search are unavailable", preset)
        assertTrue(W.ShowItem(LINEN))
        assertEqual(W.Frame().notice:GetText(), NS.ItemSearchView.NoteText(W.Matches().note), preset)
    end
end)

test("item search window: the first open loads ForeverDB; opened in combat, a search says loading until combat's end", function()
    local NS, m, fake = enabled({ load = false })
    local W = NS.ItemSearchWindow
    m.inCombat = true
    W.Open()
    W.SetQuery("blade")
    m.advance(0.25)
    -- red under: ForeverDB's 12 MB load in combat, or a window search that loads it (the reads never load)
    assertEqual(W.Matches().note, "loading"); assertEqual(fake.loads, 0)
    assertEqual(W.Frame().foot.left:GetText(), "ForeverDB 2099.01.01.1 · loading…")
    m.inCombat = false
    m.fireLoadEvent("PLAYER_REGEN_ENABLED")
    -- red under: the load stacked in the regen frame (performance-§14)
    assertEqual(fake.loads, 0, "not in the regen frame")
    m.advance(0)
    assertEqual(fake.loads, 1, "the open's ask, on a frame after combat's end")
    -- red under: a load that leaves the open window on its loading line
    assertEqual(W.Frame().foot.left:GetText(), "ForeverDB 2099.01.01.1 · loaded", "the open window repaints")
    W.Close(); W.Open()
    m.advance(0)
    assertEqual(fake.loads, 1, "a later open loads nothing again")
end)

-- ── the window: the detail pane ─────────────────────────────────────────────────────────────

-- ── the window: the frame (feedback spec §5.1) ──────────────────────────────────────────────

test("item search window: the title is the short brand, the footer ForeverDB alone, and the lock holds the title-bar drag", function()
    local NS, m = enabled()
    m.bindKey("ALT-CTRL-S", "CLICK SearchMasterKey:LeftButton")
    local W = NS.ItemSearchWindow
    W.Open()
    local f = W.Frame()
    -- the window is this addon's own: the bare addon name (Ka0s stays in the TOC Title and the
    -- settings parent), never Drop Watcher's "Drop Watcher · Item Search"
    assertEqual(f.title:GetText(), "Search Master")
    assertEqual(NS.Constants.BRAND, "Ka0s Search Master", "the full brand is kept for the list surfaces")
    assertEqual(f.foot.left:GetText(), "ForeverDB 2099.01.01.1 · loaded")
    -- red under: the key hint in the footer (W2)
    assertEqual(f.foot.right:GetText(), "")
    assertNil(W.LinkInChat); assertNil(W.Recent)
    -- the title-bar marks: lock, minimize, settings, close (standalone-windows; MIN-IS)
    assertEqual(table.concat(f.headerButtons.order, ","), "lock,minimize,settings,close")
    local moved = 0
    f.StartMoving = function() moved = moved + 1 end
    NS.SetByPath("locked", true)
    f.titleBar:__fire("OnDragStart")
    assertEqual(moved, 0, "locked: the drag does not move it")
    NS.SetByPath("locked", false)
    f.titleBar:__fire("OnDragStart")
    assertEqual(moved, 1, "unlocked: it moves by its title bar")
end)

test("item search window: it opens at 1180 x 680, resizes from the corner down to 900 x 520, and keeps its size", function()
    local NS = enabled()
    local W = NS.ItemSearchWindow
    W.Open()
    local f = W.Frame()
    -- red under: a fixed window with no grip (W14)
    assertTrue(f.resizeGrip ~= nil, "a resize grip")
    assertTrue(f:IsResizable())
    local minW, minH = f:GetResizeBounds()
    -- red under: the pre-R9 980 x 600 window with a 760 x 440 floor (IR-IS-W1)
    assertEqual(minW, 900); assertEqual(minH, 520)
    assertEqual(f:GetWidth(), 1180); assertEqual(f:GetHeight(), 680)
    f.resizeGrip:__fire("OnMouseDown", "LeftButton")
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", nil, "BOTTOMLEFT", 120, 640)
    f:SetSize(1200, 700)
    f.resizeGrip:__fire("OnMouseUp", "LeftButton")
    local g = NS.db.profile.window
    assertEqual(g.size[1], 1200); assertEqual(g.size[2], 700)
    assertEqual(table.concat(g.point, ","), "TOPLEFT,BOTTOMLEFT,120,640", "the point is saved with the size")
    f:SetSize(500, 300)
    W.ApplySettings()
    assertEqual(f:GetWidth(), 1200, "the saved size comes back")
end)

test("item search window: a saved size under the new default is kept; only the minimum clamps (R9)", function()
    local NS = enabled()
    local W = NS.ItemSearchWindow
    local K = NS.Constants.ITEM_SEARCH.WINDOW
    assertEqual(K.LEFT_W, 260, "the left pane is 260 wide")
    NS.db.profile.window.size = { 1000, 600 }
    W.Open()
    local f = W.Frame()
    -- red under: a saved size grown to the new 1180 x 680 default
    assertEqual(f:GetWidth(), 1000, "a saved width under the default is not grown")
    assertEqual(f:GetHeight(), 600, "a saved height under the default is not grown")
    NS.db.profile.window.size = { 800, 480 }
    W.ApplySettings()
    assertEqual(f:GetWidth(), 900, "a saved width under the minimum clamps")
    assertEqual(f:GetHeight(), 520, "a saved height under the minimum clamps")
end)

test("item search window: a wider window gives the tables' flex columns the room", function()
    local NS = enabled()
    local W = NS.ItemSearchWindow
    W.ShowItem(IDS.blade)
    local f = W.Frame()
    local narrow = f.grid.layout.source.w
    f.resizeGrip:__fire("OnMouseDown", "LeftButton")
    f:SetSize(1400, 700)
    f.resizeGrip:__fire("OnMouseUp", "LeftButton")
    -- red under: fixed columns that never use the room (W8)
    assertTrue(f.grid.layout.source.w > narrow, "the Source column grew")
    assertEqual(f.grid.layout.chance.w, 120, "a fixed column keeps its width (R9: Chance 120 on every tab)")
end)

test("item search window: every text takes the table font and the one row height", function()
    local NS = enabled()
    local H = NS.Constants.WINDOW.ROW_H
    local W = NS.ItemSearchWindow
    W.SlashSearch("blade")
    W.ShowItem(IDS.blade)
    local f = W.Frame()
    local row = W.TableRows()[1]
    -- red under: the window's own 20 px comfortable rows (W3)
    assertEqual(row:GetHeight(), H)
    assertTrue(row.cells[1].text.isTableText, "a cell is a table text (NS.Rows.ApplyRowFont)")
    assertEqual(W.MatchRows()[1]:GetHeight(), H, "the matches too")
    assertTrue(W.MatchRows()[1].cells.name.text.isTableText)
    -- red under: GameFontNormalLarge on the header's name (it is the detail card's item title)
    assertEqual(f.name.__template, "GameFontNormal")
end)

test("item search window: recent searches are gone: no list and no store", function()
    local NS = enabled()
    local W = NS.ItemSearchWindow
    W.ShowItem(IDS.blade)
    -- red under: the list (W4)
    assertNil(rawget(W.Frame(), "recentHost")); assertNil(NS.ItemSearchView.PushRecent)
    assertNil(NS.db.global.recent, "nothing is stored account-wide")
end)

-- ── the window: the matches (feedback spec §5.2) ────────────────────────────────────────────

test("item search window: the matches' header counts them and sorts them", function()
    local NS = enabled()
    local W = NS.ItemSearchWindow
    W.SlashSearch("blade")
    local f = W.Frame()
    -- red under: a bare "Matches" heading with no count (W10)
    assertEqual(f.matchHead.title:GetText(), "Matches"); assertEqual(f.matchHead.count:GetText(), "· 3")
    assertTrue(f.matchHead.marks.sort:IsShown())
    assertEqual(NS.Chrome.TooltipOf(f.matchHead.marks.sort)[1], "Sort the matches")
    W.SortMatches("id")
    assertEqual(W.MatchRows()[1].itemID, IDS.blade, "by id: the blade's is the lowest")
    W.SortMatches("name")
    assertEqual(W.MatchRows()[1].itemID, IDS.shard, "Bladed Fixture Shard first by name")
end)

-- The library box's clear mark replaces the window's own Clear button (LibKa0s#148, the owner's
-- ruling 3 of Ka0sAddonsCommonTasks docs/2026-12-19-PERF_LOADS_WINDOWS): one "x" inside the box,
-- shown while it holds text; a click empties the box and the matches at once.
test("item search window: the search box's clear mark replaces the Clear button and empties the matches at once", function()
    local NS = enabled()
    local W = NS.ItemSearchWindow
    W.SlashSearch("blade")
    local f = W.Frame()
    -- red under: the window's own Clear button beside the box
    assertNil(rawget(f, "clearButton"), "no Clear button of the window's own")
    local mark = f.searchBox.clear
    assertTrue(mark ~= nil, "the library's clear mark")
    assertEqual(#W.Matches().rows, 3)
    mark:__fire("OnClick", "LeftButton")
    -- red under: the empty text waiting out the search debounce before the matches go
    assertEqual(f.searchBox:GetText(), "")
    assertEqual(#(W.Matches().rows or {}), 0, "the matches go with the text, at once")
end)

-- The window keeps its own 0.25 s debounce (it carries the fold's pending search and the close's
-- cancel), so the library box's typing debounce is off: one wait after the last key, not two.
test("item search window: a key typed in the box waits the window's debounce alone, not the box's as well", function()
    local NS, m = enabled()
    local W = NS.ItemSearchWindow
    W.Open()
    local box = W.Frame().searchBox
    box:SetText("blade")
    box:__fire("OnTextChanged", true)
    m.advance(0.2)
    assertEqual(#(W.Matches().rows or {}), 0, "still inside the debounce")
    m.advance(0.1)
    -- red under: the box's 0.15 s debounce stacked before the window's 0.25 s
    assertEqual(#W.Matches().rows, 3, "0.25 s after the key")
end)

test("item search window: the selected match wears the selection look; hover is its tooltip; shift-click links it", function()
    local link = "|cff1eff00|Hitem:" .. IDS.blade .. "::|h[Fixture Blade]|h|r"
    local NS, m = enabled({ setup = function(mm)
        local real = mm.C_Item.GetItemInfo
        mm.C_Item.GetItemInfo = function(id)
            if id == IDS.blade then return "Fixture Blade", link, 2, 15, 10, "", "", 1, "", 9990001, 0, 2, 7 end
            return real(id)
        end
    end })
    local W = NS.ItemSearchWindow
    W.SlashSearch("blade")
    W.ShowItem(IDS.blade)
    local selected, others = nil, 0
    for _, row in ipairs(W.MatchRows()) do
        if row.itemID == IDS.blade then selected = row elseif not row.selected:IsShown() then others = others + 1 end
    end
    -- red under: no mark on the item the right pane shows (W5)
    assertTrue(selected ~= nil and selected.selected:IsShown() and selected.edge:IsShown())
    assertEqual(others, 2, "the other matches are not selected")
    selected:__fire("OnEnter")
    assertEqual(m.tooltipLinks[#m.tooltipLinks], link, "the item's game tooltip")
    m.shift = true
    selected:__fire("OnClick", "LeftButton")
    -- red under: a shift-click that opens the item instead of linking it (W7)
    assertEqual(m.chatLinks[#m.chatLinks], link)
    m.shift = false
end)

test("item search window: the header's icon and name show the item's tooltip and shift-click link it", function()
    local link = "|cff1eff00|Hitem:" .. IDS.blade .. "::|h[Fixture Blade]|h|r"
    local NS, m = enabled({ setup = function(mm)
        local real = mm.C_Item.GetItemInfo
        mm.C_Item.GetItemInfo = function(id)
            if id == IDS.blade then return "Fixture Blade", link, 2, 15, 10, "", "", 1, "", 9990001, 0, 2, 7 end
            return real(id)
        end
    end })
    local W = NS.ItemSearchWindow
    W.ShowItem(IDS.blade)
    local f = W.Frame()
    -- red under: the Link in chat button (W7)
    assertNil(rawget(f, "linkButton"))
    assertEqual(f.name:GetText(), "Fixture Blade")
    f.nameButton:__fire("OnEnter")
    assertEqual(m.tooltipLinks[#m.tooltipLinks], link)
    m.shift = true
    f.icon:__fire("OnClick", "LeftButton")
    f.nameButton:__fire("OnClick", "LeftButton")
    assertEqual(#m.chatLinks, 2); assertEqual(m.chatLinks[2], link)
    m.shift = false
    f.icon:__fire("OnClick", "LeftButton")
    assertEqual(#m.chatLinks, 2, "a plain click links nothing")
    W.ShowItem(IDS.pebble)
    -- red under: an empty tab strip for an item ForeverDB knows nothing about (spec §5.3)
    assertFalse(f.tabStrip:IsShown()); assertTrue(f.noFacts:IsShown())
    -- no icon known (neither ForeverDB nor the client has one): the missing-icon fallback, LibKa0s'
    -- outlined ring (GLYPH-02, the owner's pick: gi:help), never the help mark (ph:question is the
    -- (?) help's). Red under: Open Iconic's `help`
    local icon = NS.Compat.ItemIcon
    NS.Compat.ItemIcon = function() return nil end
    W.ShowItem(990999)
    NS.Compat.ItemIcon = icon
    assertEqual(f.icon.art:GetTexture(), NS.Icon("gi:help"))
    assertTrue(NS.Icon("gi:help"):find("game-icons\\help", 1, true) ~= nil, tostring(NS.Icon("gi:help")))
    -- the glyph drawn whole: the crop of the item icon before it was reset (skinning-§11)
    local l, r = f.icon.art:GetTexCoord()
    assertEqual(l, 0); assertEqual(r, 1)
    W.ShowItem(IDS.pebble)
    m.shift = true
    f.icon:__fire("OnClick", "LeftButton")
    assertTrue(m.prints[#m.prints]:find("That item is still loading", 1, true) ~= nil, "no client link yet")
    m.shift = false
end)

-- ── the window: the tabs and tables (feedback spec §5.3 to §5.6) ────────────────────────────

local function tabLabels(f)
    local out = {}
    for _, key in ipairs({ "drops", "vendors", "quests", "crafting", "skinned" }) do
        if f.tabs[key]:IsShown() then out[#out + 1] = f.tabs[key].label:GetText() end
    end
    return table.concat(out, ",")
end

test("item search window: the blade has a tab per section with rows, its count in the label, and remembers the pick", function()
    local NS = enabled()
    local W = NS.ItemSearchWindow
    W.ShowItem(IDS.blade)
    local f = W.Frame()
    -- red under: a tab for a section with no rows, or the old stacked sections (W8)
    assertEqual(tabLabels(f), "Drops from 4,Sold by 2,Quests 1")
    assertEqual(W.ShownTab(), "drops", "the first tab")
    assertEqual(NS.Chrome.TooltipOf(f.tabs.drops)[1], "Drops from")
    f.tabs.quests:__fire("OnClick", "LeftButton")
    assertEqual(W.ShownTab(), "quests")
    -- the quest's mark before its title in the first cell (R9), its Role after it
    local first = W.TableRows()[1]
    assertTrue(first.cells[1].text:GetText():find(" Fixture Errand$") ~= nil, first.cells[1].text:GetText())
    assertEqual(first.cells[2].text:GetText(), "Reward from", "the reward row, with its Role")
    W.ShowItem(IDS.leather)
    -- red under: the tab picked last forgotten for the next item that has it
    assertEqual(W.ShownTab(), "quests")
    assertEqual(NS.db.profile.window.tab, "quests")
    W.ShowItem(IDS.blade)
    f.tabs.vendors:__fire("OnClick", "LeftButton")
    W.ShowItem(IDS.leather)
    assertEqual(W.ShownTab(), "quests", "an item without the picked tab shows its first")
end)

test("item search window: the Quests tab's marks are the tooltip's, game-style at MARK_SIZE: ready, in the log, can pick up", function()
    local states = {}
    local NS = enabled({ setup = function(mm)
        mm.UnitRace = function() return "R", "R", 1 end
        mm.UnitClass = function() return "C", "C", 4 end
        mm.C_QuestLog = {
            GetLogIndexForQuestID = function(id) if states[id] then return 1 end end,
            IsQuestFlaggedCompleted = function() return false end,
            ReadyForTurnIn = function(id) return states[id] == "ready" end,
        }
    end })
    states[IDS.hunt], states[IDS.errand] = "ready", "log"
    local W, IST, C = NS.ItemSearchWindow, NS.ItemSearchTip, NS.Constants
    W.ShowItem(IDS.leather)
    W.Frame().tabs.quests:__fire("OnClick", "LeftButton")
    local marks, titles = {}, {}
    for _, row in ipairs(W.TableRows()) do
        -- the mark sits in the Quest cell, before the title (R9, IR-IS-W5)
        local mark, title = row.cells[1].text:GetText():match("^(.-|t) (.*)$")
        marks[#marks + 1], titles[#titles + 1] = mark, title
    end
    -- red under: the window's own mark mapping (a `?` for can, the old `!` for the log)
    assertEqual(marks[1], IST.QuestMark("ready", C.ITEM_SEARCH.MARK_SIZE), "ready to turn in ranks first")
    assertEqual(marks[2], IST.QuestMark("log", C.ITEM_SEARCH.MARK_SIZE))
    assertTrue(marks[1]:find("ActiveQuestIcon:14:14:", 1, true) ~= nil)
    assertEqual(table.concat(titles, ","), "Fixture Hunt,Fixture Errand")
end)

test("item search window: the section header counts the rows, names the sort and shows Reset only off the default", function()
    local NS = enabled()
    local W = NS.ItemSearchWindow
    W.ShowItem(IDS.blade)
    local h = W.Frame().section
    -- The heading's icon, the tooltip's (IS-7), in front of its words.
    assertEqual(h.title:GetText(), NS.ItemSearchHeadIcons.Escape("drops") .. " Drops from"); assertEqual(h.count:GetText(), "· 4 sources")
    assertEqual(h.note:GetText(), "sorted: Best for you")
    -- red under: a Reset with nothing to reset (spec §5.5)
    assertFalse(h.marks.reset:IsShown()); assertTrue(h.marks.filter:IsShown()); assertTrue(h.marks.sort:IsShown())
    assertNil(h.marks.filter:GetBadge(), "no filter narrows: no badge")
    for _, key in ipairs({ "filter", "sort" }) do
        assertTrue(#NS.Chrome.TooltipOf(h.marks[key]) >= 2, key .. " has a tooltip")
    end
    W.SetFilter("drops", "npc", false)
    assertEqual(h.count:GetText(), "· 2 of 4 sources", "the creatures went")
    assertEqual(h.marks.filter:GetBadge(), "text.accent", "a narrowing filter fills the funnel")
    assertTrue(h.marks.reset:IsShown())
    assertEqual(NS.Chrome.TooltipOf(h.marks.reset)[1], "Reset")
    h.marks.reset:__fire("OnClick", "LeftButton")
    assertEqual(h.count:GetText(), "· 4 sources")
    assertFalse(h.marks.reset:IsShown())
end)

test("item search window: a column's title sorts the table, and a second click flips it", function()
    local NS = enabled()
    local W = NS.ItemSearchWindow
    W.ShowItem(IDS.blade)
    local g = W.Frame().grid
    local level
    for _, b in ipairs(g.labels) do if b.key == "level" then level = b end end
    assertTrue(level ~= nil, "the Level label")
    assertTrue(#NS.Chrome.TooltipOf(level) >= 2, "a column label has a tooltip")
    level:__fire("OnClick", "LeftButton")
    assertEqual(W.ViewState("drops").sort.col, "level"); assertFalse(W.ViewState("drops").sort.desc)
    assertEqual(W.TableRows()[1].cells[1].text:GetText(), "Fixture Kobold", "level 5 first")
    level:__fire("OnClick", "LeftButton")
    -- red under: a second click that does nothing
    assertTrue(W.ViewState("drops").sort.desc)
    assertEqual(W.TableRows()[1].cells[1].text:GetText(), "Fixture Gnoll", "level 10 first")
    assertTrue(level.arrow:IsShown(), "the arrow shows the sort")
    assertEqual(W.Frame().section.note:GetText(), "sorted: Level, high to low")
    -- round 3 spec §4.1, item 11: LootHistory's solid triangles, sort-down high to low, sort-up low to high
    assertTrue(level.arrow:GetTexture():find("sort-down", 1, true) ~= nil, "high to low: sort-down")
    assertEqual(level.arrow:GetAlpha(), 1, "the sort in force: full alpha")
    level:__fire("OnClick", "LeftButton")
    assertTrue(level.arrow:GetTexture():find("sort-up", 1, true) ~= nil, "low to high: sort-up")
end)

test("item search window: a column title lights under the pointer and shows the triangle its click would give", function()
    local NS = enabled()
    local W = NS.ItemSearchWindow
    W.ShowItem(IDS.blade)
    local g = W.Frame().grid
    local by = {}
    for _, b in ipairs(g.labels) do if b:IsShown() and b.key then by[b.key] = b end end
    local level, chance = by.level, by.chance
    assertTrue(level ~= nil and chance ~= nil, "the Level and Chance labels")
    local function same(fs, token)
        local r, gg, b = fs:GetTextColor()
        local er, eg, eb = NS.SkinColor(token)
        return math.abs(r - er) < 1e-6 and math.abs(gg - eg) < 1e-6 and math.abs(b - eb) < 1e-6
    end
    assertTrue(same(level.text, "list.header.text"), "at rest: the header's text")
    assertFalse(level.arrow:IsShown(), "at rest and not the sort: no triangle")
    level:__fire("OnEnter")
    -- red under: a header that does not look clickable (round 3 item 5)
    assertTrue(same(level.text, "text.link"), "hovered: the marks' hot tone")
    assertTrue(level.arrow:IsShown(), "hovered: the next sort's triangle")
    assertEqual(level.arrow:GetAlpha(), NS.ItemSearchGrid.ARROW_HINT_ALPHA, "faint")
    assertTrue(level.arrow:GetTexture():find("sort-up", 1, true) ~= nil, "Level's first click sorts low to high")
    local tip = NS.Chrome.TooltipOf(level)
    assertEqual(tip[#tip]:find("Click: sort by Level; click again to reverse", 1, true) ~= nil, true, "the hint names the column")
    level:__fire("OnLeave")
    assertTrue(same(level.text, "list.header.text")); assertFalse(level.arrow:IsShown(), "left: no triangle")
    chance:__fire("OnEnter")
    assertTrue(chance.arrow:GetTexture():find("sort-down", 1, true) ~= nil, "Chance's first click sorts high to low")
    chance:__fire("OnLeave")
    -- the untitled columns (the pin) get no label at all, and so no hover
    for _, b in ipairs(g.labels) do
        if b:IsShown() then assertTrue(b.key ~= nil, "every shown label sorts") end
    end
end)

test("item search window: every row has a tooltip under the Ka0s rules, a stripe on every other one and the hover wash", function()
    local NS, m = enabled()
    local W = NS.ItemSearchWindow
    W.ShowItem(IDS.blade)
    local rows = W.TableRows()
    assertEqual(#rows, 5, "the gnoll, the crate, the coffer, the kobold, then the World drop row")
    assertTrue(rows[5]._tip.title == "World drop", "the World drop row stays last")
    for i, row in ipairs(rows) do
        assertTrue(row.tipRow, "the hover wash (modules/Chrome.lua's row hover)")
        assertEqual(row.stripe:IsShown(), i % 2 == 0, "row " .. i .. "'s stripe")
        local tip = row._tip
        if tip.item then
            row:__fire("OnEnter")
            assertTrue(m.tooltipLinks[#m.tooltipLinks]:find("item:" .. tip.item, 1, true) ~= nil, "a container: its game tooltip")
        else
            local lines = NS.Chrome.TooltipOf(row)
            -- red under: a row with no tooltip (W9)
            assertTrue(#lines >= 2, "row " .. i .. ": a title and its rows")
        end
    end
    local gnoll
    for _, row in ipairs(rows) do if row._tip.title == "Fixture Gnoll" then gnoll = row end end
    local lines = NS.Chrome.TooltipOf(gnoll)
    assertEqual(lines[1], "Fixture Gnoll")
    local text = table.concat(lines, "\n")
    assertTrue(text:find("Elite, level 10–12", 1, true) ~= nil, "the type and level")
    assertTrue(text:find("Fixture Vale (2 spots)", 1, true) ~= nil, "every zone with its spot count")
    assertTrue(text:find("Click the pin: set a waypoint", 1, true) ~= nil, "a dim hint line last")
end)

test("item search window: Linen's Crafting tab: the glyphs, the My professions chip and the filtered count", function()
    local NS = enabled({ setup = function(mm)
        local lines = { { name = "First Aid", rank = 40, skillID = 129 } }
        mm.C_SkillInfo = { GetNumSkillLines = function() return #lines end, GetSkillLineInfo = function(i) return lines[i] end }
    end })
    local W = NS.ItemSearchWindow
    W.ShowItem(LINEN)
    local f = W.Frame()
    assertEqual(W.ShownTab(), "crafting")
    local label = f.tabs.crafting.label:GetText()
    -- red under: the whole count alone while only First Aid shows (spec §4)
    assertTrue(label:find("^Crafting %d+ ") ~= nil and label:find("/ %d+") ~= nil, label)
    assertTrue(f.section.chip:IsShown()); assertEqual(f.section.chip.label:GetText(), "My professions")
    for _, row in ipairs(W.TableRows()) do
        assertTrue(row.cells[2].text:GetText() == "First Aid", "only First Aid's recipes")
        -- round 3 spec §4.1: the tooltip's glyph at its explicit size; R9: before the recipe's name, in its
        -- cell, after the recipe's icon
        assertTrue(row.cells[1].text:GetText():find("^|T.-:%d+:14:0:0:") ~= nil, "the glyph GLYPH_SIZE wide, as in the tooltip")
        assertTrue(row.cells[1].icon ~= nil and row.cells[1].icon:IsShown(), "the recipe's icon")
    end
    assertEqual(f.grid.layout.recipe.x, NS.ItemSearchTabs.INSET, "the first column inset off the table's edge")
    local shown = #W.TableRows()
    f.section.chip:__fire("OnClick", "LeftButton")
    assertEqual(f.section.chip.label:GetText(), "All professions")
    assertTrue(#W.TableRows() > shown, "every profession's recipes")
    assertEqual(NS.Chrome.TooltipOf(f.section.chip)[1], "All professions")
    assertFalse(NS.db.profile.myProfessionsOnly == false, "the chip is not saved")
end)

test("item search window: a known recipe with no skill-up draws the tooltip's thick gray dash (R4-DW-02)", function()
    local NS = enabled({ setup = function(mm)
        local lines = { { name = "First Aid", rank = 300, skillID = 129 } }
        mm.C_SkillInfo = { GetNumSkillLines = function() return #lines end, GetSkillLineInfo = function(i) return lines[i] end }
        mm.IsPlayerSpell = function() return true end
    end })
    local W = NS.ItemSearchWindow
    W.ShowItem(LINEN)
    local dashes = 0
    for _, row in ipairs(W.TableRows()) do
        local text = row.cells[1].text:GetText()
        -- red under: the window's two-way arrow (owner feedback round 4: "both in tooltip and in ItemSearch window")
        assertTrue(not text:find("arrows-horizontal", 1, true), "no two-way arrow in the window")
        if text:find("icons\\dash:", 1, true) then
            dashes = dashes + 1
            local dash = NS.ItemSearchTip.CraftMark({ known = true, color = "gray" })
            assertEqual(text:sub(1, #dash), dash, "the tooltip's own dash, before the recipe's name")
        end
    end
    assertTrue(dashes > 0, "a known First Aid recipe at rank 300 reads no skill-up")
end)

test("item search window: not-known recipes say Trainer or name their recipe item, and a click opens it (ISR3-DW-08)", function()
    local NS = enabled({ setup = function(mm)
        local lines = { { name = "First Aid", rank = 40, skillID = 129 }, { name = "Tailoring", rank = 40, skillID = 197 } }
        mm.C_SkillInfo = { GetNumSkillLines = function() return #lines end, GetSkillLineInfo = function(i) return lines[i] end }
    end })
    local W = NS.ItemSearchWindow
    W.ShowItem(LINEN)
    local byName, taught = {}, nil
    for _, row in ipairs(W.TableRows()) do byName[row._tip.title] = row end
    -- red under: Linen Bandage (no recipe item in the shipped table) still reading "Not known"
    local bandage = byName["Linen Bandage"]
    assertTrue(bandage ~= nil, "Linen Bandage, a First Aid recipe of Linen")
    local found = false
    for _, c in ipairs(bandage.cells) do found = found or c.text:GetText() == "Trainer" end
    assertTrue(found, "its Status: Trainer")
    assertNil(bandage._item, "a trainer's recipe opens nothing")
    -- Bolt of Linen Cloth's Tailoring patterns: the kit's ForeverDB knows no source of their recipe
    -- items, so such a row's Status is the item, and its click opens it.
    W.ShowItem(BOLT)
    for _, row in ipairs(W.TableRows()) do if row._item and not taught then taught = row end end
    assertTrue(taught ~= nil, "a Bolt of Linen Cloth recipe the shipped table gives a recipe item")
    local text = table.concat(NS.Chrome.TooltipOf(taught), "\n")
    assertTrue(text:find("Recipe item", 1, true) ~= nil and text:find("Click: search the recipe item", 1, true) ~= nil, text)
    local item = taught._item
    taught:__fire("OnClick", "LeftButton")
    -- red under: a row click that opens nothing (the owner's "where to get the recipe from")
    assertEqual(W.ShownItem(), item, "the recipe item shown")
end)

test("item search window: Sold by's Only my faction starts at Hide the other faction's vendors, and Reset returns to it (R4-DW-08)", function()
    local NS = enabled({ setup = function(mm) mm.UnitFactionGroup = function() return "Horde", "Horde" end end })
    local W, TABS = NS.ItemSearchWindow, NS.ItemSearchTabs
    W.ShowItem(IDS.blade)
    W.SelectTab("vendors")
    local function names()
        local out = {}
        for _, row in ipairs(W.TableRows()) do out[#out + 1] = row.cells[1].text:GetText() end
        return table.concat(out, ",")
    end
    -- red under: the chip's old default of off, which listed the Alliance trainer for a Horde player
    assertTrue(W.ViewState("vendors").filters.faction, "on, as the setting")
    assertEqual(names(), "Fixture Vendor")
    assertTrue(TABS.IsDefault("vendors", W.ViewState("vendors"), { faction = true }), "the default: no Reset")
    W.SetFilter("vendors", "faction", false)
    assertEqual(names(), "Fixture Vendor,Fixture Trainer", "the chip off: both, the other side last")
    W.ResetView("vendors")
    assertTrue(W.ViewState("vendors").filters.faction, "Reset returns to the setting")
    NS.SchemaRuntime.Set("hideOtherFaction", false)
    -- red under: the tab keeping the filter it was made with when the setting moves
    assertFalse(W.ViewState("vendors").filters.faction, "the setting off: the chip follows")
    assertEqual(names(), "Fixture Vendor,Fixture Trainer")
    W.ResetView("vendors")
    assertFalse(W.ViewState("vendors").filters.faction, "Reset: the setting, now off")
    assertEqual(TABS.DefaultState("vendors", {}).filters.faction, false, "no option: off")
end)

test("item search window: the Crafting tab's filter follows Only professions you know when the setting moves", function()
    local NS = enabled({ setup = function(mm)
        local lines = { { name = "First Aid", rank = 40, skillID = 129 } }
        mm.C_SkillInfo = { GetNumSkillLines = function() return #lines end, GetSkillLineInfo = function(i) return lines[i] end }
    end })
    local W, TABS = NS.ItemSearchWindow, NS.ItemSearchTabs
    W.ShowItem(LINEN)
    local f = W.Frame()
    assertEqual(f.section.chip.label:GetText(), "My professions")
    NS.SchemaRuntime.Set("myProfessionsOnly", false)
    -- red under: the tab keeping the filter it was made with, and Reset shown though nothing in the
    -- window was clicked (spec §4: the tab starts filtered by the setting)
    assertEqual(f.section.chip.label:GetText(), "All professions")
    assertTrue(TABS.IsDefault("crafting", W.ViewState("crafting"), { mine = false }), "still the default: no Reset")
    NS.SchemaRuntime.Set("myProfessionsOnly", true)
    assertEqual(f.section.chip.label:GetText(), "My professions")
end)

test("item search window: a corner drag, a sort click or a tab pick re-lays the table without building it again", function()
    local NS = enabled()
    local W, ISC = NS.ItemSearchWindow, NS.ItemSearchCells
    W.ShowItem(IDS.blade)
    local f = W.Frame()
    local builds, real = 0, ISC.Build
    ISC.Build = function(...) builds = builds + 1; return real(...) end
    f.resizeGrip:__fire("OnMouseDown", "LeftButton")
    for i = 1, 5 do f:SetSize(1000 + i * 20, 620) end
    f.resizeGrip:__fire("OnMouseUp", "LeftButton")
    W.SortBy("drops", "level")
    W.SelectTab(W.ShownTab())
    -- red under: every resize tick (and every click) reading the facts and ranking every section again
    assertEqual(builds, 0, "the last build reused")
    assertTrue(#W.TableRows() > 0, "the rows still drawn")
    W.ShowItem(IDS.leather)
    assertEqual(builds, 1, "another item builds")
    ISC.Build = real
end)

test("item search window: a show builds the open tab's rows alone; each other tab builds on its first pick (IR-IS-W6)", function()
    local NS = enabled()
    local W, ISC = NS.ItemSearchWindow, NS.ItemSearchCells
    local built, real = {}, ISC.BUILDERS
    ISC.BUILDERS = {}
    for key, fn in pairs(real) do
        ISC.BUILDERS[key] = function(...) built[#built + 1] = key return fn(...) end
    end
    W.ShowItem(IDS.blade)
    local f = W.Frame()
    -- red under: every tab built for the show (#157: the cost of an item with hundreds of sources)
    assertEqual(table.concat(built, ","), "drops", "the open tab alone")
    -- the labels' counts came first, from the counts: the same as the built rows give
    assertEqual(tabLabels(f), "Drops from 4,Sold by 2,Quests 1")
    f.tabs.vendors:__fire("OnClick", "LeftButton")
    assertEqual(table.concat(built, ","), "drops,vendors", "Sold by built on its first pick")
    assertEqual(#W.TableRows(), 2, "its rows drawn")
    f.tabs.drops:__fire("OnClick", "LeftButton")
    f.tabs.vendors:__fire("OnClick", "LeftButton")
    -- red under: a tab built again on every pick
    assertEqual(table.concat(built, ","), "drops,vendors", "a built tab is kept")
    assertEqual(tabLabels(f), "Drops from 4,Sold by 2,Quests 1")
    -- another item: its own open tab alone (Sold by, the one picked last, which the ore has)
    built = {}
    W.ShowItem(IDS.ore)
    assertEqual(W.ShownTab(), "vendors")
    assertEqual(table.concat(built, ","), "vendors")
    ISC.BUILDERS = real
end)

-- ── the window: pins ────────────────────────────────────────────────────────────────────────

-- Item Search feedback spec §6 (ISF-DW-07): TomTom, Search Master's arrow or chat, never the client's own
-- user waypoint. `m.waypoints` records every C_Map.SetUserWaypoint call, which must stay empty. TomTom
-- is told by its folder name (LibKa0s#141): the TomTom global with the folder loaded.
local function withTomTom(m)
    local added = {}
    m.TomTom = { AddWaypoint = function(_, map, x, y, opts) added[#added + 1] = { map, x, y, opts.title } end }
    m.loadedAddons.TomTom = true
    return added
end

test("item search waypoints: who draws the way is the library's shared list, by the setting and what is loaded (LibKa0s#141)", function()
    local NS, m = enabled()
    local WP = NS.ItemSearchWaypoint
    local set = function(v) assertTrue((NS.SchemaRuntime.Set("waypoints", v)), v) end
    -- red under: Search Master's own Resolve and TomTom adapter kept beside the library's
    assertNil(WP.Resolve, "the library's Resolve decides")
    assertNil(NS.Compat.TomTomLoaded, "TomTom is the library's"); assertNil(NS.Compat.AddTomTomWaypoint)
    assertEqual(table.concat(WP.CHOICES, ","), "auto,tomtom,arrow,chat", "the shared list")
    assertEqual(WP.Method(), "arrow", "Automatic without TomTom")
    set("tomtom"); assertEqual(WP.Method(), "arrow", "TomTom not loaded: Search Master's arrow instead")
    set("chat"); assertEqual(WP.Method(), "chat")
    withTomTom(m)
    set("auto"); assertEqual(WP.Method(), "tomtom", "Automatic prefers a loaded TomTom (the spec's W12 call)")
    set("arrow"); assertEqual(WP.Method(), "arrow", "the arrow even with TomTom loaded")
    set("chat"); assertEqual(WP.Method(), "chat", "Chat only even with TomTom loaded")
end)

test("item search waypoints: a TomTom global without the TomTom folder loaded is not TomTom (LibKa0s#141)", function()
    local NS, m = enabled()
    local called = 0
    m.TomTom = { AddWaypoint = function() called = called + 1 end }
    -- red under: TomTom told by its global alone (Item Search's old Compat.TomTomLoaded)
    assertFalse(NS.ItemSearchWaypoint.TomTomLoaded())
    assertEqual(NS.ItemSearchWaypoint.Method(), "arrow")
    assertEqual(NS.ItemSearchWindow.SetPin({ map = IDS.mapA, x = 0.1, y = 0.2 }, "Fixture Gnoll"), "arrow")
    assertEqual(called, 0, "the stand-in is never handed the point")
end)

test("item search window: Chat only names the place in the library's one line and draws no arrow (LibKa0s#141)", function()
    local NS, m = enabled()
    local added = withTomTom(m)
    assertTrue((NS.SchemaRuntime.Set("waypoints", "chat")))
    -- red under: no chat choice, or a chat line in a format of Search Master's own
    assertEqual(NS.ItemSearchWindow.SetPin({ map = IDS.mapA, x = 0.1, y = 0.2 }, "Fixture Gnoll"), "chat")
    assertEqual(m.prints[#m.prints]:match("Waypoint set:.*$"),
        "Waypoint set: Fixture Gnoll (Fixture Vale, 10.0, 20.0), shown by Chat only.")
    assertEqual(#added, 0, "TomTom is not called"); assertEqual(#m.waypoints, 0)
    assertNil(NS.ItemSearchWaypoint.Instance():Target(), "the arrow points nowhere")
end)

test("item search window: with TomTom loaded, Automatic sets TomTom's waypoint at the spot; never the client's", function()
    local NS, m = enabled()
    local added = withTomTom(m)
    assertEqual(NS.GetSetting("waypoints"), "auto", "the default (spec §6)")
    assertEqual(NS.ItemSearchWaypoint.Method(), "tomtom")
    -- red under: a pin that names no map, or the waypoint at the wrong spot
    assertEqual(NS.ItemSearchWindow.SetPin({ map = IDS.mapA, x = 0.1, y = 0.2 }, "Fixture Gnoll"), "tomtom")
    assertEqual(added[1][1], IDS.mapA); assertEqual(added[1][2], 0.1); assertEqual(added[1][3], 0.2)
    assertEqual(added[1][4], "Fixture Gnoll")
    assertEqual(#m.waypoints, 0, "C_Map.SetUserWaypoint is never called")
    local line = m.prints[#m.prints]
    assertTrue(line:find("Fixture Vale", 1, true) ~= nil and line:find("TomTom", 1, true) ~= nil,
        "one chat line names the zone and the arrow: " .. line)
end)

-- IR-IS-REV: TomTom refusing the point (its AddWaypoint raising, under the library's pcall) never leaves a
-- pin doing nothing: the arrow takes it when it can draw, else the chat line.
test("item search window: TomTom refusing the point falls to Search Master's arrow, else to chat", function()
    local NS, m = enabled()
    local WP = NS.ItemSearchWaypoint
    local tries = 0
    m.TomTom = { AddWaypoint = function() tries = tries + 1; error("TomTom: bad map") end }
    m.loadedAddons.TomTom = true
    assertTrue((NS.SchemaRuntime.Set("waypoints", "tomtom")))
    assertEqual(WP.Method(), "tomtom")
    -- red under: a refused point answered nil (the pin did nothing and printed no line)
    assertEqual(NS.ItemSearchWindow.SetPin({ map = IDS.mapA, x = 0.1, y = 0.2 }, "Fixture Gnoll"), "arrow")
    assertEqual(tries, 1, "TomTom was asked first")
    assertEqual(WP.Instance():Target().mapID, IDS.mapA, "the arrow points at the spot")
    assertTrue(m.prints[#m.prints]:find("Search Master's arrow", 1, true) ~= nil, "the line names the arrow")
    local available = WP.ArrowAvailable
    WP.ArrowAvailable = function() return false end
    assertEqual(WP.Set({ map = IDS.mapB, x = 0.3, y = 0.4 }, "Fixture Kobold"), "chat", "no arrow: the chat line")
    WP.ArrowAvailable = available
end)

test("item search window: without TomTom, Search Master's arrow points at the spot; Search Master's arrow wins over TomTom", function()
    local NS, m = enabled()
    local WP = NS.ItemSearchWaypoint
    assertTrue(WP.ArrowAvailable(), "LibKa0s-WaypointArrow-1.0 is vendored")
    assertEqual(WP.Method(), "arrow")
    assertEqual(NS.ItemSearchWindow.SetPin({ map = IDS.mapA, x = 0.5, y = 0.25 }, "Fixture Gnoll"), "arrow")
    local target = WP.Instance():Target()
    -- red under: the client's user waypoint (no arrow on Forever), or the arrow at the wrong spot
    assertEqual(#m.waypoints, 0, "C_Map.SetUserWaypoint is never called")
    assertEqual(target.mapID, IDS.mapA); assertEqual(target.x, 0.5); assertEqual(target.y, 0.25)
    assertEqual(target.label, "Fixture Gnoll")
    assertTrue(m.prints[#m.prints]:find("Search Master's arrow", 1, true) ~= nil, "the chat line names the arrow")
    -- TomTom chosen while it is not loaded: the arrow still points
    assertTrue((NS.SchemaRuntime.Set("waypoints", "tomtom")))
    assertEqual(WP.Method(), "arrow", "TomTom not loaded: Search Master's arrow")
    -- Search Master's arrow chosen with TomTom loaded
    local added = withTomTom(m)
    assertTrue((NS.SchemaRuntime.Set("waypoints", "arrow")))
    assertEqual(NS.ItemSearchWindow.SetPin({ map = IDS.mapB, x = 0.3, y = 0.4 }, "Fixture Kobold"), "arrow")
    assertEqual(#added, 0, "TomTom is not called while Search Master's arrow is picked")
    assertEqual(WP.Instance():Target().mapID, IDS.mapB, "the arrow retargets")
    -- a choice that hands the way to TomTom takes the arrow down
    assertTrue((NS.SchemaRuntime.Set("waypoints", "tomtom")))
    assertNil(WP.Instance():Target(), "the arrow's waypoint went with the choice")
    assertFalse((NS.SchemaRuntime.Set("waypoints", "client")), "the seam refuses an unknown choice")
end)

test("item search window: a pin is a dim map pin, lit on its row's hover, and its tooltip names the arrow", function()
    local NS = enabled()
    local W = NS.ItemSearchWindow
    W.ShowItem(IDS.blade)
    local gnoll
    for _, row in ipairs(W.TableRows()) do if row._tip.title == "Fixture Gnoll" then gnoll = row end end
    local pin = gnoll.pin
    assertTrue(pin:IsShown(), "a row with a spot has a pin")
    -- red under: the white arrow glyph (W11)
    assertEqual(pin.art:GetTexture(), NS.Icon("ph:map-pin"))
    local _, _, _, a = pin.art:GetVertexColor()
    assertEqual(a, NS.ItemSearchGrid.PIN_ALPHA, "dim at rest")
    gnoll:__fire("OnEnter")
    _, _, _, a = pin.art:GetVertexColor()
    assertEqual(a, 1, "lit while the pointer is on its row")
    gnoll:__fire("OnLeave")
    _, _, _, a = pin.art:GetVertexColor()
    assertEqual(a, NS.ItemSearchGrid.PIN_ALPHA, "dim again")
    local text = table.concat(NS.Chrome.TooltipOf(pin), "\n")
    assertTrue(text:find("Set a waypoint", 1, true) == 1, "its title")
    assertTrue(text:find("Fixture Vale", 1, true) ~= nil, "the place")
    assertTrue(text:find("Search Master's arrow", 1, true) ~= nil, "the arrow it uses: " .. text)
    assertTrue(text:find("Click: set a waypoint", 1, true) ~= nil, "the hint")
end)

test("item search window: a stand-down takes Search Master's arrow down", function()
    local NS = enabled()
    local WP = NS.ItemSearchWaypoint
    NS.ItemSearchWindow.SetPin({ map = IDS.mapA, x = 0.5, y = 0.25 }, "Fixture Gnoll")
    local inst = WP.Instance()
    assertTrue(inst:Target() ~= nil)
    NS.SetByPath("enabled", false)
    -- red under: an arrow left pointing while the addon is off
    assertNil(inst:Target(), "the stand-down cleared it")
    assertFalse(inst:IsShown())
end)

-- Audit row 14 (ISR3-DW-09, carried over from Drop Watcher): the arrow is a HUD display of one icon, a body
-- element whose window group is itself.
test("item search window: the arrow's tooltip opens beside the arrow, owned at ANCHOR_NONE", function()
    local NS, m = enabled()
    NS.ItemSearchWindow.SetPin({ map = IDS.mapA, x = 0.5, y = 0.25 }, "Fixture Gnoll")
    local f = NS.ItemSearchWaypoint.Instance():Frame()
    assertTrue(f ~= nil, "the arrow has a frame")
    local spy = T.tipSpy(m)
    m.GameTooltip.__anchor = nil
    f:__fire("OnEnter")
    local c = spy.first()
    -- red under: the client's default spot (ANCHOR_CURSOR or a corner anchor), or a chrome attach
    assertEqual(m.GameTooltip.__anchor, "ANCHOR_NONE", "owned at ANCHOR_NONE")
    assertTrue(c ~= nil and c.fn == "PlaceBeside", "the body rule")
    assertTrue(c.el == f, "level with the arrow itself")
    assertTrue(c.group.main == f, "the arrow is its own window group")
    f:__fire("OnLeave")
end)

test("item search settings: the arrow's rows are LibKa0s's, dimmed while TomTom draws the way", function()
    local NS, m = enabled()
    local R = NS.SchemaRuntime.FindRow
    local style = R("arrow.style")
    assertTrue(style ~= nil and style.group == "Waypoints", "the library's rows on the Waypoints tab")
    assertFalse(style.disabledIf(style), "no TomTom: the arrow is the one used")
    withTomTom(m)
    -- red under: the arrow's rows live while TomTom points every waypoint
    assertTrue(style.disabledIf(style), "Automatic with TomTom loaded: TomTom draws")
    assertTrue((NS.SchemaRuntime.Set("waypoints", "arrow")))
    assertFalse(style.disabledIf(style), "Search Master's arrow picked")
    -- the library's own dimming is kept: the swatches while the skin's colors are drawn
    local far = R("arrow.farColor")
    assertTrue(far.disabledIf(far), "Use the skin's colors is on by default")
    assertTrue((NS.SchemaRuntime.Set("arrow.useSkinColors", false)))
    assertFalse(far.disabledIf(far))
    assertFalse((NS.SchemaRuntime.Set("arrow.scale", 5)), "the seam refuses a scale past 2")
    assertFalse((NS.SchemaRuntime.Set("arrow.style", "spiral")), "and an unknown style")
    assertTrue((NS.SchemaRuntime.Set("arrow.style", "flat")))
    assertEqual(NS.ItemSearchWaypoint.Instance():Get("style"), "flat", "a row's change reaches the arrow")
end)

test("item search window: a stand-down closes it", function()
    local NS = enabled()
    NS.ItemSearchWindow.Open()
    NS.SetByPath("enabled", false)
    -- red under: a window left open while the addon is off
    assertFalse(NS.ItemSearchWindow.IsShown())
end)

-- ── the window: where every tooltip opens (ISR3-DW-09) ──────────────────────────────────────

-- The tooltip anchor audit (ISR3-DW-09, carried over from Drop Watcher): every tooltip the Search Master window
-- shows, by where its element sits (standalone-windows, *Tooltip placement*). The CHROME are the
-- tabs, the Clear button, the section headers' marks and chips, and the title bar's marks:
-- PlaceAttached on the control itself. Every other one is a BODY element (a row, a pin, a column
-- label, the Makes cell, a match, the item header's icon and name): PlaceBeside on the row it sits
-- in, beside its window group. All of them owned at ANCHOR_NONE.

local GAP = 2   -- TIP_GAP, the standard's and the library's

-- Record every widget AttachTooltip hooks from here on: { w, place, file }.
local function tipRecorder(NS)
    local list, real = {}, NS.Chrome.AttachTooltip
    NS.Chrome.AttachTooltip = function(w, fn, place)
        list[#list + 1] = { w = w, place = place,
            file = tostring(debug.getinfo(2, "S").source):match("modules/([%w_]+)%.lua") or "?" }
        return real(w, fn, place)
    end
    return list
end

local function outermost(f, UIParent)
    for _ = 1, 32 do
        local p = f.GetParent and f:GetParent()
        if type(p) ~= "table" or p == f or p == UIParent then return f end
        f = p
    end
    return f
end

-- The addon with First Aid known, its window built on Linen (the Crafting tab: Makes cells).
local function craftingWindow(record)
    local list
    local NS, m = enabled({ setup = function(mm)
        local lines = { { name = "First Aid", rank = 40, skillID = 129 } }
        mm.C_SkillInfo = { GetNumSkillLines = function() return #lines end, GetSkillLineInfo = function(i) return lines[i] end }
    end })
    if record then list = tipRecorder(NS) end
    NS.ItemSearchWindow.ShowItem(LINEN)
    return NS, m, list
end

-- A Crafting row whose Makes cell stands for an item, and that cell's overlay.
local function makesCell(NS)
    for _, row in ipairs(NS.ItemSearchWindow.TableRows()) do
        if row.link and row.link:IsShown() and row.link.itemID then return row, row.link end
    end
end

-- Every control of the window's chrome, by the name a failure reads it under.
local function chromeOf(f)
    local chrome = { [f.section.chip] = "the My professions chip",
        [f.matchHead.chip] = "the matches' chip", [f.verdict.head.chip] = "the verdict panel's chip" }
    for key, tab in pairs(f.tabs) do chrome[tab] = "the " .. key .. " tab" end
    -- the left pane's search tabs (R6, IR-IS-W2)
    for key, tab in pairs(f.searchTabs.tabs) do chrome[tab] = "the " .. key .. " search tab" end
    for key, b in pairs(f.section.marks) do chrome[b] = "the section's " .. key .. " mark" end
    for key, b in pairs(f.matchHead.marks) do chrome[b] = "the matches' " .. key .. " mark" end
    -- the title bar's back and forward marks (NPC Search, NS-IS-03)
    chrome[f.backButton], chrome[f.forwardButton] = "the back mark", "the forward mark"
    -- the creature's and the quest's tabs, their section's marks and Nearest spawn (NS-IS-04)
    local p = f.subjectPane
    for key, tab in pairs(p.tabs) do chrome[tab] = "the " .. key .. " tab" end
    for key, b in pairs(p.section.marks) do chrome[b] = "the creature section's " .. key .. " mark" end
    chrome[p.nearest], chrome[p.section.chip] = "Nearest spawn", "the creature section's chip"
    -- the subject header's Wowhead button, beside Nearest spawn (the owner's request of 2026-12-19)
    chrome[f.wowheadButton] = "the Wowhead button"
    return chrome
end

-- Hover one hooked widget `r` and assert its placer: attached to itself for chrome, beside its
-- window group level with its row for a body element. Answers whether it had a tooltip to show.
local function hoverPlaced(NS, m, spy, r, want, what)
    local lines = r.w.tooltip and { r.w.tooltip() } or {}
    if #lines == 0 then return false end
    spy.reset()
    m.GameTooltip.__anchor = nil
    r.w:__fire("OnEnter")
    local c = spy.first()
    assertEqual(m.GameTooltip.__anchor, "ANCHOR_NONE", what)
    assertTrue(c ~= nil, what .. ": a placer was called")
    if want == "chrome" then
        assertEqual(c.fn, "PlaceAttached", what)
        assertTrue(c.el == r.w, what .. ": attached to the control itself")
    else
        assertEqual(c.fn, "PlaceBeside", what)
        assertTrue(c.el == NS.RowTooltip.RowOf(r.w), what .. ": level with the row it sits in")
        assertTrue(c.group.main == outermost(r.w, m.UIParent), what .. ": beside its window group")
    end
    r.w:__fire("OnLeave")
    return true
end

test("item search tooltips: the chrome opens attached to its control, every body tooltip beside the window", function()
    local NS, m, list = craftingWindow(true)
    local W = NS.ItemSearchWindow
    W.SlashSearch("blade")
    W.ShowItem(LINEN)
    for _, key in ipairs({ "drops", "vendors", "quests", "skinned", "crafting" }) do W.SelectTab(key) end
    local f = W.Frame()
    local chrome = chromeOf(f)
    local spy = T.tipSpy(m)
    local seen = { chrome = 0, body = 0 }
    for i, r in ipairs(list) do
        local what = r.file .. " #" .. i .. (chrome[r.w] and (" (" .. chrome[r.w] .. ")") or "")
        local want = chrome[r.w] and "chrome" or "body"
        -- red under: the Clear button, a tab or a header mark placed as a body element, or a row,
        -- a pin or a column label attached to itself
        assertEqual(r.place or "body", want, what)
        if hoverPlaced(NS, m, spy, r, want, what) then seen[want] = seen[want] + 1 end
    end
    assertTrue(seen.chrome >= 8, "the sweep hovered " .. seen.chrome .. " chrome controls")
    assertTrue(seen.body >= 10, "the sweep hovered " .. seen.body .. " body elements")
    -- The item tooltips: the Makes cell, a match row, the header's icon and name.
    local row, link = makesCell(NS)
    assertTrue(link ~= nil, "a Crafting row's Makes cell stands for an item")
    local items = { { link, row, "the Makes cell" }, { f.icon, f.icon, "the header's icon" },
        { f.nameButton, f.nameButton, "the header's name" } }
    local match = W.MatchRows()[1]
    if match then items[#items + 1] = { match, match, "a match row" } end
    assertTrue(#items == 4, "a match row to hover")
    for _, it in ipairs(items) do
        spy.reset()
        m.GameTooltip.__anchor = nil
        it[1]:__fire("OnEnter")
        local c = spy.first()
        assertEqual(m.GameTooltip.__anchor, "ANCHOR_NONE", it[3])
        assertTrue(c ~= nil and c.fn == "PlaceBeside", it[3] .. ": the body rule")
        assertTrue(c.el == it[2], it[3] .. ": level with its row")
        assertTrue(c.group.main == f, it[3] .. ": beside the window")
        it[1]:__fire("OnLeave")
    end
end)

-- The window at 600..1500 (bottom 100, top 800) on a 1920 x 1080 screen, a 320 x 100 tooltip; the
-- Makes row's top at 600.
local function makesOnScreen()
    local NS, m = craftingWindow(false)
    local scr = T.tipScreen(m, { width = 1920, height = 1080 })
    local f = NS.ItemSearchWindow.Frame()
    T.tipRect(f, 600, 100, 1500, 800)
    local row, link = makesCell(NS)
    T.tipRect(row, 600, 580, 1500, 600)
    local tip = m.GameTooltip   -- owned through the mock's GetOwner and IsOwned
    return NS, m, scr, f, row, link, tip
end

test("item search tooltips: the Makes cell's item tooltip opens right of the window, level with its row", function()
    local _, m, _, _, _, link = makesOnScreen()
    link:__fire("OnEnter")
    local pts, rel, x, y = T.tipPoint(m)
    -- red under: the client's default spot, or the cell's ANCHOR_RIGHT corner (the owner's Image #115)
    assertEqual(pts, "TOPLEFT>BOTTOMLEFT", "its TOPLEFT on the screen")
    assertTrue(rel == m.UIParent, "one absolute point")
    assertEqual(x, 1500 + GAP, "a gap past the window's right edge")
    assertEqual(y, 600, "level with the row's top")
end)

test("item search tooltips: an item tooltip that grows or is moved after Show is placed beside the window again", function()
    local _, m, _, _, _, link, tip = makesOnScreen()
    link:__fire("OnEnter")
    -- the client re-anchors it on the cell's corner as the item's data arrives (the comparison
    -- anchor type): the next frame puts it back
    tip:ClearAllPoints()
    tip:SetPoint("BOTTOMLEFT", link, "TOPRIGHT", 0, 0)
    m.advance(0.01)
    local pts, rel, x, y = T.tipPoint(m)
    -- red under: an item tooltip placed once, at Show, and left where the client moved it
    assertEqual(pts, "TOPLEFT>BOTTOMLEFT", "back beside the window")
    assertTrue(rel == m.UIParent); assertEqual(x, 1500 + GAP); assertEqual(y, 600)
    -- the item arrives and the tooltip grows past the screen's right edge: left of the window now
    tip.GetWidth = function() return 500 end
    tip:__fire("OnSizeChanged", 500, 100)
    pts, rel, x, y = T.tipPoint(m)
    -- red under: the first size's spot, which the screen clamp slides back over the window
    assertEqual(pts, "TOPRIGHT>BOTTOMLEFT", "its TOPRIGHT, left of the window")
    assertTrue(rel == m.UIParent); assertEqual(x, 600 - GAP); assertEqual(y, 600)
    -- another owner takes the tooltip: a size change no longer moves it for the cell
    tip:SetOwner(m.UIParent, "ANCHOR_NONE")
    tip:SetPoint("CENTER", m.UIParent, "CENTER", 0, 0)
    tip:__fire("OnSizeChanged", 500, 120)
    assertEqual((T.tipPoint(m)), "CENTER>CENTER", "left where its new owner put it")
    -- hidden: it stops following too, though the cell owns it still
    link:__fire("OnEnter")
    tip:__fire("OnHide")
    tip:ClearAllPoints()
    tip:SetPoint("CENTER", m.UIParent, "CENTER", 0, 0)
    tip:__fire("OnSizeChanged", 500, 140)
    m.advance(0.01)
    assertEqual((T.tipPoint(m)), "CENTER>CENTER", "OnHide ends it")
end)

-- RV124A-IS (LibKa0s v1.124.0, Tooltip minor 2): the placement is the library's PlaceOr, remembered
-- as one call with the row and the body rule, and the growth follow is the library's FollowGrowth.
test("item search tooltips: an item tooltip is placed by the library's PlaceOr and follows its growth by FollowGrowth", function()
    local NS, m, _, _, row, link, tip = makesOnScreen()
    local Tip = m.LibStub("LibKa0s-Tooltip-1.0")
    local followed = {}
    local realFollow = Tip.FollowGrowth
    Tip.FollowGrowth = function(t, el) followed[#followed + 1] = { t, el }; return realFollow(t, el) end
    link:__fire("OnEnter")
    Tip.FollowGrowth = realFollow
    local last = rawget(tip, "__ka0sTip")
    -- red under: the host's own follow machinery (the last placement PlaceBeside's, no FollowGrowth)
    assertTrue(type(last) == "table" and last.kind == "PlaceOr", "remembered as one PlaceOr call")
    assertTrue(last.a == row, "for the row the cell sits in")
    assertTrue(last.b == NS.RowTooltip.Place, "by the body rule")
    assertEqual(#followed, 1, "followed once")
    assertTrue(followed[1][1] == tip and followed[1][2] == link, "for the hovered cell, the tooltip's owner")
    -- the library's tightening: a tooltip no longer shown stops following, though the cell owns it
    tip:Hide()
    tip:ClearAllPoints()
    tip:SetPoint("CENTER", m.UIParent, "CENTER", 0, 0)
    tip:__fire("OnSizeChanged", 500, 100)
    assertEqual((T.tipPoint(m)), "CENTER>CENTER", "a hidden tooltip is left alone")
end)

-- RV124A-IS (Tooltip minor 2, HideFor): leaving an item control hides the game tooltip only while
-- that control still owns it; the window's close hides it whoever owns it.
test("item search tooltips: leaving an item control hides its tooltip, not one another frame took", function()
    local NS, m, _, f, row, link, tip = makesOnScreen()
    local W = NS.ItemSearchWindow
    local match = W.MatchRows()[1]
    local items = { { link, "the Makes cell" }, { f.icon, "the header's icon" }, { f.nameButton, "the header's name" } }
    if match then items[#items + 1] = { match, "a match row" } end
    for _, it in ipairs(items) do
        it[1]:__fire("OnEnter")
        assertTrue(tip:IsShown(), it[2] .. ": shown")
        it[1]:__fire("OnLeave")
        assertFalse(tip:IsShown(), it[2] .. ": its own tooltip goes on leave")
        it[1]:__fire("OnEnter")
        local other = m.CreateFrame("Frame")
        tip:SetOwner(other, "ANCHOR_NONE")
        tip:Show()
        it[1]:__fire("OnLeave")
        -- red under: an unconditional Hide on leave
        assertTrue(tip:IsShown(), it[2] .. ": a tooltip another frame took stays up")
        tip:Hide()
    end
    -- a table row whose tooltip is its item's: the same rule through its leave hook
    row:__fire("OnEnter")
    tip:SetOwner(m.CreateFrame("Frame"), "ANCHOR_NONE")
    tip:Show()
    row:__fire("OnLeave")
    assertTrue(tip:IsShown(), "a table row leaves another owner's tooltip up")
    -- the window's close: down whoever owns it
    W.Frame():__fire("OnHide")
    assertFalse(tip:IsShown(), "the close takes the tooltip down unconditionally")
end)

test("item search tooltips: leaving a chrome control or the arrow hides its tooltip, not one another frame took", function()
    local NS, m = enabled()
    local W = NS.ItemSearchWindow
    W.ShowItem(IDS.blade)
    NS.ItemSearchWindow.SetPin({ map = IDS.mapA, x = 0.5, y = 0.25 }, "Fixture Gnoll")
    local tip = m.GameTooltip
    local controls = { { W.Frame().matchHead.marks.sort, "the matches' Sort mark" },
        { NS.ItemSearchWaypoint.Instance():Frame(), "the arrow" } }
    for _, it in ipairs(controls) do
        it[1]:__fire("OnEnter")
        assertTrue(tip:IsShown(), it[2] .. ": shown")
        it[1]:__fire("OnLeave")
        assertFalse(tip:IsShown(), it[2] .. ": its own tooltip goes on leave")
        it[1]:__fire("OnEnter")
        tip:SetOwner(m.CreateFrame("Frame"), "ANCHOR_NONE")
        tip:Show()
        it[1]:__fire("OnLeave")
        -- red under: Chrome's unconditional Hide on leave
        assertTrue(tip:IsShown(), it[2] .. ": a tooltip another frame took stays up")
        tip:Hide()
    end
end)

test("item search window: a close ends the retry chain and the search debounce (review F-008)", function()
    local asked = 0
    local NS, m = enabled({ setup = function(mm)
        mm.C_Item = mm.C_Item or {}
        mm.C_Item.RequestLoadItemDataByID = function() asked = asked + 1 end
    end })
    local W = NS.ItemSearchWindow
    assertTrue(W.ShowItem(987654), "an item neither the client nor ForeverDB names yet")
    local first = asked
    assertTrue(first >= 1, "the client was asked for it")
    W.SetQuery("Fixture")   -- a search still in its debounce
    NS.SetByPath("enabled", false)
    m.advance(5)
    -- red under: a retry chain that keeps asking the client (and reading the item) while stood down
    assertEqual(asked, first, "no ask after the stand-down")
    assertEqual(#(W.Matches().rows), 0, "the debounced search never ran")
end)

-- The drop chance bars' color (IS-18, owner ruling O-4, options-ui-§17): the player's class color
-- while Use class color is on and it resolves, else the skin's accent while Use the skin's color is
-- on, else the swatch; the swatch's opacity under every mode.
local function barInk(NS)
    local W = NS.ItemSearchWindow
    W.ShowItem(IDS.blade)
    for _, row in ipairs(W.TableRows()) do
        local c = row.barFill and row.barFill.__colorTexture
        if c then return c end
    end
end

local function assertInk(c, want, what)
    assertTrue(c ~= nil, what .. ": a bar was drawn")
    for i = 1, 4 do
        assertTrue(math.abs((c[i] or 1) - want[i]) < 1e-6,
            ("%s: channel %d is %s, want %s"):format(what, i, tostring(c[i]), tostring(want[i])))
    end
end

local HUNTER = { r = 0.67, g = 0.83, b = 0.45 }

test("item search window: the bars take the class color, else the skin's accent, else the swatch, its opacity kept (IS-18)", function()
    local NS = enabled({ setup = function(mm)
        mm.UnitClass = function() return "Hunter", "HUNTER", 3 end
        mm.RAID_CLASS_COLORS = mm.RAID_CLASS_COLORS or {}
        mm.RAID_CLASS_COLORS.HUNTER = HUNTER
    end })
    local Set = NS.SchemaRuntime.Set
    assertTrue((Set("window.barColor", { r = 0.1, g = 0.2, b = 0.3, a = 0.5 })))
    local sr, sg, sb = NS.SkinColor("text.accent")
    assertTrue(sr ~= nil, "the skin has an accent")
    assertInk(barInk(NS), { sr, sg, sb, 0.5 }, "default: the skin's accent")
    -- red under: no class rung (the skin's accent drawn), or the stored opacity dropped
    assertTrue((Set("window.barClassColor", true)))
    assertInk(barInk(NS), { HUNTER.r, HUNTER.g, HUNTER.b, 0.5 }, "class over the skin")
    assertTrue((Set("window.barFromSkin", false)))
    assertInk(barInk(NS), { HUNTER.r, HUNTER.g, HUNTER.b, 0.5 }, "class over the swatch")
    assertTrue((Set("window.barClassColor", false)))
    assertInk(barInk(NS), { 0.1, 0.2, 0.3, 0.5 }, "the swatch alone")
end)

test("item search window: a class that does not resolve leaves the bars to the skin's accent, else the swatch (IS-18)", function()
    local NS = enabled({ setup = function(mm) mm.UnitClass = function() return nil end end })
    local Set = NS.SchemaRuntime.Set
    assertTrue((Set("window.barColor", { r = 0.1, g = 0.2, b = 0.3, a = 0.5 })))
    assertTrue((Set("window.barClassColor", true)))
    local sr, sg, sb = NS.SkinColor("text.accent")
    -- red under: an unresolved class drawn as some stand-in hue, or skipping the skin's rung
    assertInk(barInk(NS), { sr, sg, sb, 0.5 }, "falls through to the skin")
    assertTrue((Set("window.barFromSkin", false)))
    assertInk(barInk(NS), { 0.1, 0.2, 0.3, 0.5 }, "then to the swatch")
end)

-- PL-R-ItemSearch item 8 (GC): a view-only change (a sort, a filter, a tab of the detail pane) repaints
-- the right pane alone, and the matches' sorted copies are kept until the matches or a sort change.
-- red under: paint() calling paintLeft on every repaint, or ISW.Groups sorting afresh on every call.
test("item search window: a view-only change leaves the matches list unpainted; the sorted groups are kept", function()
    local NS = enabled()
    local W, GR = NS.ItemSearchWindow, NS.ItemSearchGroups
    W.Open()
    W.SetQuery("blade"); W.SearchNow()
    W.ShowItem(IDS.blade)
    local g1 = W.Groups()
    assertTrue(W.Groups() == g1, "the same sorted copies while nothing changed")
    local painted, real = 0, GR.Paint
    GR.Paint = function(...) painted = painted + 1; return real(...) end
    W.SortBy("drops", "level")
    assertEqual(painted, 0, "a sort of the detail's tab leaves the matches list")
    W.SetFilter("drops", "zone")
    assertEqual(painted, 0, "and so does a filter")
    W.Refresh()
    assertEqual(painted, 1, "a full repaint paints it")
    W.SortMatches("name")
    assertEqual(painted, 2, "a matches sort paints it")
    assertTrue(W.Groups() ~= g1, "and sorts afresh")
    W.SearchNow()
    local g2 = W.Groups()
    W.SearchNow()
    assertTrue(W.Groups() ~= g2, "a new search's matches are sorted afresh")
    GR.Paint = real
end)

test("item search window: the header's and the matches' item icons are cropped by the library's ICON_CROP (skinning-§11, IR-IS-ADOPT)", function()
    local NS, m = enabled()
    local W = NS.ItemSearchWindow
    local crop = m.LibStub("LibKa0s-Core-1.0").ICON_CROP
    W.ShowItem(IDS.blade)
    local art = W.Frame().icon.art
    -- red under: the header's art drawn with its built-in border (no SetTexCoord)
    local l, r, t, b = art:GetTexCoord()
    assertEqual(l, crop); assertEqual(r, 1 - crop); assertEqual(t, crop); assertEqual(b, 1 - crop)
    W.SlashSearch("blade")
    local rows = W.MatchRows()
    local seen = 0
    for _, row in ipairs(rows) do
        if row:IsShown() and row.icon and NS.Compat.ItemIcon(row.itemID) then
            seen = seen + 1
            l, r = row.icon:GetTexCoord()
            assertEqual(l, crop, "a match row's item icon"); assertEqual(r, 1 - crop)
        end
    end
    assertTrue(seen > 0, "a match row drew an item icon")
end)
