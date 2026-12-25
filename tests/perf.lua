-- tests/perf.lua — offline perf scenarios (performance-§9). OUTSIDE the green gate: timings are for
-- orientation within one run, never across machines. Run: KA0S_KIT_CLIENT=forever lua tests/perf.lua
--   [--out path.json] [--label text]

local Loader     = dofile("tests/_kit/loader.lua")
dofile("tests/client_pin.lua")(Loader)   -- Forever-only: every run is the Forever profile (clients-§9)
local buildMocks = dofile("tests/wow_mock.lua")
Loader.addonName = "SearchMaster"

local opts = { out = nil, label = "offline" }
do
    local i = 1
    while arg and arg[i] do
        if arg[i] == "--out" then opts.out = arg[i + 1]; i = i + 2
        elseif arg[i] == "--label" then opts.label = arg[i + 1] or opts.label; i = i + 2
        else
            io.stderr:write("usage: lua tests/perf.lua [--out path] [--label text]\n")
            os.exit(2)
        end
    end
end

-- The frame-budget checks first, on the fresh Lua state (a check's bytes depend on what the one state
-- ran before it): one `budget:` line each, through the kit's tests/_kit/perf_budget.lua; any check
-- over its budget or a ceiling fails the run below (tests/perf_budgets.lua, performance-§13).
local budgetsOver = dofile("tests/perf_budgets.lua")()
print("")

local mocks, NS = buildMocks(), {}
Loader.loadAll(Loader.libKa0sFiles(), NS, mocks)
Loader.loadAll(Loader.tocFiles("SearchMaster.toc"), NS, mocks)
NS.addon:OnInitialize()
NS.db.profile.skin.pickerSeen = true
NS.addon:OnEnable()
NS.Window.Show()

-- api/iter: calls of the client's global functions (and C_* namespace members) per iteration,
-- counted by wrapping each one the mocks publish. Frame methods are not counted.
local apiCalls = 0
local function counted(fn) return function(...) apiCalls = apiCalls + 1 return fn(...) end end
for k, v in pairs(mocks) do
    if type(k) == "string" and k:sub(1, 2) ~= "__" and k ~= "LibStub" then
        if type(v) == "function" then
            mocks[k] = counted(v)
        elseif type(v) == "table" and k:sub(1, 2) == "C_" then
            for m, f in pairs(v) do if type(f) == "function" then v[m] = counted(f) end end
        end
    end
end

local function measure(name, iters, fn)
    collectgarbage("collect")
    local kb0, t0 = collectgarbage("count"), os.clock()
    apiCalls = 0
    for _ = 1, iters do fn() end
    local ms = (os.clock() - t0) * 1000 / iters
    local bytes = math.max(0, (collectgarbage("count") - kb0) * 1024 / iters)
    return { name = name, iters = iters, ms = ms, api = apiCalls / iters, bytes = bytes }
end

-- The bytes one call of `fn` allocates, gross, with the collector stopped (IS13-8): a comparison
-- between two scenarios that the collector's pace cannot move. `measure`'s bytes are the net growth
-- over its iterations, which follows the collector's steps and the heap's size as much as the code.
local function grossOf(fn)
    collectgarbage("collect")
    collectgarbage("stop")
    local kb0 = collectgarbage("count")
    fn()
    local bytes = (collectgarbage("count") - kb0) * 1024
    collectgarbage("restart")
    return bytes
end

local rows = {
    -- The window's repaint with capture off: the gated bracket must cost one boolean test.
    measure("windowRenderOff", 1000, function() NS.Perf.on = false; NS.Window.Render() end),
    -- The same pass with capture on: the bracket's clock reads and note.
    measure("windowRenderOn", 1000, function() NS.Perf.on = true; NS.Window.Render() end),
    -- A settings read through the seam, the shape every per-pass read takes.
    measure("settingsRead", 10000, function() return NS.GetSetting("scale") end),
}

NS.Perf.on = false

-- ---------------------------------------------------------------------------------------------
-- The tooltip block (modules/ItemSearchTip.lua): one item hover over the kit's ForeverDB fake once
-- its first ask has loaded it, on a fresh instance of its own (tests/loader.lua), on the suites'
-- tooltip double (tests/mock_tooltip_data.lua, with CreateFont for the block's line fonts). Each
-- iteration is one client fill (tdp.show: the clear, the item's line, then every Item post call),
-- so the measured hover reaches the paint path a real tooltip does: the line sizes, the rule, the
-- badge and the columns (review F-005). COLD reads the database again (the item's static facts
-- emptied first); WARM is the hover the cache serves (the live reads, the options and the lines);
-- FILL ONLY is the same fill with the block switched off (tooltip.enabled = false), the double's
-- own cost. The block's share is WARM minus FILL ONLY, read within one run (performance-§9).
-- ---------------------------------------------------------------------------------------------
do
    local FDB = dofile("tests/_kit/mock_foreverdb.lua")
    local TDP = dofile("tests/mock_tooltip_data.lua")
    local loadAddon = dofile("tests/loader.lua")(".", dofile("tests/wow_mock_search.lua"))
    local tdp
    local NS3, _, m3 = loadAddon{ mock = function(mm)
        FDB.install(mm, { preset = "present" })
        tdp = TDP.install(mm, { fonts = true })
    end }
    NS3.addon:OnInitialize()
    NS3.db.profile.skin.pickerSeen = true
    NS3.addon:OnEnable()
    m3.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    NS3.ForeverDB.Available()   -- ForeverDB loaded (the scheduler loads it; a lookup loads in the harness)
    local ISM = NS3.ItemSearch
    local tip, id = tdp.tooltip("GameTooltip"), FDB.IDS.blade
    local function hover() tdp.show(tip, id) end
    hover()
    if ISM.State() == "loaded" and #tdp.texts(tip) > 1 then
        rows[#rows + 1] = measure("itemSearchTipCold", 1000, function() ISM.Invalidate(); hover() end)
        rows[#rows + 1] = measure("itemSearchTipWarm", 1000, hover)
        NS3.SchemaRuntime.Set("tooltip.enabled", false)
        hover()
        if #tdp.texts(tip) ~= 1 then
            io.stderr:write("perf: the block switched off still wrote lines: no fill-only scenario\n")
            os.exit(1)
        end
        rows[#rows + 1] = measure("tooltipFillOnly", 1000, hover)
        NS3.SchemaRuntime.Set("tooltip.enabled", true)
    else
        io.stderr:write("perf: ForeverDB's fake did not load, or the block was not written: no tooltip scenario\n")
        os.exit(1)
    end
end

-- ---------------------------------------------------------------------------------------------
-- NPC Search (ItemSearch#10, spec §7): the creature lookups' index builds and the creature block on a
-- unit hover, on a fresh instance over the kit's ForeverDB fake and the suites' tooltip double (its
-- Unit fill: the clear, the unit's line, then every Unit post call). INDEX BUILD forgets the library's
-- creature indexes (its test seam, __resetCreatures) and builds all six again in one go through
-- PrepareIndexes (drops and skins packed one number a pair since NS-FIX-2); INDEX STEP builds them the
-- way the session does (NS-FIX-3), one PrepareIndexesStep of C.ITEM_SEARCH.INDEX_STEP.BUDGET ms after
-- another on a real clock until the library answers done, and checks that no single step ran far past
-- the budget. Both are the cost a session pays once, out of combat, never in a hover: the fake's
-- tables are small, so read them as the shape of the cost, and the real-data measurement for its size
-- (docs/performance.md). COLD empties
-- the creature cache first (the indexes stay built, as after a recipe learned): the static facts and
-- the lines. WARM is the hover the lines cache serves. FILL ONLY is the same fill with the creature
-- block off (creatures.enabled = false). The block's share is WARM minus FILL ONLY, within one run.
-- ---------------------------------------------------------------------------------------------
do
    local FDB = dofile("tests/_kit/mock_foreverdb.lua")
    local TDP = dofile("tests/mock_tooltip_data.lua")
    local loadAddon = dofile("tests/loader.lua")(".", dofile("tests/wow_mock_search.lua"))
    local tdp
    local NS5, _, m5 = loadAddon{ mock = function(mm)
        FDB.install(mm, { preset = "present" })
        tdp = TDP.install(mm, { fonts = true })
        mm.GetCoinTextureString = function(copper) return tostring(copper) end
    end }
    NS5.addon:OnInitialize()
    NS5.db.profile.skin.pickerSeen = true
    NS5.addon:OnEnable()
    m5.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    NS5.ForeverDB.Available()   -- ForeverDB loaded (the scheduler loads it; a lookup loads in the harness)
    local NPC, reader = NS5.NPCSearch, NS5.ForeverDB
    if NS5.ItemSearch.State() ~= "loaded" or type(reader.__resetCreatures) ~= "function" or not NPC.Prepare() then
        io.stderr:write("perf: ForeverDB's fake did not load, or the creature indexes did not build: no creature scenario\n")
        os.exit(1)
    end
    rows[#rows + 1] = measure("npcIndexBuild", 200, function()
        reader.__resetCreatures()
        reader.PrepareIndexes()
    end)
    local budget = NS5.Constants.ITEM_SEARCH.INDEX_STEP.BUDGET
    local profile = m5.debugprofilestop
    m5.debugprofilestop = function() return os.clock() * 1000 end
    local steps, largest = 0, 0
    rows[#rows + 1] = measure("npcIndexStep", 200, function()
        reader.__resetCreatures()
        reader.PrepareIndexesStep(0)   -- opted in again (the seam forgets it)
        local done = false
        while not done do
            local t0 = os.clock()
            done = reader.PrepareIndexesStep(budget)
            local ms = (os.clock() - t0) * 1000
            steps = steps + 1
            if ms > largest then largest = ms end
        end
    end)
    m5.debugprofilestop = profile
    print(("npcIndexStep: %.1f steps a build, largest step %.3f ms (budget %d ms)"):format(steps / 200, largest, budget))
    if largest > 2 * budget then
        io.stderr:write(("perf: a creature index step ran %.3f ms, past twice its %d ms budget\n"):format(largest, budget))
        os.exit(1)
    end
    local tip = tdp.tooltip("GameTooltip")
    local guid = ("Creature-0-1234-0-12-%d-0000ABCDEF"):format(FDB.IDS.stalker)
    local function hover() tdp.showUnit(tip, guid) end
    hover()
    if #tdp.texts(tip) <= 1 then
        io.stderr:write("perf: the creature block was not written: no creature hover scenario\n")
        os.exit(1)
    end
    NPC.Invalidate(); hover()
    if #tdp.texts(tip) <= 1 then
        io.stderr:write("perf: a cold creature hover wrote no block: no cold scenario\n")
        os.exit(1)
    end
    rows[#rows + 1] = measure("npcTipCold", 1000, function() NPC.Invalidate(); hover() end)
    rows[#rows + 1] = measure("npcTipWarm", 1000, hover)
    NS5.SchemaRuntime.Set("creatures.enabled", false)
    hover()
    if #tdp.texts(tip) ~= 1 then
        io.stderr:write("perf: the creature block switched off still wrote lines: no fill-only scenario\n")
        os.exit(1)
    end
    rows[#rows + 1] = measure("npcTipFillOnly", 1000, hover)
end

-- ---------------------------------------------------------------------------------------------
-- The window's show over a creature with hundreds of drops (NS-FIX-8, NS-FIX-9: the owner's 11.7 s
-- freeze on Ctrl-Alt-S over a creature with 540, then 462 ms painting 577 rows and some 19 ms a badge
-- a frame for seconds): a fresh instance over the kit fake plus an invented creature dropping 620
-- invented items, the creature indexes built, the Drops table's scroll frame laid out SEEN pixels
-- tall. SHOW MANY is one ShowCreature with the badge memo and the item caches emptied first
-- (IS.Invalidate: the verdict's generation moves). The run fails if a show works out more than
-- C.ITEM_SEARCH.BADGE_STEP.FIRST badges in its frame, or paints more than the rows in view and the
-- buffer (THE VIRTUAL ROWS). Then, on a real clock, the badge pass for the rows in view and the
-- Badge sort's fill: each prints its frames, its badges and its largest frame and the fill its time
-- a frame; the run fails if the fill's average passes its SLICE (NS-FIX-13) or a pass leaves a badge out.
-- ---------------------------------------------------------------------------------------------
do
    local FDB = dofile("tests/_kit/mock_foreverdb.lua")
    local loadAddon = dofile("tests/loader.lua")(".", dofile("tests/wow_mock_search.lua"))
    local HOARDER, FIRST_ITEM, DROPS, SEEN = 990950, 9800001, 620, 400
    local flood = { reads = 0, unloaded = 0 }
    local D = FDB.fixture()
    D.npc[HOARDER] = { "Fixture Hoarder", nil, 30, 31, 0 }
    for i = 1, DROPS do
        D.item[FIRST_ITEM + i - 1] = { ("Invented Trinket %d"):format(i), 2, 0, 30, 15, 2, 0, 9990001 }
        D.drop[FIRST_ITEM + i - 1] = { HOARDER, 9000 - i }
    end
    local NS6, _, m6 = loadAddon{ mock = function(mm)
        FDB.install(mm, { preset = "present", data = D })
        mm.GetCoinTextureString = function(copper) return tostring(copper) end
        -- every drop in the client's item cache: a badge is never worked out for one the client has
        -- not loaded (NS-FIX-10), so an uncached drop would cost nothing here
        for i = 1, DROPS do
            mm.addItem("item:" .. (FIRST_ITEM + i - 1), { name = ("Invented Trinket %d"):format(i), quality = 2,
                ilvl = 30, classID = 15, subClassID = 0 })
        end
        local info = mm.C_Item.GetItemInfo
        mm.C_Item.GetItemInfo = function(x)
            if type(x) == "number" then x = "item:" .. x end
            flood.reads = flood.reads + 1
            local d = mm.items[x]
            if d and (d.loadsNeeded or 0) > 0 then flood.unloaded = flood.unloaded + 1 end
            return info(x)
        end
        -- the client says what it has loaded without loading it (FU-IS-FLOOD; Retail and Ketho's
        -- forever set have it), so the creature facts read the cached drops' info as before
        mm.C_Item.IsItemDataCachedByID = function(id)
            local d = mm.items["item:" .. tostring(id)]
            return d ~= nil and (d.loadsNeeded or 0) == 0
        end
    end }
    NS6.addon:OnInitialize()
    NS6.db.profile.skin.pickerSeen = true
    NS6.addon:OnEnable()
    m6.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    NS6.ForeverDB.Available()   -- ForeverDB loaded (the scheduler loads it; a lookup loads in the harness)
    if NS6.ItemSearch.State() ~= "loaded" or not NS6.NPCSearch.Prepare() then
        io.stderr:write("perf: ForeverDB's fake did not load: no many-drops window scenario\n")
        os.exit(1)
    end
    m6.__fireTimers()
    local W, IVD, K = NS6.ItemSearchWindow, NS6.ItemSearchVerdict, NS6.Constants.ITEM_SEARCH.BADGE_STEP
    local NP, NB, ISG = NS6.NPCSearchPane, NS6.NPCSearchBadges, NS6.ItemSearchGrid
    W.ShowCreature(HOARDER)
    local grid = NP.frame.grid
    rawset(grid.scroll, "GetHeight", function() return SEEN end)
    W.Close(); m6.__fireTimers()
    local h = NS6.Rows.Metrics().height
    local inView = math.ceil(SEEN / h) + 1 + 2 * ISG.BUFFER
    local vFor, verdicts = IVD.For, 0
    IVD.For = function(...) verdicts = verdicts + 1; return vFor(...) end
    local most, painted = 0, 0
    rows[#rows + 1] = measure("npcWindowShowMany", 50, function()
        NS6.ItemSearch.Invalidate()
        verdicts = 0
        W.ShowCreature(HOARDER)
        most, painted = math.max(most, verdicts), math.max(painted, grid.painted or 0)
        W.Close()
        m6.__fireTimers()
    end)
    if most > K.FIRST then
        io.stderr:write(("perf: a many-drops window show worked out %d badges in its frame, past %d\n"):format(most, K.FIRST))
        os.exit(1)
    end
    print(("npcWindowShowMany: %d of %d rows painted (in view and buffer %d)"):format(painted, DROPS, inView))
    if painted > inView then
        io.stderr:write(("perf: a many-drops window show painted %d rows, past the %d in view and the buffer\n"):format(painted, inView))
        os.exit(1)
    end
    -- FU-IS-FLOOD (2026-12-23, proven in game: a creature's ~750 drops each read by GetItemInfo fired
    -- ~750 GET_ITEM_INFO_RECEIVED in one frame on WoW Forever, a 300 to 400 ms hitch in other addons'
    -- handlers): with every drop unloaded, the cold facts read the client's item info for none of them
    for _, d in pairs(m6.items) do d.loadsNeeded = 1 end
    NS6.NPCSearch.Invalidate()
    flood.reads, flood.unloaded = 0, 0
    NS6.NPCSearch.Static(HOARDER)
    print(("npcFactsFlood: %d GetItemInfo over %d unloaded drops (%d on an unloaded item)"):format(flood.reads, DROPS,
        flood.unloaded))
    for _, d in pairs(m6.items) do d.loadsNeeded = nil end
    NS6.NPCSearch.Invalidate()
    if flood.unloaded > 0 then
        io.stderr:write(("perf: a creature's cold facts read %d unloaded drops (each a client load on Forever)\n"):format(
            flood.unloaded))
        os.exit(1)
    end
    m6.debugprofilestop = function() return os.clock() * 1000 end
    local function runOut()
        local frames, total, largest = 0, 0, 0
        while NB.State().armed and frames < 20000 do
            frames = frames + 1
            m6.__now = (m6.__now or 0) + 0.016   -- a frame's GetTime: a load's frame is over
            local t0 = os.clock()
            m6.__fireTimers()
            local ms = (os.clock() - t0) * 1000
            total, largest = total + ms, math.max(largest, ms)
        end
        return frames, total, largest
    end
    NS6.ItemSearch.Invalidate()
    W.ShowCreature(HOARDER)
    verdicts = 0
    local frames, total, largest = runOut()
    print(("npcBadgesInView: %d badges in %d frames, %.1f ms in all, largest frame %.3f ms (rate %d ms)"):format(
        verdicts, frames, total, largest, K.VIEW.RATE))
    local viewed = verdicts
    NP.SortBy("npcDrops", "badge")
    verdicts = 0
    frames, total, largest = runOut()
    local avg = total / math.max(1, frames)
    print(("npcBadgeFill: %d badges in %d frames, %.1f ms in all, %.3f ms a frame, largest frame %.3f ms (share %.2f, slice %d ms)"):format(
        verdicts, frames, total, avg, largest, K.FILL.SHARE, K.FILL.SLICE))
    if NB.State().left ~= 0 or viewed + verdicts + K.FIRST < DROPS or avg > K.FILL.SLICE
        or largest > 2 * K.FILL.SLICE then
        io.stderr:write("perf: the badge pass left badges out, or the fill ran past its slice (on average, or one frame past twice it)\n")
        os.exit(1)
    end
end

-- ---------------------------------------------------------------------------------------------
-- A creature with a long world-drop tail (ItemSearch#13: Chillwind Chimaera's 505 drops, about a dozen
-- its own): a fresh instance over the kit fake plus an invented creature with OWN drops of its own (at
-- 0.5% to 90%) and TAIL world drops (no chance), every item in the client's cache, the indexes built, the
-- table SEEN pixels tall. WORLD HIDDEN is one ShowCreature with the caches emptied first (as SHOW MANY),
-- the World drops filter at its default (off); WORLD SHOWN the same with it on. The run fails if the
-- hidden show builds a Drops row past the creature's own, if a reopen (the facts kept) with them
-- hidden allocates more than a quarter of one with them shown, or if a fresh show (the caches emptied)
-- with them hidden allocates more than half of one with them shown, all gross with the collector
-- stopped (grossOf; IS13-8: the net growth the table measures moved with the collector's pace, not the
-- code, once the show built one tab): the show's cost follows the rows shown, not the drops ForeverDB
-- lists. The fresh-show pair (IS13-R2) guards the hidden show itself, which otherwise had only its
-- absolute ceiling (about 6% over the figure); its bound is half, not a quarter, because a fresh show
-- reads every drop's static facts either way (1,823,592 against 4,272,955 bytes gross: 0.43).
-- ---------------------------------------------------------------------------------------------
do
    local FDB = dofile("tests/_kit/mock_foreverdb.lua")
    local loadAddon = dofile("tests/loader.lua")(".", dofile("tests/wow_mock_search.lua"))
    local TAILER, FIRST_ITEM, OWN, TAIL, SEEN = 990960, 9810001, 12, 600, 400
    local D = FDB.fixture()
    D.npc[TAILER] = { "Fixture Tailer", nil, 55, 56, 0 }
    for i = 1, OWN + TAIL do
        local id = FIRST_ITEM + i - 1
        D.item[id] = { ("Invented Tail Trinket %d"):format(i), 2, 0, 55, 15, 2, 0, 9990001 }
        D.drop[id] = { TAILER, i <= OWN and 9000 - 700 * i or 0 }
    end
    local NS7, _, m7 = loadAddon{ mock = function(mm)
        FDB.install(mm, { preset = "present", data = D })
        mm.GetCoinTextureString = function(copper) return tostring(copper) end
        for i = 1, OWN + TAIL do
            mm.addItem("item:" .. (FIRST_ITEM + i - 1), { name = ("Invented Tail Trinket %d"):format(i), quality = 2,
                ilvl = 55, classID = 15, subClassID = 0 })
        end
        local info = mm.C_Item.GetItemInfo
        mm.C_Item.GetItemInfo = function(x)
            if type(x) == "number" then x = "item:" .. x end
            return info(x)
        end
        mm.C_Item.IsItemDataCachedByID = function(id)   -- as the many-drops show's (FU-IS-FLOOD)
            local d = mm.items["item:" .. tostring(id)]
            return d ~= nil and (d.loadsNeeded or 0) == 0
        end
    end }
    NS7.addon:OnInitialize()
    NS7.db.profile.skin.pickerSeen = true
    NS7.addon:OnEnable()
    m7.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    NS7.ForeverDB.Available()   -- ForeverDB loaded (the scheduler loads it; a lookup loads in the harness)
    if NS7.ItemSearch.State() ~= "loaded" or not NS7.NPCSearch.Prepare() then
        io.stderr:write("perf: ForeverDB's fake did not load: no world-drop window scenario\n")
        os.exit(1)
    end
    m7.__fireTimers()
    local W, NP = NS7.ItemSearchWindow, NS7.NPCSearchPane
    W.ShowCreature(TAILER)
    rawset(NP.frame.grid.scroll, "GetHeight", function() return SEEN end)
    W.Close(); m7.__fireTimers()
    local built = 0
    local function show()
        NS7.ItemSearch.Invalidate()
        W.ShowCreature(TAILER)
        built = math.max(built, NP.frame.tabs.npcDrops._count or 0)
        W.Close()
        m7.__fireTimers()
    end
    local function reopen()
        W.ShowCreature(TAILER)
        W.Close()
        m7.__fireTimers()
    end
    local hidden = measure("npcWindowShowWorld", 50, show)
    rows[#rows + 1] = hidden
    local hiddenBuilt = built
    local hiddenFresh = grossOf(show)
    reopen()
    local hiddenGross = grossOf(reopen)
    NP.SetFilter("npcDrops", "world", true)
    built = 0
    local shown = measure("npcWindowShowWorldAll", 50, show)
    rows[#rows + 1] = shown
    local shownFresh = grossOf(show)
    reopen()
    local shownGross = grossOf(reopen)
    NP.ResetView("npcDrops")
    print(("npcWindowShowWorld: %d of %d drops built (%d with the world drops shown); %.0f against %.0f bytes a show; gross, a fresh show %.0f against %.0f, a reopen %.0f against %.0f"):format(
        hiddenBuilt, OWN + TAIL, built, hidden.bytes, shown.bytes, hiddenFresh, shownFresh, hiddenGross, shownGross))
    if hiddenBuilt > OWN or built ~= OWN + TAIL or hiddenGross > shownGross / 4 or hiddenFresh > shownFresh / 2 then
        io.stderr:write("perf: a world-drop tail built hidden rows, the hidden reopen cost more than a quarter of the shown one, or the hidden fresh show more than half\n")
        os.exit(1)
    end
end

-- ---------------------------------------------------------------------------------------------
-- A creature with a long Related list (IS13-8: Winterspring's creatures list 1,540 to 2,209 Related rows
-- through a quest-item gem such as Star Ruby, which the window built on every show): a fresh instance
-- over the kit fake plus two invented creatures with the same three drops, one a quest item; MANY's
-- quest item drops from MANY_OTHERS other creatures, FEW's from FEW_OTHERS. RELATED MANY and RELATED FEW
-- are one reopen each on the Drops tab (the related groups kept, as a reopen keeps them). The run fails
-- if a show builds a Related row, if the Related tab's label does not count every one of them, or if
-- MANY's reopen allocates more than a quarter over FEW's, gross with the collector stopped (grossOf):
-- the show's cost does not follow the Related list. Selecting Related after a show is printed.
-- ---------------------------------------------------------------------------------------------
do
    local FDB = dofile("tests/_kit/mock_foreverdb.lua")
    local loadAddon = dofile("tests/loader.lua")(".", dofile("tests/wow_mock_search.lua"))
    local MANY, FEW, QUEST_MANY, QUEST_FEW, FIRST_ITEM, FIRST_OTHER = 990990, 990991, 990992, 990993, 9830001, 991000
    local MANY_OTHERS, FEW_OTHERS, SEEN = 1500, 15, 400
    local D = FDB.fixture()
    D.npc[MANY] = { "Fixture Gem Hoarder", nil, 55, 56, 0 }
    D.npc[FEW] = { "Fixture Gem Keeper", nil, 55, 56, 0 }
    -- each creature: two drops of its own and its quest item (FIRST_ITEM + 2 for MANY, + 3 for FEW)
    for i = 0, 3 do D.item[FIRST_ITEM + i] = { ("Invented Gem Bit %d"):format(i), 2, 0, 55, 15, 0, 0, 9990001 } end
    D.drop[FIRST_ITEM] = { MANY, 5000, FEW, 5000 }
    D.drop[FIRST_ITEM + 1] = { MANY, 3000, FEW, 3000 }
    D.quest[QUEST_MANY] = { "Invented Gem Errand", 55, 50 }
    D.quest[QUEST_FEW] = { "Invented Gem Chore", 55, 50 }
    D.qx[QUEST_MANY] = { nil, nil, nil, nil, nil, nil, nil, nil, nil, { FIRST_ITEM + 2 } }
    D.qx[QUEST_FEW] = { nil, nil, nil, nil, nil, nil, nil, nil, nil, { FIRST_ITEM + 3 } }
    local many, few = { MANY, 5 }, { FEW, 5 }
    for i = 1, MANY_OTHERS do
        local id = FIRST_OTHER + i - 1
        D.npc[id] = { ("Fixture Gem Carrier %d"):format(i), nil, 50, 58, 0 }
        many[#many + 1], many[#many + 2] = id, 1 + i % 50
        if i <= FEW_OTHERS then few[#few + 1], few[#few + 2] = id, 1 + i % 50 end
    end
    D.drop[FIRST_ITEM + 2], D.drop[FIRST_ITEM + 3] = many, few
    local NS8, _, m8 = loadAddon{ mock = function(mm)
        FDB.install(mm, { preset = "present", data = D })
        mm.GetCoinTextureString = function(copper) return tostring(copper) end
        for i = 0, 3 do
            mm.addItem("item:" .. (FIRST_ITEM + i), { name = ("Invented Gem Bit %d"):format(i), quality = 2,
                ilvl = 55, classID = 15, subClassID = 0 })
        end
        local info = mm.C_Item.GetItemInfo
        mm.C_Item.GetItemInfo = function(x)
            if type(x) == "number" then x = "item:" .. x end
            return info(x)
        end
    end }
    NS8.addon:OnInitialize()
    NS8.db.profile.skin.pickerSeen = true
    NS8.addon:OnEnable()
    m8.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    NS8.ForeverDB.Available()   -- ForeverDB loaded (the scheduler loads it; a lookup loads in the harness)
    if NS8.ItemSearch.State() ~= "loaded" or not NS8.NPCSearch.Prepare() then
        io.stderr:write("perf: ForeverDB's fake did not load: no Related window scenario\n")
        os.exit(1)
    end
    m8.__fireTimers()
    local W, NP, NC = NS8.ItemSearchWindow, NS8.NPCSearchPane, NS8.NPCSearchCells
    local relatedBuilt, tab = 0, NC.CreatureTab
    if tab then
        NC.CreatureTab = function(key, ...)
            local out = tab(key, ...)
            if key == "npcRelated" then relatedBuilt = relatedBuilt + #out end
            return out
        end
    end
    for _, id in ipairs({ MANY, FEW }) do W.ShowCreature(id); W.Close(); m8.__fireTimers() end
    W.ShowCreature(MANY)
    rawset(NP.frame.grid.scroll, "GetHeight", function() return SEEN end)
    local label = NP.frame.tabs.npcRelated.label:GetText()
    W.Close(); m8.__fireTimers()
    local function reopen(id)
        return function()
            W.ShowCreature(id)
            W.Close()
            m8.__fireTimers()
        end
    end
    relatedBuilt = 0
    local big = measure("npcWindowShowRelated", 50, reopen(MANY))
    local small = measure("npcWindowShowRelatedFew", 50, reopen(FEW))
    rows[#rows + 1], rows[#rows + 2] = big, small
    local bigGross, smallGross = grossOf(reopen(MANY)), grossOf(reopen(FEW))
    local builtOnShow = relatedBuilt
    W.ShowCreature(MANY)
    collectgarbage("collect")
    local t0, kb0 = os.clock(), collectgarbage("count")
    NP.SelectTab("npcRelated")
    local selMs, selBytes = (os.clock() - t0) * 1000, (collectgarbage("count") - kb0) * 1024
    NP.SelectTab("npcDrops")
    W.Close(); m8.__fireTimers()
    print(("npcWindowShowRelated: %s; %d Related rows built by %d shows; %.0f against %.0f bytes a show, %.0f against %.0f gross; selecting Related %.1f ms, %.0f bytes"):format(
        tostring(label), builtOnShow, 102, big.bytes, small.bytes, bigGross, smallGross, selMs, selBytes))
    if builtOnShow > 0 or label ~= ("Related %d"):format(MANY_OTHERS) or bigGross > smallGross * 1.25 then
        io.stderr:write("perf: a show built Related rows, the Related label miscounted, or a long Related list made the show dearer\n")
        os.exit(1)
    end
end

-- ---------------------------------------------------------------------------------------------
-- The first hover's ask (clients-§11, audit IS-01): an item hover before ForeverDB has loaded, on a
-- fresh instance. The first post call asks for the load, deferred to the next frame (IS.Ask); the
-- clock never moves here, so every measured hover finds the ask pending and writes no block: the
-- cost a hover pays while the load waits. The load itself (the data addon's own cost) is not
-- measured offline; docs/performance.md records it.
-- ---------------------------------------------------------------------------------------------
do
    local FDB = dofile("tests/_kit/mock_foreverdb.lua")
    local loadAddon = dofile("tests/loader.lua")(".", dofile("tests/wow_mock_search.lua"))
    local fake
    local NS4, _, m4 = loadAddon{ mock = function(mm) fake = FDB.install(mm, { preset = "present" }) end }
    NS4.addon:OnInitialize()
    NS4.db.profile.skin.pickerSeen = true
    NS4.addon:OnEnable()
    m4.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    local tip = { lines = 0 }
    function tip.AddLine(self) self.lines = self.lines + 1 end
    function tip.AddDoubleLine(self) self.lines = self.lines + 1 end
    function tip.GetName() return "GameTooltip" end
    function tip.IsShown() return false end
    function tip.HookScript(self, script, fn) self[script] = fn end
    local IST, ISM = NS4.ItemSearchTip, NS4.ItemSearch
    local data = { id = FDB.IDS.blade }
    IST.OnTooltip(tip, data)
    if ISM.State() == "loading" and (ISM.LoadPending()) and fake.loads == 0 then
        rows[#rows + 1] = measure("itemSearchTipAsk", 1000, function() IST.OnTooltip(tip, data) end)
    else
        io.stderr:write("perf: the first hover did not leave its ask pending: no ask scenario\n")
        os.exit(1)
    end
end

-- ---------------------------------------------------------------------------------------------
-- Byte ceilings (IS-SD-6, 2026-12-10). Bytes an iteration are deterministic here (performance-§9),
-- so each hover scenario carries one, set as the figure measured at the fix plus 24 bytes: 24 < 64,
-- so the smallest table anyone adds to the path still trips it. A breach prints the table, writes
-- the JSON, then fails the run (exit 1). Raise a ceiling only with its reason in docs/performance.md.
--   itemSearchTipCold  22996 = 22971.7 + 24 (LibKa0s-ForeverDB-1.0 minor 6's ItemSources included:
--                      its vendorInfo and origin tables are the +672 since v1.129.0, the library's)
--   itemSearchTipWarm   7284 =  7259.3 + 24
--   itemSearchTipAsk      24 =     0.6 + 24 (the state reads the adapter's Status() once a session)
-- Raised by IS-9 (IS-REV, 2026-12-14; reason in docs/performance.md): the blade's Reward from line,
-- once in the off-by-default Also section, is now a Quests line drawn by default, so every hover
-- ranks it and copies it live (its state, for Hide completed quests):
--   itemSearchTipCold  25612 = 25587.9 + 24
--   itemSearchTipWarm   8548 =  8523.3 + 24
-- Raised by NPC Search (NS-IS-06, 2026-12-18; reason in docs/performance.md): LibKa0s v1.136.0's
-- ForeverDB shell (+264) and IS.Invalidate emptying NPC Search's three caches (+192) on every cold
-- iteration:
--   itemSearchTipCold  26068 = 26044.2 + 24
-- The creature block's hover scenarios (NS-IS-06):
--   npcTipCold         12350 = 12325.2 + 24
--   npcTipWarm          6873 =  6848.7 + 24
-- Moved by the stepped index build (NS-FIX-3, 2026-12-18; reason in docs/performance.md): COLD's
-- hover draws its block again (since NS-REV 18af11f it measured a hover that drew none, 737.5), and
-- the two index builds gain ceilings over the packed drops and skins:
--   npcTipCold          9147 =  9122.9 + 24 (the largest of four runs; 9116.3 to 9122.9)
--   npcIndexBuild      12425 = 12400.5 + 24
--   npcIndexStep       31321 = 31296.5 + 24 (the coroutine each index build runs in)
-- Raised by a quest's source item (NS-FIX-6, 2026-12-18; reason in docs/performance.md): the cold
-- hover asks QuestsSourcingItem too (two fresh tables in the library's empty answer, +128), and the
-- re-vendor's prequest reader moved the creature hover:
--   itemSearchTipCold  26196 = 26172.2 + 24
--   npcTipCold          9254 =  9230.3 + 24 (the largest of six runs; 9215.8 to 9230.3)
-- Moved by the window's badge stepper and the badge memo (NS-FIX-8, 2026-12-19; reason in
-- docs/performance.md): COLD's creature hover reads its three badges from the memo (kept across the
-- creature cache's emptying, the verdict's generation unchanged) instead of IS.Get's live facts and
-- IVD.For each time, so its ceiling comes down; the many-drops window show gains one. Its bytes are
-- not exact to the byte at 4.4 MB an iteration (two levels, 4.40 and 4.50 MB, over six runs), so its
-- ceiling is the larger plus some 2%:
--   npcTipCold          4857 =  4833.4 + 24
--   npcWindowShowMany 4600000 (4500300.2 the largest of six runs)
-- Lowered by NS-FIX-9 (2026-12-19; reason in docs/performance.md): the many-drops show paints the rows
-- in view and the buffer, not all 620 (543584.6 over four runs, against 4500175.8 before; its ceiling
-- the figure plus some 2%), and npcTipCold's NPC.Invalidate no longer arms the creature indexes'
-- stepper (a next-frame handle) once they are built for the tables read now:
--   npcTipCold          4597 =  4572.5 + 24 (the largest of four runs; 4571.6 to 4572.5)
--   npcWindowShowMany 555000
-- Raised by NS-FIX-10 (2026-12-19; reason in docs/performance.md): a drop the client has not loaded
-- gets no badge and is kept in no memo. COLD's two fixture drops are not in the client's cache, so its
-- hover asks for their badges afresh each time; with the collector stopped it allocates less than
-- before (34,867 bytes a hover against 38,779), but the net growth this table measures follows the
-- collector's steps and reads more. The many-drops show now caches its 620 items in the client (an
-- uncached drop would cost nothing), so its badges are real ones: 1062545.7 over the same figure with
-- the cached rule switched off, so the rise is the scenario's, not the rule's; its ceiling the figure
-- plus some 2%:
--   npcTipCold          8960 =  8935.7 + 24 (the largest of four runs; 8935.2 to 8935.7)
--   npcWindowShowMany 1085000
-- Raised by NS-DBG-2 (2026-12-19; reason in docs/performance.md): core/DebugTiming.lua's paint parts
-- run nothing on a hover (debug logging off), and with the collector stopped COLD allocates 34,209.2
-- bytes a hover before and after; the larger module moves the collector's steps, and so the net growth:
--   npcTipCold          9008 =  8983.5 + 24 (the largest of five runs; 8962.8 to 8983.5)
-- Added by ItemSearch#13 (2026-12-19; reason in docs/performance.md): a creature with 12 drops of its own
-- and a tail of 600 world drops, the tail hidden, measured 220,726.3 to 220,937.5 bytes a show over five
-- runs against 1,350,908.6 to 1,351,443.7 with the tail shown (npcWindowShowWorldAll, no ceiling: the
-- run's own check holds the hidden show under a quarter of it); its ceiling the largest plus some 2%:
--   npcWindowShowWorld 225000
-- Moved by IS13-8 (2026-12-19; reason in docs/performance.md): a show builds the shown tab's rows alone.
-- The many-drops show allocates less gross (4,325,291 bytes a show with the collector stopped, against
-- 4,366,235 before), but its net growth, which follows the collector's pace over a smaller live heap,
-- rose from 1,029,691.4 to 1,125,665.4 (the same over four runs); its ceiling the figure plus some 2%.
-- The long Related list's reopen gains one, 70,727.2 over four runs plus some 2% (before IS13-8 the same
-- reopen built 1,500 Related rows: 927,611.4 net, 2,918,114 gross against 105,422 for 15):
--   npcWindowShowMany  1150000
--   npcWindowShowRelated 72200
-- Raised by the LibKa0s v1.137.0 re-vendor (PL-RV-ItemSearch, 2026-12-20; reason in
-- docs/performance.md): ForeverDB minor 8 (LibKa0s#146) reads each vendor's limit from `vlim` and adds
-- `stack` and `restock` to every `vendorInfo` row, on every cold hover's ItemSources (+317, the library's):
--   itemSearchTipCold  26514 = 26489.6 + 24
-- Raised by the LibKa0s v1.138.0 re-vendor (IR-RV-ItemSearch, 2026-12-22; reason in
-- docs/performance.md): ForeverDBCreatures 3 (LibKa0s#156) builds the item-name index (`itemNames`)
-- in PrepareIndexes and in the stepped run, first, so both index builds now index the fixture's item
-- names too (the same figure over five runs):
--   npcIndexBuild      14217 = 14192.5 + 24
--   npcIndexStep       35945 = 35920.5 + 24
-- Raised by the creature tooltip's item icons (IR-IS-T3, 2026-12-22; reason in docs/performance.md):
-- the drop rows' icons are frames the shared block hangs, so each refill's clear marks their record
-- stale and arms the block's next-frame sweep, as the item block's badge does:
--   npcTipCold          9252 =  9227.8 + 24 (the largest of five runs; 9203.9 to 9227.8)
--   npcTipWarm          7161 =  7136.7 + 24
-- Raised by the creature tooltip's section rules (IR-IS-T5, LibKa0s#142, 2026-12-22; reason in
-- docs/performance.md): the rows' roles cost nothing warm (the role colors are kept per skin, and a line
-- keeps its four-slot table); the rule between every two sections is a spacer line more each and a
-- block:Rule claim, kept per tooltip and swept like the separator. With the rules left out the same
-- runs read 9082.4 and 7136.7:
--   npcTipCold         11111 = 11086.3 + 24 (the largest of six runs; 11080.3 to 11086.3)
--   npcTipWarm          8809 =  8784.7 + 24
-- Raised by the verdict panel on a creature's drop (IR-IS-W3, R7, 2026-12-22; reason in
-- docs/performance.md): each creature show now works out the panel's breakdown of its top drop and
-- paints its lines (71,560 before, 76,503.8 to 76,575.8 over five runs after); its ceiling the largest
-- plus some 2%:
--   npcWindowShowRelated 78100
-- Raised by the gap under a section heading (FU-IS-HEADGAP, 2026-12-23; reason in docs/performance.md):
-- every heading is followed by a gap line of its own, a line more a section. With the collector stopped
-- a gap line costs a paint exactly what a row does (7,280 bytes for the blade's block with its three
-- gaps, 6,064 without, 7,280 with three plain rows in their place: the double's line record), so the
-- rise is the lines', not a new allocation (three runs, the same figures each time):
--   itemSearchTipCold  28293 = 28268.3 + 24
--   itemSearchTipWarm   9764 =  9739.6 + 24
--   npcTipCold         12768 = 12743.2 + 24
--   npcTipWarm         10089 = 10064.8 + 24
-- Raised by the gap above a section heading (FU-IS-HEADGAP2, 2026-12-23; reason in docs/performance.md):
-- every heading has a gap line above it too, except where a creature section's rule spacer is that gap.
-- Each new line costs a warm paint 320 bytes (the double's line record), so each ceiling moves by
-- exactly its scenario's measured rise (three runs, the same figures each time): the blade's block
-- three lines (960 warm, 1,648 cold with the lines' own tables), the creature's one (320 warm, 372 cold):
--   itemSearchTipCold  29941 = 28293 + 1648 (29916.2 measured)
--   itemSearchTipWarm  10724 =  9764 +  960 (10699.6)
--   npcTipCold         13140 = 12768 +  372 (13115.2)
--   npcTipWarm         10409 = 10089 +  320 (10384.8)
-- Raised by the load-time indexing notice (LN-AD-ItemSearch, 2026-12-23; three runs, the same figure
-- each time): Search Master is an Announce host (core/AnnounceSetup.lua), so each stepped creature
-- build the scenario runs is a shared creature-index job, begun and ended through
-- LibKa0s-Stepper-1.0's announcer (its job record and summary); in game that is once or twice a
-- session, here 200 times:
--   npcIndexStep       38243 = 38218.7 + 24
-- ---------------------------------------------------------------------------------------------
local CEILINGS = { itemSearchTipCold = 29941, itemSearchTipWarm = 10724, itemSearchTipAsk = 24,
    npcTipCold = 13140, npcTipWarm = 10409, npcIndexBuild = 14217, npcIndexStep = 38243,
    npcWindowShowMany = 1150000, npcWindowShowWorld = 225000, npcWindowShowRelated = 78100 }

print(("Ka0s Search Master — offline perf  (v%s, label '%s')"):format(NS.Version(), opts.label))
print("")
print(("%-22s %8s %12s %12s %12s"):format("scenario", "iters", "ms/iter", "api/iter", "bytes/iter"))
for _, r in ipairs(rows) do
    print(("%-22s %8d %12.5f %12.1f %12.1f"):format(r.name, r.iters, r.ms, r.api, r.bytes))
end
print("")
print("timings are for orientation only — compare scenarios within a run, never across machines")

if opts.out then
    local parts = {}
    for i, r in ipairs(rows) do
        parts[i] = ('{"scenario":"%s","iters":%d,"msPerIter":%.6f,"apiPerIter":%.1f,"bytesPerIter":%.1f}')
            :format(r.name, r.iters, r.ms, r.api, r.bytes)
    end
    local f = assert(io.open(opts.out, "w"))
    f:write('{"label":"' .. opts.label .. '","scenarios":[' .. table.concat(parts, ",") .. "]}\n")
    f:close()
end

local over = 0
for _, r in ipairs(rows) do
    local cap = CEILINGS[r.name]
    if cap and r.bytes > cap then
        over = over + 1
        io.stderr:write(("perf: %s allocated %.1f bytes/iter, over its %d-byte ceiling\n"):format(r.name, r.bytes, cap))
    end
end
if budgetsOver > 0 then io.stderr:write(("perf: %d frame-budget checks over\n"):format(budgetsOver)) end
if over > 0 or budgetsOver > 0 then os.exit(1) end
