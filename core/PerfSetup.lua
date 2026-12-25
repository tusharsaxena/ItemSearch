local addonName, NS = ...
-- core/PerfSetup.lua — NS.Perf from LibKa0s-Perf-1.0 (performance): the declared buckets, the
-- capture ring SearchMasterPerfDB, and the `perf` verb's act. No `decorate` hook: the library draws
-- the panel's close control from addonName.
--
-- LOAD-BEARING: before any module that takes `local Perf = NS.Perf` as a load-time upvalue
-- (modules/ItemSearchTip.lua and modules/ItemSearchWindow.lua, with NS.PerfParent beside it).
--
-- OBSERVED PARENTS (performance-§3). NS.PerfParent.key is the open Shape A bracket's key, set only
-- when that bracket took a stamp and cleared to false on the same exit; the verdict host's Note
-- (core/VerdictSetup.lua) passes it, so `gear.rebuild` and `evaluate` name the bracket they ran
-- inside, or false at top level (a gear event). A table field rather than an upvalue, so every
-- reader shares one table read.

NS.PerfParent = { key = false }

local lib = LibStub and LibStub("LibKa0s-Perf-1.0", true)
if not lib then
    NS.Perf = {
        on        = false,
        suspended = false,
        Note      = function() end,
        OnCommand = function()
            return { NS.L["%s, so performance measurement is unavailable."]:format(NS.LIBKA0S_MISSING) }
        end,
    }
    return
end

NS.Perf = lib:New({
    name      = addonName,
    addonName = addonName,
    title     = NS.Constants.BRAND_SHORT,   -- the perf window's title: the bare addon name
    slash     = "/sm",
    version   = NS.version,
    sv        = addonName .. "PerfDB",
    -- Declared in report order. Each is reached by a real bracket (tests/test_perf.lua):
    -- The verdict engine's two run inside the hover's bracket (a cold verdict memo, the lazy first
    -- gear read), inside the window's (the verdict panel) and at top level (a gear event): `within`
    -- declares the hover, and the observed parent each note passes records the rest as mixed.
    buckets = {
        { key = "windowRender" },   -- modules/ItemSearchWindow.lua Refresh, one repaint of the window
        { key = "tooltipBlock" },   -- modules/ItemSearchTip.lua OnTooltip, the block added to one tooltip
        { key = "gear.rebuild", within = "tooltipBlock" },   -- the verdict engine's gear snapshot rebuild
        { key = "evaluate",     within = "tooltipBlock" },   -- the verdict engine's judge of one item for you
    },
    -- The capture moved (the library calls this on every change of `on`: PerfSampler.lua's window
    -- open and close, Start, Stop and Cancel): the verdict host's plain `on` follows it
    -- (core/VerdictSetup.lua NS.VerdictPerf), so the engine reads a boolean, never an accessor.
    onChange = function()
        local mirror = NS.VerdictPerf
        if mirror then mirror.on = NS.Perf.on == true end
    end,
    -- The stand-down latch: a capture holds `perf`, which is the same teardown as `disabled`.
    lifecycle = NS.Lifecycle,
    log = function(line)
        if NS.DebugLog and NS.DebugLog.Add then NS.DebugLog:Add("Perf", line) else NS.Print(line) end
    end,
    print   = function(line) NS.Print(line) end,
    showLog = function()
        if NS.DebugLog and NS.DebugLog.Show and not NS.DebugLog:IsShown() then NS.DebugLog:Show() end
    end,
})
