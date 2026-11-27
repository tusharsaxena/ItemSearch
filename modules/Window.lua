local addonName, NS = ...
-- modules/Window.lua — NS.Window, the Item Search window: a movable, non-secure standalone window
-- (standalone-windows) with the skin's shell, the title-bar marks (lock, settings, close), the test
-- strip docked under the title bar, and the Show window key binding (launcher-§6). The body is the
-- scaffold's: an empty-state line, or test mode's sample line. The search itself arrives with the
-- Item Search port.
--
-- LOAD-BEARING: creates the binding button and publishes NS.BINDINGS at FILE SCOPE, read by
-- settings/General.lua's Keybindings tab at FILE SCOPE (the # Modules -> # Settings order).

NS.Window = NS.Window or {}
local W = NS.Window
local L, C = NS.L, NS.Constants
local LAYERS = C.LAYERS
local Perf = NS.Perf

W.FRAME_NAME = "ItemSearchWindow"
W.WIDTH, W.HEIGHT = 520, 360
-- An 18 px mark centered on the 30 px title band, 1 px in, when no skin band places it.
W.TITLE_MARK_Y = -7
-- The title band's bottom below the window's top when no band is measured (1 px inset + 30 px).
W.TITLE_BOTTOM = 31

local frame

-- ---------------------------------------------------------------------------------------------
-- Geometry: the drop point is drag-only state no control sets (architecture-§5's named-owner
-- rule). This module is its one owner; savePoint (a drag's end) and W.ResetPosition (Master
-- controls' Reset position) are its only writers, at profile.window.point.
-- ---------------------------------------------------------------------------------------------

local function storedPoint()
    local w = NS.db and NS.db.profile.window
    local p = type(w) == "table" and w.point
    if type(p) == "table" then return p end
    return { point = "CENTER", relPoint = "CENTER", x = 0, y = 0 }
end

local function savePoint()
    local point, _, relPoint, x, y = frame:GetPoint(1)
    if type(point) ~= "string" or not NS.db then return end
    NS.db.profile.window.point = { point = point, relPoint = relPoint or point, x = x or 0, y = y or 0 }
end

local function applyPoint()
    local p = storedPoint()
    frame:ClearAllPoints()
    frame:SetPoint(p.point, UIParent, p.relPoint or p.point, p.x or 0, p.y or 0)
end

local function onDragStart(self)
    if NS.GetSetting("locked") then return end
    self:StartMoving()
end

local function onDragStop(self)
    self:StopMovingOrSizing()
    savePoint()
end

--- The header's lock mark: the same seam `/is lock`, `/is unlock` and the launcher's Locked write.
local function toggleLock()
    NS.SetByPath("locked", not NS.GetSetting("locked"))
end

-- ---------------------------------------------------------------------------------------------
-- Chrome
-- ---------------------------------------------------------------------------------------------

--- The title bar a mode strip docks under: the skin's band, or with no skin library a bare frame of
--- the same rect that draws nothing and takes no mouse.
local function titleBar()
    local band = NS.Skin.Band and NS.Skin.Band(frame)
    if type(band) == "table" then return band end
    local bar = CreateFrame("Frame", nil, frame)
    bar:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
    bar:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -1, -1)
    bar:SetHeight(W.TITLE_BOTTOM - 1)
    bar:EnableMouse(false)
    return bar
end

local function buildTitleMarks()
    local hb = NS.Widgets.HeaderButtons(frame, {
        owner = addonName, frame = frame, point = "TOPRIGHT", y = W.TITLE_MARK_Y,
        makeClose = NS.MakeCloseButton, close = function() W.Hide() end,
        settingsTip = L["Open the settings panel"],
        extras = {
            { key = "lock", icon = "lock", glyph = "L", onClick = toggleLock,
              tip = L["Lock or unlock the window"] },
        },
    })
    if not hb then
        -- No Widgets library: a plain close through the one wrapper, and no other mark.
        local close = NS.MakeCloseButton(frame, function() W.Hide() end)
        if close then close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -6, W.TITLE_MARK_Y) end
        hb = { close = close, extras = {}, right = {} }
    end
    frame.headerButtons, frame.lockButton = hb, hb.extras.lock
    local level = frame:GetFrameLevel() + LAYERS.LEVEL.CHROME
    for _, e in ipairs(hb.right or {}) do e.frame:SetFrameLevel(level) end
    local gap = NS.Widgets.HEADER and NS.Widgets.HEADER.GAP or 6
    NS.Skin.Header(frame, { title = frame.title, align = "CENTER", right = hb.right, gap = gap })
    if not frame.title:GetPoint(1) then frame.title:SetPoint("TOP", frame, "TOP", 0, W.TITLE_MARK_Y) end
end

local function buildChrome()
    frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.title:SetText(C.BRAND)
    NS.Skin.Shell(frame)
    NS.Skin.Text(frame.title, "title")
    buildTitleMarks()
    frame.titleBar = titleBar()
    -- The test-mode marker (preview-mode): a localized text band, readable without hovering, docked
    -- by the library directly under the title bar, full width.
    frame.strip = NS.Widgets.TestStrip(frame, {
        text  = L["Test mode: the window shows sample content."],
        owner = addonName,
        onEnd = function() NS.ToggleTestMode() end,
        dock = "title", titleBar = frame.titleBar, window = frame,
    })
    if frame.strip then
        frame.strip:SetFrameLevel(frame:GetFrameLevel() + LAYERS.LEVEL.OVERLAY)
        frame.strip:Hide()
    end
    frame.body = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.body:SetPoint("CENTER", frame, "CENTER", 0, 0)
    frame.body:SetWidth(W.WIDTH - 40)
    NS.Skin.Text(frame.body, "muted")
end

local function onHide()
    -- Popups close with their opener (frame-layering-§4).
    if NS.Widgets.CloseMenu then NS.Widgets.CloseMenu() end
end

local function build()
    if frame then return frame end
    frame = CreateFrame("Frame", W.FRAME_NAME, UIParent, "BackdropTemplate")
    frame:SetSize(W.WIDTH, W.HEIGHT)
    frame:SetFrameStrata(LAYERS.STRATA.WINDOW)
    frame:SetToplevel(true)
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:SetMovable(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", onDragStart)
    frame:SetScript("OnDragStop", onDragStop)
    buildChrome()
    -- Escape closes it, as every standalone window does.
    UISpecialFrames[#UISpecialFrames + 1] = W.FRAME_NAME
    frame:Hide()
    frame:SetScript("OnHide", onHide)
    W.ApplySettings()
    return frame
end

-- ---------------------------------------------------------------------------------------------
-- The body
-- ---------------------------------------------------------------------------------------------

--- One pass over the window body: the strip (or, with no strip, the title's mode word) and the
--- body line for the current mode.
function W.Render()
    if not frame then return end
    local t0 = Perf.on and debugprofilestop()
    local test = NS.IsTestMode()
    if frame.strip then frame.strip:SetShown(test) end
    local word = test and not frame.strip and L["Test mode"] or nil
    frame.title:SetText(word and L["%s - %s"]:format(C.BRAND, word) or C.BRAND)
    frame.body:SetText(test and L["Sample content: an item opened in test mode would show here."]
        or L["No item shown."])
    if t0 then Perf.Note("windowRender", debugprofilestop() - t0) end
    NS.Debug("Window", "render test=%s", test)
end

-- ---------------------------------------------------------------------------------------------
-- The surface
-- ---------------------------------------------------------------------------------------------

--- Re-apply the stored scale, opacity, lock and position.
function W.ApplySettings()
    if not (frame and NS.db) then return end
    frame:SetScale(NS.GetSetting("scale") or 1)
    frame:SetAlpha(NS.GetSetting("alpha") or 1)
    local locked = NS.GetSetting("locked") == true
    frame:SetMovable(not locked)
    local lock = frame.lockButton
    if lock and lock.icon then lock.icon:SetTexture(NS.Icon(locked and "lock" or "unlock")) end
    applyPoint()
end

--- The window frame, or nil before the first show (the suites and the skin-switch test read it).
function W.Frame() return frame end

function W.IsShown() return frame ~= nil and frame:IsShown() == true end

--- Show the window. Refused while stood down, through the one refusal helper.
function W.Show()
    local refusal = NS.StoodDownRefusal()
    if refusal then NS.Print(refusal) return false end
    build():Show()
    W.Render()
    return true
end

function W.Hide()
    if frame then frame:Hide() end
end

--- `/is toggle`, the launcher's Show window entry (toggleWindow) and the key binding.
function W.Toggle()
    local refusal = NS.StoodDownRefusal()
    if refusal then NS.Print(refusal) return false end
    if W.IsShown() then W.Hide() return false end
    return W.Show()
end

--- Master controls' Reset position: the drop point back to the screen's center.
function W.ResetPosition()
    if NS.db then NS.db.profile.window.point = false end
    if frame then applyPoint() end
end

--- The stand-down: the window comes down with the addon (slash-commands-§7).
function W.StandDown()
    W.Hide()
end

-- Test mode shows or clears the sample content (core/ItemSearch.lua sends the message).
W.__ev = NS.NewBusTarget()
if W.__ev then
    W.__ev:RegisterMessage(NS.MSG.TEST_MODE_CHANGED, function() W.Render() end)
end

-- ---------------------------------------------------------------------------------------------
-- The Show window key binding (launcher-§6). The button name is permanent: the client stores the
-- player's key against it, so a rename unbinds every player's key. Plain (no secure template),
-- hidden, one toggle per press; its click runs W.Toggle, which refuses while stood down exactly as
-- `/is toggle` does.
-- ---------------------------------------------------------------------------------------------
W.TOGGLE_BUTTON = "ItemSearchToggleWindow"
do
    local button = CreateFrame("Button", W.TOGGLE_BUTTON, UIParent)
    button:RegisterForClicks("AnyDown")
    button:SetScript("OnClick", function() W.Toggle() end)
    button:Hide()
    W.__toggleButton = button   -- the binding suites drive it by reference
    BINDING_HEADER_ITEMSEARCH = C.BRAND
    local command = ("CLICK %s:LeftButton"):format(W.TOGGLE_BUTTON)
    rawset(_G, "BINDING_NAME_" .. command, L["Toggle Item Search window"])
    NS.BINDINGS = { { command = command, tooltip = L["Shows or hides the Item Search window."] } }
end
