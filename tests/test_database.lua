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
    -- library-stack-§6: Search Master starts fresh and never reads Drop Watcher's store.
    local Loader = dofile("tests/_kit/loader.lua")
    for _, path in ipairs(Loader.tocFiles("SearchMaster.toc")) do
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
    _G.SearchMasterDB = { global = { schemaVersion = 1 }, profiles = {
        Main = { tooltip = { sections = { also = true, quests = false }, order = { "also", "drops", "quests" } } },
        Alt = { tooltip = { sections = { also = false }, order = { "quests", "also", "vendors" } } },
        Bare = {},
    } }
    A.addon:OnInitialize()
    local p = _G.SearchMasterDB.profiles
    -- red under: no step 2 (the also key left behind, and a stored order the setting's check refuses)
    -- (rawget: the store's profile tables read their defaults through a metatable)
    T.assertNil(rawget(p.Main.tooltip.sections, "also")); T.assertNil(rawget(p.Alt.tooltip.sections, "also"))
    assertEqual(rawget(p.Main.tooltip.sections, "quests"), true, "also on: Quests on, so the merged section shows what it showed")
    T.assertNil(rawget(p.Alt.tooltip.sections, "quests"), "also off: Quests as it was")
    assertEqual(table.concat(p.Main.tooltip.order, ","), "drops,quests")
    assertEqual(table.concat(p.Alt.tooltip.order, ","), "quests,vendors", "Quests keeps its place")
    assertEqual(A.db.global.schemaVersion, A.SCHEMA_VERSION, "the runner goes on to the code's target")
    A:RunMigrations()
    assertEqual(table.concat(p.Main.tooltip.order, ","), "drops,quests", "idempotent")
end)

test("database: v3 stamps the creature settings' arrival and moves no stored value (NPC Search)", function()
    local A = T.newAddon()
    _G.SearchMasterDB = { global = { schemaVersion = 2 }, profiles = {
        Default = { window = { searchNPCs = false }, tooltip = { rows = 5 } },
    } }
    A.addon:OnInitialize()
    -- red under: a SCHEMA_VERSION left at 2, or a step that rewrites what the player stored
    assertEqual(A.db.global.schemaVersion, A.SCHEMA_VERSION)
    assertEqual(A.db.profile.window.searchNPCs, false, "a stored value stays")
    assertEqual(A.db.profile.tooltip.rows, 5)
    -- the new rows read their defaults
    assertEqual(A.db.profile.window.searchItems, true)
    assertEqual(A.db.profile.window.dropsSort, "chance")
    assertEqual(A.db.profile.creatures.enabled, true)
end)

test("database: v4 retires the Drops table's Auction column switch in every stored profile (IR-IS-W4, R8)", function()
    local A = T.newAddon()
    _G.SearchMasterDB = { global = { schemaVersion = 3 }, profiles = {
        Main = { window = { auctionColumn = false, dropsSort = "value" } },
        Alt = { window = { auctionColumn = true } },
        Bare = {},
    } }
    A.addon:OnInitialize()
    local p = _G.SearchMasterDB.profiles
    -- red under: no step 4 (the retired switch left in the store, with no row to change it)
    assertEqual(A.db.global.schemaVersion, A.SCHEMA_VERSION)
    T.assertNil(rawget(p.Main.window, "auctionColumn")); T.assertNil(rawget(p.Alt.window, "auctionColumn"))
    assertEqual(rawget(p.Main.window, "dropsSort"), "value", "the start order stays; value is the Value column")
    T.assertNil(rawget(p.Bare, "window"), "a profile with no window table gets none")
    A:RunMigrations()
    T.assertNil(rawget(p.Main.window, "auctionColumn"), "idempotent")
end)

test("database: v5 maps a stored Waypoints choice onto the library's shared list, once (IR-IS-ADOPT, LibKa0s#141)", function()
    local A = T.newAddon()
    _G.SearchMasterDB = { global = { schemaVersion = 4 }, profiles = {
        Tom = { waypoints = "tomtom" }, Arrow = { waypoints = "arrow" }, Auto = { waypoints = "auto" },
        Old = { waypoints = "client" }, Bare = {},
    } }
    A.addon:OnInitialize()
    local p = _G.SearchMasterDB.profiles
    -- red under: no step 5 (a value off the shared list left in the store, which the row then refuses)
    assertTrue(A.SCHEMA_VERSION >= 5)
    assertEqual(A.db.global.schemaVersion, A.SCHEMA_VERSION)
    assertEqual(rawget(p.Tom, "waypoints"), "tomtom", "TomTom keeps its meaning")
    assertEqual(rawget(p.Arrow, "waypoints"), "arrow", "the arrow keeps its meaning")
    assertEqual(rawget(p.Auto, "waypoints"), "auto")
    assertEqual(rawget(p.Old, "waypoints"), "auto", "a value off the list reads as Automatic")
    T.assertNil(rawget(p.Bare, "waypoints"), "nothing stored: nothing written, the default stands")
    A:RunMigrations()
    assertEqual(rawget(p.Tom, "waypoints"), "tomtom", "idempotent")
end)

test("database: v6 writes the creature block's In your log section just before Quests in a stored order (ItemSearch#17, IS17-1)", function()
    local A = T.newAddon()
    _G.SearchMasterDB = { global = { schemaVersion = 5 }, profiles = {
        -- moved whole: every entry differs from the v5 default, so every entry is stored
        Moved = { creatures = { sectionOrder = { "drops", "quests", "worth", "stillNeed", "skins", "vendor", "trainer" } } },
        -- AceDB stripped the entries equal to the v5 default (1 and 2: quests, drops): gaps there
        Gapped = { creatures = { sectionOrder = { [3] = "skins", [4] = "stillNeed", [5] = "worth", [6] = "vendor",
            [7] = "trainer" } } },
        Short = { creatures = { sectionOrder = { "worth" } } },
        Done = { creatures = { sectionOrder = { "drops", "inLog", "quests" } } },
        Bare = {}, NoOrder = { creatures = { hideGray = true } },
    } }
    A.addon:OnInitialize()
    local p = _G.SearchMasterDB.profiles
    local function order(name) return table.concat(p[name].creatures.sectionOrder, ",") end
    -- red under: no step 6 (the stored order read with the new default in its gaps, In your log last)
    assertEqual(A.SCHEMA_VERSION, 6); assertEqual(A.db.global.schemaVersion, 6)
    assertEqual(order("Moved"), "drops,inLog,quests,worth,stillNeed,skins,vendor,trainer")
    assertEqual(order("Gapped"), "inLog,quests,drops,skins,stillNeed,worth,vendor,trainer", "the gaps read from the v5 default")
    assertEqual(order("Short"), "worth,drops,stillNeed,worth,vendor,trainer,skins,inLog",
        "a short list read with the v5 default after it; no Quests in it, so In your log last, Quests after it")
    assertEqual(order("Done"), "drops,inLog,quests", "an order with In your log stays as it is")
    T.assertNil(rawget(p.Bare, "creatures"), "nothing stored: nothing written, the default stands")
    T.assertNil(rawget(p.NoOrder.creatures, "sectionOrder"))
    A:RunMigrations()
    assertEqual(order("Moved"), "drops,inLog,quests,worth,stillNeed,skins,vendor,trainer", "idempotent")
end)

test("database: a 2.1.0-release store (schema v2) upgrades end to end to v6, values kept, once (releasing-§2.B10)", function()
    -- Seeded from 2.1.0-release's defaults/Profile.lua, its keys alone (no creatures table, no
    -- window.auctionColumn: both arrived after the tag), each stored value off its default so AceDB
    -- would have kept it. Steps 3 to 6 run over it: 3 and 4 move nothing here, 5 maps waypoints onto
    -- the library's list, 6 finds no creatures.sectionOrder and writes nothing.
    local A = T.newAddon()
    local function tagEra(waypoints)
        return {
            scale = 1.2, alpha = 0.8, locked = true, waypoints = waypoints,
            general = { fade = false, fadeIn = 0.5 },
            window = { enabled = false, barFromSkin = false, barClassColor = true,
                barColor = { r = 0.1, g = 0.2, b = 0.3 }, pins = false, minimized = true },
            tooltip = { shiftOnly = true, rows = 5, labelSize = 16, badgeFlags = "OUTLINE",
                sections = { vendors = false, skinned = false },
                order = { "quests", "drops", "crafting", "gathered", "vendors", "skinned" } },
            auction = { duration = 24, margin = 50 },
            skin = { pickerSeen = true },
        }
    end
    _G.SearchMasterDB = { global = { schemaVersion = 2, minimap = { hide = true } },
        profiles = { Default = tagEra("tomtom"), Arrow = tagEra("arrow"), Old = tagEra("client") } }
    A.addon:OnInitialize()
    local p = _G.SearchMasterDB.profiles
    -- red under: a runner that stops short of v6, a step 5 that drops or leaves an off-list value, or a
    -- step that rewrites a tag-era value
    assertEqual(A.db.global.schemaVersion, 6, "the stamp reaches v6")
    assertEqual(A.db.global.schemaVersion, A.SCHEMA_VERSION)
    assertEqual(rawget(p.Default, "waypoints"), "tomtom", "TomTom keeps its meaning")
    assertEqual(rawget(p.Arrow, "waypoints"), "arrow", "the arrow keeps its meaning")
    assertEqual(rawget(p.Old, "waypoints"), "auto", "the off-list 'client' reads as Automatic")
    local function check(name)
        local s = p[name]
        assertEqual(rawget(s, "scale"), 1.2, name); assertEqual(rawget(s, "alpha"), 0.8, name)
        assertEqual(rawget(s, "locked"), true, name)
        assertEqual(rawget(s.general, "fade"), false, name); assertEqual(rawget(s.general, "fadeIn"), 0.5, name)
        assertEqual(rawget(s.window, "enabled"), false, name); assertEqual(rawget(s.window, "barFromSkin"), false, name)
        assertEqual(rawget(s.window, "barClassColor"), true, name); assertEqual(rawget(s.window, "pins"), false, name)
        assertEqual(rawget(s.window, "minimized"), true, name)
        assertEqual(s.window.barColor.b, 0.3, name)
        T.assertNil(rawget(s.window, "auctionColumn"), name .. ": step 4 writes nothing new")
        assertEqual(rawget(s.tooltip, "shiftOnly"), true, name); assertEqual(rawget(s.tooltip, "rows"), 5, name)
        assertEqual(rawget(s.tooltip, "labelSize"), 16, name); assertEqual(rawget(s.tooltip, "badgeFlags"), "OUTLINE", name)
        assertEqual(rawget(s.tooltip.sections, "vendors"), false, name)
        assertEqual(rawget(s.tooltip.sections, "skinned"), false, name)
        assertEqual(table.concat(s.tooltip.order, ","), "quests,drops,crafting,gathered,vendors,skinned", name)
        assertEqual(rawget(s.auction, "duration"), 24, name); assertEqual(rawget(s.auction, "margin"), 50, name)
        assertEqual(rawget(s.skin, "pickerSeen"), true, name)
        -- the active profile carries AceDB's copied defaults, its order checked below as the v6 default
        if name ~= "Default" then
            T.assertNil(rawget(s, "creatures"), name .. ": no creatures table stored, so step 6 writes none")
        end
    end
    check("Default"); check("Arrow"); check("Old")
    assertEqual(rawget(_G.SearchMasterDB.global.minimap, "hide"), true, "the global minimap table stays")
    -- the active profile reads the tag-era values, and the post-tag rows their defaults
    assertEqual(A.db:GetCurrentProfile(), "Default")
    assertEqual(A.db.profile.tooltip.rows, 5); assertEqual(A.db.profile.waypoints, "tomtom")
    assertEqual(A.db.profile.creatures.enabled, true, "the Creatures page arrives at its default")
    assertEqual(A.db.profile.window.searchItems, true)
    assertEqual(table.concat(A.db.profile.creatures.sectionOrder, ","),
        "inLog,quests,drops,stillNeed,worth,vendor,trainer,skins", "the v6 default order, In your log first")
    -- idempotent: a second run moves nothing
    A:RunMigrations()
    assertEqual(A.db.global.schemaVersion, 6)
    assertEqual(rawget(p.Old, "waypoints"), "auto"); assertEqual(rawget(p.Default, "waypoints"), "tomtom")
    check("Default"); check("Arrow"); check("Old")
end)
