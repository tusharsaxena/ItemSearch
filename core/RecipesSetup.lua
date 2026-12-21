local _, NS = ...
-- core/RecipesSetup.lua — NS.Recipes, the LibKa0s-Recipes-1.0 seam (library-stack-§7; ItemSearch#8).
--
-- WoW Forever's recipe table and the curated gathering nodes, as data: what each recipe takes and
-- makes (Get), the recipes that take an item (ByReagent, ascending spell), a node's profession and
-- minimum skill (GatherNode). Both moved from Item Search into the library at LibKa0s v1.127.0 with
-- their generator, and Ka0s TradeCraft reads the same copy through the same seam shape. The library
-- builds its indexes lazily on the first lookup, so nothing here costs anything at load.
--
-- The library-absent stand-in answers exactly the library's own empty forms
-- (docs/api/Recipes/version-2.1.1-docs.md in LibKa0s, rules 2 and 3): Build -> nil, Count -> 0,
-- Get and GatherNode -> nil, ByReagent and ByMade -> a fresh empty list each call (Recipes minor 2,
-- LKA-20). tests/test_surface_parity.lua holds it to the live surface.

local R = LibStub and LibStub("LibKa0s-Recipes-1.0", true)

local function none() return nil end
local function empty() return {} end

NS.Recipes = R or {
    Build      = none,
    Get        = none,
    ByReagent  = empty,
    ByMade     = empty,
    GatherNode = none,
    Count      = function() return 0 end,
    -- Recipes 3 (LibKa0s v1.138.0, version-3.2.1-docs.md): the stepped build. With no library there
    -- is no data file, so the build is done ("true, nil", as the library answers with no table) and
    -- there is no stepper to start.
    IndexStep     = function() return true, nil end,
    IndexReady    = function() return true, nil end,
    StartIndexing = none,
}
