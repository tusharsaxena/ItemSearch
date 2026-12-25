local addonName, NS = ...
-- core/AnnounceSetup.lua — the load-time indexing notice (LibKa0s-Stepper-1.0 minor 3's Announce;
-- Ka0sAddonsCommonTasks docs/2026-12-23-LOAD_NOTICES/, item LN-AD-ItemSearch). The owner, 2026-12-23:
-- whatever indexing runs at load gets a start and an end line in chat, with the time taken; one
-- summary per addon (the start line dropped by the owner later that day: minor 3 prints the end line alone), behind the profile setting `announceLoad` (default on).
--
-- Search Master's load-time work is all the library's shared jobs, announced by the library's own seams:
-- the ForeverDB load and an idle ForeverDB_Full load (the load scheduler), the creature indexes' build
-- and rebuild (PrepareIndexesStep, modules/NPCSearch.lua's stepper) and the recipe index (the
-- ItemSearch-recipes idle job, modules/ItemSearch.lua, advances the library's one recipe job, so it
-- carries no `announce` field and adds no line of its own). This file registers Search Master as a host
-- that takes part in those five, printed under its chat prefix when it is the first registered host
-- that wants them; any other Ka0s addon taking part prints them instead, never both. Nothing here
-- begins or ends a job.
--
-- LOAD-BEARING: loaded straight after core/SearchMaster.lua, so its stand-up step is the first in
-- NS.STAND_UP: the host is registered at every stand-up (OnEnable runs NS.STAND_UP when not stood down)
-- before any module's step queues an idle job, and Unhost is called at every stand-down, because the
-- stand-down unhooks everything the addon holds (slash-commands-§7). An older winning Stepper copy has
-- no Announce: then nothing happens.

local HOST = addonName

-- The shared jobs' names, through this addon's locale; every other word is the library's, read off
-- NS.L (rawget, so English where the locale has no ANNOUNCE_* key).
local LABELS = {
    foreverdb        = function() return NS.L["ForeverDB"] end,
    foreverdbFull    = function() return NS.L["ForeverDB_Full"] end,
    creatures        = function() return NS.L["creatures"] end,
    creaturesRebuild = function() return NS.L["creature rebuild"] end,
    recipes          = function() return NS.L["recipes"] end,
}
local SHARED = { "foreverdb", "foreverdbFull", "creatures", "creaturesRebuild", "recipes" }

local function announcer()
    local S = LibStub and LibStub("LibKa0s-Stepper-1.0", true)
    local A = S and S.Announce
    if type(A) ~= "table" or type(A.Host) ~= "function" then return nil end
    return A
end

--- Whether a load-time notice may print now: the setting on, the addon running (no hold), the perf
--- harness not holding it, and test mode off. Read by the library at each Begin and line.
--- @return boolean
function NS.AnnounceEnabled()
    if NS.GetSetting("announceLoad") == false then return false end
    if NS.IsStoodDown() then return false end
    local latch = NS.Lifecycle
    if latch and latch:IsHeld(NS.HOLD_PERF) then return false end
    return not NS.IsTestMode()
end

local opts = {
    print   = function(line) NS.Print(line) end,
    enabled = function() return NS.AnnounceEnabled() end,
    label   = function(jobKey)
        local fn = LABELS[jobKey]
        return fn and fn() or nil
    end,
    L       = NS.L,
    shared  = SHARED,
}

NS.STAND_UP = NS.STAND_UP or {}
NS.STAND_UP[#NS.STAND_UP + 1] = function()
    local A = announcer()
    if A then A:Host(HOST, opts) end
end
NS.STAND_DOWN = NS.STAND_DOWN or {}
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
    local A = announcer()
    if A and type(A.Unhost) == "function" then A:Unhost(HOST) end
end
