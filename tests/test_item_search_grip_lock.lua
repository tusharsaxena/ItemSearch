-- tests/test_item_search_grip_lock.lua — a locked Search Master window hides its resize grip and its corner
-- does not resize (R8B-GRIP: the owner's ruling of 2026-12-16, standalone-windows "Locking", anti-pattern
-- #135; LibKa0s Core 22's MakeResizable `isLocked`, WidgetsHeader 7's Fold). The grip reads the same
-- `locked` setting the title-bar drag reads, and every lock route (the lock mark, the Lock frame row,
-- `/sm lock` and `/sm unlock`, the launcher's Locked, a profile switch, Reset all) reaches ISW.ApplySettings,
-- whose applyLook syncs it. Every ForeverDB value is the kit fake's invented data.

local T = _G.IS_TEST
local test, assertEqual, assertTrue, assertFalse =
    T.test, T.assertEqual, T.assertTrue, T.assertFalse

local FDB = dofile("tests/_kit/mock_foreverdb.lua")
local IDS = FDB.IDS

local function enabled()
    local NS, _, m = T.enableAddon{ mock = function(mm)
        FDB.install(mm, { preset = "present" })
        mm.GetCoinTextureString = function(copper) return ("%dc"):format(copper) end
    end }
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    NS.ForeverDB.Available()   -- ForeverDB loaded (the scheduler loads it; a lookup loads in the harness)
    return NS, m
end

local function press(f)
    local before = f.__sizingCount or 0
    f.resizeGrip:__fire("OnMouseDown", "LeftButton")
    local started = (f.__sizingCount or 0) > before
    f.resizeGrip:__fire("OnMouseUp", "LeftButton")
    return started
end

-- ── characterization: the unlocked window ───────────────────────────────────────────────────

test("item search grip lock: unlocked, the grip shows and a press starts sizing", function()
    local NS = enabled()
    local W = NS.ItemSearchWindow
    W.ShowItem(IDS.blade)
    local f = W.Frame()
    assertFalse(NS.GetSetting("locked") == true, "the default is unlocked")
    assertTrue(f.resizeGrip:IsShown(), "the grip shows")
    assertTrue(press(f), "a press sizes the window")
end)

-- ── the lock hides the grip (R8B-GRIP) ──────────────────────────────────────────────────────

test("item search grip lock: locking hides the grip and refuses a press; unlocking gives both back", function()
    local NS = enabled()
    local W = NS.ItemSearchWindow
    W.ShowItem(IDS.blade)
    local f = W.Frame()
    NS.SetByPath("locked", true)
    -- red under: the pre-R8B window (no isLocked: the grip stays shown and still sizes when locked)
    assertFalse(f.resizeGrip:IsShown(), "locked: no grip")
    assertFalse(press(f), "locked: the corner does not resize")
    assertFalse(f._sizing == true, "a refused press leaves no drag in progress")
    assertTrue(f.resizeGrip:IsLocked(), "the grip reads the lock")
    NS.SetByPath("locked", false)
    assertTrue(f.resizeGrip:IsShown(), "unlocked: the grip is back")
    assertTrue(press(f), "unlocked: it sizes again")
end)

test("item search grip lock: the lock mark and /sm lock reach the grip", function()
    local NS = enabled()
    local W = NS.ItemSearchWindow
    W.ShowItem(IDS.blade)
    local f = W.Frame()
    f.lockButton:__fire("OnClick", "LeftButton")
    -- red under: the pre-R8B window (the mark locked the drag only)
    assertTrue(NS.GetSetting("locked") == true, "the mark locks")
    assertFalse(f.resizeGrip:IsShown(), "the mark hides the grip")
    f.lockButton:__fire("OnClick", "LeftButton")
    assertTrue(f.resizeGrip:IsShown(), "and gives it back")
    NS.Slash:OnSlash("lock")
    assertFalse(f.resizeGrip:IsShown(), "/sm lock hides it")
    NS.Slash:OnSlash("unlock")
    assertTrue(f.resizeGrip:IsShown(), "/sm unlock shows it")
end)

test("item search grip lock: a profile switch to a locked profile hides the grip", function()
    local NS = enabled()
    local W = NS.ItemSearchWindow
    W.ShowItem(IDS.blade)
    local f = W.Frame()
    NS.db.profile.locked = true   -- the profile's stored lock, as a switch brings it
    W.ApplySettings()
    -- red under: the pre-R8B window (the settings pass never touched the grip)
    assertFalse(f.resizeGrip:IsShown(), "the locked profile's window has no grip")
    NS.db.profile.locked = false
    W.ApplySettings()
    assertTrue(f.resizeGrip:IsShown(), "an unlocked profile gives it back")
end)

test("item search grip lock: fold and expand while locked keep the grip hidden", function()
    local NS = enabled()
    local W = NS.ItemSearchWindow
    W.ShowItem(IDS.blade)
    local f = W.Frame()
    NS.SetByPath("locked", true)
    W.ToggleFold()
    assertTrue(W.IsFolded(), "folded")
    assertFalse(f.resizeGrip:IsShown(), "no grip folded")
    W.ToggleFold()
    assertFalse(W.IsFolded(), "expanded")
    -- red under: the pre-R8B window (the fold's expand showed the grip back)
    assertFalse(f.resizeGrip:IsShown(), "expanded while locked: still no grip")
    assertFalse(press(f), "and no sizing")
    NS.SetByPath("locked", false)
    assertTrue(f.resizeGrip:IsShown(), "unlocked: the grip is back")
end)

test("item search grip lock: locked while closed, the window opens with no grip", function()
    local NS = enabled()
    local W = NS.ItemSearchWindow
    W.ShowItem(IDS.blade)
    local f = W.Frame()
    W.Close()
    assertFalse(W.IsShown(), "closed")
    NS.SetByPath("locked", true)
    W.Open()
    assertTrue(W.IsShown(), "open again")
    -- red under: the pre-R8B window (the grip was shown at build and never hidden)
    assertFalse(f.resizeGrip:IsShown(), "opened locked: no grip")
    assertFalse(press(f), "and the corner does not resize")
    W.Close()
    NS.SetByPath("locked", false)
    W.Open()
    assertTrue(f.resizeGrip:IsShown(), "opened unlocked: the grip")
end)

test("item search grip lock: a window first built locked has no grip", function()
    local NS = enabled()
    local W = NS.ItemSearchWindow
    NS.db.profile.locked = true
    W.ShowItem(IDS.blade)
    local f = W.Frame()
    -- red under: the pre-R8B window (the build showed the grip)
    assertFalse(f.resizeGrip:IsShown(), "built locked: no grip")
    assertEqual(f:GetWidth(), 1180, "the size is the saved one")
end)

-- docs/test-sim/2026-12-16 TS-2: test mode turned on over a folded window expands it through
-- ShowTestSet -> ShowItem -> expand, a route apart from the minimize mark. A characterization case:
-- it passes on the code it was written against.
test("item search grip lock: test mode turned on over a folded, locked window expands it with no grip", function()
    local NS = enabled()
    local W = NS.ItemSearchWindow
    W.ShowItem(IDS.blade)
    local f = W.Frame()
    NS.SetByPath("locked", true)
    W.ToggleFold()
    assertTrue(W.IsFolded(), "precondition: folded")
    assertTrue(NS.ToggleTestMode(), "test mode on")
    assertFalse(W.IsFolded(), "test mode expands the fold")
    assertTrue(f.strip:IsShown(), "the strip under the title bar")
    -- red under: an expand route that shows the grip back (a fold built with gripShown = true, or a
    -- ShowItem that calls grip:Show())
    assertFalse(f.resizeGrip:IsShown(), "expanded by test mode while locked: no grip")
    assertFalse(press(f), "and no sizing")
    assertFalse(NS.ToggleTestMode(), "test mode off")
    NS.SetByPath("locked", false)
    assertTrue(f.resizeGrip:IsShown(), "unlocked: the grip is back")
end)
