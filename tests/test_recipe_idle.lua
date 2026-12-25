-- tests/test_recipe_idle.lua — the recipe index built at the idle moment, stepped (FU-IS-STUT1; the
-- owner's report of 2026-12-23: a micro stutter on the first tooltip after a /reload). The session's
-- first item hover used to build LibKa0s-Recipes-1.0's whole index in its own frame (IS.CraftingRows'
-- ByReagent, the library's sync fallback). Search Master now queues one LibKa0s-Stepper-1.0 WhenIdle job
-- at the stand-up that starts the library's StartIndexing: one budgeted step a frame, paused in combat,
-- stopped while the latch is down. A "frame" is one pass of the mock's timer queue with the clock
-- (GetTime) moved on. The recipe table is the shipped one (RecipesForever.lua, Blizzard game data);
-- every ForeverDB value is the kit fake's invented data.

local T = _G.IS_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

local FDB = dofile("tests/_kit/mock_foreverdb.lua")
local TDP = dofile("tests/mock_tooltip_data.lua")
local IDS = FDB.IDS
local KEY = "ItemSearch-recipes"

-- The addon enabled over the ForeverDB fake and the tooltip double, on the real clock (a step is
-- bounded by debugprofilestop). Every IndexStep call is counted (`spy.steps`); `spy.frame` is the
-- calls since the last frame.
local function enabled()
    local tdp
    local NS, _, m = T.enableAddon{ mock = function(mm)
        FDB.install(mm, { preset = "present" })
        tdp = TDP.install(mm, { fonts = true })
        mm.debugprofilestop = function() return os.clock() * 1000 end
        mm.InCombatLockdown = function() return false end
    end }
    NS.db.profile.tooltip.badge = false
    local R = NS.Recipes
    local spy = { steps = 0, frame = 0 }
    local step = R.IndexStep
    R.IndexStep = function(...)
        spy.steps, spy.frame = spy.steps + 1, spy.frame + 1
        return step(...)
    end
    local S = (m.LibStub or LibStub)("LibKa0s-Stepper-1.0")
    m.__now = m.__now or 0
    return NS, m, tdp, R, S, spy
end

-- One frame: GetTime moves on and every armed handle runs. Answers the IndexStep calls it made.
local function frame(m, spy)
    spy.frame = 0
    m.__now = m.__now + 0.016
    m.__fireTimers()
    return spy.frame
end

-- The world entered: the idle queue's frame hears PLAYER_ENTERING_WORLD (the mock's fireEvent reaches
-- AceEvent targets alone, so it is fired on the frame itself).
local function world(S)
    local f = S.__idleFrame
    assertTrue(f ~= nil, "the idle queue's frame exists (a job was queued at the stand-up)")
    f:GetScript("OnEvent")(f, "PLAYER_ENTERING_WORLD")
end

-- Frames until the index is ready (at most `max`): answers the frames run and the most steps in one.
local function runOut(m, R, spy, max)
    local frames, most = 0, 0
    while not R.IndexReady() and frames < (max or 200) do
        frames = frames + 1
        most = math.max(most, frame(m, spy))
    end
    return frames, most
end

-- red under: no idle job (the index stays unbuilt until a hover builds it in its frame)
test("recipe idle: the stand-up queues the idle job, which builds the index a step a frame", function()
    local NS, m, _, R, S, spy = enabled()
    assertEqual(S.IdleState(KEY), "queued", "queued at the stand-up")
    assertEqual(select(2, R.IndexReady()), "unbuilt", "nothing built at load")
    world(S)
    assertEqual(spy.steps, 0, "nothing inside the world's entry")
    frame(m, spy)   -- the idle moment: the job starts the stepper, whose first step is a later frame's
    assertEqual(S.IdleState(KEY), "done")
    assertEqual(spy.steps, 0, "the job itself takes no step")
    local st = NS.ItemSearch.RecipeStepper()
    assertTrue(st ~= nil and st:IsRunning(), "a stepper is armed")
    local frames, most = runOut(m, R, spy)
    assertTrue(R.IndexReady(), "the index is built")
    assertTrue(frames >= 2, "stepped over " .. frames .. " frames")
    assertEqual(most, 1, "one step a frame at most")
    assertEqual(st:State(), "done")
end)

-- red under: a build in one go (the sync fallback's single call), or a budget over the owner's 5 ms
test("recipe idle: every step keeps to the step budget", function()
    local NS, m, _, R, S, spy = enabled()
    world(S)
    frame(m, spy)
    runOut(m, R, spy)
    local st = NS.ItemSearch.RecipeStepper()
    local stats = st:Stats()
    local budget = NS.Constants.ITEM_SEARCH.INDEX_STEP.BUDGET
    assertEqual(st.budget, budget)
    assertTrue(budget <= 5, "the owner's step budget")
    assertTrue(stats.steps >= 2, "more than one step: " .. tostring(stats.steps))
    -- the kit's machine factor of 2 (tests/_kit/perf_budget.lua) over the budget, the real clock
    assertTrue(stats.largest <= budget * 2, ("largest step %.2f ms"):format(stats.largest))
    assertEqual(stats.over, 0, "no step over the stepper's own OVER_FACTOR line")
end)

-- red under: the index unbuilt before the hover (today's first hover builds it in its own frame)
test("recipe idle: an item hover after the idle build builds nothing", function()
    local NS, m, tdp, R, S, spy = enabled()
    NS.ForeverDB.Available()
    world(S)
    frame(m, spy)
    runOut(m, R, spy)
    assertTrue(R.IndexReady(), "ready before the hover")
    local built, steps = R.__built, spy.steps
    local tip = tdp.tooltip("GameTooltip")
    tdp.show(tip, 2589)   -- Linen Cloth: a reagent of the shipped recipes, so the crafting rows read the index
    assertTrue(R.__built == built, "the same index: nothing built again")
    assertEqual(spy.steps, steps, "no step in the hover")
    assertTrue(R.IndexReady())
end)

-- red under: a job that starts no stepper (a hover before the build still finishes it in its own frame)
test("recipe idle: a hover before the build finishes it from where the steps were", function()
    local NS, m, tdp, R, S, spy = enabled()
    NS.ForeverDB.Available()
    world(S)
    frame(m, spy)
    frame(m, spy)   -- the first step
    assertEqual(spy.steps, 1)
    assertEqual(select(2, R.IndexReady()), "pending", "a stepped build under way")
    local tip = tdp.tooltip("GameTooltip")
    tdp.show(tip, IDS.blade)
    assertTrue(R.IndexReady(), "the lookup finished it (the library's sync fallback)")
    frame(m, spy)
    assertEqual(NS.ItemSearch.RecipeStepper():State(), "done", "the stepper's next step finds it built")
end)

-- red under: steps in combat
test("recipe idle: combat puts the job and the steps off until its end", function()
    local NS, m, _, R, S, spy = enabled()
    world(S)
    m.InCombatLockdown = function() return true end
    frame(m, spy); frame(m, spy)
    assertEqual(S.IdleState(KEY), "queued", "no idle job in combat")
    m.InCombatLockdown = function() return false end
    S.__idleFrame:GetScript("OnEvent")(S.__idleFrame, "PLAYER_REGEN_ENABLED")
    frame(m, spy)
    assertEqual(S.IdleState(KEY), "done")
    frame(m, spy)
    assertEqual(spy.steps, 1, "a step out of combat")
    m.InCombatLockdown = function() return true end
    local before = spy.steps
    frame(m, spy); frame(m, spy)
    assertEqual(spy.steps, before, "no step in combat")
    assertEqual(NS.ItemSearch.RecipeStepper():State(), "combat")
    assertFalse(R.IndexReady())
    m.InCombatLockdown = function() return false end
    local f = S.__combatFrame
    f:GetScript("OnEvent")(f, "PLAYER_REGEN_ENABLED")
    runOut(m, R, spy)
    assertTrue(R.IndexReady(), "the build goes on at combat's end")
end)

-- red under: a stepper that goes on stepping while the addon is stood down, or never resumes
test("recipe idle: the stand-down stops the build and the stand-up resumes it", function()
    local NS, m, _, R, S, spy = enabled()
    world(S)
    frame(m, spy)
    frame(m, spy)
    assertEqual(spy.steps, 1)
    NS.Lifecycle:Hold(NS.HOLD_DISABLED)
    assertTrue(NS.IsStoodDown())
    assertFalse(NS.ItemSearch.RecipeStepper():IsRunning(), "canceled at the stand-down")
    frame(m, spy); frame(m, spy)
    assertEqual(spy.steps, 1, "no step while stood down")
    NS.Lifecycle:Release(NS.HOLD_DISABLED)
    assertTrue(NS.ItemSearch.RecipeStepper():IsRunning(), "armed again at the stand-up")
    runOut(m, R, spy)
    assertTrue(R.IndexReady(), "the build finished after the stand-up")
end)

-- red under: a build for a player who switched the tooltip and the window off, or none once switched on
test("recipe idle: with the tooltip and the window off nothing builds until one is switched on", function()
    local NS, m, _, R, S, spy = enabled()
    NS.db.profile.tooltip.enabled = false
    NS.db.profile.window.enabled = false
    world(S)
    frame(m, spy); frame(m, spy); frame(m, spy)
    assertEqual(S.IdleState(KEY), "done")
    assertEqual(spy.steps, 0, "nothing built for switched-off features")
    assertTrue(NS.ItemSearch.RecipeStepper() == nil)
    NS.db.profile.tooltip.enabled = true
    NS.ItemSearch.Refresh()
    runOut(m, R, spy)
    assertTrue(R.IndexReady(), "built once the tooltip is switched on")
end)
