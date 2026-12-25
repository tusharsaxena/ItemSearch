-- tests/test_announce.lua — the load-time indexing notice (core/AnnounceSetup.lua; LibKa0s-Stepper-1.0
-- minor 2's Announce, Ka0sAddonsCommonTasks docs/2026-12-23-LOAD_NOTICES/ item LN-AD-ItemSearch). The
-- owner, 2026-12-23: whatever indexing runs at load gets a start and an end line in chat, with the
-- time taken; one summary per addon, behind a per-addon setting that is on by default.
--
-- Search Master registers as an Announce host at the stand-up (OnEnable's included, before its idle
-- jobs are queued) with the shared jobs it takes part in: the ForeverDB load, an idle ForeverDB_Full
-- load, the creature indexes' build and rebuild, and the recipe index. The library's seams announce
-- them; its own ItemSearch-recipes idle job advances the library's one recipe job, so it adds no line
-- of its own. enabled() reads off while the setting is off, stood down, perf-held or in test mode, and
-- the stand-down unhosts it.
--
-- red under: no Announce:Host call, or one made after the idle job was queued; a shared list other
-- than the five; an enabled() that ignores the setting, the latch, the perf hold or test mode; no
-- `announceLoad` row or default; a stand-down that leaves the host registered; a recipe idle build
-- that prints a second line (an `announce` field on ItemSearch-recipes); a load that raises on a
-- Stepper copy with no Announce.
local T = _G.IS_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

local SHARED = "creatures,creaturesRebuild,foreverdb,foreverdbFull,recipes"

local function stepperOf(m) return m.LibStub("LibKa0s-Stepper-1.0", true) end
local function hostOf(m)
    local A = stepperOf(m).__announce
    return A and A.hosts and A.hosts.SearchMaster or nil
end

test("announce: OnEnable registers Search Master with the five shared load-time jobs", function()
    local NS, _, m = T.enableAddon()
    local h = hostOf(m)
    assertTrue(h ~= nil, "Search Master is an Announce host")
    local keys = {}
    for k in pairs(h.shared) do keys[#keys + 1] = k end
    table.sort(keys)
    assertEqual(table.concat(keys, ","), SHARED, "the shared jobs it takes part in")
    assertTrue(h.L == NS.L, "the library's words go through the addon's locale")
    assertEqual(type(h.label), "function", "a label for its jobs")
    assertEqual(h.label("foreverdb"), "ForeverDB")
    assertEqual(h.label("foreverdbFull"), "ForeverDB_Full")
    assertEqual(h.label("creatures"), "creatures")
    assertEqual(h.label("creaturesRebuild"), "creature rebuild")
    assertEqual(h.label("recipes"), "recipes")
    assertTrue(h.enabled(), "on by default while running")
end)

test("announce: the host is registered before the stand-up queues the recipe idle job", function()
    local NS, _, m = T.bootAddon()
    local S = stepperOf(m)
    local whenIdle, hostedFirst = S.WhenIdle, nil
    S.WhenIdle = function(key, fn)
        if key == "ItemSearch-recipes" and hostedFirst == nil then hostedFirst = hostOf(m) ~= nil end
        return whenIdle(key, fn)
    end
    NS.db.profile.skin.pickerSeen = true
    NS.addon:OnEnable()
    S.WhenIdle = whenIdle
    assertEqual(hostedFirst, true, "hosted when the idle job was queued")
end)

test("announce: the host prints through the addon's own chat printer", function()
    local NS, _, m = T.enableAddon()
    local got
    NS.Print = function(line) got = line end
    hostOf(m).print("Indexing done: recipes 0.42 s")
    assertEqual(got, "Indexing done: recipes 0.42 s")
end)

test("announce: the setting is a General > Master controls row, a bool defaulting on", function()
    local NS = T.enableAddon()
    assertEqual(NS.defaults.profile.announceLoad, true, "the default")
    local row = NS.SchemaRuntime.FindRow("announceLoad")
    assertTrue(row ~= nil, "a schema row")
    assertEqual(row.type, "bool")
    assertEqual(row.default, true)
    assertEqual(row.page, "general")
    assertEqual(row.label, "Announce load-time indexing in chat")
    assertTrue(type(row.tooltip) == "string" and row.tooltip:find("once", 1, true) ~= nil,
        "the tooltip says the shared work is announced once")
    assertEqual(NS.GetSetting("announceLoad"), true)
end)

test("announce: enabled() reads off while the setting is off", function()
    local NS, _, m = T.enableAddon()
    local h = hostOf(m)
    NS.SetByPath("announceLoad", false)
    assertFalse(h.enabled(), "off with the setting")
    NS.SetByPath("announceLoad", true)
    assertTrue(h.enabled(), "back on")
end)

test("announce: stood down reads off and unhosts; the stand-up hosts again", function()
    local NS, _, m = T.enableAddon()
    local h = hostOf(m)
    NS.SetByPath("enabled", false)
    assertTrue(NS.IsStoodDown(), "stood down")
    assertFalse(h.enabled(), "off while stood down")
    assertTrue(hostOf(m) == nil, "the stand-down unhosts it")
    NS.SetByPath("enabled", true)
    assertTrue(hostOf(m) ~= nil, "the stand-up hosts it again")
    assertTrue(hostOf(m).enabled(), "and it reads on")
end)

test("announce: perf-held reads off", function()
    local NS, _, m = T.enableAddon()
    local h = hostOf(m)
    NS.Lifecycle:Hold(NS.HOLD_PERF)
    assertFalse(h.enabled(), "off while the perf harness holds the addon")
    NS.Lifecycle:Release(NS.HOLD_PERF)
    assertTrue(hostOf(m).enabled(), "on after the release")
end)

test("announce: test mode reads off", function()
    local NS, _, m = T.enableAddon()
    local h = hostOf(m)
    NS.State.testMode = true
    assertFalse(h.enabled(), "off in test mode")
    NS.State.testMode = false
    assertTrue(h.enabled(), "on again")
end)

-- The idle recipe build from start to end, on the kit's timer queue (each __fireTimers is a frame and
-- runs every armed handle, the announcer's linger included) and the real clock (so the build takes
-- more than one frame, as in tests/test_recipe_idle.lua): the end line alone (Stepper 3: no start line),
-- and it names the library's recipe job, never Search Master's own stepper.
test("announce: the idle recipe build prints one end line and no start line", function()
    local NS, _, m = T.enableAddon{ mock = function(mm)
        mm.InCombatLockdown = function() return false end
        mm.debugprofilestop = function() return os.clock() * 1000 end   -- the real clock: a stepped build
    end }
    local lines = {}
    NS.Print = function(line) lines[#lines + 1] = line end
    local S, R = stepperOf(m), NS.Recipes
    local f = S.__idleFrame
    f:GetScript("OnEvent")(f, "PLAYER_ENTERING_WORLD")
    m.__now = m.__now or 0
    for _ = 1, 400 do
        m.__now = m.__now + 0.016
        m.__fireTimers()
        if R.IndexReady() and #lines >= 1 then break end
    end
    for _ = 1, 3 do m.__now = m.__now + 4; m.__fireTimers() end   -- the linger
    assertTrue(R.IndexReady(), "the index is built")
    local starts, dones = 0, 0
    for _, line in ipairs(lines) do
        if line:find("^Indexing: ") then starts = starts + 1 end
        if line:find("^Indexing done: ") then dones = dones + 1 end
        assertFalse(line:find("ItemSearch-recipes", 1, true) ~= nil, "no line names the host's own stepper")
    end
    assertEqual(starts, 0, "no start line: " .. table.concat(lines, " / "))
    assertEqual(dones, 1, "one end line: " .. table.concat(lines, " / "))
    assertTrue(lines[#lines]:find("recipes", 1, true) ~= nil, "the end line names the recipe index")
end)

test("announce: with the setting off the idle recipe build prints nothing", function()
    local NS, _, m = T.enableAddon{ mock = function(mm)
        mm.InCombatLockdown = function() return false end
    end }
    NS.SetByPath("announceLoad", false)
    local lines = {}
    NS.Print = function(line) lines[#lines + 1] = line end
    local S, R = stepperOf(m), NS.Recipes
    local f = S.__idleFrame
    f:GetScript("OnEvent")(f, "PLAYER_ENTERING_WORLD")
    m.__now = m.__now or 0
    for _ = 1, 400 do
        m.__now = m.__now + 0.016
        m.__fireTimers()
        if R.IndexReady() then break end
    end
    for _ = 1, 3 do m.__now = m.__now + 4; m.__fireTimers() end
    assertTrue(R.IndexReady(), "the index is built")
    assertEqual(#lines, 0, "no line: " .. table.concat(lines, " / "))
end)

test("announce: an older winning Stepper copy with no Announce is left alone", function()
    local NS, _, m = T.bootAddon()
    local S = stepperOf(m)
    S.Announce = nil
    NS.db.profile.skin.pickerSeen = true
    NS.addon:OnEnable()
    assertTrue(S.__announce == nil or next(S.__announce.hosts or {}) == nil, "nothing registered")
    NS.SetByPath("enabled", false)
    NS.SetByPath("enabled", true)
    assertTrue(true, "the stand-down and stand-up do not raise")
end)
