-- tests/test_item_search_fade.lua — the window fade (FF-2; LibKa0s#98, Ka0sAddonsCommonTasks
-- docs/2026-12-15-FADE_AND_FOLDED_MARKER calls C1-C5, C8): the General page's Window tab (three rows,
-- `general.fade`, `general.fadeIn`, `general.fadeOut`), the owner's config the library reads at every
-- show and hide, and the Search Master window's open and close through LibKa0s-Widgets-1.0's fader, its
-- opacity setting the resting alpha a fade-in ends at. The kit runs fades instant; the ramp cases set
-- the library's live mode, step it with FadeStep and put the mode back.
-- Every ForeverDB value is the kit fake's invented data (tests/_kit/mock_foreverdb.lua).

local T = _G.IS_TEST
local test, assertEqual, assertTrue, assertFalse =
    T.test, T.assertEqual, T.assertTrue, T.assertFalse

local FDB = dofile("tests/_kit/mock_foreverdb.lua")

local OWNER = "SearchMaster"   -- the addon's folder, the fade's owner (library-stack-§8)

local function enabled()
    local NS, _, m = T.enableAddon{ mock = function(mm)
        FDB.install(mm, { preset = "present" })
        mm.GetCoinTextureString = function(copper) return ("%dc"):format(copper) end
    end }
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    NS.ForeverDB.Available()   -- ForeverDB loaded (the scheduler loads it; a lookup loads in the harness)
    return NS, m
end

-- Run `fn(NS, W, m)` with the library's fades live (stepped by FadeStep), and put the kit's mode back
-- whatever happens.
local function live(fn)
    local NS, m = enabled()
    local W = NS.Widgets
    W.FadeMode("live")
    local ok, err = pcall(fn, NS, W, m)
    W.FadeFinish()
    W.FadeMode(nil)
    if not ok then error(err, 0) end
end

local function near(a, b) return type(a) == "number" and math.abs(a - b) < 1e-6 end

-- ── the Window tab ──────────────────────────────────────────────────────────────────────────

test("fade: the General page's Window tab carries the three rows, after Master controls and before the skin", function()
    local NS = enabled()
    local at, last = {}, {}
    for i, row in ipairs(NS.Schema) do
        at[row.path] = i
        if row.page == "general" then last[row.group or ""] = i end
    end
    -- red under: no Window tab (the three paths unregistered)
    for _, key in ipairs({ "fade", "fadeIn", "fadeOut" }) do
        local i = at["general." .. key]
        assertTrue(i ~= nil, "general." .. key .. " registered")
        local row = NS.Schema[i]
        assertEqual(row.page, "general", key .. " on the General page")
        assertEqual(row.group, "Window", key .. " on the Window tab")
    end
    assertTrue(at["general.fade"] < at["general.fadeIn"] and at["general.fadeIn"] < at["general.fadeOut"],
        "fade, fade-in, fade-out in that order")
    assertTrue(at["general.fade"] > last[NS.Helpers.MASTER_GROUP], "after Master controls")
    assertTrue(at["general.fadeOut"] < at["skin.source"], "before the Skin tab")
    -- C1: on, 0.2 s in, 0.2 s out
    local g = NS.db.profile.general
    assertEqual(g.fade, true)
    assertEqual(g.fadeIn, 0.2)
    assertEqual(g.fadeOut, 0.2)
    assertEqual(NS.ValidateSchema(), 0, "the rows resolve against the defaults tree")
end)

test("fade: the owner's config is the profile's Window tab, read at every show and hide", function()
    local NS = enabled()
    local W = NS.Widgets
    local on, fin, fout = W.FadeConfig(OWNER)
    assertTrue(on == true and near(fin, 0.2) and near(fout, 0.2), "the defaults")
    NS.SetByPath("general.fadeIn", 0.5)
    NS.SetByPath("general.fade", false)
    on, fin = W.FadeConfig(OWNER)
    -- red under: no W.RegisterFade (the library's defaults whatever the profile says)
    assertFalse(on, "the fade switched off")
    assertTrue(near(fin, 0.5), "the fade-in written")
end)

-- ── the Search Master window ──────────────────────────────────────────────────────────────────

test("fade: the window fades in to its opacity and out to hidden; a second press reverses a fade-out", function()
    live(function(NS, W)
        local ISW = NS.ItemSearchWindow
        NS.SetByPath("alpha", 0.8)
        assertTrue(ISW.Open(), "opened")
        local f = ISW.Frame()
        -- red under: a window shown by a plain Show (no fade)
        assertEqual(W.FadeIsFading(f), "in", "fading in")
        assertEqual(W.FaderOf(f).spec.owner, OWNER, "the addon's own config")
        assertTrue(f:IsShown() and ISW.IsShown(), "shown at once")
        W.FadeStep(1)
        assertTrue(W.FadeIsFading(f) == nil and near(f:GetAlpha(), 0.8), "shown at its opacity")
        ISW.Close()
        assertEqual(W.FadeIsFading(f), "out", "fading out")
        assertTrue(f:IsShown(), "still on screen while it fades")
        -- red under: an IsShown that reads the frame (a press during the fade-out hides it again)
        assertFalse(ISW.IsShown(), "logically hidden from the start of the fade-out")
        W.FadeStep(0.05)
        assertTrue(ISW.Toggle(), "the press opens it")
        assertEqual(W.FadeIsFading(f), "in", "the fade-out reverses")
        W.FadeStep(1)
        assertTrue(f:IsShown() and near(f:GetAlpha(), 0.8), "never hidden, back at its opacity")
        ISW.Close()
        W.FadeStep(1)
        assertFalse(f:IsShown(), "hidden after the fade-out")
        assertTrue(near(f:GetAlpha(), 0.8), "the resting alpha put back on the hidden frame")
    end)
end)

test("fade: 0 s and the setting off show and hide the window at once", function()
    live(function(NS, W)
        local ISW = NS.ItemSearchWindow
        NS.SetByPath("general.fadeIn", 0)
        ISW.Open()
        local f = ISW.Frame()
        assertTrue(W.FadeIsFading(f) == nil and near(f:GetAlpha(), 1), "0 s: shown at once")
        NS.SetByPath("general.fade", false)
        ISW.Close()
        assertTrue(W.FadeIsFading(f) == nil and not f:IsShown(), "off: hidden at once")
    end)
end)

test("fade: an opacity change is the resting alpha the next fade-in ends at", function()
    live(function(NS, W)
        local ISW = NS.ItemSearchWindow
        ISW.Open()
        W.FadeStep(1)
        local f = ISW.Frame()
        NS.SetByPath("alpha", 0.5)
        assertTrue(near(f:GetAlpha(), 0.5), "a shown window takes it at once")
        ISW.Close()
        W.FadeStep(1)
        ISW.Open()
        W.FadeStep(1)
        -- red under: no resting alpha told to the fader (no spec.alpha and a bare SetAlpha: the stale 1)
        assertTrue(near(f:GetAlpha(), 0.5), "the fade-in ends at the opacity setting")
    end)
end)

-- ── the library's windows ───────────────────────────────────────────────────────────────────

test("fade: the debug console follows the Window tab", function()
    live(function(NS, W)
        NS.SetByPath("general.fade", false)
        NS.DebugLog:Show()
        -- red under: no W.RegisterFade (the console fades with the library's defaults)
        assertEqual(W.FadeActive(), 0, "no fade with the setting off")
        NS.DebugLog:Hide()
        NS.SetByPath("general.fade", true)
        NS.DebugLog:Show()
        assertEqual(W.FadeActive(), 1, "the console fades in with it on")
    end)
end)

-- ── test mode's edges through the fade (docs/test-sim/2026-12-16 TS-1) ─────────────────────

-- A characterization case: it passes on the code it was written against, and pins the order the
-- preview-mode marker rule needs (nothing canned on screen without the strip while the window fades).
test("fade: test mode opens the window through the fader, and its end fades out the window it opened with nothing canned on it", function()
    live(function(NS, W, m)
        local ISW, TM = NS.ItemSearchWindow, NS.TestMode
        assertFalse(ISW.IsShown(), "precondition: the window closed")
        assertTrue(NS.ToggleTestMode(), "on")
        local f = ISW.Frame()
        -- red under: test mode opening the window with a bare Show (no fade-in)
        assertEqual(W.FadeIsFading(f), "in", "on: the window fades in")
        assertTrue(f.strip:IsShown(), "on: the strip, from the first frame of the fade")
        assertEqual(ISW.ShownItem(), TM.FIRST, "on: the canned set")
        W.FadeStep(1)
        assertFalse(NS.ToggleTestMode(), "off")
        -- red under: test mode's end hiding the window with a bare Hide (no fade-out)
        assertEqual(W.FadeIsFading(f), "out", "off: the window it opened fades out")
        assertTrue(f:IsShown(), "still on screen while it fades")
        -- red under: the canned item or the strip outliving the start of the fade-out
        assertFalse(f.strip:IsShown(), "off: the strip gone at the start of the fade-out")
        assertEqual(ISW.ShownItem(), nil, "off: nothing canned while it fades")
        W.FadeStep(1)
        assertFalse(f:IsShown(), "hidden after the fade-out")

        -- on during a fade-out: openedForTest reads the logical state, so the fade reverses
        NS.ToggleTestMode()
        W.FadeStep(1)
        NS.ToggleTestMode()
        W.FadeStep(0.05)
        assertEqual(W.FadeIsFading(f), "out", "precondition: mid fade-out")
        assertTrue(NS.ToggleTestMode(), "on again during the fade-out")
        -- red under: an openedForTest that reads the frame (still shown, so no Show: it fades out)
        assertEqual(W.FadeIsFading(f), "in", "the fade-out reverses")
        assertTrue(f.strip:IsShown() and ISW.ShownItem() == TM.FIRST, "the canned set back under the strip")
        W.FadeStep(1)
        assertTrue(f:IsShown(), "never hidden")

        -- combat ends it: the window it opened fades out, with no error and nothing canned
        m.inCombat = true
        local ok, err = pcall(m.fireEvent, "PLAYER_REGEN_DISABLED")
        m.inCombat = false
        assertTrue(ok, "combat start raises nothing: " .. tostring(err))
        assertFalse(NS.IsTestMode(), "combat ends test mode")
        assertEqual(W.FadeIsFading(f), "out", "combat: the window it opened fades out")
        assertFalse(f.strip:IsShown(), "combat: no strip")
        assertEqual(ISW.ShownItem(), nil, "combat: nothing canned")
        W.FadeStep(1)
        assertFalse(f:IsShown(), "hidden after the fade-out")
    end)
end)
