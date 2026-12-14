-- tests/test_database.lua — the AceDB store and the migration runner (savedvariables-§1).
local T = _G.IS_TEST
local NS = T.NS
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

test("database: the defaults stamp 0 and the runner raises it to the code's target", function()
    assertEqual(NS.defaults.global.schemaVersion, 0, "the default is 0, never the current version")
    assertEqual(NS.db.global.schemaVersion, NS.SCHEMA_VERSION)
end)

test("database: the runner is idempotent", function()
    NS:RunMigrations()
    NS:RunMigrations()
    assertEqual(NS.db.global.schemaVersion, NS.SCHEMA_VERSION)
end)

test("database: the store is the addon's own; nothing names another addon's SavedVariables", function()
    -- library-stack-§6: Item Search starts fresh and never reads Drop Watcher's store.
    local Loader = dofile("tests/_kit/loader.lua")
    for _, path in ipairs(Loader.tocFiles("ItemSearch.toc")) do
        local f = assert(io.open(path, "rb"))
        local src = f:read("*a")
        f:close()
        assertTrue(not src:find("DropWatcherDB", 1, true), path .. " names DropWatcherDB")
    end
end)

test("database: a fresh profile wears the library's per-client default skin (skinning-§2)", function()
    assertEqual(NS.defaults.profile.skin.skin, NS.DEFAULT_SKIN)
    assertTrue(NS.DEFAULT_SKIN ~= "ka0s", "on the Forever profile the library answers WoW Forever, got "
        .. tostring(NS.DEFAULT_SKIN))
end)

test("database: v2 folds the tooltip's old also section into Quests, in every stored profile (IS-9)", function()
    local A = T.newAddon()
    _G.ItemSearchDB = { global = { schemaVersion = 1 }, profiles = {
        Main = { tooltip = { sections = { also = true, quests = false }, order = { "also", "drops", "quests" } } },
        Alt = { tooltip = { sections = { also = false }, order = { "quests", "also", "vendors" } } },
        Bare = {},
    } }
    A.addon:OnInitialize()
    local p = _G.ItemSearchDB.profiles
    -- red under: no step 2 (the also key left behind, and a stored order the setting's check refuses)
    -- (rawget: the store's profile tables read their defaults through a metatable)
    T.assertNil(rawget(p.Main.tooltip.sections, "also")); T.assertNil(rawget(p.Alt.tooltip.sections, "also"))
    assertEqual(rawget(p.Main.tooltip.sections, "quests"), true, "also on: Quests on, so the merged section shows what it showed")
    T.assertNil(rawget(p.Alt.tooltip.sections, "quests"), "also off: Quests as it was")
    assertEqual(table.concat(p.Main.tooltip.order, ","), "drops,quests")
    assertEqual(table.concat(p.Alt.tooltip.order, ","), "quests,vendors", "Quests keeps its place")
    assertEqual(A.db.global.schemaVersion, 2)
    A:RunMigrations()
    assertEqual(table.concat(p.Main.tooltip.order, ","), "drops,quests", "idempotent")
end)
