-- tests/test_recipes_seam.lua — the shipped recipe table and the curated gathering nodes, as the
-- model reads them (ItemSearch#8, IS-46: LibKa0s-Recipes-1.0 in place of Item Search's own copy).
-- The characterization cases pin what the crafting rows and the gathering tab answer for real
-- data, so the move of the data into the library can be seen not to change them.

local T = _G.IS_TEST
local test, assertEqual, assertTrue, assertNil = T.test, T.assertEqual, T.assertTrue, T.assertNil
local loadDegraded = dofile("tests/degraded_env.lua")

-- The shipped recipe source the model reads (ctx.recipes).
local function shipped(NS)
    local RR = NS.RecipeReagents
    return RR and RR.Get() or nil
end

-- The spells of `rows`, sorted, as one string.
local function spellSet(rows)
    local s = {}
    for i, r in ipairs(rows) do s[i] = r.spell end
    table.sort(s)
    return table.concat(s, ",")
end

test("item search: crafting rows for Linen Cloth (2589) list the shipped recipes as a set", function()
    local NS = T.newAddon()
    local rows = NS.ItemSearch.CraftingRows(2589, shipped(NS), nil)
    -- red under: a recipe lost or gained in the move of the table
    assertEqual(spellSet(rows), "2737,2738,2739,2963,3275,3276,3919,3923,3926,3931,8339,1266905")
    for _, r in ipairs(rows) do
        assertTrue(type(r.count) == "number" and r.count > 0, r.spell .. " takes linen")
        assertTrue(r.learned == false, r.spell .. " is the table's")
    end
end)

-- The curated nodes (28 herbs, 15 veins and deposits, 6 Ooze Covered veins), by name.
local NODES = {
    herbalism = {
        Peacebloom = 1, Silverleaf = 1, Earthroot = 15, Mageroyal = 50, Briarthorn = 70, Stranglekelp = 85,
        Bruiseweed = 100, ["Wild Steelbloom"] = 115, ["Grave Moss"] = 120, Kingsblood = 125, Liferoot = 150,
        Fadeleaf = 160, Goldthorn = 170, ["Khadgar's Whisker"] = 185, Wintersbite = 195, Firebloom = 205,
        ["Purple Lotus"] = 210, ["Arthas' Tears"] = 220, Sungrass = 230, Blindweed = 235,
        ["Ghost Mushroom"] = 245, Gromsblood = 250, ["Golden Sansam"] = 260, Dreamfoil = 270,
        ["Mountain Silversage"] = 280, Plaguebloom = 285, Icecap = 290, ["Black Lotus"] = 300,
    },
    mining = {
        ["Copper Vein"] = 1, ["Tin Vein"] = 65, ["Incendicite Mineral Vein"] = 65, ["Silver Vein"] = 75,
        ["Lesser Bloodstone Deposit"] = 75, ["Iron Deposit"] = 125, ["Indurium Mineral Vein"] = 150,
        ["Gold Vein"] = 155, ["Mithril Deposit"] = 175, ["Truesilver Deposit"] = 230,
        ["Dark Iron Deposit"] = 230, ["Small Thorium Vein"] = 245, ["Rich Thorium Vein"] = 275,
        ["Small Obsidian Chunk"] = 305, ["Large Obsidian Chunk"] = 305,
        ["Ooze Covered Silver Vein"] = 75, ["Ooze Covered Iron Deposit"] = 125, ["Ooze Covered Gold Vein"] = 155,
        ["Ooze Covered Mithril Deposit"] = 175, ["Ooze Covered Truesilver Deposit"] = 230,
        ["Ooze Covered Rich Thorium Vein"] = 275,
    },
}

test("item search sources: every curated node answers its profession and skill", function()
    local S = T.newAddon().ItemSearch
    local ORE = { name = "Invented Ore", classID = 7, subclassID = 7 }
    local n = { herbalism = 0, mining = 0 }
    for prof, nodes in pairs(NODES) do
        for name, skill in pairs(nodes) do
            n[prof] = n[prof] + 1
            -- red under: a node lost in the move, or its skill changed
            assertEqual(S.GatherKind(name, ORE), prof, name)
            assertEqual(S.GatherSkill(name, prof), skill, name)
        end
    end
    assertEqual(n.herbalism .. "/" .. n.mining, "28/21", "every curated node checked")
end)

-- ── the seam (core/RecipesSetup.lua) ──────────────────────────────────────────────────────────

test("recipes seam: NS.Recipes is the live LibKa0s-Recipes-1.0 on WoW Forever", function()
    local NS, _, m = T.newAddon()
    -- red under: a host copy of the table in place of the library's
    assertTrue(NS.Recipes == m.LibStub("LibKa0s-Recipes-1.0"), "the library itself")
    local build = NS.Recipes.Build()
    assertTrue(type(build) == "string" and build:match("^%d+%.%d+%.%d+%.%d+$") ~= nil, tostring(build))
    assertTrue(NS.Recipes.Count() > 0, "the shipped table answers on WoW Forever")
    -- Smelt Copper is Mining; Incense Candle takes Peacebloom
    assertEqual(NS.Recipes.Get(2657).skillLine, 186, "Smelt Copper is Mining")
    local takes = false
    for _, spell in ipairs(NS.Recipes.ByReagent(2447)) do takes = takes or spell == 1229705 end
    assertTrue(takes, "Incense Candle (1229705) takes Peacebloom (2447)")
end)

test("recipes seam: the library-absent stand-in answers the empty forms", function()
    local R = loadDegraded().Recipes
    -- red under: no stand-in (a nil seam the model indexes), or one that answers data
    assertTrue(type(R) == "table", "a stand-in")
    assertNil(R.Build()); assertNil(R.Get(2657)); assertNil(R.GatherNode("Peacebloom"))
    assertEqual(R.Count(), 0)
    local a, b = R.ByReagent(2589), R.ByMade(2589)
    assertEqual(#a + #b, 0, "empty lists")
    assertTrue(a ~= R.ByReagent(2589), "a fresh list each call, as Recipes minor 2's")
    table.insert(a, 1); assertEqual(#R.ByReagent(2589), 0, "a caller's insert reaches no one else")
end)
