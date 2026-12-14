-- tests/perf.lua — offline perf scenarios (performance-§9). OUTSIDE the green gate: timings are for
-- orientation within one run, never across machines. Run: KA0S_KIT_CLIENT=forever lua tests/perf.lua
--   [--out path.json] [--label text]

local Loader     = dofile("tests/_kit/loader.lua")
dofile("tests/client_pin.lua")(Loader)   -- Forever-only: every run is the Forever profile (clients-§9)
local buildMocks = dofile("tests/wow_mock.lua")
Loader.addonName = "ItemSearch"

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

local mocks, NS = buildMocks(), {}
Loader.loadAll(Loader.xmlFiles("libs/LibKa0s/LibKa0s.xml"), NS, mocks)
Loader.loadAll(Loader.tocFiles("ItemSearch.toc"), NS, mocks)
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
    NS3.ItemSearch.Ask()   -- a feature's first ask loads ForeverDB (clients-§11)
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
-- ---------------------------------------------------------------------------------------------
local CEILINGS = { itemSearchTipCold = 25612, itemSearchTipWarm = 8548, itemSearchTipAsk = 24 }

print(("Ka0s Item Search — offline perf  (v%s, label '%s')"):format(NS.Version(), opts.label))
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
if over > 0 then os.exit(1) end
