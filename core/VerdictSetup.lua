local _, NS = ...
-- core/VerdictSetup.lua — NS.Verdict and NS.VerdictEngine, the LibKa0s-Verdict-1.0 seam
-- (library-stack-§7; owner rulings R4 and R10 of DropWatcher#19).
--
-- The verdict engine ("what is this item to me": an upgrade, a sidegrade, a downgrade, something
-- you cannot use or do not want, a new collectible) is the library's, the one Ka0s Drop Watcher
-- judges your loot with, so the two addons answer the same item the same way. Item Search reads it
-- for the badge's gear part and its new-collectible part (modules/ItemSearchVerdict.lua) and for the
-- window's verdict panel (modules/ItemSearchVerdictPanel.lua, on NS.MSG.GEAR_CHANGED).
--
-- NS.Verdict is the major (Item Search reads its Settings, for the Comparison page, and nothing
-- else of its kernel). NS.VerdictEngine is this addon's one instance, `V:New(host)`, which keeps the
-- item facts cache, your gear snapshot, the scorer and the collection re-read. The host:
--
--   client     "forever": Item Search is WoW Forever's alone (clients-§9), so the class list, the
--              slots, the gates, the default verdict mode (scoreFirst) and the events are Forever's.
--   config     the six Comparison settings (`comparison.*`, settings/Pages.lua's Comparison page),
--              read per judgment; no verdict mode, so the library's Forever default stands.
--   reads      each read the instance makes is NS.Compat's member of the same name when this addon
--              has one (core/Compat.lua: IsSecret, UnitClass, UnitLevel), else the library's own.
--   deferWhile combat: a bag event in combat waits for the combat's end.
--   events     one NS.FEATURE_EVENTS row per event the instance listens to (core/ItemSearch.lua's
--              dispatcher), so the stand-down drops them with every other row. host.registerEvent
--              only keeps the instance's handler for its row.
--   onChange   "gear" sends NS.MSG.GEAR_CHANGED (the window's verdict panel repaints on it). The
--              badge's memo keeps its own triggers (modules/ItemSearchVerdict.lua: the quest, skill,
--              level and collection events, the gear signature, and a retry
--              C.ITEM_SEARCH.VERDICT.RETRY on for an item or a score still loading), so "collection",
--              "score" and "item" ask nothing more of it.
--
-- THE LIFECYCLE. The instance stands up at OnEnable and at every stand-up (NS.STAND_UP), which
-- registers its handlers and reads your gear once; it stands down with the addon (NS.STAND_DOWN),
-- which drops its timers and caches.
--
-- Absent library: NS.Verdict is a stand-in that says so (MISSING) and carries no Settings, and
-- NS.VerdictEngine one that reads nothing (tests/test_surface_parity.lua holds the members the
-- addon reaches), so the badge keeps its other parts and no gear part, and nothing raises.

local V = LibStub and LibStub("LibKa0s-Verdict-1.0", true)

local CLIENT = "forever"

-- ── the library-absent stand-in ────────────────────────────────────────────────────────────

local function none() return nil end

local function stubLib()
    return {
        MISSING = true,
        Settings = nil,
    }
end

-- The instance stand-in: no facts, an empty snapshot; every method answers its nothing. Its
-- methods are plain functions (called with `:`, they ignore the instance).
local function stubEngine()
    local snap = { equipped = {}, owned = {}, signature = false }
    local nothing = function() end
    return {
        Client = function() return CLIENT end,
        Judge = function() return nil, false end,
        Facts = none,
        Snapshot = function() return snap end,
        Signature = function() return false end,
        StandUp = nothing, StandDown = nothing,
        IsStoodDown = function() return false end,
    }
end

NS.Verdict = V or stubLib()

-- ── the host ───────────────────────────────────────────────────────────────────────────────

-- Each read the instance asks for, resolved at the call: NS.Compat's member, else nil (the
-- library's own default).
local reads = setmetatable({}, { __index = function(_, name) return NS.Compat[name] end })

-- The instance's events on WoW Forever, as the library's API document lists them (docs/api/Verdict,
-- *The instance*). Each is one NS.FEATURE_EVENTS row whose handler hands the event to the
-- instance's handler for it (host.registerEvent).
local EVENTS = {
    "PLAYER_EQUIPMENT_CHANGED", "BAG_UPDATE_DELAYED", "PLAYER_REGEN_ENABLED", "SPELL_TEXT_UPDATE",
    "NEW_MOUNT_ADDED", "NEW_PET_ADDED", "NEW_TOY_ADDED", "NEW_RECIPE_LEARNED", "SKILL_LINES_CHANGED",
    "TRAIT_CONFIG_UPDATED", "CHARACTER_POINTS_CHANGED", "PLAYER_LEVEL_UP",
}
local ROUTED = {}
for _, event in ipairs(EVENTS) do
    ROUTED[event] = true
    NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { event, "OnVerdictEvent" }
end

-- The instance's handler per event, kept while it is stood up.
local handlers = {}

function NS.addon.OnVerdictEvent(_, event, ...)
    local fn = handlers[event]
    if fn then fn(event, ...) end
end

--- The six Comparison values the engine judges on, read now (`comparison.*`); no verdict mode, so
--- the library's Forever default (scoreFirst) stands.
--- @return table
function NS.VerdictConfig()
    local get = NS.GetSetting
    return {
        sidegradeBand = get("comparison.sidegradeBand"),
        compareOwned = get("comparison.compareOwned"),
        undesired = get("comparison.undesired"),
        heirloomProtect = get("comparison.heirloomProtect"),
        scorer = get("comparison.scorer"),
        weights = get("comparison.weights"),
    }
end

local host = {
    client = CLIENT,
    L = NS.L,
    reads = reads,
    config = function() return NS.VerdictConfig() end,
    debug = function(tag, msg) NS.Debug(tag, "%s", msg) end,
    deferWhile = function() return NS.Compat.InCombatLockdown() end,
    registerEvent = function(event, fn)
        if not ROUTED[event] then
            NS.Debug("Init", "verdict: %s has no NS.FEATURE_EVENTS row; it is not heard", tostring(event))
        end
        handlers[event] = fn
    end,
    unregisterEvent = function(event) handlers[event] = nil end,
    onChange = function(kind)
        if kind == "gear" then NS.bus:SendMessage(NS.MSG.GEAR_CHANGED) end
    end,
}

-- The perf harness (core/PerfSetup.lua) times the instance's gear rebuild and its evaluations while
-- a capture is on; `on` is read at each call.
host.perf = setmetatable({
    Note = function(key, ms) NS.Perf.Note(key, ms) end,
}, { __index = function(_, k) if k == "on" then return NS.Perf and NS.Perf.on end end })

NS.VerdictEngine = V and V:New(host) or stubEngine()

NS.STAND_UP[#NS.STAND_UP + 1] = function() NS.VerdictEngine:StandUp() end
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function() NS.VerdictEngine:StandDown() end
