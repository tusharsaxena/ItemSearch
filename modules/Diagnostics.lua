local addonName, NS = ...
-- modules/Diagnostics.lua — this addon's sections of `/sm diagnostics` (debug-logging-§14). The
-- library writes the markers, the identity header, a pcall per section and the cap.
NS.Diagnostics = NS.Diagnostics or {}

local TAG = "Diag"

-- Read state, never act: no hold, no event, no timer. `out:add` formats %s only, so raw values.
local function identity(out)
    local db, LC = NS.db, NS.Lifecycle
    out:add(TAG, "schema stored=%s code=%s", db.global.schemaVersion, NS.SCHEMA_VERSION)
    out:add(TAG, "profile=%s", db:GetCurrentProfile())
    out:add(TAG, "enabled=%s stoodDown=%s", NS.GetSetting("enabled"), NS.IsStoodDown())
    out:joined(TAG, "holds", LC:Holds())
end

local function settings(out)
    -- get(row) is handed the row: read its path.
    out:nonDefaults(NS.Schema, function(row) return NS.GetSetting(row.path) end,
        function(row) return row.default end, nil, { always = { "enabled", "skin.source", "skin.skin" } })
end

local function state(out)
    if NS.IsStoodDown() then out:add(TAG, "stood down: runtime state released") return end
    out:add(TAG, "window shown=%s testMode=%s locked=%s minimized=%s", NS.Window.IsShown(), NS.IsTestMode(),
        NS.GetSetting("locked"), NS.GetSetting("window.minimized"))
end

local function skin(out)
    local lib = LibStub and LibStub("LibKa0s-Skin-1.0", true)
    out:add(TAG, "skin engine=%s", lib and lib.MINOR or "absent")
    if not lib then return end
    local source, key = NS.SkinChoice()
    local appliedSource, appliedKey = lib:GetChoice(addonName)
    out:add(TAG, "stored=%s:%s applied=%s:%s", source, key, appliedSource, appliedKey)
end

local function rejected(out)
    out:list(TAG, "rejected events", NS.rejectedEvents or {})
end

-- A read that never raises: its answer, "unreadable" on an error, "unavailable" with no function.
local function read(fn, ...)
    if type(fn) ~= "function" then return "unavailable" end
    local ok, v = pcall(fn, ...)
    if not ok then return "unreadable" end
    return v
end

-- ForeverDB_Full's load cost in MB (one decimal) and ms (whole), each nil when unmeasured.
local function fullCost()
    local cost = read(NS.ForeverDB.FullCost)
    cost = type(cost) == "table" and cost or {}
    local mb = type(cost.kb) == "number" and math.floor(cost.kb / 102.4 + 0.5) / 10 or nil
    local ms = type(cost.ms) == "number" and math.floor(cost.ms + 0.5) or nil
    return mb, ms
end

-- ForeverDB's state for Search Master (never a load), a pending ask, ForeverDB_Full's state (the
-- library's FullStatus), the policy and what Full's load cost.
local function foreverDBLines(out)
    local IS, FDB = NS.ItemSearch, NS.ForeverDB
    local pending, waiting = IS.LoadPending()
    local mb, ms = fullCost()
    out:add(TAG, "foreverDB: state=%s reason=%s pending=%s waitingForCombat=%s", read(IS.PeekState),
        IS.FailReason(), pending, waiting)
    local fs = IS.FullState()
    out:add(TAG, "foreverDB: full=%s fullDB=%s fullMB=%s fullMs=%s fullReason=%s", read(FDB.FullStatus),
        read(IS.FullPolicy), mb, ms, (fs.done and not fs.ok and fs.reason) or "-")
end

local function recipesLine(out)
    local R = NS.Recipes
    out:add(TAG, "recipes: build=%s count=%s", R and read(R.Build) or "none", R and read(R.Count) or 0)
end

-- The stores read as they stand: IP's accessor and IS.Learned create (and prune) on a first read.
local function storeLines(out)
    local g = NS.db and NS.db.global
    g = type(g) == "table" and g or {}
    local IP = NS.ItemSearchPrices
    local prices = type(g.prices) == "table" and IP and read(IP.Count, g.prices) or 0
    out:add(TAG, "prices: entries=%s cap=%s", prices, NS.Constants.ITEM_SEARCH.PRICE_CAP)
    local learned = 0
    if type(g.learnedRecipes) == "table" then for _ in pairs(g.learnedRecipes) do learned = learned + 1 end end
    out:add(TAG, "learned: recipes=%s", learned)
end

-- The Search Master key's and the Wowhead key's bindings, and whether each one-time default was tried.
local function keyLine(out)
    local c = NS.db and NS.db.char
    local IS = NS.Constants.ITEM_SEARCH
    c = type(c) == "table" and c or {}
    out:add(TAG, "key: bound=%s defaulted=%s wowhead=%s wowheadDefaulted=%s",
        read(NS.Compat.BindingKeyText, IS.BINDING), c.keyDefaulted == true,
        read(NS.Compat.BindingKeyText, IS.WOWHEAD.BINDING), c.wowheadKeyDefaulted == true)
end

-- Search Master's data, one reader per report line: ForeverDB and Full, the recipe table's build, the
-- price store's size against its cap, the learned-recipe count and the per-character key default.
local function search(out)
    foreverDBLines(out)
    recipesLine(out)
    storeLines(out)
    keyLine(out)
end

-- NPC Search's creature lookups (ItemSearch#10): whether this session built their indexes, what is
-- kept, the stepper (NS-FIX-3: armed, waiting for combat's end, its steps and runs, and whether the
-- library has work pending), then one line per reverse index the library builds (LibKa0s-ForeverDB-1.0's
-- IndexStatus: built, its last build's cost in ms and KB (for a stepped build the sum of its steps),
-- its rows, whether it read ForeverDB_Full, and its steps). Never a
-- build or a load: IndexStatus only reports. ForeverDB's own reader is asked, test mode or not (the
-- canned reader builds no index); a payload without the member says so on one line.
local function round(v, step)
    if type(v) ~= "number" then return nil end
    return math.floor(v / step + 0.5) * step
end

local function creatures(out)
    local NPC = NS.NPCSearch
    local kept, related, quests = NPC.Counts()
    out:add(TAG, "creatures: prepared=%s kept=%s related=%s quests=%s", NPC.Prepared(), kept, related, quests)
    local status, overall = "unavailable", nil
    if type(NS.ForeverDB.IndexStatus) == "function" then
        local ok, a, b = pcall(NS.ForeverDB.IndexStatus)
        status, overall = ok and a or "unreadable", ok and b or nil
    end
    local stepper = NPC.StepState()
    out:add(TAG, "creature stepper: armed=%s waitingForCombat=%s steps=%s runs=%s pending=%s", stepper.armed,
        stepper.waitingForCombat, stepper.steps, stepper.runs, type(overall) == "table" and overall.pending == true)
    if type(status) ~= "table" then
        out:add(TAG, "creature indexes: %s", status)
        return
    end
    local names = {}
    for name in pairs(status) do names[#names + 1] = name end
    table.sort(names)
    for _, name in ipairs(names) do
        local st = type(status[name]) == "table" and status[name] or {}
        out:add(TAG, "creature index %s: built=%s ms=%s kb=%s rows=%s origin=%s steps=%s", name, st.built == true,
            round(st.ms, 0.1), round(st.kb, 1), st.rows, st.origin, st.steps)
    end
end

-- The verdict engine and the optional addons it and the window read, each by presence alone.
local function integrations(out)
    local Lc = NS.Launcher
    out:add(TAG, "launcher: registered=%s shown=%s", Lc and read(Lc.IsRegistered, Lc), Lc and read(Lc.IsShown, Lc))
    local V = NS.VerdictEngine
    out:add(TAG, "verdict: engine=%s scorer=%s inUse=%s", NS.Verdict.MISSING and "absent" or "LibKa0s-Verdict-1.0",
        NS.GetSetting("comparison.scorer"), V and V.ScorerInUse and read(V.ScorerInUse, V) or "none")
    out:add(TAG, "optional: Auctionator=%s TomTom=%s", read(NS.Compat.AuctionatorLoaded), read(NS.ItemSearchWaypoint.TomTomLoaded))
end

--- The sections, in report order (read at RUN time by core/DebugLogSetup.lua's descriptor).
function NS.Diagnostics.Sections()
    return {
        { "identity", identity },
        { "settings", settings },
        { "state", state },
        { "search", search },
        { "creatures", creatures },
        { "integrations", integrations },
        { "skin", skin },
        { "rejected", rejected },
    }
end
