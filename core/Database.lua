local addonName, NS = ...
-- core/Database.lua — the AceDB store and the schemaVersion migration runner (savedvariables-§1).
-- The defaults tree is defaults/Profile.lua's NS.defaults, read at InitDB time.

-- The runner's target: the highest step's `to`.
NS.SCHEMA_VERSION = 6

-- Each step is idempotent against a fresh default profile. A profile-scoped step sets
-- `perProfile = true` and runs for every stored profile. A step is handed (sv, profile, from): `from`
-- is the stamp the run started at (0 on a fresh install). Search Master starts fresh: nothing is read
-- from any other addon's SavedVariables (library-stack-§6).
-- 1 -> 2 (IS-9): the tooltip's "also" section (Reward from / starts quest) folded into Quests, whose
-- lines now carry each quest's relation. A stored `sections.also` goes, and turns Quests on when it
-- was on (the merged section shows what it showed); "also" leaves the stored order, Quests keeping
-- its place. Idempotent: a profile with no "also" is left as it is.
local function foldAlso(_, profile)
    local tip = type(profile) == "table" and profile.tooltip
    if type(tip) ~= "table" then return end
    local sections = tip.sections
    if type(sections) == "table" and sections.also ~= nil then
        if sections.also == true then sections.quests = true end
        sections.also = nil
    end
    local order = tip.order
    if type(order) == "table" then
        for i = #order, 1, -1 do
            if order[i] == "also" then table.remove(order, i) end
        end
    end
end

-- 3 -> 4 (IR-IS-W4, ruling R8): the creature's Drops tab folds Vendor, Auction and Per kill into one
-- Value column, so the Auction column's switch (`window.auctionColumn`) has nothing left to show or
-- hide and goes from every stored profile. Idempotent: a profile with no such key is left as it is.
local function retireAuctionColumn(_, profile)
    local window = type(profile) == "table" and profile.window
    if type(window) == "table" then window.auctionColumn = nil end
end

-- 4 -> 5 (IR-IS-ADOPT, LibKa0s#141, the owner's R14): who shows a waypoint is LibKa0s-WaypointArrow-1.0's
-- shared list (auto, tomtom, arrow, chat). A stored `waypoints` goes through the library's
-- MigrateProvider with Search Master's named map (auto, tomtom and arrow keep their meaning; anything off
-- the list reads as auto); nothing stored writes nothing, so the default stands. Without the library
-- the value is left as it is. Idempotent: a value on the list maps to itself.
local function migrateWaypoints(_, profile)
    if type(profile) ~= "table" or profile.waypoints == nil then return end
    local WA = LibStub and LibStub("LibKa0s-WaypointArrow-1.0", true)
    if not (WA and type(WA.MigrateProvider) == "function") then return end
    local v = WA.MigrateProvider(profile.waypoints, "ItemSearch")
    if v ~= nil then profile.waypoints = v end
end

-- 5 -> 6 (ItemSearch#17, IS17-1): the creature block's In your log section (`creatures.sections.inLog`,
-- on by default) comes first, before Quests. A stored `creatures.sectionOrder` without it gets it just
-- before "quests". AceDB keeps an array index by index, stripping each entry equal to the default's at
-- logout and filling the gaps from the default on load, so the stored list is read with the v5 default
-- in its gaps, then written back whole (the new default would fill them wrongly: it is one longer and
-- starts with inLog). Nothing stored writes nothing, so the default (inLog first) stands. Idempotent: an
-- order with inLog is left as it is.
local V5_ORDER = { "quests", "drops", "stillNeed", "worth", "vendor", "trainer", "skins" }

local function insertInLog(_, profile)
    local creatures = type(profile) == "table" and profile.creatures
    local stored = type(creatures) == "table" and creatures.sectionOrder
    if type(stored) ~= "table" then return end
    local last = #V5_ORDER
    for k, key in pairs(stored) do
        if key == "inLog" then return end
        if type(k) == "number" and k > last then last = k end
    end
    local order = {}
    for i = 1, last do
        local key = stored[i]
        if key == nil then key = V5_ORDER[i] end
        if key ~= nil then order[#order + 1] = key end
    end
    local at = #order + 1   -- no Quests stored: the block writes it after every stored section
    for i, key in ipairs(order) do
        if key == "quests" then at = i; break end
    end
    table.insert(order, at, "inLog")
    creatures.sectionOrder = order
end

local STEPS = {
    { to = 1, run = function() end },   -- 0 -> 1: pre-versioning, a no-op
    { to = 2, perProfile = true, run = foldAlso },
    -- 2 -> 3 (NPC Search, ItemSearch#10): the Creatures page's settings (`creatures.*`, Show world drops
    -- `creatures.worldDrops` among them, ItemSearch#13, added before v3 shipped) and the
    -- window's new rows (`window.searchItems`, `.dropsSort`, `.auctionColumn`) arrive with their
    -- defaults (defaults/Profile.lua); no stored value moves or changes meaning, so the step is a
    -- no-op that stamps the version.
    { to = 3, run = function() end },
    { to = 4, perProfile = true, run = retireAuctionColumn },
    { to = 5, perProfile = true, run = migrateWaypoints },
    { to = 6, perProfile = true, run = insertInLog },
}

function NS:InitDB()
    NS.db = LibStub("AceDB-3.0"):New(addonName .. "DB", NS.defaults, true)
end

function NS:RunMigrations()
    local g, sv = NS.db.global, NS.db.sv or _G[addonName .. "DB"]   -- AceDB's raw store (db.sv)
    local from = g.schemaVersion or 0
    for _, step in ipairs(STEPS) do
        if (g.schemaVersion or 0) < step.to then
            if step.perProfile then
                for _, profile in pairs(sv and sv.profiles or {}) do step.run(sv, profile, from) end
            else
                step.run(sv, nil, from)
            end
            g.schemaVersion = step.to   -- the runner owns the stamp; reached only if the step returned
        end
    end
    if from ~= g.schemaVersion then NS.DebugAtEnable("Migrate", "v%s -> v%s", from, g.schemaVersion) end
end
