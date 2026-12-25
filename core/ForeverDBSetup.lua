local _, NS = ...
-- core/ForeverDBSetup.lua — NS.ForeverDB, the LibKa0s-ForeverDB-1.0 seam (library-stack-§7,
-- clients-§11; SF-DW-01, LibKa0s#105).
--
-- ForeverDB is an OPTIONAL WoW Forever data addon (`## OptionalDeps`, never `## Dependencies`): it
-- knows what the client's own data cannot, which creature drops an item and how often, and who
-- sells it. The library is the one reader of it; this addon never touches the `ForeverDB` global or
-- loads it itself. The library's first lookup is what loads it (some 12 MB), and nothing here makes
-- one: LibKa0s-ForeverDB-1.0's scheduler loads it once a session, at the idle moment a few seconds after
-- login (or sooner, on a feature's first ask: an item hover, the window's open; never in combat,
-- clients-§11, performance-§14, LibKa0s#150), while Search Master's tooltip block or its window is on
-- (modules/ItemSearch.lua, IS.Schedule).
--
-- The library-absent stand-in answers the all-absent values of the library's own *Degradation*
-- section (docs/api/ForeverDB/version-7.1-docs.md), member for member (minor 2's list members answer
-- `{}`, as the live ones do when ForeverDB is unavailable), so the card simply shows no
-- sources: tests/test_surface_parity.lua holds it to the live surface.

local FDB = LibStub and LibStub("LibKa0s-ForeverDB-1.0", true)

local function none() return nil end

NS.ForeverDB = FDB or {
    Available     = function() return false, "missing" end,
    IsLoaded      = function() return false end,
    Status        = function() return { present = false, loaded = false } end,
    Meta          = none,
    NPC           = none,
    Item          = none,
    Quest         = none,
    ItemSources   = none,
    VendorPrice   = function() return nil, nil end,
    Spots         = none,
    TrainerSpells = none,
    -- minor 2 (LibKa0s v1.115.0, Item Search): the live members' answers when ForeverDB is
    -- unavailable, `{}` for a list and nil for StartsQuest.
    SearchItems   = function() return {} end,
    QuestsForItem = function() return {} end,
    RewardFrom    = function() return {} end,
    StartsQuest   = none,
    SkinnedFrom   = function() return {} end,
    -- minor 3 (LibKa0s v1.116.0, Item Search feedback): an object's name, nil when unavailable.
    Object        = none,
    -- minor 4 (LibKa0s v1.117.0, Search Master round 3): a price at one vendor, world coordinates to a
    -- map position, and ForeverDB_Full on demand, as the library's Degradation section answers them.
    VendorPriceAt = function() return nil, nil end,
    WorldToMap    = none,
    FullStatus    = function() return "missing" end,
    LoadFull      = function() return false, "missing" end,
    FullCost      = none,
    -- minor 7 (ForeverDBCreatures 1, LibKa0s v1.136.0, NPC Search, ItemSearch#10): the creature
    -- lookups' all-absent answers, as the library's Degradation section (version-7.1-docs.md) gives them.
    DropsOf        = function() return {}, nil end,
    SkinsInto      = function() return {}, nil end,
    VendorItems    = function() return {}, nil end,
    QuestsOf       = function() return {} end,
    SearchNPCs     = function() return {} end,
    SearchQuests   = function() return {} end,
    PrepareIndexes = function() return false, "missing" end,
    IndexStatus    = function() return {}, { pending = false, stepping = false } end,
    -- the stepped build (7.1, NS-FIX-2): the library-absent answer is Available()'s reason.
    PrepareIndexesStep = function() return false, "missing" end,
    -- a quest's source item (7.1, NS-FIX-5): the quests an item is carried for, `{}` when unavailable.
    QuestsSourcingItem = function() return {} end,
    -- an item's vendors alone (7.1, NS-FIX-14, LibKa0s#151): nil when unavailable, as the library's.
    ItemVendors    = none,
    Services       = none,
    Rare           = none,
    Money          = none,
    ItemPrice      = none,
    Trains         = none,
    QuestInfo      = none,
    -- the load scheduler (ForeverDBLoad 1, LibKa0s v1.137.0, version-8.2.1-docs.md): nothing to
    -- schedule or load without the library, so a wish or an ask answers ForeverDB's reason.
    LOAD_DELAY     = 5,
    ScheduleLoad   = function() return false, "missing" end,
    RequestLoad    = function() return false, "missing" end,
    LoadMoment     = function(full) return full and "never" or "use" end,
    LoadStats      = function() return { requests = {}, fullRequests = {}, loaded = false, fullLoaded = false } end,
    LoadLine       = function() return "ForeverDB load: nothing asked, nothing loaded" end,
    -- LibKa0s v1.138.0 (ForeverDB 10.3.2, version-10.3.2-docs.md, Degradation): IndexReady answers
    -- ForeverDB's reason; WithdrawLoad and ItemSourceCounts answer nil, as every other member.
    WithdrawLoad     = none,
    IndexReady       = function() return false, "missing" end,
    ItemSourceCounts = none,
    -- LibKa0s v1.141.0 (ForeverDB 11.4.3.1, version-11.4.3.1-docs.md, Degradation): IsToy answers
    -- false, never nil, as the live member does when ForeverDB is unavailable.
    IsToy            = function() return false end,
}
