local addonName, NS = ...
-- core/SkinSetup.lua — the LibKa0s-Skin-1.0 seam (skinning): registers this addon as a skin owner
-- at file load, publishes NS.Skin, and holds the stored choice, the first-run skin picker and the
-- `skin` verb's act.
--
-- LOAD-BEARING: RegisterOwner runs at FILE LOAD, before EllesmereUI dispatches; NS.DEFAULT_SKIN is
-- read by defaults/Profile.lua and the option lists by settings/General.lua, both at file load.

local Skin = LibStub and LibStub("LibKa0s-Skin-1.0", true)

local SOURCE_PATH, SKIN_PATH = "skin.source", "skin.skin"
local PANEL_PATH, FONTS_PATH = "skin.ignorePanel", "skin.ignoreFonts"
local FONT_PATH, TEXTURE_PATH = "skin.font", "skin.texture"
local OUTLINE_PATH = "skin.outline"
local PICKER_PATH = "skin.pickerSeen"
local DEFAULT = "ka0s"

-- The library answers the per-client default (skinning-§2): WoW Forever on this client. The addon
-- never asks which client it is on.
NS.DEFAULT_SKIN = (Skin and type(Skin.DefaultSkin) == "function") and Skin:DefaultSkin() or DEFAULT

NS.SKIN_SOURCE_OPTIONS = {
    { value = "ka0s", text = NS.L["Ka0s skins"] },
    { value = "eui",  text = "EllesmereUI" },
}
NS.SKIN_OUTLINE_OPTIONS = {
    { value = "all", text = NS.L["All text"] },
    { value = "hud", text = NS.L["HUD text only"] },
    { value = "off", text = NS.L["Off"] },
}
NS.SKIN_OPTIONS = {}
if Skin and type(Skin.Skins) == "function" then
    for _, def in ipairs(Skin:Skins()) do
        NS.SKIN_OPTIONS[#NS.SKIN_OPTIONS + 1] = { value = def.key, text = def.label or def.key }
    end
end
if #NS.SKIN_OPTIONS == 0 then NS.SKIN_OPTIONS[1] = { value = DEFAULT, text = NS.L["Ka0s Default"] } end

-- The owner tokens (LibKa0s-Skin-1.0's owner tokens): each `default` is the value Ka0s Default
-- draws, each `follow` the nearest library ROLE token, so every other skin, and the eui source,
-- draws it in its own palette. The verdict tones (C.TONE_TOKEN) read them, and so do the tooltip
-- block's hint and rule, the window's idle labels and the flat button's box.
NS.SKIN_TOKENS = {
    ["is.upgrade"]   = { default = { 0.30, 0.85, 0.40, 1 }, follow = "sem.good" },
    ["is.sidegrade"] = { default = { 1.00, 0.96, 0.42, 1 }, follow = "sem.statusWarn" },
    ["is.downgrade"] = { default = { 1.00, 0.36, 0.32, 1 }, follow = "sem.bad" },
    ["is.offer"]     = { default = { 0.35, 0.82, 0.95, 1 }, follow = "sem.info" },
    ["is.cantUse"]   = { default = { 0.72, 0.36, 0.34, 1 }, follow = "sem.badAlt" },
    ["is.notWanted"] = { default = { 0.55, 0.55, 0.58, 1 }, follow = "sem.neutral" },
    -- A Sell's Auction answer on the badge: a periwinkle blue apart from Keep's green, Hold's
    -- yellow, Vendor's amber and Toss's gray; it follows the Warband binding's blue.
    ["is.auction"]   = { default = { 0.55, 0.62, 1.00, 1 }, follow = "sem.boundWarband" },
    ["is.urgent"]    = { default = { 1.00, 0.65, 0.15, 1 }, follow = "sem.warn" },
    ["is.statGain"]  = { default = { 0.42, 0.74, 0.46, 1 }, follow = "sem.good" },
    ["is.plain"]     = { default = { 0.92, 0.92, 0.92, 1 }, follow = "text.body" },
    ["is.idle"]      = { default = { 0.62, 0.62, 0.64, 1 }, follow = "text.muted" },
    ["is.tipHint"]   = { default = { 0.62, 0.62, 0.64, 1 }, follow = "gtip.muted" },
    ["is.tipLabel"]  = { default = { 0.80, 0.68, 0.36, 1 }, follow = "gtip.title" },
    -- A quest in your log on the creature block (and the drops it needs): orange, beside the quest marks.
    ["is.inLog"]     = { default = { 1.00, 0.69, 0.00, 1 }, follow = "sem.warn" },
    -- An In your log objective line's progress (ItemSearch#17, IS17-1, the owner's option A, 2026-12-24):
    -- 0/Y soft red (#ff8080), X/Y pale yellow (#ffe680), Y/Y light green (#7dff7d, paler than a ready
    -- title's green), "turn in" light blue (#80d8ff). Top drops' "for <quest>" line takes them too.
    ["is.objTodo"]     = { default = { 1.00, 128 / 255, 128 / 255, 1 }, follow = "sem.bad" },
    ["is.objProgress"] = { default = { 1.00, 230 / 255, 128 / 255, 1 }, follow = "sem.statusWarn" },
    ["is.objDone"]     = { default = { 125 / 255, 1.00, 125 / 255, 1 }, follow = "sem.good" },
    ["is.objTurnIn"]   = { default = { 128 / 255, 216 / 255, 1.00, 1 }, follow = "sem.info" },
    -- The tooltip block's hairline separator: a dim gold under Ka0s Default, every other skin's divider.
    ["is.tipRule"]   = { default = { 0.55, 0.46, 0.25, 0.9 }, follow = "divider" },
    -- The flat text button's fill and edge (NS.Chrome.TextButton).
    ["is.btnBg"]     = { default = { 0.12, 0.12, 0.14, 1 }, follow = "btn.bg" },
    ["is.btnBorder"] = { default = { 0.24, 0.24, 0.27, 0.85 }, follow = "btn.border" },
}

--- A color token's components as a call site writes them: r, g, b for an opaque color and r, g,
--- b, a otherwise. nil for a token the skin leaves alone. Read through NS.Skin at call time.
function NS.SkinColor(name)
    local r, g, b, a = NS.Skin.Color(name)
    if r == nil then return nil end
    if a == nil or a == 1 then return r, g, b end
    return r, g, b, a
end

--- True while Ignore settings panel is applied for this owner (Skin:GetIgnore).
function NS.SkinPanelIgnored()
    if not Skin or type(Skin.GetIgnore) ~= "function" then return false end
    return (Skin:GetIgnore(addonName)) == true
end

-- The Ka0s Default values of the library tokens a settings-panel surface reads while the panel
-- keeps the client's look.
local PANEL_FALLBACK = { ["text.body"] = { 0.9, 0.9, 0.9, 1 } }

--- NS.SkinColor for a surface ON THE SETTINGS PANEL: the skin's while the panel is skinned, the Ka0s
--- Default value while it is ignored.
function NS.SkinPanelColor(name)
    local c = NS.SkinPanelIgnored() and PANEL_FALLBACK[name]
    if not c then return NS.SkinColor(name) end
    return c[1], c[2], c[3]
end

-- The six qualities the skin schema names; every other quality is the client's color.
local QUALITY_TOKEN = { [0] = "q.poor", "q.common", "q.uncommon", "q.rare", "q.epic", "q.legendary" }

--- An item quality's r, g, b: the skin's q.* token, else the client's ITEM_QUALITY_COLORS; nil for
--- a quality neither colors.
function NS.QualityColor(q)
    local name = QUALITY_TOKEN[q]
    if name then
        local r, g, b = NS.Skin.Color(name)
        if r ~= nil then return r, g, b end
    end
    local c = ITEM_QUALITY_COLORS and q ~= nil and ITEM_QUALITY_COLORS[q]
    if c then return c.r, c.g, c.b end
    return nil
end

--- Fill C.TONE from the tokens C.TONE_TOKEN names, IN PLACE, so a surface that indexes C.TONE[key]
--- at paint time draws the skin's color. Run at load and first on every skin switch.
function NS.RefillPalette()
    local C = NS.Constants
    if not (C and C.TONE_TOKEN and C.TONE) then return end
    for key, token in pairs(C.TONE_TOKEN) do
        local t = C.TONE[key]
        local r, g, b = NS.Skin.Color(token)
        if t and r ~= nil then t.r, t.g, t.b = r, g, b end
    end
end

-- Surfaces this addon paints itself, each with the function that paints it (weak-keyed).
local painted = setmetatable({}, { __mode = "k" })

--- Paint `target` with `paint(target)` now, and again after every skin switch. Answers `target`.
function NS.SkinPaint(target, paint)
    if type(target) ~= "table" or type(paint) ~= "function" then return target end
    painted[target] = paint
    paint(target)
    return target
end

--- Re-run every recorded host paint (the skin-switch listener, and a suite's handle).
function NS.SkinRepaint()
    for target, paint in pairs(painted) do paint(target) end
end

--- The skin's monospace face as a font path: its `font.mono` key through LibSharedMedia, else
--- core/Constants.lua's FONT_MONO. Every Ka0s skin's `font.mono` carries the verdict glyphs.
function NS.SkinMonoFont()
    local key = NS.Skin.Token("font.mono")
    local path
    if type(key) == "string" and key ~= "" then
        local LSM = LibStub and LibStub("LibSharedMedia-3.0", true)
        path = (LSM and LSM:Fetch("font", key, true)) or (NS.MediaFont and NS.MediaFont(key))
    end
    return path or NS.Constants.FONT_MONO
end

--- The skin's body face as a font path: its `font.body` key through LibSharedMedia (or the shipped
--- face of that name), else the skin facade's GetFont, else the client's standard font; the
--- client's standard font while this owner ignores fonts. The verdict
--- badge's text (modules/ItemSearchTip.lua) draws in it at its own size.
function NS.SkinBodyFont()
    -- Ignore fonts (skinning-§3): the client's face, under every skin.
    if Skin and type(Skin.GetIgnore) == "function" and select(2, Skin:GetIgnore(addonName)) == true then
        return STANDARD_TEXT_FONT
    end
    local key = NS.Skin.Token("font.body")
    local path
    if type(key) == "string" and key ~= "" then
        local LSM = LibStub and LibStub("LibSharedMedia-3.0", true)
        path = (LSM and LSM:Fetch("font", key, true)) or (NS.MediaFont and NS.MediaFont(key))
    end
    if not path and type(NS.Skin.GetFont) == "function" then path = NS.Skin.GetFont() end
    return type(path) == "string" and path or STANDARD_TEXT_FONT
end

-- AceGUI keeps ONE callback per event name (options-ui-§19): without the library's chain the host's
-- work takes the callback.
local function releaseByCallback(widget, fn)
    if type(widget) ~= "table" or type(fn) ~= "function" or type(widget.SetCallback) ~= "function" then
        return nil
    end
    widget:SetCallback("OnRelease", function(w) fn(w) end)
    return fn
end

local function stored(path)
    if not (NS.db and NS.GetSetting) then return nil end
    return NS.GetSetting(path)
end

local function storedKey(v)
    if type(v) == "string" and v ~= "" then return v end
    return ""
end

--- The stored skin choice: source, skin.
function NS.SkinChoice()
    return stored(SOURCE_PATH) or DEFAULT, stored(SKIN_PATH) or NS.DEFAULT_SKIN
end

--- The owner's writer: every part goes through the single write seam (architecture-§5).
function NS.WriteSkinChoice(source, skin, ignore, media)
    local set = NS.SetByPath
    if not (NS.db and set) then return end
    if source ~= nil then set(SOURCE_PATH, source) end
    if skin ~= nil then set(SKIN_PATH, skin) end
    if type(ignore) == "table" then
        set(PANEL_PATH, ignore.panel == true)
        set(FONTS_PATH, ignore.fonts == true)
    end
    if type(media) == "table" then
        set(FONT_PATH, storedKey(media.font))
        set(TEXTURE_PATH, storedKey(media.texture))
        if media.outline ~= nil then set(OUTLINE_PATH, media.outline) end
    end
end

-- ---------------------------------------------------------------------------------------------
-- The skin picker: first run on a fresh profile, and the `skin` verb (skinning-§3, §10).
-- Its preview is the test mode, the first of test / unlock / window / console this addon has.
-- ---------------------------------------------------------------------------------------------

local quietClose = false

local function pickerSpec()
    return {
        owner   = addonName,
        get     = NS.SkinChoice,
        set     = NS.WriteSkinChoice,
        page    = "general",
        tab     = "Appearance",
        preview = {
            mode     = "test",
            isActive = function() return NS.IsTestMode() end,
            isShown  = function() return NS.IsTestMode() end,
            enter    = function() if not NS.IsTestMode() then NS.ToggleTestMode() end end,
            exit     = function() if NS.IsTestMode() then NS.ToggleTestMode() end end,
        },
        onClose = function()
            if quietClose or not (NS.db and NS.SetByPath) then return end
            NS.SetByPath(PICKER_PATH, true)
        end,
    }
end
NS.SkinPickerSpec = pickerSpec

--- Take the picker down without marking it seen (a stand-down, a profile switch).
function NS.HideSkinPicker()
    local O = NS.Helpers
    if not (O and type(O.HideSkinPicker) == "function") then return end
    quietClose = true
    local ok, err = pcall(O.HideSkinPicker)
    quietClose = false
    if not ok then error(err, 0) end
end

--- Show the first-run picker when this profile has not closed it yet. Never in combat, never
--- while stood down. Answers the window or nil.
function NS.MaybeShowSkinPicker()
    local O = NS.Helpers
    if not (O and type(O.SkinPicker) == "function" and NS.db) then return nil end
    if NS.IsStoodDown() or NS.GetSetting(PICKER_PATH) == true then
        NS.HideSkinPicker()
        return nil
    end
    if NS.Compat.InCombatLockdown() then return nil end
    return O.SkinPicker(pickerSpec())
end

--- The `skin` verb's act (slash-commands-§2): the library's SkinVerb, or one honest line.
function NS.RunSkinVerb()
    local O = NS.Helpers
    local win, why
    if O and type(O.SkinVerb) == "function" then
        win, why = O.SkinVerb(pickerSpec())
    else
        why = "absent"
    end
    if win == nil and why == "absent" then
        NS.Print(NS.L["%s is unavailable: the LibKa0s library did not load."]:format("/sm skin"))
    end
    return win, why
end

if not Skin then
    -- Degrade, never error: an owner facade answering every member this addon calls, inert.
    local noop = function() end
    local S = { owner = addonName, apiVersion = 3, FROM_SKIN = "@skin" }
    for _, name in ipairs({
        "Shell", "Panel", "Inset", "FadeRegions", "FadeNineSlice", "Button", "WhiteButtonLabel",
        "StateButtonLabel", "EditBox", "Checkbox", "Dropdown", "ScrollBar", "Tab", "SetTabSelection",
        "CloseButton", "PageButton", "SquareIcon", "SortHeaderBar", "Font", "White", "ApplyBarFill",
        "GetAccentColor", "GetPanelColor", "GetFont",
        "TitleBar", "Divider", "Footer", "Card", "Slider", "NavItem", "Drawer", "ListRow", "MenuFrame",
        "Tooltip", "Strip", "Cover", "Text", "ChartStyle", "BarStyle", "IconBorder", "GlowColor",
        "BarTexture", "Mark", "HudTextColor", "HudLabelColor", "BarFillColor", "HudShadow", "BarGloss",
        "HoverArt", "Band", "Header",
    }) do S[name] = noop end
    -- The owner tokens answer their Ka0s Default value, so the verdict tones keep their colors.
    S.Token = function(name) return NS.SKIN_TOKENS[name] and NS.SKIN_TOKENS[name].default or nil end
    S.Color = function(name)
        local c = NS.SKIN_TOKENS[name] and NS.SKIN_TOKENS[name].default
        if c then return c[1], c[2], c[3], c[4] or 1 end
    end
    S.Resolve = function(_, value)
        if value == S.FROM_SKIN then return nil end
        return value
    end
    S.FontFlags = function(value)
        if type(value) == "string" and value ~= S.FROM_SKIN then return value end
        return "OUTLINE"
    end
    S.HudFontSize = function(size)
        local n = tonumber(size)
        return (n and n > 0) and n or 12
    end
    S.MarkText = function(path, size)
        size = size or 14
        return ("|T%s:%d:%d|t"):format(path, size, size)
    end
    S.HudFont = noop
    S.BarBorder = function(style, show, size) return style, show, size end
    S.OnLooksChanged = function(fn) return fn end
    S.IsEnabled = function() return false end
    S.GetStyle = function() return "ka0s:" .. DEFAULT end
    NS.Skin = S
    function NS.ApplySkinChoice() return false, false end
    function NS.ApplySkinIgnore() return false, false end
    function NS.ApplySkinOverride() return false end
    function NS.ApplySkinOutline() return false end
    function NS.SkinPaintAceTree() return 0 end
    function NS.SkinPaintAce() return false end
    NS.SkinOnRelease = releaseByCallback
    NS.RefillPalette()
    return
end

NS.Skin = Skin:For(addonName)
Skin:RegisterOwner(addonName, {
    label  = NS.Constants.BRAND,
    get    = NS.SkinChoice,
    set    = NS.WriteSkinChoice,
    tokens = NS.SKIN_TOKENS,
})
-- The palette first: every surface's listener registers after this file loads, so each reads the
-- refilled tones (the library fires listeners in registration order).
NS.RefillPalette()
NS.Skin.OnLooksChanged(function()
    NS.RefillPalette()
    NS.SkinRepaint()
end)

--- An AceGUI row painted in the skin (SkinAce.lua), when the member is there.
function NS.SkinPaintAce(widget)
    if type(Skin.PaintAce) ~= "function" then return false end
    return Skin:PaintAce(addonName, widget)
end

--- A release hook on an AceGUI widget that keeps the skin's own restore in the chain.
function NS.SkinOnRelease(widget, fn)
    if type(Skin.OnRelease) ~= "function" then return releaseByCallback(widget, fn) end
    return Skin:OnRelease(widget, fn)
end

function NS.SkinPaintAceTree(container)
    if type(Skin.PaintAceTree) ~= "function" then return 0 end
    return Skin:PaintAceTree(addonName, container)
end

local RELOAD_LINE = NS.L["Reload your interface (/reload) to finish changing the skin."]
local KNOWN = {}
for _, opt in ipairs(NS.SKIN_OPTIONS) do KNOWN[opt.value] = true end

function NS.ApplySkinIgnore(panel, fonts)
    if type(Skin.SetIgnore) ~= "function" then return false, false end
    if panel == nil and fonts == nil then panel, fonts = stored(PANEL_PATH) == true, stored(FONTS_PATH) == true end
    local changed, reload = Skin:SetIgnore(addonName, panel, fonts)
    if reload then NS.Print(RELOAD_LINE) end
    return changed, reload
end

function NS.ApplySkinOverride(font, texture)
    if type(Skin.SetOverride) ~= "function" then return false end
    if font == nil and texture == nil then
        font, texture = storedKey(stored(FONT_PATH)), storedKey(stored(TEXTURE_PATH))
    end
    if font == "" then font = false end
    if texture == "" then texture = false end
    return Skin:SetOverride(addonName, font, texture)
end

function NS.ApplySkinOutline(mode)
    if type(Skin.SetOutline) ~= "function" then return false end
    if mode == nil then mode = stored(OUTLINE_PATH) end
    return Skin:SetOutline(addonName, mode)
end

--- Apply the stored choice (no arguments: the whole choice, Scope and media included).
function NS.ApplySkinChoice(source, skin)
    local whole = source == nil and skin == nil
    if whole then source, skin = NS.SkinChoice() end
    if skin ~= nil and not KNOWN[skin] then skin = NS.DEFAULT_SKIN end
    local changed, reload = Skin:SetChoice(addonName, source, skin)
    if reload then NS.Print(RELOAD_LINE) end
    if whole then
        NS.ApplySkinIgnore()
        NS.ApplySkinOverride()
        NS.ApplySkinOutline()
    end
    return changed, reload
end
