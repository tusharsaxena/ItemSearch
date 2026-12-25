-- tests/run.lua — Ka0s Search Master's headless runner: the load list, the lifecycle kick and the
-- suite list, on the vendored kit (tests/_kit/). Run from the repo root, under the Forever profile
-- only (clients-§6): KA0S_KIT_CLIENT=forever lua tests/run.lua

local Kit        = dofile("tests/_kit/framework.lua")
local Loader     = dofile("tests/_kit/loader.lua")
dofile("tests/client_pin.lua")(Loader)   -- Forever-only: every run is the Forever profile (clients-§9)
local buildMocks = dofile("tests/wow_mock.lua")

local mocks = buildMocks()
local NS = {}
Loader.addonName = "SearchMaster"

-- The vendored library, read out of LibKa0s.xml and then LibKa0sForever.xml in XML order (the TOC
-- reaches it through those two .xml files, which tocFiles cannot see); a short hand list would test
-- stubs and stay green.
local LIB_FILES = Loader.libKa0sFiles()
-- The addon's own files come from the TOC, so the runner cannot drift from what the client loads.
local ADDON_FILES = Loader.tocFiles("SearchMaster.toc")

Loader.loadAll(LIB_FILES, NS, mocks)
Loader.loadAll(ADDON_FILES, NS, mocks)

-- Mirror the in-game lifecycle: OnInitialize builds the store, applies the skin, registers the
-- slash commands and the settings category.
NS.addon:OnInitialize()
-- The first-run skin picker previews through test mode; the suites that want it open it themselves.
NS.db.profile.skin.pickerSeen = true
NS.HideSkinPicker()

-- The live halves the surface-parity cases compare each degradation stub against.
Kit.setSurfaceSource{
    ["LibKa0s-Options-1.0"]   = NS.Helpers,
    ["LibKa0s-DebugLog-1.0"]  = NS.DebugLog,
    ["LibKa0s-Slash-1.0"]     = NS.Slash,
    ["LibKa0s-Launcher-1.0"]  = NS.Launcher,
    ["LibKa0s-Lifecycle-1.0"] = NS.Lifecycle,
    ["LibKa0s-Bus-1.0"]       = mocks.LibStub("LibKa0s-Bus-1.0", true),
    ["LibKa0s-Schema-1.0"]    = mocks.LibStub("LibKa0s-Schema-1.0", true),
    ["LibKa0s-ForeverDB-1.0"] = mocks.LibStub("LibKa0s-ForeverDB-1.0", true),
    ["LibKa0s-Recipes-1.0"]   = mocks.LibStub("LibKa0s-Recipes-1.0", true),
}

-- ---------------------------------------------------------------------------------------------
-- FRESH INSTANCES (the Item Search suites, moved from Ka0s Drop Watcher): every case that drives the
-- search, the tooltip, the window or the verdict builds its own addon in its own mock
-- (tests/loader.lua over tests/wow_mock_search.lua), so no file-local state leaks between cases.
-- Each factory returns (NS, env, mock), env and mock the same table, and takes the loader's opts.
-- ---------------------------------------------------------------------------------------------
local loadAddon = dofile("tests/loader.lua")(".", dofile("tests/wow_mock_search.lua"))

-- Every file loaded; nothing run.
local function newAddon(opts) return loadAddon(opts) end

-- ... plus OnInitialize (ADDON_LOADED), then the one login event LibKa0s-Skin-1.0's EllesmereUI
-- retry frame hears on its own, so it is not left standing in a registration survey.
local function bootAddon(opts)
    local iNS, env, m = newAddon(opts)
    iNS.addon:OnInitialize()
    local skin = m.LibStub("LibKa0s-Skin-1.0", true)
    local retry = skin and skin.__euiEventFrame
    if retry then retry:__fire("OnEvent", "PLAYER_LOGIN") end
    return iNS, env, m
end

-- ... plus OnEnable (PLAYER_LOGIN): events registered, the tooltip hook installed, the latch taken
-- from the stored `enabled` path. The first-run skin picker is marked seen first (its preview is
-- test mode, which a case would otherwise find on).
local function enableAddon(opts)
    local iNS, env, m = bootAddon(opts)
    iNS.db.profile.skin.pickerSeen = true
    iNS.addon:OnEnable()
    return iNS, env, m
end

-- A text's inline texture escapes (NS.TipMarks) as `[icon]`: `[arrow-fat-up] 12`.
local function marks(s)
    return (tostring(s):gsub("|T[^:|]-([^\\:|]+):[^|]*|t", "[%1]"))
end

-- A tooltip line as plain text (NS.TipMarks.Text's reading, without an instance).
local function tipText(line)
    if type(line) ~= "table" then return tostring(line) end
    return tostring(line.text)
end

local function tipJoined(tip, sep)
    local out = {}
    for i, l in ipairs(tip or {}) do out[i] = tipText(l) end
    return table.concat(out, sep or " | ")
end

-- A tooltip line as the player reads it: tipText with its color codes taken out.
local function tipPlain(line)
    return (tipText(line):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
end

local function tipPlainJoined(tip, sep)
    local out = {}
    for i, l in ipairs(tip or {}) do out[i] = tipPlain(l) end
    return table.concat(out, sep or " | ")
end

-- WHERE A TOOLTIP OPENS (standalone-windows, *Tooltip placement*): the kit's fake screen on `m`'s
-- UIParent, `opts` its width, height and scale (1920 x 1080 at 1 by default), with the game tooltip
-- `opts.tipW` x `opts.tipH` (320 x 100) at `opts.tipScale` (1). Answers the screen.
local function tipScreen(m, opts)
    opts = opts or {}
    local scr = dofile("tests/_kit/mock_screen.lua")(m, opts)
    local tip = m.GameTooltip
    tip.GetWidth = function() return opts.tipW or 320 end
    tip.GetHeight = function() return opts.tipH or 100 end
    tip.GetEffectiveScale = function() return opts.tipScale or 1 end
    return scr
end

-- Give a built frame a rect in its own units: `left`, `bottom`, `right`, `top`, at `scale` (1).
local function tipRect(f, left, bottom, right, top, scale)
    f.GetLeft = function() return left end
    f.GetBottom = function() return bottom end
    f.GetRight = function() return right end
    f.GetTop = function() return top end
    f.GetEffectiveScale = function() return scale or 1 end
    return f
end

-- Every call the addon makes to LibKa0s-Tooltip-1.0's two placers on `m`'s copy, the real placer
-- still running: `spy.calls[i]` is `{ fn, el, group }`, `spy.first()` the first since `spy.reset()`.
local function tipSpy(m)
    local spy = { calls = {} }
    local Tip = m.LibStub("LibKa0s-Tooltip-1.0")
    for _, fn in ipairs({ "PlaceBeside", "PlaceAttached" }) do
        local real = Tip[fn]
        Tip[fn] = function(tip, el, a, b)
            spy.calls[#spy.calls + 1] = { fn = fn, el = el, group = fn == "PlaceBeside" and a or nil }
            return real(tip, el, a, b)
        end
    end
    function spy.reset() spy.calls = {} end
    function spy.first() return spy.calls[1] end
    return spy
end

-- The game tooltip's first point as `point>relPoint`, then the frame, x and y.
local function tipPoint(m)
    local point, rel, relPoint, x, y = m.GameTooltip:GetPoint(1)
    return tostring(point) .. ">" .. tostring(relPoint), rel, x, y
end

_G.IS_TEST = Kit.expose{
    NS = NS, mocks = mocks, Loader = Loader,
    kit = Kit,
    loadedAddonFiles = ADDON_FILES,
    loadedLibFiles   = LIB_FILES,
    -- the fresh-instance factories and the tooltip readers (the Item Search suites)
    newAddon = newAddon, bootAddon = bootAddon, enableAddon = enableAddon, loadAddon = loadAddon,
    marks = marks, tipText = tipText, tipJoined = tipJoined, tipPlain = tipPlain,
    tipPlainJoined = tipPlainJoined, tipScreen = tipScreen, tipRect = tipRect, tipSpy = tipSpy,
    tipPoint = tipPoint,
    -- Search Master runs on WoW Forever alone (clients-§9): every case is a Forever case.
    forever = true,
    root = ".",
    secret = Kit.secret, isSecret = Kit.isSecret,
}

-- The diagnostics contract's facts (tests/_kit/test_diagnostics_contract.lua).
Kit.diagnostics = {
    brand       = NS.Constants.BRAND,
    dispatch    = function(line) NS.Slash:OnSlash(line) end,
    console     = function() return NS.DebugLog end,
    setDebug    = function(on) NS.State.debug = on and true or false end,
    setDisabled = function(off) NS.SetByPath("enabled", not off) end,
    reset       = function() NS.DebugLog:Clear() end,
}

-- The typed-value gate (skinning-§1): the meaning colors (skinning-§9) and the game's own art,
-- each with why it stays a value.
Kit.skinValues = {
    calls = { Colored = { 2, 3, 4 }, Escape = { 2, 3, 4 }, tone = { 2, 3, 4 } },
    rows  = {
        { file = "core/Constants.lua", substring = "skillOrange = {",
          why = "a recipe's orange (optimal) skill-up mark on Search Master's Crafting rows, the client's own hue", cause = "MC" },
        { file = "core/Constants.lua", substring = "skillYellow = {",
          why = "a recipe's yellow (medium) skill-up mark on Search Master's Crafting rows, the client's own hue", cause = "MC" },
        { file = "core/Constants.lua", substring = "skillGreen  = {",
          why = "a recipe's green (easy) skill-up mark on Search Master's Crafting rows, the client's own hue", cause = "MC" },
        { file = "core/Constants.lua", substring = "skillGray   = {",
          why = "a recipe's gray (trivial) skill-up mark on Search Master's Crafting rows, the client's own hue", cause = "MC" },
        { file = "core/Constants.lua", substring = "skillOrangeDim = {",
          why = "a recipe's orange start dimmed while your rank is in another band, the client's hue", cause = "MC" },
        { file = "core/Constants.lua", substring = "skillYellowDim = {",
          why = "a recipe's yellow start dimmed while your rank is in another band, the client's hue", cause = "MC" },
        { file = "core/Constants.lua", substring = "skillGreenDim  = {",
          why = "a recipe's green start dimmed while your rank is in another band, the client's hue", cause = "MC" },
        { file = "core/Constants.lua", substring = "skillGrayDim   = {",
          why = "a recipe's gray start dimmed while your rank is in another band, the client's hue", cause = "MC" },
        { file = "core/Constants.lua", substring = "typeCreature  = {",
          why = "the Creature Type on Search Master's Drops from tab, white by the owner's rule", cause = "MC" },
        { file = "core/Constants.lua", substring = "typeElite     = {",
          why = "the Elite Type on Search Master's Drops from tab, the game's elite gold", cause = "MC" },
        { file = "core/Constants.lua", substring = "typeRare      = {",
          why = "the Rare Type on Search Master's Drops from tab, a teal apart from white", cause = "MC" },
        { file = "core/Constants.lua", substring = "typeRareElite = {",
          why = "the Rare Elite Type on Search Master's Drops from tab, apart from rare and elite", cause = "MC" },
        { file = "core/Constants.lua", substring = "typeBoss      = {",
          why = "the Boss Type on Search Master's Drops from tab, apart from epic purple and the skill-up orange", cause = "MC" },
        { file = "core/Constants.lua", substring = "typeObject    = {",
          why = "the Object Type on Search Master's Drops from tab", cause = "MC" },
        { file = "core/Constants.lua", substring = "typeContainer = {",
          why = "the Container Type on Search Master's Drops from tab", cause = "MC" },
        { file = "core/Constants.lua", substring = "profAlchemy        = {",
          why = "Alchemy's name on Search Master's rows, one profession told from another by color", cause = "MC" },
        { file = "core/Constants.lua", substring = "profBlacksmithing  = {",
          why = "Blacksmithing's name on Search Master's rows, one profession told from another by color", cause = "MC" },
        { file = "core/Constants.lua", substring = "profEngineering    = {",
          why = "Engineering's name on Search Master's rows, one profession told from another by color", cause = "MC" },
        { file = "core/Constants.lua", substring = "profEnchanting     = {",
          why = "Enchanting's name on Search Master's rows, one profession told from another by color", cause = "MC" },
        { file = "core/Constants.lua", substring = "profJewelcrafting  = {",
          why = "Jewelcrafting's name on Search Master's rows, one profession told from another by color", cause = "MC" },
        { file = "core/Constants.lua", substring = "profTailoring      = {",
          why = "Tailoring's name on Search Master's rows, one profession told from another by color", cause = "MC" },
        { file = "core/Constants.lua", substring = "profCooking        = {",
          why = "Cooking's name on Search Master's rows, one profession told from another by color", cause = "MC" },
        { file = "core/Constants.lua", substring = "profFirstAid       = {",
          why = "First Aid's name on Search Master's rows, one profession told from another by color", cause = "MC" },
        { file = "core/Constants.lua", substring = "profLeatherworking = {",
          why = "Leatherworking's name on Search Master's rows, one profession told from another by color", cause = "MC" },
        { file = "core/Constants.lua", substring = "profSkinning       = {",
          why = "Skinning's name on Search Master's rows, one profession told from another by color", cause = "MC" },
        { file = "core/Constants.lua", substring = "profHerbalism      = {",
          why = "Herbalism's name on Search Master's rows, one profession told from another by color", cause = "MC" },
        { file = "core/Constants.lua", substring = "profMining         = {",
          why = "Mining's name on Search Master's rows, one profession told from another by color", cause = "MC" },
        { file = "core/Constants.lua", substring = "profFishing        = {",
          why = "Fishing's name on Search Master's rows, one profession told from another by color", cause = "MC" },
        { file = "modules/ItemSearchTip.lua", substring = "local QUEST_ICON =",
          why = "Search Master's quest marks, the game's own gossip ! and ? players know, the same under every skin", cause = "A6" },
    },
}

-- The skin-switch test (skinning-§1): every surface this addon paints.
Kit.skinSwitch = {
    owner = "SearchMaster",
    skin  = function() return mocks.LibStub("LibKa0s-Skin-1.0") end,
    surfaces = {
        { name = "the Search Master window", build = function()
            NS.Window.Show()
            return NS.Window.Frame()
        end, reset = function() NS.Window.Hide() end },
        { name = "the Search Master window in test mode", build = function()
            if not NS.IsTestMode() then NS.ToggleTestMode() end
            return NS.Window.Frame()
        end, reset = function()
            if NS.IsTestMode() then NS.ToggleTestMode() end
            NS.Window.Hide()
        end },
        -- the Wowhead link window (modules/Wowhead.lua): Search Master's own small window, skinned by its owner
        { name = "the Wowhead link window", build = function()
            NS.Wowhead.Show("item", 990101)
            return NS.Wowhead.Frame()
        end, reset = function() NS.Wowhead.Hide() end },
        { name = "the debug console", expect = "texture", build = function()
            NS.DebugLog:Show()
            return NS.DebugLog._frameForTest
        end, reset = function() NS.DebugLog:Hide() end },
    },
}

Kit.run{
    dir = "tests/",
    suites = {
        "test_loadorder",
        "test_schema",
        "test_locale",
        "test_database",
        "test_bus",
        "test_slash",
        "test_window",
        -- Item Search (moved from Ka0s Drop Watcher, DropWatcher#19), each case on a fresh instance
        "test_item_search",
        "test_recipes_seam",
        "test_recipe_idle",
        -- the load-time indexing notice (LN-AD-ItemSearch, LibKa0s-Stepper-1.0 minor 3's Announce)
        "test_announce",
        "test_item_search_rank",
        "test_npc_search_model",
        "test_item_search_sources",
        "test_item_search_source_quest",
        "test_item_search_prices",
        "test_item_search_auction",
        "test_item_search_tip",
        "test_item_search_tip_fonts",
        "test_item_search_tip_block",
        "test_npc_search_tip",
        "test_item_search_verdict",
        "test_item_search_badge",
        "test_item_search_key",
        "test_wowhead",
        "test_tip_marks",
        "test_row_tooltip",
        "test_tooltip_placement",
        "test_item_search_window",
        "test_item_search_browse",
        "test_npc_search_pane",
        "test_debug_timing",
        "test_npc_search_step",
        "test_npc_search_badges",
        "test_npc_search_view",
        "test_npc_search_uncached",
        "test_npc_search_flood",
        "test_npc_search_world",
        "test_npc_search_common",
        "test_npc_search_need",
        "test_npc_search_inlog",
        "test_npc_search_lazy",
        "test_item_search_tabs",
        "test_item_search_header_marks",
        "test_item_search_fold",
        "test_item_search_grip_lock",
        "test_item_search_fade",
        "test_item_search_head_icons",
        "test_item_search_panel",
        "test_item_search_round7",
        "test_item_search_settings",
        "test_npc_search_settings",
        "test_no_foreverdb",
        "test_test_mode",
        "test_npc_test_mode",
        "test_launcher",
        "test_keybinds",
        "test_skinsetup",
        "test_perf",
        "test_surface_parity",
        "test_vendor_sync",
        -- slash-commands-§7: drives OnEnable and full disable/enable cycles on the shared
        -- environment, so it runs after every suite that reads a registration set.
        "test_disabled",
        "test_diagnostics",
        { name = "test_diagnostics_contract", dir = "tests/_kit/" },
        { name = "test_eol", dir = "tests/_kit/" },
        { name = "test_prose", dir = "tests/_kit/" },
        { name = "test_layout_cap", dir = "tests/_kit/" },
        { name = "test_lizard_sighted", dir = "tests/_kit/" },
        { name = "test_skin_values", dir = "tests/_kit/" },
        { name = "test_skin_switch", dir = "tests/_kit/" },
        { name = "test_client_globals", dir = "tests/_kit/" },
        { name = "test_toc_paths", dir = "tests/_kit/" },
        { name = "test_foreverdb_loads", dir = "tests/_kit/" },
    },
}
