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
    NS.ForeverDB.Available()   -- ForeverDB loaded (the scheduler loads it; a lookup loads in the harness)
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
    NS.ItemSearch.Ask()   -- the scheduler loads it on the next frame
    m.advance(0)
    local load = has(lines, "ForeverDB load: ")
    -- red under: no cost line once the scheduler, not Item Search, makes the load (performance-§14)
    assertTrue(load ~= nil and load:find("heap ", 1, true) ~= nil and load:find("(use)", 1, true) ~= nil,
        "the base load is timed: " .. tostring(load))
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

-- NS-DBG-2 (the owner, 2026-12-19: where do a reopen's some 65 ms of `paint` go?). The window show's
-- paint part carries its sub-parts, in the order they ran, and what none of them covers as `rest`.
-- red under: a bare "paint 71.6" with nothing to place its time.
local function partsOf(line)
    local inner = line:match("paint [%d.]+ %(([^)]*)%)")
    local out = {}
    for name, ms in (inner or ""):gmatch("([%a_]+) ([%d.]+)") do out[#out + 1] = { name = name, ms = tonumber(ms) } end
    return out, inner
end

test("debug timing: a creature window show's paint carries its parts (facts, rows, header, tabs, table, ...)", function()
    local NS, m, _, lines = enabled(true)
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    NS.ForeverDB.Available()   -- ForeverDB loaded (the scheduler loads it; a lookup loads in the harness)
    NS.NPCSearch.Prepare()
    NS.ItemSearchWindow.ShowCreature(IDS.gnoll)
    local show = has(lines, ("window show npc %d: "):format(IDS.gnoll))
    assertTrue(show ~= nil, table.concat(lines, "\n"))
    local parts, inner = partsOf(show)
    assertTrue(inner ~= nil, "paint's parts in brackets: " .. show)
    local seen = {}
    for _, p in ipairs(parts) do seen[p.name] = true end
    for _, name in ipairs({ "panel", "matches", "facts", "subject", "rows", "header", "tabs", "sort", "section",
        "table", "footer", "rest" }) do
        assertTrue(seen[name] == true, name .. " in " .. show)
    end
    assertEqual(parts[#parts].name, "rest", "rest last")
    -- the other parts of the line are as before
    assertTrue(show:find("frame ", 1, true) ~= nil and show:find("ForeverDB_Full ", 1, true) ~= nil, show)
    -- a repaint outside a show writes nothing and leaves no part behind for the next show
    local n = #lines
    NS.ItemSearchWindow.Refresh()
    assertEqual(#lines, n, "no line for a plain repaint")
    NS.ItemSearchWindow.ShowItem(IDS.blade)
    local item = has(lines, ("window show item %d: "):format(IDS.blade))
    local itemParts = partsOf(item)
    local names = {}
    for _, p in ipairs(itemParts) do names[#names + 1] = p.name end
    local joined = table.concat(names, ",")
    assertTrue(joined:find("rows", 1, true) and joined:find("table", 1, true) and joined:find("rest", 1, true)
        and not joined:find("facts", 1, true) and true or false, item)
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
