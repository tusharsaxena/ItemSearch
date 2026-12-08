-- tests/test_recipes_seam.lua — the shipped recipe table and the curated gathering nodes, as the
-- model reads them (ItemSearch#8, IS-46: LibKa0s-Recipes-1.0 in place of Item Search's own copy).
-- The characterization cases pin what the crafting rows and the gathering tab answer for real
-- data, so the move of the data into the library can be seen not to change them.

local T = _G.IS_TEST
local test, assertEqual, assertTrue, assertNil = T.test, T.assertEqual, T.assertTrue, T.assertNil
local loadDegraded = dofile("tests/degraded_env.lua")

-- The shipped recipe source the model reads (ctx.recipes): the LibKa0s-Recipes-1.0 seam.
local function shipped(NS)
    return NS.Recipes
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

-- ── the model on the library's reader ─────────────────────────────────────────────────────────

-- A fingerprint of a recipe record or a list, deep, keys sorted: to see that nothing wrote to it.
local function print_(v, seen)
    if type(v) ~= "table" then return tostring(v) end
    seen = seen or {}
    if seen[v] then return "<cycle>" end
    seen[v] = true
    local keys = {}
    for k in pairs(v) do keys[#keys + 1] = k end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    local out = {}
    for _, k in ipairs(keys) do out[#out + 1] = tostring(k) .. "=" .. print_(v[k], seen) end
    return "{" .. table.concat(out, ",") .. "}"
end

test("item search: the crafting rows never write to the shared records or lists", function()
    local NS = T.newAddon()
    local R = NS.Recipes
    local list = R.ByReagent(2589)
    local before = { print_(list) }
    for _, spell in ipairs(list) do before[#before + 1] = print_(R.Get(spell)) end
    local rows = NS.ItemSearch.CraftingRows(2589, R, nil)
    rows[1].known, rows[1].color = true, "orange"   -- the live half marks the rows it is handed
    local after = { print_(R.ByReagent(2589)) }
    for _, spell in ipairs(list) do after[#after + 1] = print_(R.Get(spell)) end
    -- red under: a row builder that sorts, fills or tags the library's list or record in place
    assertEqual(table.concat(after, "\n"), table.concat(before, "\n"), "the library's list and records unchanged")
    assertTrue(rows[1] ~= R.Get(rows[1].spell), "a row is the model's own table, not the record")
    local none = NS.ItemSearch.CraftingRows(1, R, nil)
    assertEqual(#none, 0, "an item no recipe takes")
    table.insert(none, 1); assertEqual(#NS.ItemSearch.CraftingRows(1, R, nil), 0, "the answer is the caller's own")
end)

test("item search: a learned entry for a recipe the newer table carries is pruned on the first session", function()
    local NS = T.enableAddon()
    -- Centaur Hoofwarmers (1294289) is in LibKa0s's table (wowf 1.60.1.71139), not Item Search's old one
    assertTrue(NS.Recipes.Get(1294289) ~= nil, "the newer table carries it")
    NS.db.global.learnedRecipes = { [1294289] = { skillLine = 165, reagents = { [2318] = 1 } },
        [990999] = { skillLine = 165, reagents = { [2318] = 1 } } }
    local learned = NS.ItemSearch.Learned()
    -- red under: a prune against the old table, which lacked 1294289
    assertNil(learned[1294289], "the table covers it now")
    assertTrue(learned[990999] ~= nil, "an invented recipe the table lacks stays")
end)
