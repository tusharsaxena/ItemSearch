local addonName, NS = ...
-- core/PerfSetup.lua — NS.Perf from LibKa0s-Perf-1.0 (performance): the declared buckets, the
-- capture ring ItemSearchPerfDB, and the `perf` verb's act. No `decorate` hook: the library draws
-- the panel's close control from addonName.
--
-- LOAD-BEARING: before any module that takes `local Perf = NS.Perf` as a load-time upvalue.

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
    title     = NS.Constants.BRAND,
    slash     = "/is",
    version   = NS.version,
    sv        = addonName .. "PerfDB",
    -- Declared in report order. Each is reached by a real bracket (tests/test_perf.lua):
    buckets = {
        { key = "windowRender" },   -- modules/ItemSearchWindow.lua Refresh, one repaint of the window
        { key = "tooltipBlock" },   -- modules/ItemSearchTip.lua OnTooltip, the block added to one tooltip
        { key = "gear.rebuild" },   -- the verdict engine's gear snapshot rebuild (core/VerdictSetup.lua)
        { key = "evaluate" },       -- the verdict engine's judge of one item for you
    },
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
