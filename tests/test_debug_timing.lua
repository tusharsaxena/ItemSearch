-- tests/test_debug_timing.lua — the timing lines in the debug console (NS-DBG-1, core/DebugTiming.lua):
-- nothing while debug logging is off; with it on, a creature hover, the Item Search key, a window
-- show, the stepped index build and a long frame each write a [TIMING] line with their parts.
-- ForeverDB values are the kit fake's invented data.

local T = _G.IS_TEST
local test, assertEqual, assertTrue, assertNil = T.test, T.assertEqual, T.assertTrue, T.assertNil

local FDB = dofile("tests/_kit/mock_foreverdb.lua")
local TDP = dofile("tests/mock_tooltip_data.lua")
local IDS = FDB.IDS

local function enabled(debugOn)
    local tdp
    local NS, _, m = T.enableAddon{ mock = function(mm)
        FDB.install(mm, { preset = "present" })
        tdp = TDP.install(mm, { fonts = true })
        mm.GetCoinTextureString = function(copper) return ("%dc"):format(copper) end
    end }
    local lines = {}
    NS.Debug = function(tag, fmt, ...)
        if tag == "TIMING" then lines[#lines + 1] = fmt:format(...) end
    end
    NS.State.debug = debugOn == true
    NS.Timing.Watch(NS.State.debug)
    return NS, m, tdp, lines
end

local function has(lines, needle)
    for _, s in ipairs(lines) do if s:find(needle, 1, true) then return s end end
    return nil
end

test("debug timing: nothing at all while debug logging is off", function()
    local NS, m, tdp, lines = enabled(false)
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    NS.ItemSearch.Ask()
    NS.NPCSearch.Prepare()
    tdp.showUnit(tdp.tooltip("GameTooltip"), ("Creature-0-1234-0-12-%d-0000ABCDEF"):format(IDS.stalker))
    NS.ItemSearchWindow.ShowCreature(IDS.gnoll)
    assertNil(NS.Timing.Start("x"), "no timer while off")
    assertNil(NS.Timing.Clock(), "no clock read while off")
    assertEqual(#lines, 0, table.concat(lines, "\n"))
end)

test("debug timing: a creature hover, a window show and the key each write their parts", function()
    local NS, m, tdp, lines = enabled(true)
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    NS.ItemSearch.Ask()
    assertTrue(has(lines, "ForeverDB load: ") ~= nil, "the base load is timed")
    NS.NPCSearch.Prepare()
    tdp.showUnit(tdp.tooltip("GameTooltip"), ("Creature-0-1234-0-12-%d-0000ABCDEF"):format(IDS.stalker))
    local hover = has(lines, ("creature hover %d: "):format(IDS.stalker))
    -- red under: no line for a hover (the owner's freeze had nothing to read)
    assertTrue(hover ~= nil, table.concat(lines, "\n"))
    assertTrue(hover:find("facts(cold)", 1, true) and hover:find("lines ", 1, true) and hover:find("paint ", 1, true)
        and hover:find("heap ", 1, true) and true or false, hover)
    NS.ItemSearchWindow.ShowCreature(IDS.gnoll)
    local show = has(lines, ("window show npc %d: "):format(IDS.gnoll))
    assertTrue(show ~= nil and show:find("ForeverDB_Full ", 1, true) ~= nil and show:find("paint ", 1, true) ~= nil,
        tostring(show))
    local IK = NS.ItemSearchKey
    IK.HoveredItem = function() return nil end
    IK.HoveredCreature = function() return IDS.stalker end
    IK.Press()
    local key = has(lines, "key press: ")
    assertTrue(key ~= nil and key:find("decide ", 1, true) ~= nil and key:find("act=creature", 1, true) ~= nil,
        tostring(key))
end)

test("debug timing: a long frame is logged with the last Item Search work; a short one is not", function()
    local NS, _, _, lines = enabled(true)
    NS.Timing.Note("creature hover 1 (3 ms)")
    local w = NS.Timing.Watcher()
    assertTrue(w ~= nil, "the watch runs while debug logging is on")
    w:__fire("OnUpdate", 0.05)
    assertEqual(#lines, 0, "a 50 ms frame is not long")
    w:__fire("OnUpdate", 0.6)
    -- red under: no watch (a freeze outside Item Search's own work went unseen)
    local line = has(lines, "long frame: 600 ms")
    assertTrue(line ~= nil, table.concat(lines, "\n"))
    assertTrue(line:find("creature hover 1 (3 ms)", 1, true) ~= nil, "names the last work: " .. line)
    NS.Timing.Watch(false)
    w:__fire("OnUpdate", 0.6)
    assertEqual(#lines, 1, "off: no more lines")
end)

-- NS-FIX-9: the owner's log showed long frames of 157-228 ms right after a window show with Item Search's
-- own work ended 2-3 ms before; the line could not tell the collector's pause from the client's layout.
test("debug timing: a long frame's line says how the Lua heap moved across it, and calls a big drop the collector's", function()
    local NS, _, _, lines = enabled(true)
    local heap = 100 * 1024
    local real = collectgarbage
    _G.collectgarbage = function(opt, ...)   -- luacheck: ignore 122
        if opt == "count" then return heap end
        return real(opt, ...)
    end
    local ok, err = pcall(function()
        local w = NS.Timing.Watcher()
        w:__fire("OnUpdate", 0.01)          -- the frame before: the heap read
        heap = heap + 3 * 1024
        w:__fire("OnUpdate", 0.2)
        local line = has(lines, "long frame: 200 ms")
        -- red under: a long-frame line with no heap figure
        assertTrue(line ~= nil and line:find("heap +3.0 MB", 1, true) ~= nil, tostring(line))
        assertTrue(line:find("collector", 1, true) == nil, "a growth is no collection: " .. line)
        heap = heap - 150 * 1024
        w:__fire("OnUpdate", 0.25)
        line = has(lines, "long frame: 250 ms")
        assertTrue(line ~= nil and line:find("heap -150.0 MB", 1, true) ~= nil, tostring(line))
        assertTrue(line:find("the collector ran", 1, true) ~= nil, "a big drop is the collector's: " .. line)
    end)
    _G.collectgarbage = real   -- luacheck: ignore 122
    if not ok then error(err, 0) end
end)
