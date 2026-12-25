-- tests/test_debug_timing.lua — the timing lines in the debug console (NS-DBG-1, core/DebugTiming.lua):
-- nothing while debug logging is off; with it on, a creature hover, the Search Master key, a window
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
    -- red under: no cost line once the scheduler, not Search Master, makes the load (performance-§14)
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

test("debug timing: a long frame is logged with the last Search Master work; a short one is not", function()
    local NS, _, _, lines = enabled(true)
    NS.Timing.Note("creature hover 1 (3 ms)")
    local w = NS.Timing.Watcher()
    assertTrue(w ~= nil, "the watch runs while debug logging is on")
    w:__fire("OnUpdate", 0.05)
    assertEqual(#lines, 0, "a 50 ms frame is not long")
    w:__fire("OnUpdate", 0.6)
    -- red under: no watch (a freeze outside Search Master's own work went unseen)
    local line = has(lines, "long frame: 600 ms")
    assertTrue(line ~= nil, table.concat(lines, "\n"))
    assertTrue(line:find("creature hover 1 (3 ms)", 1, true) ~= nil, "names the last work: " .. line)
    NS.Timing.Watch(false)
    w:__fire("OnUpdate", 0.6)
    assertEqual(#lines, 1, "off: no more lines")
end)

-- NS-FIX-9: the owner's log showed long frames of 157-228 ms right after a window show with Search Master's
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

-- PL-IS-14 (ItemSearch#14: a ~250 ms long frame after the session's first creature tooltip). The first
-- block names its parts (its item reads, its Show and layout) and, a frame later, when that next frame
-- began; a cold hover is followed by one collector step on the next frame; the lines of the last few
-- creatures are kept per tooltip, so a hover back and forth builds nothing. red under: no first-block
-- parts, no next-frame line, no step, or lines rebuilt on every return to a creature.
test("debug timing: the first creature block names its parts and the next frame; a cold hover steps the collector", function()
    local NS, m, tdp, lines = enabled(true)
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    NS.ForeverDB.Available()   -- ForeverDB loaded (the scheduler loads it; a lookup loads in the harness)
    NS.NPCSearch.Prepare()
    local steps, real = 0, m.collectgarbage or collectgarbage
    m.collectgarbage = function(what, ...)
        if what == "step" then steps = steps + 1 end
        return real(what, ...)
    end
    local tip = tdp.tooltip("GameTooltip")
    tdp.showUnit(tip, ("Creature-0-1234-0-12-%d-0000ABCDEF"):format(IDS.stalker))
    local hover = has(lines, ("creature hover %d: "):format(IDS.stalker))
    assertTrue(hover ~= nil and hover:find("first block: item info %d+ reads %d+ asks, Show and layout [%d.]+ ms") ~= nil,
        tostring(hover))
    assertEqual(steps, 0, "no collector step inside the hover")
    m.__fireTimers()
    assertTrue(has(lines, "first creature block: the next frame began") ~= nil, table.concat(lines, "\n"))
    assertEqual(steps, 1, "one step on the frame after the cold hover")
    -- a second creature, then back: the first creature's lines are kept (no build on the return)
    local built, linesOf = 0, NS.NPCSearchTip.Lines
    NS.NPCSearchTip.Lines = function(...) built = built + 1; return linesOf(...) end
    tdp.showUnit(tip, ("Creature-0-1234-0-12-%d-0000ABCDEF"):format(IDS.gnoll))
    tdp.showUnit(tip, ("Creature-0-1234-0-12-%d-0000ABCDEF"):format(IDS.stalker))
    assertEqual(built, 1, "the gnoll's lines built, the stalker's kept")
    local n = 0
    for _, l in ipairs(lines) do if l:find("first block:", 1, true) then n = n + 1 end end
    assertEqual(n, 1, "the first block's parts once a session")
    NS.NPCSearchTip.Lines = linesOf
end)

-- FU-IS-STUT2 (the owner, 2026-12-23: a micro stutter on the first tooltip after /reload; his log showed a
-- 350 ms frame right after the first creature hover, whose own work was 22 ms). An item hover writes its
-- own line; the first item and the first creature block have the next frames logged whatever their
-- length, with the Search Master work done meanwhile; the collector step after a cold creature hover names
-- its cost; the idle recipe build says when it finished.
local function itemHover(lines, id)
    return has(lines, ("item hover %d: "):format(id))
end

-- red under: no item hover line (item hovers wrote none)
test("debug timing: an item hover writes its parts, the recipe index and gear snapshot flags and its lines", function()
    local NS, m, tdp, lines = enabled(true)
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    NS.ForeverDB.Available()
    local tip = tdp.tooltip("GameTooltip")
    tdp.show(tip, IDS.blade)
    local line = itemHover(lines, IDS.blade)
    assertTrue(line ~= nil, table.concat(lines, "\n"))
    for _, part in ipairs({ "facts ", "verdict ", "lines ", "paint ", "heap ", "recipes ready before the hover no",
        "gear snapshot taken here ", "lines=", "first block on this tooltip yes" }) do
        assertTrue(line:find(part, 1, true) ~= nil, part .. " in: " .. line)
    end
    local n = #lines
    NS.ItemSearch.Invalidate()
    tdp.show(tip, IDS.blade)
    line = lines[#lines] ~= lines[n] and itemHover({ lines[#lines] }, IDS.blade) or nil
    assertTrue(line ~= nil and line:find("recipes ready before the hover yes", 1, true) ~= nil, tostring(line))
    assertTrue(line:find("first block on this tooltip no", 1, true) ~= nil, line)
    assertTrue(line:find("gear snapshot taken here no", 1, true) ~= nil, line)
end)

-- red under: a gear snapshot taken in the hover that the line does not own up to
test("debug timing: the item hover line says when the hover took the lazy gear snapshot", function()
    local tdp
    local NS, _, m = T.enableAddon{ mock = function(mm)
        FDB.install(mm, { preset = "present" })
        tdp = TDP.install(mm, { fonts = true })
        -- the blade a two-hand weapon, so the badge judges it against your gear (the lazy snapshot)
        mm.addItem("item:" .. IDS.blade, { name = "Fixture Blade", quality = 3, ilvl = 62, classID = 2,
            subClassID = 1, equipLoc = "INVTYPE_2HWEAPON", stats = { ITEM_MOD_STRENGTH_SHORT = 14 } })
        local info = mm.C_Item.GetItemInfo
        mm.C_Item.GetItemInfo = function(x) if type(x) == "number" then x = "item:" .. x end return info(x) end
    end }
    local lines = {}
    NS.Debug = function(tag, fmt, ...) if tag == "TIMING" then lines[#lines + 1] = fmt:format(...) end end
    NS.State.debug = true
    NS.db.profile.tooltip.badge = true
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    NS.ForeverDB.Available()
    local tip = tdp.tooltip("GameTooltip")
    tdp.show(tip, IDS.blade)
    local line = itemHover(lines, IDS.blade)
    assertTrue(line ~= nil and line:find("gear snapshot taken here yes", 1, true) ~= nil, tostring(line))
    NS.ItemSearch.Invalidate()
    tdp.show(tip, IDS.blade)
    line = lines[#lines]
    assertTrue(line:find("gear snapshot taken here no", 1, true) ~= nil, "taken once: " .. line)
end)

-- red under: the next frames of the first block logged only past HITCH_MS (the owner's 350 ms frame was
-- caught, a 40 ms one would not be), or without the Search Master work between
test("debug timing: the first item and creature blocks log the next frames whatever their length", function()
    local NS, m, tdp, lines = enabled(true)
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    NS.ForeverDB.Available()
    NS.NPCSearch.Prepare()
    local w = NS.Timing.Watcher()
    local tip = tdp.tooltip("GameTooltip")
    tdp.show(tip, IDS.blade)
    w:__fire("OnUpdate", 0.012)
    assertTrue(has(lines, "first item block: the next frames") == nil, "two frames, not one")
    w:__fire("OnUpdate", 0.04)
    local line = has(lines, "first item block: the next frames 12, 40 ms")
    assertTrue(line ~= nil, table.concat(lines, "\n"))
    assertTrue(line:find("Search Master work meanwhile: none", 1, true) ~= nil, line)
    assertTrue(has(lines, "long frame") == nil, "a 40 ms frame is no hitch")
    tdp.show(tip, IDS.pebble)
    w:__fire("OnUpdate", 0.02); w:__fire("OnUpdate", 0.02)
    assertTrue(has(lines, "the next frames 20, 20") == nil, "the first item block only")
    tdp.showUnit(tip, ("Creature-0-1234-0-12-%d-0000ABCDEF"):format(IDS.stalker))
    w:__fire("OnUpdate", 0.03)
    m.__fireTimers()   -- the next frame's timers: the collector step after the cold hover
    w:__fire("OnUpdate", 0.35)
    line = has(lines, "first creature block: the next frames 30, 350 ms")
    assertTrue(line ~= nil, table.concat(lines, "\n"))
    assertTrue(line:find("gc step (", 1, true) ~= nil, "names the collector step: " .. line)
end)

-- red under: a collector step with no cost line or note (a long frame after it could not name it)
test("debug timing: the collector step after a cold creature hover says its cost", function()
    local NS, m, tdp, lines = enabled(true)
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    NS.ForeverDB.Available()
    NS.NPCSearch.Prepare()
    tdp.showUnit(tdp.tooltip("GameTooltip"), ("Creature-0-1234-0-12-%d-0000ABCDEF"):format(IDS.stalker))
    m.__fireTimers()
    local line = has(lines, "gc step after a cold creature hover: ")
    assertTrue(line ~= nil and line:find("ms, heap ", 1, true) ~= nil, table.concat(lines, "\n"))
    NS.Timing.Watcher():__fire("OnUpdate", 0.3)
    local long = has(lines, "long frame: 300 ms")
    assertTrue(long ~= nil and long:find("last Search Master work: gc step (", 1, true) ~= nil, tostring(long))
end)

-- red under: an idle recipe build that finishes silently
test("debug timing: the idle recipe build says when it finished, its steps and its largest step", function()
    local NS, m, _, lines = enabled(true)
    m.debugprofilestop = function() return os.clock() * 1000 end
    m.__now = m.__now or 0
    local S = (m.LibStub or LibStub)("LibKa0s-Stepper-1.0")
    S.__idleFrame:GetScript("OnEvent")(S.__idleFrame, "PLAYER_ENTERING_WORLD")
    for _ = 1, 50 do
        if NS.Recipes.IndexReady() and NS.ItemSearch.RecipeStepper():State() == "done" then break end
        m.__now = m.__now + 0.016
        m.__fireTimers()
    end
    local line = has(lines, "ItemSearch-recipes: ")
    assertTrue(line ~= nil and line:find("steps, [%d.]+ ms of steps in all, largest step [%d.]+ ms") ~= nil,
        table.concat(lines, "\n"))
end)

-- red under: any new line, timer or watch while debug logging is off
test("debug timing: with debug logging off an item hover and the first blocks write nothing", function()
    local NS, m, tdp, lines = enabled(false)
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    NS.ForeverDB.Available()
    NS.NPCSearch.Prepare()
    local tip = tdp.tooltip("GameTooltip")
    tdp.show(tip, IDS.blade)
    tdp.showUnit(tip, ("Creature-0-1234-0-12-%d-0000ABCDEF"):format(IDS.stalker))
    m.__fireTimers()
    assertNil(NS.Timing.Watcher(), "no watch frame while off")
    assertEqual(#lines, 0, table.concat(lines, "\n"))
end)
