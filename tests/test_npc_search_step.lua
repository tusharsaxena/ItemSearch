-- tests/test_npc_search_step.lua — the creature indexes' stepped build (NS-FIX-3, the owner's smoke of
-- 2026-12-18: Ctrl-Alt-S over a creature froze the game 5-7 s; modules/NPCSearch.lua, THE INDEXES ARE
-- STEPPED). One PrepareIndexesStep a frame at most, never in a ForeverDB or ForeverDB_Full load's
-- frame; while a rebuild steps the lookups answer from the indexes built before and never build; the
-- end of a run empties the creature caches and repaints the window; the stand-down cancels the
-- stepper and combat pauses it. A "frame" is one pass of the mock's timer queue (m.__fireTimers):
-- a handle armed inside a pass runs in the next. Every ForeverDB value is the kit fake's invented
-- data (tests/_kit/mock_foreverdb.lua).

local T = _G.IS_TEST
local test, assertEqual, assertTrue, assertFalse =
    T.test, T.assertEqual, T.assertTrue, T.assertFalse

local FDB = dofile("tests/_kit/mock_foreverdb.lua")
local TDP = dofile("tests/mock_tooltip_data.lua")
local IDS = FDB.IDS

local function guid(id) return ("Creature-0-1234-0-12-%d-0000ABCDEF"):format(id) end

-- The addon enabled with the ForeverDB fake (and ForeverDB_Full's with `full`) and the tooltip double,
-- ForeverDB not loaded. The clock debugprofilestop reads moves 1 ms each read, so a step of the
-- library spends its budget after a few reads and a build takes several frames. Every
-- PrepareIndexesStep and PrepareIndexes call is counted (`spy.steps`, `spy.frame`, `spy.oneGo`).
local function enabled(opts)
    opts = opts or {}
    local tdp, fake
    local NS, _, m = T.enableAddon{ mock = function(mm)
        fake = FDB.install(mm, { preset = "present", full = opts.full })
        tdp = TDP.install(mm, { fonts = true })
        mm.GetCoinTextureString = function(copper) return ("%dc"):format(copper) end
        mm.UnitFactionGroup = function() return "Alliance" end
        local clock = 0
        mm.debugprofilestop = function() clock = clock + 1; return clock end
    end }
    NS.db.profile.tooltip.badge = false
    -- the kobold's Fixture Blade has no chance in the base (a world drop, ItemSearch#13): the cases here
    -- read which rows the indexes give, so every drop is shown
    NS.db.profile.creatures.worldDrops = true
    NS.db.char = NS.db.char or {}
    local lib = NS.ForeverDB
    local spy = { steps = 0, frame = 0, oneGo = 0 }
    local step, oneGo = lib.PrepareIndexesStep, lib.PrepareIndexes
    lib.PrepareIndexesStep = function(...)
        spy.steps, spy.frame = spy.steps + 1, spy.frame + 1
        return step(...)
    end
    lib.PrepareIndexes = function(...)
        spy.oneGo = spy.oneGo + 1
        return oneGo(...)
    end
    function spy.restore() lib.PrepareIndexesStep, lib.PrepareIndexes = step, oneGo end
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    return NS, m, tdp, fake, spy
end

-- One frame: every handle armed now runs. Answers the PrepareIndexesStep calls it made and whether
-- ForeverDB or ForeverDB_Full loaded in it.
local function frame(m, fake, spy)
    spy.frame = 0
    local loads = fake.loads + (fake.fullLoads or 0)
    m.__fireTimers()
    return spy.frame, fake.loads + (fake.fullLoads or 0) ~= loads
end

-- Frames until the stepper has nothing armed (at most `cap`), each holding one step at most and none
-- in a load's frame. Answers the frames run.
local function runOut(NS, m, fake, spy, cap)
    local n = 0
    while NS.NPCSearch.StepState().armed and n < (cap or 100) do
        n = n + 1
        local steps, loaded = frame(m, fake, spy)
        assertTrue(steps <= 1, ("frame %d made %d steps"):format(n, steps))
        if loaded then assertEqual(steps, 0, ("frame %d stepped in a load's frame"):format(n)) end
    end
    return n
end

local function dropNames(NP)
    local out = {}
    for i, r in ipairs(NP.TableRows()) do out[i] = r._row.cells.item.text end
    table.sort(out)
    return table.concat(out, ",")
end

test("npc step: a creature hover after /reload: the load the next frame, one step a frame from the frame after, never in the load's", function()
    local NS, m, tdp, fake, spy = enabled()
    local tip = tdp.tooltip("GameTooltip")
    tdp.showUnit(tip, guid(IDS.stalker))
    assertEqual(#tdp.texts(tip), 1, "no block before the load")
    assertEqual(fake.loads, 0); assertEqual(spy.steps, 0, "the post call steps nothing")
    assertTrue(NS.NPCSearch.StepState().armed, "the hover armed the stepper")
    local steps, loaded = frame(m, fake, spy)
    assertTrue(loaded, "the base loads the next frame")
    -- red under: a step in the load's frame (the base's 0.5 s load and a build in one frame)
    assertEqual(steps, 0, "no step in the load's frame")
    local frames = runOut(NS, m, fake, spy)
    -- red under: the whole build in one frame (NPC.Prepare's one-go PrepareIndexes)
    assertTrue(spy.steps > 1, "built over several frames: " .. spy.steps)
    assertTrue(frames >= spy.steps, "one step a frame")
    assertEqual(spy.oneGo, 0, "never built in one go")
    assertTrue(NS.NPCSearch.Prepared())
    tdp.hide(tip); tdp.showUnit(tip, guid(IDS.stalker))
    assertTrue(#tdp.texts(tip) > 1, "the block shows once built")
    spy.restore()
end)

test("npc step: the key over a creature after /reload: the window opens, Full loads the next frame, the steps follow, the Drops tab fills", function()
    local NS, m, _, fake, spy = enabled({ full = "present" })
    local W, NP = NS.ItemSearchWindow, NS.NPCSearchPane
    assertTrue(W.ShowCreature(IDS.kobold))
    -- red under: the base's 12 MB load in the key's own frame (performance-§14)
    assertEqual(fake.loads, 0, "the window's open asks the scheduler; nothing loads in its frame")
    assertEqual(spy.steps, 0, "and steps nothing in that frame")
    assertEqual(spy.oneGo, 0)
    local steps, loaded = frame(m, fake, spy)
    assertTrue(loaded and fake.loads == 1 and fake.fullLoads == 0, "the base loads the next frame, alone")
    assertEqual(steps, 0, "no step in the base's frame")
    runOut(NS, m, fake, spy)   -- no step in any load's frame, Full's included
    assertEqual(fake.fullLoads, 1, "Full loads on a later frame of its own")
    runOut(NS, m, fake, spy)
    assertEqual(spy.oneGo, 0, "never built in one go")
    -- red under: a window that never repaints once the indexes are built
    NP.SelectTab("npcDrops")
    assertEqual(dropNames(NP), "Fixture Blade,Invented Ore", "Full's rows")
    assertEqual(NS.ForeverDB.IndexStatus().drops.origin, "full")
    spy.restore()
end)

test("npc step: Full loaded mid-session: the pane shows the base's rows, no lookup builds; the run's end empties the caches and repaints", function()
    local NS, m, _, fake, spy = enabled({ full = "present" })
    local W, NP, NPC = NS.ItemSearchWindow, NS.NPCSearchPane, NS.NPCSearch
    NS.ForeverDB.Available()   -- ForeverDB loaded (the scheduler loads it; a lookup loads in the harness)
    NPC.PrepareSoon()
    runOut(NS, m, fake, spy)
    assertTrue(NPC.Prepared(), "the base's indexes")
    -- the window's first open asks for Full: it loads on the scheduler's next frame (the base is loaded)
    assertTrue(W.ShowCreature(IDS.kobold))
    assertEqual(fake.fullLoads, 0, "never in the open's frame")
    local steps, loaded = frame(m, fake, spy)
    assertTrue(loaded and fake.fullLoads == 1, "the next frame"); assertEqual(steps, 0, "no step in Full's frame")
    NP.SelectTab("npcDrops")
    local lib = NS.ForeverDB
    local status, overall = lib.IndexStatus()
    -- red under: a lookup rebuilding the drops index over Full's tables in the window's paint
    assertEqual(status.drops.origin, "base", "no lookup rebuilt it")
    assertTrue(overall.pending, "Full's rebuild is pending")
    assertEqual(dropNames(NP), "Fixture Blade", "the base's rows meanwhile")
    local kept = NPC.Kept(IDS.kobold)
    assertTrue(kept ~= nil, "the base's facts are kept while the rebuild steps")
    local runs = NPC.StepState().runs
    frame(m, fake, spy)   -- the frame Search Master hears Full in (the scheduler's onDone): the stepper arms
    runOut(NS, m, fake, spy)
    assertEqual(spy.oneGo, 0, "never built in one go")
    assertEqual(NPC.StepState().runs, runs + 1)
    assertTrue(NPC.Kept(IDS.kobold) ~= kept, "the caches emptied and read again")
    -- the window repainted on its own (no Refresh here)
    assertEqual(dropNames(NP), "Fixture Blade,Invented Ore", "Full's rows replace the base's")
    assertEqual(lib.IndexStatus().drops.origin, "full")
    spy.restore()
end)

test("npc step: the stand-down cancels the stepper mid-run; the stand-up's next ask goes on", function()
    local NS, m, _, fake, spy = enabled()
    local NPC = NS.NPCSearch
    NS.ForeverDB.Available()   -- ForeverDB loaded (the scheduler loads it; a lookup loads in the harness)
    NPC.PrepareSoon()
    for _ = 1, 3 do
        if spy.steps == 0 then frame(m, fake, spy) end
    end
    assertTrue(spy.steps >= 1 and NPC.StepState().armed, "mid-run")
    local steps = spy.steps
    NS.StandDown()
    assertFalse(NPC.StepState().armed, "the pending handle canceled")
    NPC.PrepareSoon()
    assertFalse(NPC.StepState().armed, "no ask arms it while stood down")
    for _ = 1, 5 do frame(m, fake, spy) end
    -- red under: a stepper that outlives the stand-down (slash-commands-§7, IS-26)
    assertEqual(spy.steps, steps, "nothing steps while stood down")
    NS.StandUp()
    NPC.PrepareSoon()
    runOut(NS, m, fake, spy)
    assertTrue(NPC.Prepared(), "the run finished after the stand-up")
    spy.restore()
end)

test("npc step: combat pauses the stepper, its progress kept; it goes on after combat's end", function()
    local NS, m, _, fake, spy = enabled()
    local NPC = NS.NPCSearch
    NS.ForeverDB.Available()   -- ForeverDB loaded (the scheduler loads it; a lookup loads in the harness)
    NPC.PrepareSoon()
    for _ = 1, 3 do
        if spy.steps == 0 then frame(m, fake, spy) end
    end
    local steps = spy.steps
    assertTrue(steps >= 1 and NPC.StepState().armed, "mid-run")
    m.inCombat = true
    frame(m, fake, spy)
    assertTrue(NPC.StepState().waitingForCombat, "it waits for combat's end")
    assertFalse(NPC.StepState().armed, "nothing armed while it waits")
    for _ = 1, 5 do frame(m, fake, spy) end
    assertEqual(spy.steps, steps, "no step in combat")
    assertFalse(NPC.Prepared())
    m.inCombat = false
    m.fireEvent("PLAYER_REGEN_ENABLED")
    assertFalse(NPC.StepState().waitingForCombat)
    assertEqual(spy.steps, steps, "not inside the event either")
    runOut(NS, m, fake, spy)
    -- red under: a stepper that never resumes after combat
    assertTrue(NPC.Prepared(), "the run finished after combat")
    assertEqual(spy.oneGo, 0)
    spy.restore()
end)

test("npc step: the window opened in combat before the load: the load and then the steps follow combat's end", function()
    local NS, m, _, fake, spy = enabled()
    local W, NP = NS.ItemSearchWindow, NS.NPCSearchPane
    m.inCombat = true
    assertTrue(W.ShowCreature(IDS.gnoll))
    assertEqual(fake.loads, 0, "no load in combat")
    for _ = 1, 3 do frame(m, fake, spy) end
    assertEqual(spy.steps, 0)
    m.inCombat = false
    m.fireLoadEvent("PLAYER_REGEN_ENABLED")
    -- red under: the load stacked in the regen frame (performance-§14)
    assertEqual(fake.loads, 0, "not in the regen frame")
    local steps, loaded = frame(m, fake, spy)
    assertTrue(loaded and fake.loads == 1, "the load on the frame after combat's end"); assertEqual(steps, 0)
    runOut(NS, m, fake, spy)
    -- red under: a stepper that gave up while the load waited for combat's end
    assertTrue(NS.NPCSearch.Prepared(), "the steps followed the load")
    NP.SelectTab("npcDrops")
    assertTrue(#NP.TableRows() > 0, "the Drops tab filled")
    spy.restore()
end)

test("npc step: before any build a lookup builds nothing and a hover draws nothing; a stepper with nothing to do ends at once", function()
    local NS, m, tdp, fake, spy = enabled()
    local NPC = NS.NPCSearch
    NS.ForeverDB.Available()   -- ForeverDB loaded (the scheduler loads it; a lookup loads in the harness)
    -- red under: a lookup that still builds on first use (Search Master never opted in)
    local f = NPC.Get(IDS.stalker, { badge = false })
    assertEqual(#f.drops, 0, "no index to answer from yet")
    assertEqual(NS.ForeverDB.IndexStatus().drops.built, false, "the lookup built nothing")
    local tip = tdp.tooltip("GameTooltip")
    tdp.showUnit(tip, guid(IDS.stalker))
    assertEqual(#tdp.texts(tip), 1, "the hover draws nothing and asks")
    runOut(NS, m, fake, spy)
    assertTrue(NPC.Prepared())
    local runs, steps = NPC.StepState().runs, spy.steps
    NS.ItemSearch.Invalidate()   -- a recipe learned: the tables unchanged
    -- NS-FIX-9 (the owner's log: "index step 335" ~45 s after a build of 331 steps): red under a stepper
    -- armed for one empty step on every invalidation
    assertFalse(NPC.StepState().armed, "nothing to rebuild: nothing armed")
    runOut(NS, m, fake, spy)
    assertEqual(NPC.StepState().runs, runs, "nothing to rebuild, nothing emptied twice")
    assertEqual(spy.steps, steps, "no step")
    spy.restore()
end)

-- NS-FIX-9: the owner's second [TIMING] log (2026-12-19) showed "index step 335 (0.0 ms)" as the last
-- Search Master work before a long frame, some 45 s after the build had ended at step 331: each window
-- show asked the stepper (NPC.PrepareSoon), which took one empty step to learn there was nothing to do.
test("npc step: once the indexes are built for the tables read now, a window show arms no step", function()
    local NS, m, _, fake, spy = enabled()
    local W, NPC = NS.ItemSearchWindow, NS.NPCSearch
    assertTrue(W.ShowCreature(IDS.kobold))
    runOut(NS, m, fake, spy)
    assertTrue(NPC.Prepared())
    local steps = NPC.StepState().steps
    W.Close(); m.__fireTimers()
    for _ = 1, 4 do
        assertTrue(W.ShowCreature(IDS.gnoll))
        -- red under: NPC.PrepareSoon arming a step on every show
        assertFalse(NPC.StepState().armed, "nothing armed")
        frame(m, fake, spy)
        W.Close(); m.__fireTimers()
    end
    assertEqual(NPC.StepState().steps, steps, "no step after the build")
    spy.restore()
end)

-- NS-FIX-9 review (R1): NS-PERF-13 says an "index step" line after the build is a failure, but the
-- stepper logged a step only past its 8 ms budget, so an empty 0.0 ms step (the owner's "index step
-- 335") reached nothing but a later long frame's last-work note: the check could never fail. Once a
-- build has finished, each later run's first step is logged. red under: no line for a cheap step.
test("npc step: once a build has finished, a later run's first step writes an \"after the build\" [TIMING] line", function()
    local NS, m, _, fake, spy = enabled({ full = "present" })
    local lines = {}
    NS.Debug = function(tag, fmt, ...) if tag == "TIMING" then lines[#lines + 1] = fmt:format(...) end end
    NS.State.debug = true
    local NPC, IS = NS.NPCSearch, NS.ItemSearch
    local function after()
        local n, last = 0, nil
        for _, s in ipairs(lines) do
            if s:find("after the build", 1, true) then n, last = n + 1, s end
        end
        return n, last
    end
    IS.Ask()
    NPC.PrepareSoon()
    runOut(NS, m, fake, spy)
    assertTrue(NPC.Prepared(), "the base's indexes")
    assertEqual(after(), 0, "the first build's steps are not after a build")
    -- a stray step: the stepper armed with nothing to build (as every window show did before NS-FIX-9)
    local fullIn = IS.FullIn
    IS.FullIn = function() return not fullIn() end
    NPC.PrepareSoon()
    IS.FullIn = fullIn
    assertTrue(NPC.StepState().armed, "armed for the case")
    runOut(NS, m, fake, spy)
    local n, line = after()
    assertEqual(n, 1, "the stray step is in the console")
    assertTrue(line:find("^index step %d+ after the build: [%d.]+ ms %(nothing to build%)$") ~= nil, tostring(line))
    -- a real rebuild (ForeverDB_Full coming in): one line at its start, not one a step
    assertTrue(NS.ItemSearchWindow.ShowCreature(IDS.kobold))
    local before = spy.steps
    local steps, loaded = frame(m, fake, spy)
    assertTrue(loaded and fake.fullLoads == 1, "Full on the next frame"); assertEqual(steps, 0, "no step in it")
    frame(m, fake, spy)   -- Search Master hears it: the caches empty and the stepper arms
    runOut(NS, m, fake, spy)
    assertTrue(spy.steps - before > 1, "the rebuild took several steps")
    n, line = after()
    assertEqual(n, 2, "one more line for the rebuild")
    assertTrue(line:find("(a rebuild)", 1, true) ~= nil, tostring(line))
    spy.restore()
end)

-- PL-R-ItemSearch item 4 (performance-§13, the owner's ruling of 2026-12-19: stepped work at most 5 ms a
-- step). Every stepped pass's budget is 5 ms. FU-IS-STEPLOG (the owner's log of 2026-12-23: some 370
-- "index step N: 5.0 ms (over the 5 ms budget)" lines a load): an index step is logged only when it is
-- clearly over, past LibKa0s-Stepper-1.0's OVER_FACTOR (2) x the budget, the library stepper's own
-- convention. red under: the badges' 8 ms show budget, 6 ms view rate or 8 ms fill slice, a step just
-- past 5 ms logged, or one past 10 ms not logged.
local function overLines(stepReads)
    local NS, m, _, fake, spy = enabled()
    local lines = {}
    NS.Debug = function(tag, fmt, ...) if tag == "TIMING" then lines[#lines + 1] = fmt:format(...) end end
    NS.State.debug = true
    -- one step that spends stepReads ms on the debug clock (a read is 1 ms; the stepper's own end read
    -- adds one more) and finishes the build
    local lib, real = NS.ForeverDB, NS.ForeverDB.PrepareIndexesStep
    lib.PrepareIndexesStep = function(budget, ...)
        if (budget or 0) <= 0 then return real(budget, ...) end
        for _ = 1, stepReads do m.debugprofilestop() end
        return true
    end
    NS.ItemSearch.Ask()
    NS.NPCSearch.PrepareSoon()
    runOut(NS, m, fake, spy)
    local over = {}
    for _, l in ipairs(lines) do if l:find("over the 5 ms budget", 1, true) then over[#over + 1] = l end end
    lib.PrepareIndexesStep = real
    spy.restore()
    return over, lines, NS
end

test("npc step: every stepped pass is held to the owner's 5 ms a step; an index step is logged only past 2x the budget", function()
    local over, lines, NS = overLines(6)
    local C = NS.Constants.ITEM_SEARCH
    assertTrue(C.INDEX_STEP.BUDGET <= 5, "index step")
    assertTrue(C.BADGE_STEP.SHOW_BUDGET <= 5, "the show's badges")
    assertTrue(C.BADGE_STEP.VIEW.RATE <= 5, "the rows in view")
    assertTrue(C.BADGE_STEP.FILL.SLICE <= 5, "the Badge sort's fill")
    -- 7 ms: over the budget, not clearly over
    assertEqual(#over, 0, "a 7 ms step is not logged:\n" .. table.concat(lines, "\n"))
    local summary
    for _, l in ipairs(lines) do if l:find("index build:", 1, true) then summary = l end end
    assertTrue(summary ~= nil, "the build's summary line stays:\n" .. table.concat(lines, "\n"))
    -- 12 ms: past 2 x 5
    over, lines = overLines(11)
    assertEqual(#over, 1, "a 12 ms step is logged:\n" .. table.concat(lines, "\n"))
end)

-- PL-IS-14 (ItemSearch#14): the session's first index build queues the first lookup's setup for an
-- idle moment (LibKa0s-Stepper-1.0's WhenIdle), which keeps the target creature's static facts, so the
-- first hover over it finds them kept. red under: no idle job, or one that keeps nothing.
test("npc step: the first build queues an idle pre-warm that keeps the target creature's facts", function()
    local NS, m, _, fake, spy = enabled()
    local NPC = NS.NPCSearch
    m.UnitGUID = function(unit) if unit == "target" then return guid(IDS.gnoll) end end
    NS.ItemSearch.Ask()
    NPC.PrepareSoon()
    runOut(NS, m, fake, spy)
    assertTrue(NPC.Prepared())
    assertTrue(NPC.Kept(IDS.gnoll) == nil, "nothing kept by the build")
    local S = (m.LibStub or LibStub)("LibKa0s-Stepper-1.0")
    assertTrue(S.RunIdle("ItemSearch-npc-prewarm"), "the idle job is queued")
    assertTrue(NPC.Kept(IDS.gnoll) ~= nil, "the target's facts are kept")
    spy.restore()
end)
