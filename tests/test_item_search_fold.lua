-- tests/test_item_search_fold.lua — the Search Master window folds to its title bar (MIN-IS, the M6
-- minimize rollout: standalone-windows, WowAddonStandards#31): the stock minimize mark beside the lock
-- (LibKa0s-Widgets-1.0's HeaderButtons `spec.minimize`) and one `Fold`. The folded state is stored in
-- the profile like the lock (`window.minimized`), and a fold never changes the saved size or position.
-- Every ForeverDB value is the kit fake's invented data (tests/_kit/mock_foreverdb.lua).

local T = _G.IS_TEST
local test, assertEqual, assertTrue, assertFalse =
    T.test, T.assertEqual, T.assertTrue, T.assertFalse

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
    NS.ForeverDB.Available()   -- ForeverDB loaded (the scheduler loads it; a lookup loads in the harness)
    -- the indexes built, the item names included: from LibKa0s v1.138.0 (ForeverDB 10.3.2) a host
    -- that steps never has SearchItems build on first use (IndexReady("itemNames"))
    NS.ForeverDB.PrepareIndexes()
    return NS, m
end

-- What hangs under the title bar: every part of the body a fold hides and an expand gives back.
local BODY = { "searchBox", "searchTabs", "matchHead", "matchScroll", "icon", "name", "line", "tabStrip",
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
    assertEqual(f:GetHeight(), 680); assertEqual(f:GetWidth(), 1180)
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

-- ── the fold (MIN-IS) ───────────────────────────────────────────────────────────────────────

local function noneShown(f)
    for _, key in ipairs(BODY) do
        if f[key] and f[key]:IsShown() then return false end
    end
    return not f.grid.frame:IsShown()
end

local function click(b) b:__fire("OnClick", "LeftButton") end

local function foldedHeight(NS) return NS.Constants.WINDOW.TITLE_H + 2 end

test("item search fold: the minimize mark folds the window to its title bar and expands it back", function()
    local NS = enabled()
    local W = NS.ItemSearchWindow
    W.ShowItem(IDS.blade)
    local f = W.Frame()
    local mark = f.minimizeButton
    -- red under: no minimize mark (lock, settings, close)
    assertTrue(mark ~= nil and mark == f.headerButtons.minimize, "the stock mark on the title bar")
    assertFalse(mark:GetMinimized(), "expanded: the minimize face")
    local noticeShown = f.notice:IsShown()
    click(mark)
    assertTrue(W.IsFolded(), "folded")
    assertTrue(NS.db.profile.window.minimized == true, "stored in the profile, like the lock")
    assertTrue(mark:GetMinimized(), "folded: the expand face")
    assertEqual(f:GetHeight(), foldedHeight(NS), "the title bar and its edges")
    assertEqual(f:GetWidth(), 1180, "the width is never touched")
    assertTrue(f.titleBar:IsShown(), "the title bar stays")
    assertTrue(noneShown(f), "the body hides: " .. bodyShown(f))
    assertFalse(f.resizeGrip:IsShown(), "the grip hides")
    assertTrue(W.IsShown(), "the window stays open")
    click(mark)
    assertFalse(W.IsFolded(), "expanded")
    assertTrue(NS.db.profile.window.minimized == false)
    assertFalse(mark:GetMinimized())
    assertEqual(f:GetHeight(), 680, "the height it had")
    assertTrue(allShown(f), "the body comes back: " .. bodyShown(f))
    assertEqual(f.notice:IsShown(), noticeShown, "a part that was hidden stays hidden")
    assertTrue(f.resizeGrip:IsShown(), "the grip comes back")
end)

test("item search fold: the state lives in the profile; a profile without it opens expanded", function()
    local NS = enabled()
    local W = NS.ItemSearchWindow
    assertEqual(NS.defaults.profile.window.minimized, false, "the default: expanded")
    NS.db.profile.window.minimized = true
    W.Open()
    local f = W.Frame()
    assertTrue(W.IsFolded(), "a stored fold opens folded")
    assertTrue(f.minimizeButton:GetMinimized(), "with the expand face")
    assertEqual(f:GetHeight(), foldedHeight(NS))
    assertFalse(f.resizeGrip:IsShown(), "no grip while folded")
    W.ApplySettings()
    assertTrue(W.IsFolded(), "a settings pass keeps the fold")
    assertEqual(f:GetHeight(), foldedHeight(NS), "and its height")
    W.Close(); W.Open()
    assertTrue(W.IsFolded(), "a bare open keeps it folded")
    -- a profile switch to an expanded profile: the saved size, not the height the fold left
    NS.db.profile.window.minimized = nil
    NS.db.profile.window.size = { 1000, 640 }
    W.ApplySettings()
    assertFalse(W.IsFolded(), "a profile without the key is expanded")
    assertEqual(f:GetHeight(), 640, "at the profile's saved size")
    assertTrue(f.searchBox:IsShown() and f.matchHead:IsShown() and f.foot:IsShown(), "with its body: " .. bodyShown(f))
    assertTrue(f.resizeGrip:IsShown(), "and its grip")
end)

test("item search fold: a fold never writes the saved size or point, and the title bar stays put", function()
    local NS, m = enabled()
    local W = NS.ItemSearchWindow
    local g = NS.db.profile.window
    g.size = { 1000, 620 }
    g.point = { "CENTER", "CENTER", 10, 20 }
    W.Open()
    local f = W.Frame()
    f.GetLeft = function() return 300 end
    f.GetTop = function() return 700 end
    W.ToggleFold()
    assertEqual(table.concat(g.size, ","), "1000,620", "the saved size is untouched")
    assertEqual(table.concat(g.point, ","), "CENTER,CENTER,10,20", "the saved point is untouched")
    local p, rel, relP, x, y = f:GetPoint(1)
    -- red under: a fold that shrinks the window around its center (the title bar moves)
    assertEqual(table.concat({ p, relP, x, y }, ","), "TOPLEFT,BOTTOMLEFT,300,700", "pinned by its top-left")
    assertTrue(rel == m.UIParent, "on the screen")
    W.ToggleFold()
    assertEqual(f:GetHeight(), 620, "the expand gives the saved height back")
    assertEqual(table.concat(g.size, ","), "1000,620")
    assertEqual(table.concat(g.point, ","), "CENTER,CENTER,10,20")
    -- a drag while folded saves where the title bar was dropped, by its top-left
    W.ToggleFold()
    f.titleBar:__fire("OnDragStop")
    assertEqual(table.concat(g.point, ","), "TOPLEFT,BOTTOMLEFT,300,700")
    assertEqual(table.concat(g.size, ","), "1000,620", "the size still untouched")
end)

test("item search fold: folded, the search debounce and the retry chain stop; the expand runs them", function()
    local asked = 0
    local NS, m = enabled({ setup = function(mm)
        mm.C_Item = mm.C_Item or {}
        mm.C_Item.RequestLoadItemDataByID = function() asked = asked + 1 end
    end })
    local W = NS.ItemSearchWindow
    assertTrue(W.ShowItem(987654), "an item neither the client nor ForeverDB names yet")
    W.SetQuery("blade")
    W.ToggleFold()
    local first = asked
    m.advance(5)
    -- red under: timers that keep repainting a hidden body
    assertEqual(asked, first, "no retry while folded")
    assertEqual(#W.Matches().rows, 0, "the debounced search did not run")
    W.ToggleFold()
    -- PL-R-ItemSearch (audit §5 item 6): never a search in the unfold's own frame
    -- red under: the expand running the search inline (the unfold's frame pays for three name lists)
    assertEqual(#W.Matches().rows, 0, "not in the expand's own frame")
    m.__fireTimers()
    assertEqual(#W.Matches().rows, 3, "the expand runs the search the fold stopped, on the next frame")
    assertTrue(asked > first, "and asks for the item again")
end)

test("item search fold: showing an item or searching for text expands a folded window", function()
    local NS = enabled()
    local W = NS.ItemSearchWindow
    W.Open()
    W.ToggleFold()
    W.ShowItem(IDS.blade)
    assertFalse(W.IsFolded(), "an item to show expands it")
    assertEqual(W.ShownItem(), IDS.blade)
    assertTrue(W.Frame().grid.frame:IsShown(), "its table on screen")
    W.ToggleFold()
    W.SlashSearch("blade")
    assertFalse(W.IsFolded(), "a search for text expands it")
    assertEqual(#W.Matches().rows, 3)
end)

test("item search fold: the window has no secure children, so it folds and expands in combat", function()
    local NS, m = enabled()
    local W = NS.ItemSearchWindow
    W.Open()
    local errors = 0
    local ui = m.UIErrorsFrame
    local realAdd = ui and ui.AddMessage
    if ui then ui.AddMessage = function() errors = errors + 1 end end
    m.InCombatLockdown = function() return true end
    W.ToggleFold()
    local folded = W.IsFolded()
    W.ToggleFold()
    m.InCombatLockdown = function() return false end
    if ui then ui.AddMessage = realAdd end
    assertTrue(folded, "folded in combat")
    assertFalse(W.IsFolded(), "expanded in combat")
    assertEqual(errors, 0, "no combat refusal")
end)

-- FF-3 (plan call C6): the word is the library fold's marker (WidgetsHeader 6, `spec.marker`), after the
-- title in the strip's amber, the title itself left bare; the hand-built "Item Search - Test mode" suffix
-- is gone. The word stays Search Master's own, L["Test mode"].
test("item search fold: folded in test mode, the title bar carries the mode word the strip did (preview-mode)", function()
    local NS = enabled()
    local W = NS.ItemSearchWindow
    local word = NS.L["Test mode"]
    W.Open()   -- opened first, so test mode's end leaves it open
    assertTrue(NS.ToggleTestMode(), "test mode on")
    local f = W.Frame()
    local fold = f.fold
    assertTrue(f.strip:IsShown(), "precondition: the strip under the title bar")
    assertFalse(fold:MarkerShown(), "one marker: the strip, no word")
    W.ToggleFold()
    assertFalse(f.strip:IsShown(), "the fold hides the strip")
    -- red under: a folded window in test mode with no marker on screen (no spec.marker)
    assertTrue(fold:MarkerShown(), "the title bar carries the word while folded")
    assertEqual(fold:Marker():GetText(), word, "Search Master's own word")
    assertEqual(f.title:GetText(), "Search Master", "the title itself stays bare")
    W.ToggleFold()
    assertTrue(f.strip:IsShown(), "the strip comes back")
    assertFalse(fold:MarkerShown(), "and the word goes")
    W.ToggleFold()
    assertTrue(fold:MarkerShown(), "folded again: the word")
    NS.ToggleTestMode()
    assertTrue(W.IsShown() and W.IsFolded(), "test mode off leaves it open and folded")
    assertFalse(fold:MarkerShown(), "the word goes with test mode")
    assertEqual(f.title:GetText(), "Search Master")
    W.ToggleFold()
    assertFalse(f.strip:IsShown(), "no strip after test mode ended")
end)

-- TS-5 (docs/test-sim/2026-12-14): test mode turned on over a folded window opens the canned set expanded,
-- through TestMode's ShowTestSet -> ShowItem -> expand. Pins today's behavior: it passed before any change.
test("item search fold: test mode turned on over a folded window expands it on the canned set under the strip", function()
    local NS = enabled()
    local W, TM = NS.ItemSearchWindow, NS.TestMode
    W.Open()
    W.ToggleFold()
    assertTrue(W.IsFolded(), "precondition: folded, test mode off")
    assertTrue(NS.ToggleTestMode(), "test mode on")
    local f = W.Frame()
    -- red under: ShowTestSet showing the item without expanding (the canned set behind a title bar)
    assertFalse(W.IsFolded(), "test mode expands it")
    assertTrue(allShown(f), "the body: " .. bodyShown(f))
    assertTrue(f.strip:IsShown(), "the strip under the title bar")
    assertFalse(f.fold:MarkerShown(), "one marker: the strip, no folded word")
    assertEqual(f.title:GetText(), "Search Master", "the title bare")
    assertEqual(W.ShownItem(), TM.FIRST, "the first canned item")
    NS.ToggleTestMode()
end)
