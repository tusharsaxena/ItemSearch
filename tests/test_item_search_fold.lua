-- tests/test_item_search_fold.lua — the Item Search window folds to its title bar (MIN-IS, the M6
-- minimize rollout: standalone-windows, WowAddonStandards#31): the stock minimize mark beside the lock
-- (LibKa0s-Widgets-1.0's HeaderButtons `spec.minimize`) and one `Fold`. The folded state is stored in
-- the profile like the lock (`window.minimized`), and a fold never changes the saved size or position.
-- Every ForeverDB value is the kit fake's invented data (tests/_kit/mock_foreverdb.lua).

local T = _G.IS_TEST
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

local FDB = dofile("tests/_kit/mock_foreverdb.lua")
local IDS = FDB.IDS

local function enabled(opts)
    opts = opts or {}
    local NS, _, m = T.enableAddon{ mock = function(mm)
        FDB.install(mm, { preset = "present" })
        mm.GetCoinTextureString = function(copper) return ("%dc"):format(copper) end
        if opts.setup then opts.setup(mm) end
    end }
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    NS.ItemSearch.Ask()
    return NS, m
end

-- What hangs under the title bar: every part of the body a fold hides and an expand gives back.
local BODY = { "searchBox", "clearButton", "matchHead", "matchScroll", "icon", "name", "line", "tabStrip",
    "section", "foot" }

local function bodyShown(f)
    local out = {}
    for _, key in ipairs(BODY) do
        local part = f[key]
        out[#out + 1] = key .. "=" .. tostring(part ~= nil and part:IsShown() == true)
    end
    return table.concat(out, ",")
end

local function allShown(f)
    for _, key in ipairs(BODY) do
        if not (f[key] and f[key]:IsShown()) then return false end
    end
    return f.grid.frame:IsShown() == true
end

-- ── characterization: the window before the fold ────────────────────────────────────────────

test("item search fold: an open window shows its title bar, its body and its grip", function()
    local NS = enabled()
    local W = NS.ItemSearchWindow
    W.ShowItem(IDS.blade)
    local f = W.Frame()
    assertTrue(f.titleBar:IsShown(), "the title bar")
    assertTrue(allShown(f), "the body: " .. bodyShown(f))
    assertTrue(f.resizeGrip ~= nil and f.resizeGrip:IsShown(), "the grip")
    assertEqual(f:GetHeight(), 600); assertEqual(f:GetWidth(), 980)
end)

test("item search fold: a settings pass leaves the saved size and point as they were", function()
    local NS = enabled()
    local W = NS.ItemSearchWindow
    W.Open()
    local g = NS.db.profile.window
    g.size = { 1100, 640 }
    g.point = { "TOPLEFT", "BOTTOMLEFT", 120, 700 }
    W.ApplySettings()
    local f = W.Frame()
    assertEqual(f:GetHeight(), 640); assertEqual(f:GetWidth(), 1100)
    assertEqual(table.concat(g.size, ","), "1100,640", "the size is not rewritten")
    assertEqual(table.concat(g.point, ","), "TOPLEFT,BOTTOMLEFT,120,700", "the point is not rewritten")
end)
