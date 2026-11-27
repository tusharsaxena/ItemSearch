-- tests/test_window.lua — the Item Search window: chrome, lock, position, test mode and its strip.
local T = _G.IS_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

local function fresh()
    if NS.IsTestMode() then NS.ToggleTestMode() end
    NS.Window.Hide()
end

test("window: Show builds a toplevel, clamped window in the layers table's strata, Escape-closable", function()
    fresh()
    NS.Window.Show()
    local f = NS.Window.Frame()
    assertTrue(NS.Window.IsShown(), "shown")
    assertEqual(f:GetFrameStrata(), NS.Constants.LAYERS.STRATA.WINDOW)
    local found = false
    for _, name in ipairs(M.UISpecialFrames) do if name == NS.Window.FRAME_NAME then found = true end end
    assertTrue(found, "registered in UISpecialFrames")
    NS.Window.Hide()
    assertFalse(NS.Window.IsShown(), "hidden")
end)

test("window: the title-bar marks are lock, settings, close, left to right (standalone-windows)", function()
    fresh()
    NS.Window.Show()
    local hb = NS.Window.Frame().headerButtons
    assertEqual(table.concat(hb.order, ","), "lock,settings,close")
    NS.Window.Hide()
end)

test("window: the lock mark writes `locked` through the seam, and the lock holds the drag", function()
    fresh()
    NS.Window.Show()
    local f = NS.Window.Frame()
    local realMovable, movable = f.SetMovable, nil
    f.SetMovable = function(_, on) movable = on end
    local lock = f.headerButtons.extras.lock
    lock:GetScript("OnClick")(lock, "LeftButton")
    local locked, heldMovable = NS.GetSetting("locked"), movable
    lock:GetScript("OnClick")(lock, "LeftButton")
    f.SetMovable = realMovable
    NS.Window.Hide()
    assertTrue(locked == true, "the mark locked the window")
    assertFalse(heldMovable, "a locked window is not movable")
    assertTrue(NS.GetSetting("locked") == false, "a second click unlocks")
    assertTrue(movable, "unlocked, it moves")
end)

test("window: a drag's end stores the drop point, and Reset position clears it", function()
    fresh()
    NS.Window.Show()
    local f = NS.Window.Frame()
    local realGetPoint = f.GetPoint
    f.GetPoint = function() return "TOPLEFT", M.UIParent, "TOPLEFT", 40, -50 end
    f:GetScript("OnDragStop")(f)
    f.GetPoint = realGetPoint
    local p = NS.db.profile.window.point
    NS.Window.ResetPosition()
    NS.Window.Hide()
    assertEqual(p and p.point, "TOPLEFT")
    assertEqual(p and p.x, 40)
    assertEqual(NS.db.profile.window.point, false)
end)

test("window: test mode opens the window with the strip, and turning it off takes both down", function()
    -- red under: a Render that never shows the strip, or a ToggleTestMode that leaves the window up
    fresh()
    NS.ToggleTestMode()
    local f = NS.Window.Frame()
    assertTrue(NS.Window.IsShown(), "test mode showed the window")
    assertTrue(f.strip ~= nil and f.strip:IsShown(), "the test strip shows under the title bar")
    assertTrue(f.body:GetText():find("Sample", 1, true) ~= nil, "the sample line: " .. tostring(f.body:GetText()))
    NS.ToggleTestMode()
    assertFalse(NS.Window.IsShown(), "test mode took down the window it opened")
    assertFalse(f.strip:IsShown(), "the strip hides with test mode")
end)

test("window: combat ends test mode (preview-mode)", function()
    fresh()
    NS.ToggleTestMode()
    NS.addon:OnEnterCombat()
    assertFalse(NS.IsTestMode(), "combat ended test mode")
    assertFalse(NS.Window.IsShown(), "and took down the window it opened")
end)

test("window: test mode refuses to start in combat", function()
    fresh()
    local real = M.InCombatLockdown
    M.InCombatLockdown = function() return true end
    M.__resetPrinted()
    NS.ToggleTestMode()
    M.InCombatLockdown = real
    assertFalse(NS.IsTestMode(), "test mode started in combat")
    assertTrue(table.concat(M.__printed(), "\n"):find("cannot start in combat", 1, true) ~= nil, "the refusal line")
end)

test("window: Master scale and opacity reach the window", function()
    fresh()
    NS.Window.Show()
    local f = NS.Window.Frame()
    local realScale, scale = f.SetScale, nil
    f.SetScale = function(_, v) scale = v end
    NS.SetByPath("scale", 1.25)
    NS.SetByPath("alpha", 0.5)
    local alpha = f:GetAlpha()
    f.SetScale = realScale
    NS.SetByPath("scale", 1)
    NS.SetByPath("alpha", 1)
    NS.Window.Hide()
    assertEqual(scale, 1.25)
    assertEqual(alpha, 0.5)
end)
