-- tests/test_npc_search_uncached.lua — a creature's drop badge never answers from item data the
-- client has not loaded (NS-FIX-10, the owner's report of 2026-12-19 on WoW Forever over creature
-- 7431: Tiger Meat, Sabertooth Fang, Long Soft Tail and Patch of Fine Leather read Hold in the
-- window while the item tooltip said Auction 75, and corrected only after a hover loaded them). An
-- uncached drop's badge is pending (a muted "..."), the window's badge pass asks the client for it
-- once a window show, and its arrival (GET_ITEM_INFO_RECEIVED, ITEM_DATA_LOAD_RESULT) hands it back
-- to the pass, coalesced, while the window shows it (modules/NPCSearchBadges.lua, THE UNCACHED). The
-- creature is built here over the kit fake's invented data (tests/_kit/mock_foreverdb.lua): every
-- name and id is invented. A "frame" is one pass of the mock's timer queue (m.__fireTimers).

local T = _G.IS_TEST
local test, assertEqual, assertTrue, assertFalse =
    T.test, T.assertEqual, T.assertTrue, T.assertFalse

local FDB = dofile("tests/_kit/mock_foreverdb.lua")

local HOARDER, FIRST_ITEM, DROPS = 990950, 9800001, 120
local SELL = 500   -- every invented drop's vendor price, in copper

local function hoardData()
    local D = FDB.fixture()
    D.npc[HOARDER] = { "Fixture Hoarder", nil, 30, 31, 0 }
    for i = 1, DROPS do
        local id = FIRST_ITEM + i - 1
        D.item[id] = { ("Invented Hide %d"):format(i), 1, 0, 30, 7, 0, 0, 9990001 }
        D.drop[id] = { HOARDER, 9000 - i }
    end
    return D
end

local function item(i) return FIRST_ITEM + i - 1 end

-- The addon enabled over the hoard, ForeverDB loaded and the creature indexes built. Every invented
-- drop is in the client's item cache with a vendor price, except `opts.uncached` (`{ [i] = loads }`:
-- drop i answers nothing until that many load requests have run). `spy.verdicts` counts the badges
-- worked out (IVD.For), `spy.refresh` the window's repaints, `spy.wants` the badge pass's asks.
local function enabled(opts)
    opts = opts or {}
    local NS, _, m = T.enableAddon{ mock = function(mm)
        FDB.install(mm, { preset = "present", data = hoardData() })
        mm.GetCoinTextureString = function(copper) return ("%dc"):format(copper) end
        for i = 1, DROPS do
            mm.addItem("item:" .. item(i), { name = ("Invented Hide %d"):format(i), quality = 1, ilvl = 30,
                classID = 7, subClassID = 0, loadsNeeded = (opts.uncached or {})[i] })
        end
        local info = mm.C_Item.GetItemInfo
        mm.C_Item.GetItemInfo = function(x)
            if type(x) == "number" then x = "item:" .. x end
            local r = { info(x) }
            if r[1] then r[11] = SELL end
            return unpack(r, 1, 17)
        end
    end }
    NS.db.char = NS.db.char or {}
    NS.db.profile.tooltip.badge = false
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    NS.ForeverDB.Available()   -- ForeverDB loaded (the scheduler loads it; a lookup loads in the harness)
    assertTrue(NS.NPCSearch.Prepare(), "the indexes build")
    m.__now = (m.__now or 0) + 1   -- a later frame: the load's frame is over (IS.LoadedThisFrame)
    m.__fireTimers()
    local spy = { verdicts = 0, refresh = 0, wants = 0 }
    local IVD, W, NB = NS.ItemSearchVerdict, NS.ItemSearchWindow, NS.NPCSearchBadges
    local vFor, refresh, want = IVD.For, W.Refresh, NB.Want
    IVD.For = function(...) spy.verdicts = spy.verdicts + 1; return vFor(...) end
    W.Refresh = function(...) spy.refresh = spy.refresh + 1; return refresh(...) end
    NB.Want = function(...) spy.wants = spy.wants + 1; return want(...) end
    function spy.zero() spy.verdicts, spy.refresh, spy.wants = 0, 0, 0 end
    function spy.restore() IVD.For = vFor end
    return NS, m, spy
end

local function pass(NS) return NS.NPCSearchBadges.State() end

local function runOut(NS, m, cap)
    local n = 0
    while pass(NS).armed and n < (cap or 400) do
        n = n + 1
        m.__fireTimers()
    end
    return n
end

local function drop(NS, id)
    for _, d in ipairs(NS.NPCSearchPane.Kept({ kind = "npc", id = HOARDER }).drops) do
        if d.id == id then return d end
    end
end

local function requests(m, id)
    local n = 0
    for _, r in ipairs(m.loadRequests) do if r == id then n = n + 1 end end
    return n
end

-- The badge cell painted for drop `id` now, or nil when its row is not painted.
local function cell(NS, id)
    for _, row in ipairs(NS.NPCSearchPane.TableRows()) do
        if row._row and row._row.itemID == id then return row._row.cells.badge end
    end
end

-- The item tooltip's answer for `id` (the full path: IS.Get's facts, IVD.For), the item cached.
local function tooltipAnswer(NS, id)
    local IS = NS.ItemSearch
    local facts = IS.Get(id)
    return NS.ItemSearchVerdict.For(id, facts, IS.Me(facts.ranks))
end

local function show(NS)
    assertTrue(NS.ItemSearchWindow.ShowCreature(HOARDER))
    NS.NPCSearchPane.SelectTab("npcDrops")
end

-- red under: IVD.ClientFacts' nil sell price and auction for an uncached item judged into a plain
-- Hold, kept in the badge memo and shown as final (the owner's Tiger Meat), and nothing asking for it
test("npc uncached: an uncached drop's badge reads pending, never Hold, and the window asks for the item once a show", function()
    local NS, m, spy = enabled({ uncached = { [1] = 99, [25] = 99 } })
    show(NS)
    local d1 = drop(NS, item(1))
    assertTrue(d1.badgePending == true, "the uncached first drop is pending")
    assertTrue(d1.badge == nil, "no answer kept")
    assertEqual(cell(NS, item(1)).text, "..."); assertEqual(cell(NS, item(1)).tone, "muted")
    local d2 = drop(NS, item(2))
    assertTrue(d2.badge ~= nil and not d2.badgePending, "a cached drop has its badge")
    runOut(NS, m)
    assertTrue(drop(NS, item(1)).badgePending == true, "still pending after the pass")
    assertTrue(drop(NS, item(25)).badgePending == true, "an uncached drop the pass reached is pending")
    assertEqual(requests(m, item(1)), 1, "asked for once")
    assertEqual(requests(m, item(25)), 1, "the pass asks for the rows in view")
    -- more paints of the same view, and the pass again: no second ask in this show
    NS.NPCSearchPane.SelectTab("npcDrops")
    NS.NPCSearchPane.SortBy("npcDrops", "vendor")
    runOut(NS, m)
    assertEqual(requests(m, item(1)), 1, "no request storm")
    assertEqual(requests(m, item(25)), 1, "no request storm")
    assertTrue(NS.NPCSearchBadges.Peek(item(1)) == nil, "the memo keeps no answer for it")
    local _, kept = NS.NPCSearchBadges.Peek(item(1))
    assertFalse(kept, "not kept")
    -- the Badge sort puts it last
    NS.NPCSearchPane.SortBy("npcDrops", "badge")
    runOut(NS, m, 4000)
    local rows = NS.NPCSearchPane.frame.grid.rows
    local last = {}
    for i = #rows - 1, #rows do last[rows[i].itemID] = true end
    assertTrue(last[item(1)] and last[item(25)], "the pending ones sort last")
    spy.restore()
end)

test("npc uncached: the item's arrival re-works its badge to the tooltip's answer, in place, coalesced", function()
    local NS, m, spy = enabled({ uncached = { [1] = 1, [2] = 1, [3] = 1 } })
    show(NS)
    runOut(NS, m)
    for i = 1, 3 do assertTrue(drop(NS, item(i)).badgePending == true, "pending " .. i) end
    -- the requests ran on the frame after the ask: the client holds the items now
    assertTrue(NS.Compat.ItemInfoByID(item(1)) ~= nil, "the client has it")
    spy.zero()
    for i = 1, 3 do
        m.fireEvent("GET_ITEM_INFO_RECEIVED", item(i), true)
        m.fireEvent("ITEM_DATA_LOAD_RESULT", item(i), true)
    end
    assertEqual(spy.verdicts, 0, "nothing worked out in the event's own call")
    assertEqual(spy.wants, 0, "handed back on the next frame")
    m.__fireTimers()   -- the next frame: the arrivals handed on
    runOut(NS, m)
    assertEqual(spy.wants, 1, "six arrivals in one frame: one ask of the pass")
    assertEqual(spy.verdicts, 3, "each arrived badge worked out once")
    assertEqual(spy.refresh, 0, "landed in place: no repaint of the window")
    spy.restore()
    for i = 1, 3 do
        local d, want = drop(NS, item(i)), tooltipAnswer(NS, item(i))
        assertFalse(d.badgePending == true, "landed " .. i)
        assertEqual(d.badge.verdict, want.verdict, "the tooltip's verdict for " .. i)
        assertEqual(d.badge.score, want.score, "the tooltip's score for " .. i)
        assertTrue(cell(NS, item(i)).text ~= "...", "the cell reads it")
    end
    local _, kept = NS.NPCSearchBadges.Peek(item(1))
    assertTrue(kept, "kept now")
end)

test("npc uncached: an arrival for an item not in view, or not pending, or while the window is hidden, does nothing", function()
    local NS, m, spy = enabled({ uncached = { [1] = 1, [5] = 1, [100] = 1 } })
    local g
    show(NS)
    g = NS.NPCSearchPane.frame.grid
    rawset(g.scroll, "GetHeight", function() return 200 end)
    NS.NPCSearchPane.SelectTab("npcDrops")
    runOut(NS, m)
    assertEqual(requests(m, item(100)), 0, "drop 100 is off screen: never asked for")
    m.C_Item.RequestLoadItemDataByID(item(100)); m.__fireTimers()   -- another addon loaded it
    spy.zero()
    m.fireEvent("GET_ITEM_INFO_RECEIVED", item(100), true)   -- off screen
    m.fireEvent("GET_ITEM_INFO_RECEIVED", item(2), true)     -- in view, badged already
    for _ = 1, 3 do m.__fireTimers() end
    assertEqual(spy.wants, 0, "nothing handed to the pass")
    assertEqual(spy.verdicts, 0, "nothing worked out")
    assertTrue(drop(NS, item(100)).badgePending == true, "the off-screen drop waits for its scroll")
    -- drop 5 was asked for on screen; it comes in after a scroll took it off screen
    assertEqual(requests(m, item(5)), 1)
    local h = NS.Rows.Metrics().height
    rawset(g.scroll, "GetVerticalScroll", function() return 60 * h end)
    g.scroll:__fire("OnVerticalScroll", 60 * h)
    runOut(NS, m)
    spy.zero()
    m.fireEvent("GET_ITEM_INFO_RECEIVED", item(5), true)
    for _ = 1, 3 do m.__fireTimers() end
    -- NS-FIX-10 review: an item the window asked for is handed back wherever its row now sits (only
    -- rows that were on screen asked, so these are few), and lands in place with no repaint
    runOut(NS, m)
    assertEqual(spy.wants, 1, "off screen now: still handed to the pass, once")
    assertEqual(spy.verdicts, 1, "its badge worked out")
    assertEqual(spy.refresh, 0, "in place: no window repaint")
    assertFalse(drop(NS, item(5)).badgePending == true, "landed though off screen")
    -- the window hidden: drop 1 arrives and nothing runs
    NS.ItemSearchWindow.Close()
    for _ = 1, 3 do m.__fireTimers() end
    assertFalse(NS.ItemSearchWindow.IsShown(), "hidden")
    spy.zero()
    m.fireEvent("GET_ITEM_INFO_RECEIVED", item(1), true)
    for _ = 1, 3 do m.__fireTimers() end
    assertEqual(spy.wants, 0); assertEqual(spy.verdicts, 0)
    assertFalse(pass(NS).armed, "nothing armed")
    -- the next show works it out (the client has it now)
    show(NS)
    assertFalse(drop(NS, item(1)).badgePending == true, "worked out at the show")
    assertEqual(drop(NS, item(1)).badge.verdict, tooltipAnswer(NS, item(1)).verdict)
    spy.restore()
end)

test("npc uncached: an arrival in combat waits for combat's end", function()
    local NS, m, spy = enabled({ uncached = { [1] = 1 } })
    show(NS)
    runOut(NS, m)
    m.inCombat = true
    spy.zero()
    m.fireEvent("GET_ITEM_INFO_RECEIVED", item(1), true)
    for _ = 1, 4 do m.__fireTimers() end
    assertEqual(spy.verdicts, 0, "no badge in combat")
    assertTrue(drop(NS, item(1)).badgePending == true)
    m.inCombat = false
    m.fireEvent("PLAYER_REGEN_ENABLED")
    runOut(NS, m)
    assertFalse(drop(NS, item(1)).badgePending == true, "worked out after combat")
    spy.restore()
end)

test("npc uncached: for a cached drop the window's badge is the item tooltip's", function()
    local NS, m, spy = enabled()
    show(NS)
    runOut(NS, m)
    spy.restore()
    for _, i in ipairs({ 1, 2, 10, 20, 30 }) do
        local d, want = drop(NS, item(i)), tooltipAnswer(NS, item(i))
        assertEqual(d.badge.verdict, want.verdict, "verdict of " .. i)
        assertEqual(d.badge.score, want.score, "score of " .. i)
    end
end)

-- NS-FIX-10 review: under Sort > Badge the fill asked the client for every uncached drop, on screen or
-- not; an arrival re-ran the whole fill and its end re-sorted and repainted the window once per arrival
-- frame; and an arrival for a drop the sort had put off screen (pending sorts last) was dropped, so it
-- read "..." with the item loaded. red under: requests for the off-screen drops, a refresh per arrival,
-- the arrived drop still pending.
test("npc uncached: under the Badge sort the fill asks for nothing off screen, and an arrival lands in place", function()
    -- drop 1 needs two asks: the window's leaves it unloaded through the fill, a second one loads it
    local NS, m, spy = enabled({ uncached = { [1] = 2, [100] = 99, [110] = 99 } })
    show(NS)
    runOut(NS, m)
    assertEqual(requests(m, item(1)), 1, "the row on screen asked for its item")
    NS.NPCSearchPane.SortBy("npcDrops", "badge")
    local frames = runOut(NS, m, 20000)
    assertTrue(frames < 20000 and not pass(NS).armed, "the fill ends, it does not loop on the uncached")
    assertEqual(requests(m, item(100)), 0, "no request for a drop off screen")
    assertEqual(requests(m, item(110)), 0, "no request for a drop off screen")
    assertTrue(drop(NS, item(100)).badgePending == true, "an off-screen uncached drop stays pending")
    assertTrue(drop(NS, item(1)).badgePending == true, "pending until its item arrives")
    m.C_Item.RequestLoadItemDataByID(item(1)); m.__fireTimers()   -- the client loads it after the fill
    assertTrue(NS.Compat.ItemInfoByID(item(1)) ~= nil, "the client has it now")
    spy.zero()
    m.fireEvent("GET_ITEM_INFO_RECEIVED", item(1), true)
    m.__fireTimers()
    runOut(NS, m, 20000)
    assertEqual(spy.refresh, 0, "the arrival lands in place: no re-sort, no window repaint")
    assertEqual(spy.verdicts, 1, "only the arrived badge worked out")
    local d = drop(NS, item(1))
    assertFalse(d.badgePending == true, "landed, though the sort put it off screen")
    assertEqual(d.badge.verdict, tooltipAnswer(NS, item(1)).verdict, "the tooltip's verdict")
    spy.restore()
end)
