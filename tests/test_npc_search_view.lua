-- tests/test_npc_search_view.lua — the window's virtual rows and its badges for the rows in view
-- (NS-FIX-9, the owner's second [TIMING] log of 2026-12-19: the first Ctrl-Alt-S over creature 7444,
-- 577 drops, painted every row in 462 ms, and the badge stepper then cost some 19 ms a frame for
-- seconds, 300 fps down to 40). A table paints the rows in view and a few each side
-- (modules/ItemSearchGrid.lua, THE VIRTUAL ROWS); a scroll paints the rows that came into view; the
-- badges are worked out for the rows in view only, within a per-frame budget, and every badge only
-- while the Badge sort needs them, at a hard average cap (modules/NPCSearchBadges.lua). The creature
-- with hundreds of drops is built here over the kit fake's invented data (tests/_kit/mock_foreverdb.lua):
-- every name and id is invented. A "frame" is one pass of the mock's timer queue (m.__fireTimers).

local T = _G.IS_TEST
local test, assertEqual, assertTrue, assertFalse =
    T.test, T.assertEqual, T.assertTrue, T.assertFalse

local FDB = dofile("tests/_kit/mock_foreverdb.lua")

local HOARDER, FIRST_ITEM, DROPS = 990950, 9800001, 620
local SEEN = 300   -- the scroll frame's height a case lays out, in pixels

local function hoardData()
    local D = FDB.fixture()
    D.npc[HOARDER] = { "Fixture Hoarder", nil, 30, 31, 0 }
    for i = 1, DROPS do
        local id = FIRST_ITEM + i - 1
        D.item[id] = { ("Invented Trinket %d"):format(i), 2, 0, 30, 15, 0, 0, 9990001 }
        D.drop[id] = { HOARDER, 9000 - i }
    end
    return D
end

-- The addon enabled over the hoard, ForeverDB loaded and the creature indexes built, every invented
-- drop cached in the client. `spy.verdicts` counts the badges worked out (IVD.For); `opts.clock`, when
-- given, is the clock debugprofilestop reads (a table `{ ms = n }` the case moves).
local function enabled(opts)
    opts = opts or {}
    local NS, _, m = T.enableAddon{ mock = function(mm)
        FDB.install(mm, { preset = "present", data = hoardData() })
        mm.GetCoinTextureString = function(copper) return ("%dc"):format(copper) end
        for i = 1, DROPS do
            local id = FIRST_ITEM + i - 1
            mm.addItem("item:" .. id, { name = ("Invented Trinket %d"):format(i), quality = 2, ilvl = 30,
                classID = 15, subClassID = 0 })
        end
        local info = mm.C_Item.GetItemInfo
        mm.C_Item.GetItemInfo = function(x)
            if type(x) == "number" then x = "item:" .. x end
            return info(x)
        end
        if opts.clock then mm.debugprofilestop = function() return opts.clock.ms end end
        if opts.noClock then mm.debugprofilestop = nil end
    end }
    NS.db.char = NS.db.char or {}
    NS.db.profile.tooltip.badge = false
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    NS.ForeverDB.Available()   -- ForeverDB loaded (the scheduler loads it; a lookup loads in the harness)
    assertTrue(NS.NPCSearch.Prepare(), "the indexes build")
    m.__now = (m.__now or 0) + 1   -- a later frame: the load's frame is over (IS.LoadedThisFrame)
    m.__fireTimers()
    local spy = { verdicts = 0, refresh = 0 }
    local IVD, W = NS.ItemSearchVerdict, NS.ItemSearchWindow
    local vFor, refresh = IVD.For, W.Refresh
    IVD.For = function(...)
        spy.verdicts = spy.verdicts + 1
        if opts.clock and opts.badgeMs then opts.clock.ms = opts.clock.ms + opts.badgeMs end
        return vFor(...)
    end
    W.Refresh = function(...) spy.refresh = spy.refresh + 1; return refresh(...) end
    function spy.zero() spy.verdicts, spy.refresh = 0, 0 end
    return NS, m, spy
end

-- The Drops tab's table, laid out SEEN pixels tall (the mock answers no height until a case asks).
local function grid(NS)
    local p = NS.NPCSearchPane.frame
    return p and p.grid
end

local function layOut(NS)
    local g = grid(NS)
    rawset(g.scroll, "GetHeight", function() return SEEN end)
    return g
end

local function scrollTo(g, px)
    rawset(g.scroll, "GetVerticalScroll", function() return px end)
    g.scroll:__fire("OnVerticalScroll", px)
end

-- The most rows the table may paint at row height `h`: the rows SEEN shows, one part row, and the
-- buffer each side.
local function most(NS, h)
    return math.ceil(SEEN / h) + 1 + 2 * NS.ItemSearchGrid.BUFFER
end

local function showLaidOut(NS)
    local W = NS.ItemSearchWindow
    assertTrue(W.ShowCreature(HOARDER))
    local g = layOut(NS)
    NS.NPCSearchPane.SelectTab("npcDrops")   -- a view-only repaint, now laid out
    return g
end

test("npc view: a 620-row Drops tab paints only the rows in view and a buffer; the content keeps every row's height", function()
    local NS = enabled()
    local g = showLaidOut(NS)
    local h = NS.Rows.Metrics().height
    local rows = NS.NPCSearchPane.TableRows()
    -- red under: every one of the 620 rows acquired, placed, refonted and painted (the owner's 462 ms)
    assertTrue(#rows <= most(NS, h), ("%d rows painted"):format(#rows))
    assertTrue(#rows >= math.ceil(SEEN / h), "the rows in view are painted")
    assertEqual(g.content:GetHeight(), DROPS * h, "the scroll bar spans every row")
    local free, active = NS.Pool.Counts(g.pool)
    assertTrue(free + active <= most(NS, h) + NS.ItemSearchGrid.FALLBACK_ROWS + 2 * NS.ItemSearchGrid.BUFFER,
        ("%d row frames built"):format(free + active))
end)

test("npc view: a scroll paints the rows that came into view, and only those; their hover and click still work", function()
    local NS = enabled()
    local g = showLaidOut(NS)
    local h = NS.Rows.Metrics().height
    local before = g.painted
    scrollTo(g, 300 * h)
    local rows = NS.NPCSearchPane.TableRows()
    -- red under: a table that paints nothing on a scroll (its rows end at the first screen)
    assertTrue(#rows > 0 and #rows <= most(NS, h), ("%d rows after the scroll"):format(#rows))
    local found = false
    for _, row in ipairs(rows) do if row._row == g.rows[301] then found = true end end
    assertTrue(found, "row 301 is painted once scrolled to")
    assertTrue(g.painted - before <= most(NS, h), "the scroll painted only the rows that came into view")
    -- a small scroll paints only the few rows that came in
    before = g.painted
    scrollTo(g, 302 * h)
    assertTrue(g.painted - before <= 3, ("a two-row scroll painted %d"):format(g.painted - before))
    -- the row scrolled in behaves as every row: selected on a click, its item on the second
    local row
    for _, r in ipairs(NS.NPCSearchPane.TableRows()) do if r._row == g.rows[305] then row = r end end
    assertTrue(row ~= nil and row._tip.item == g.rows[305].itemID, "its tooltip is its item's")
    row:__fire("OnClick", "LeftButton")
    assertTrue(row.isSelected == true, "the first click selects it (R7, IR-IS-W3)")
    row:__fire("OnClick", "LeftButton")
    local s = NS.ItemSearchWindow.Subject()
    assertEqual(s.kind, "item"); assertEqual(s.id, g.rows[305].itemID)
end)

test("npc view: the table's rows before the scroll frame is laid out: the fallback's few, never every row", function()
    local NS = enabled()
    assertTrue(NS.ItemSearchWindow.ShowCreature(HOARDER))
    NS.NPCSearchPane.SelectTab("npcDrops")
    local ISG = NS.ItemSearchGrid
    assertTrue(#NS.NPCSearchPane.TableRows() <= ISG.FALLBACK_ROWS + ISG.BUFFER, "the fallback's rows")
end)

-- ── the badges of the rows in view ──────────────────────────────────────────────────────────

local function pass(NS) return NS.NPCSearchBadges.State() end

-- Frames until the badge pass has nothing armed (at most `cap`); answers the frames.
local function runOut(NS, m, cap)
    local n = 0
    while pass(NS).armed and n < (cap or 2000) do
        n = n + 1
        m.__fireTimers()
    end
    return n
end

-- Frames on a simulated clock until the badge pass has nothing armed (NS-FIX-13). Each frame the
-- client's own time passes (`frameMs`) besides Item Search's (the badges move `clock` as they run):
-- CPU-bound, the frame is both; `vsync`, it is the longer of the refresh period and the client's
-- `vsync` ms plus Item Search's. Answers the frames, the wall time in ms, Item Search's time and its
-- largest frame.
local function runSim(NS, m, clock, frameMs, vsync, cap)
    local frames, wall, work, largest = 0, 0, 0, 0
    while pass(NS).armed and frames < (cap or 20000) do
        frames = frames + 1
        local before = clock.ms
        m.__fireTimers()
        local ms = clock.ms - before
        local frame = vsync and math.max(frameMs, vsync + ms) or frameMs + ms
        clock.ms = before + frame
        wall, work, largest = wall + frame, work + ms, math.max(largest, ms)
    end
    return frames, wall, work, largest
end

-- The Badge sort picked over the laid-out hoard, the rows in view in first; answers the fill's badges.
local function sortByBadge(NS, m, clock, frameMs, vsync)
    showLaidOut(NS)
    runSim(NS, m, clock, frameMs, vsync)
    NS.NPCSearchPane.SortBy("npcDrops", "badge")
    return pass(NS).fill
end

-- The Badge cells on screen that read the placeholder (the buffer's painted rows left out: the pass
-- works out the rows on screen only, NS-FIX-9 review).
local function placeholders(NS)
    local g, n = grid(NS), 0
    local _, _, first, last = NS.ItemSearchGrid.ViewRange(g, #g.rows, g.h)
    for i = first, last do
        local row = g.shown[i]
        if row and row._row.cells.badge.text == "..." then n = n + 1 end
    end
    return n
end

test("npc view: a scroll works out the badges of the rows that came into view, and no others", function()
    local NS, m, spy = enabled()
    local g = showLaidOut(NS)
    runOut(NS, m)
    m.__fireTimers()   -- the Related groups' read (its own repaint, the frame after the show)
    assertEqual(placeholders(NS), 0, "the first screen's badges in")
    local h = NS.Rows.Metrics().height
    spy.zero()
    scrollTo(g, 400 * h)
    assertEqual(spy.verdicts, 0, "the scroll's own frame works nothing out")
    assertTrue(placeholders(NS) > 0, "the rows scrolled in wait for theirs")
    assertTrue(pass(NS).armed)
    runOut(NS, m)
    -- red under: a pass that never hears of a scroll (the rows scrolled in keep "..." for good)
    assertEqual(placeholders(NS), 0, "the rows scrolled in have their badges")
    assertTrue(spy.verdicts <= most(NS, h), ("%d worked out for one screen"):format(spy.verdicts))
    assertEqual(spy.refresh, 0, "landed in place")
end)

-- NS-FIX-9 review (R2): the pass was handed ISG.ViewRange's rows, the buffer's 4 each side included,
-- so each scroll stop worked out up to 8 badges off screen (some 150 ms of capped work at the owner's
-- 19 ms a badge). red under: NP.InView fed the painted range.
test("npc view: the badge pass works out the rows on screen only; the buffer's rows are painted and keep waiting", function()
    local NS, m, spy = enabled()
    local g = showLaidOut(NS)
    runOut(NS, m)
    local h = NS.Rows.Metrics().height
    local seen = math.ceil(SEEN / h) + 1
    spy.zero()
    scrollTo(g, 400 * h)
    runOut(NS, m)
    assertTrue(spy.verdicts > 0, "the rows scrolled in have theirs")
    assertTrue(spy.verdicts <= seen, ("%d worked out for %d rows on screen"):format(spy.verdicts, seen))
    local facts = NS.NPCSearchPane.Kept({ kind = "npc", id = HOARDER })
    local above = g.rows[400 - 1]   -- in the buffer above the screen: painted, not on screen
    assertTrue(g.shown[399] ~= nil, "the buffer's row is painted")
    assertTrue(facts.drops[above.best].badgePending == true, "the buffer's badge is not worked out")
end)

test("npc view: the show's frame stops working badges out at its budget on the real clock", function()
    local clock = { ms = 0 }
    local NS, _, spy = enabled({ clock = clock, badgeMs = 19 })
    local K = NS.Constants.ITEM_SEARCH.BADGE_STEP
    assertTrue(NS.ItemSearchWindow.ShowCreature(HOARDER))
    -- red under: FIRST badges in the show's frame however dear (20 x 19 ms)
    assertEqual(spy.verdicts, math.ceil(K.SHOW_BUDGET / 19), "the budget's worth")
end)

test("npc view: dear badges in view go at a hard average cap: Item Search's time a frame stays near VIEW's rate", function()
    local clock = { ms = 0 }
    local NS, m, spy = enabled({ clock = clock, badgeMs = 19 })
    local K = NS.Constants.ITEM_SEARCH.BADGE_STEP
    showLaidOut(NS)
    spy.zero()
    local frames = runOut(NS, m)
    local ms = spy.verdicts * 19
    -- red under: at least one 19 ms badge every frame (the owner's 300 fps down to 40)
    assertTrue(ms / frames <= K.VIEW.RATE + 19 / frames + 0.01,
        ("%d badges of 19 ms in %d frames: %.1f ms a frame"):format(spy.verdicts, frames, ms / frames))
    assertEqual(placeholders(NS), 0, "every row in view has its badge in the end")
end)

test("npc view: the Badge sort fills every badge at the fill's share of real time, notes what is left, and sorts once at the end", function()
    local clock = { ms = 0 }
    local NS, m, spy = enabled({ clock = clock, badgeMs = 19 })
    local K = NS.Constants.ITEM_SEARCH.BADGE_STEP
    local NP = NS.NPCSearchPane
    showLaidOut(NS)
    runSim(NS, m, clock, 1000 / 300)
    spy.zero()
    NP.SortBy("npcDrops", "badge")
    local note = NP.frame.section.note:GetText()
    assertTrue(note:find("^Reading badges: %d+ left$") ~= nil, tostring(note))
    local left0 = pass(NS).fill
    assertTrue(left0 > 0, "the rest are wanted")
    spy.zero()
    local frames, wall, work, largest = runSim(NS, m, clock, 1000 / 300)
    -- red under: the fill at the rows in view's pace, or a dear badge every frame
    assertTrue(work / wall <= K.FILL.SHARE + 0.05,
        ("%d badges of 19 ms in %d frames: %.0f%% of the time"):format(spy.verdicts, frames, 100 * work / wall))
    assertTrue(largest <= 19 + 1e-6, ("one dear badge a frame at most: %.1f ms"):format(largest))
    assertEqual(pass(NS).left, 0, "every badge in")
    assertEqual(spy.refresh, 1, "one re-sort at the end")
    assertTrue(NP.frame.section.note:GetText():find("^sorted: ") ~= nil, "the sort note back")
    local facts = NP.Kept({ kind = "npc", id = HOARDER })
    for _, d in ipairs(facts.drops) do assertFalse(d.badgePending == true, "no badge pending") end
end)

-- NS-FIX-13 (the owner, 2026-12-19: the Badge sort took some 1.5 minutes over 577 drops at 60 fps). The
-- fill earned a fixed 2 ms of credit a frame, so its pace followed the frame rate and a 4 ms badge
-- went every other frame: some 20 s at 60 fps. It now earns a share of the real time. red under: the
-- per-frame credit (20.6 s at 60 fps, 5.9 s at 300 fps over 577 drops at 4 ms a badge).
local BADGE_MS, OWNER_DROPS = 4, 577

-- The wall time the fill would take over the owner's 577 drops, from its time over `n`.
local function per577(wall, n) return wall * OWNER_DROPS / n end

test("npc view: the Badge sort's fill finishes in seconds at 300 fps (CPU-bound), each frame within its slice", function()
    local clock = { ms = 0 }
    local NS, m, spy = enabled({ clock = clock, badgeMs = BADGE_MS })
    local K = NS.Constants.ITEM_SEARCH.BADGE_STEP
    local n = sortByBadge(NS, m, clock, 1000 / 300)
    assertTrue(n > 500, "most drops are filled: " .. n)
    spy.zero()
    local frames, wall, _, largest = runSim(NS, m, clock, 1000 / 300)
    assertEqual(spy.verdicts, n, "every badge in")
    assertTrue(per577(wall, n) <= 5000, ("%d badges in %d frames, %.0f ms: %.0f ms over 577"):format(n, frames, wall,
        per577(wall, n)))
    assertTrue(largest <= K.FILL.SLICE + 1e-6, ("largest frame %.1f ms"):format(largest))
end)

-- PL-R-ItemSearch item 4: the slice is the owner's 5 ms a step (8 before), so a 4 ms badge goes one a
-- frame, never two: some 9.6 s at 60 fps over 577 drops (5 s before), some 12 s CPU-bound (7.5 s before).
test("npc view: the Badge sort's fill finishes in about ten seconds at 60 fps (vsync), one 4 ms badge a frame", function()
    local clock = { ms = 0 }
    local NS, m, spy = enabled({ clock = clock, badgeMs = BADGE_MS })
    local K = NS.Constants.ITEM_SEARCH.BADGE_STEP
    -- the client's own 6 ms of a 16.7 ms refresh: Item Search's work fits in the frame's idle time
    local n = sortByBadge(NS, m, clock, 1000 / 60, 6)
    spy.zero()
    local frames, wall, _, largest = runSim(NS, m, clock, 1000 / 60, 6)
    assertEqual(spy.verdicts, n, "every badge in")
    assertTrue(per577(wall, n) <= 10000, ("%d badges in %d frames, %.0f ms: %.0f ms over 577"):format(n, frames, wall,
        per577(wall, n)))
    assertTrue(largest <= K.FILL.SLICE + 1e-6, ("largest frame %.1f ms"):format(largest))
end)

test("npc view: at 60 fps CPU-bound the fill is held by its slice, some twelve seconds over 577 drops", function()
    local clock = { ms = 0 }
    local NS, m, spy = enabled({ clock = clock, badgeMs = BADGE_MS })
    local K = NS.Constants.ITEM_SEARCH.BADGE_STEP
    local n = sortByBadge(NS, m, clock, 1000 / 60)
    spy.zero()
    local frames, wall, _, largest = runSim(NS, m, clock, 1000 / 60)
    assertEqual(spy.verdicts, n, "every badge in")
    -- at most SLICE ms a frame on a frame that already takes 16.7 ms: the slice, not the share, binds
    assertTrue(per577(wall, n) <= 12500, ("%d badges in %d frames, %.0f ms: %.0f ms over 577"):format(n, frames, wall,
        per577(wall, n)))
    assertTrue(largest <= K.FILL.SLICE + 1e-6, ("largest frame %.1f ms"):format(largest))
end)

-- NS-FIX-13 review: without a clock no badge's cost is measured, so neither the credit nor the slice
-- bounds a frame. red under: MOST (16) badges a frame.
test("npc view: without a clock the fill works out at most BLIND badges a frame", function()
    local NS, m, spy = enabled({ noClock = true })
    local K = NS.Constants.ITEM_SEARCH.BADGE_STEP
    showLaidOut(NS)
    runOut(NS, m)
    NS.NPCSearchPane.SortBy("npcDrops", "badge")
    assertTrue(pass(NS).fill > K.FILL.BLIND, "a fill to run")
    for _ = 1, 3 do
        spy.zero()
        m.__fireTimers()
        assertTrue(spy.verdicts <= K.FILL.BLIND, ("%d badges in one frame"):format(spy.verdicts))
    end
end)

-- NS-FIX-13 review: a fill canceled by another sort and started again counts from its new start.
-- red under: the line's seconds counting the first attempt and the minute between.
test("npc view: a Badge sort picked again counts its fill's seconds from the new start", function()
    local clock = { ms = 0 }
    local NS, m = enabled({ clock = clock, badgeMs = BADGE_MS })
    local lines = {}
    NS.Debug = function(tag, fmt, ...) if tag == "TIMING" then lines[#lines + 1] = fmt:format(...) end end
    NS.State.debug = true
    local NP = NS.NPCSearchPane
    sortByBadge(NS, m, clock, 1000 / 300)
    runSim(NS, m, clock, 1000 / 300, nil, 5)
    NP.SortBy("npcDrops", "best")
    clock.ms = clock.ms + 60000
    NP.SortBy("npcDrops", "badge")
    runSim(NS, m, clock, 1000 / 300)
    local fill
    for _, s in ipairs(lines) do if s:find("badge fill: ", 1, true) then fill = s end end
    local secs = fill and tonumber(fill:match(" frames over ([%d.]+) s, "))
    assertTrue(secs ~= nil and secs < 30, tostring(fill))
end)

test("npc view: the fill's end writes its [TIMING] line; another tab wants no badge", function()
    local NS, m = enabled()
    local lines = {}
    NS.Debug = function(tag, fmt, ...) if tag == "TIMING" then lines[#lines + 1] = fmt:format(...) end end
    NS.State.debug = true
    local NP = NS.NPCSearchPane
    showLaidOut(NS)
    NP.SortBy("npcDrops", "badge")
    runOut(NS, m, 20000)
    local fill
    for _, s in ipairs(lines) do if s:find("badge fill: ", 1, true) then fill = s end end
    assertTrue(fill ~= nil and fill:find("ms a frame", 1, true) ~= nil and fill:find("read ", 1, true) ~= nil, tostring(fill))
    assertTrue(fill:find(" frames over [%d.]+ s, ") ~= nil, "the fill's seconds: " .. fill)
    NP.SortBy("npcDrops", "best")
    NS.ItemSearch.Invalidate()   -- every badge stale
    NS.ItemSearchWindow.ShowCreature(FDB.IDS.kobold)
    NS.ItemSearchWindow.ShowCreature(HOARDER)
    scrollTo(grid(NS), 200 * NS.Rows.Metrics().height)   -- past the show's first badges
    assertTrue(pass(NS).armed, "the rows in view wanted")
    -- the table painted another tab's rows (the hoard has no Quests tab: its paint's view call, as is)
    NP.InView("npcQuests", NP.frame.grid, 1, 10)
    assertFalse(pass(NS).armed, "another tab: nothing wanted")
    assertEqual(pass(NS).left, 0)
end)
