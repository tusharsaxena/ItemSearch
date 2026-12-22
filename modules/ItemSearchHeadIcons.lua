local _, NS = ...
-- modules/ItemSearchHeadIcons.lua — each section heading's icon (IS-7, ItemSearch#7; the owner's
-- ruling of 2026-12-13: the section headings' icons are the player's to pick, as Loot History's
-- Tooltip > Containers page picks a container's; the semantic marks, the recipe glyphs, the quest marks
-- and the badge's icons, stay fixed).
--
-- THE STORE. Two whole-value map rows, keyed by section (IST.ORDER's keys): `tooltip.icons`, the
-- player's pick (a texture path or a FileDataID; a glyph is its path at this addon's folder), and
-- `tooltip.iconColors`, a picked glyph's color (six lowercase hex digits). None is the shipped icon
-- (C.ITEM_SEARCH.HEAD_ICONS) and white. A pick equal to the shipped icon is stored as none, so the
-- row's Reset icon reads "default in use"; a color is kept only with a glyph, so a reset or a game
-- icon drops it (Loot History's TT.SetIcon, the shape followed). Both rows sit on the Item Search
-- page, so its Defaults button resets them with the rest.
--
-- THE ESCAPE. HI.Title(key, text) is the heading's text with its icon in front, the tooltip's
-- (modules/ItemSearchTip.lua) and the window's section header's (modules/ItemSearchWindow.lua) alike:
-- an inline texture escape at the text's own height (0:0), so it follows the heading size setting
-- with nothing to work out; a game icon through the library's IconText (ICON_CROP, 0.08 a side), a
-- glyph whole and tinted.
-- Kept per section with the pick and color it was built from, so a hover builds no string while the
-- pick stands, and a write, a profile switch or a reset is seen on the next read (no event needed).
-- NS.IconBrowserLib's Resolve (core/IconBrowserSetup.lua) turns a pick into the texture and tint; it
-- asks the client for nothing.

NS.ItemSearchHeadIcons = NS.ItemSearchHeadIcons or {}
local HI = NS.ItemSearchHeadIcons
local C  = NS.Constants

HI.ICONS_PATH, HI.COLORS_PATH = "tooltip.icons", "tooltip.iconColors"
HI.DEFAULTS = C.ITEM_SEARCH.HEAD_ICONS

local EMPTY = {}
local TEX = 64
local floor = math.floor
-- Game icon art is told and cropped by the library (skinning-§11, anti-pattern #140): LibKa0s-Core's
-- IsIconArt and LibKa0s-Widgets' IconText (ICON_CROP, 0.08 a side, on a 100 grid).
local Core = LibStub and LibStub("LibKa0s-Core-1.0", true)
local Widgets = LibStub and LibStub("LibKa0s-Widgets-1.0", true)

local function IB() return NS.IconBrowserLib or EMPTY end

local function stored(path)
    local v = NS.GetSetting(path)
    return type(v) == "table" and v or EMPTY
end

local function copyOf(t)
    local out = {}
    for k, v in pairs(t) do out[k] = v end
    return out
end

--- Whether `icon` is a glyph (a Media catalog icon, which takes a color).
--- @return boolean
function HI.IsGlyph(icon)
    local fn = IB().IsGlyph
    return type(fn) == "function" and fn(icon) ~= nil
end

--- The player's pick for section `key`, or nil (the shipped icon). `icons` is the stored table when
--- the caller holds it (IST.Options' read), else it is read now.
function HI.Pick(key, icons)
    return (icons or stored(HI.ICONS_PATH))[key]
end

--- The icon section `key` is drawn with: the pick, else the shipped one.
function HI.IconOf(key, icons)
    return HI.Pick(key, icons) or HI.DEFAULTS[key]
end

--- A section's stored glyph color ("rrggbb"), or nil.
function HI.ColorOf(key, colors)
    return (colors or stored(HI.COLORS_PATH))[key]
end

local function writeColor(key, color)
    local colors = stored(HI.COLORS_PATH)
    if colors[key] == color then return true end
    colors = copyOf(colors)
    colors[key] = color
    return NS.SetByPath(HI.COLORS_PATH, colors) == true
end

--- Section `key`'s icon pick (nil: the shipped icon back) and the glyph color the browser handed back.
--- A pick equal to the shipped icon is stored as none; a color is kept only with a glyph. Each row is
--- written only when it moved. Answers whether both writes took.
--- @return boolean
function HI.Set(key, icon, color)
    if not HI.DEFAULTS[key] then return false end
    if icon == HI.DEFAULTS[key] then icon = nil end
    if not (color and HI.IsGlyph(icon)) then color = nil end
    local ok = true
    local icons = stored(HI.ICONS_PATH)
    if icons[key] ~= icon then
        icons = copyOf(icons)
        icons[key] = icon
        ok = NS.SetByPath(HI.ICONS_PATH, icons) == true
    end
    return writeColor(key, color) and ok
end

--- Section `key`'s glyph color from the swatch ("rrggbb", nil for white). Refused while the section's
--- icon is no glyph, since only a glyph takes a color.
--- @return boolean
function HI.SetColor(key, color)
    if not (HI.DEFAULTS[key] and HI.IsGlyph(HI.IconOf(key))) then return false end
    return writeColor(key, color or nil)
end

-- ── the escape ──────────────────────────────────────────────────────────────────────────────

-- A tint channel (0..1) as the escape's byte; no tint (a game icon, or no library) is the texture's own
-- colors, the full byte.
local function byte(v)
    if type(v) ~= "number" then return 255 end
    return floor(math.max(0, math.min(1, v)) * 255 + 0.5)
end

local function isIconArt(texture)
    if Core and type(Core.IsIconArt) == "function" then return Core.IsIconArt(texture) end
    if type(texture) == "number" then return true end
    return type(texture) == "string" and texture:lower():find("^interface\\icons\\") ~= nil
end

local function build(key, icon, color)
    local resolve = IB().Resolve
    local texture, tint
    if type(resolve) == "function" then
        texture, tint = resolve(icon, HI.DEFAULTS[key], color)
    else
        texture = icon or HI.DEFAULTS[key]
    end
    if texture == nil then return "" end
    -- a game icon: the library's crop, at the text's height (it takes no tint)
    if isIconArt(texture) and Widgets and type(Widgets.IconText) == "function" then
        return Widgets.IconText(texture, 0, 0)
    end
    if type(tint) ~= "table" then tint = EMPTY end
    return ("|T%s:0:0:0:0:%d:%d:0:%d:0:%d:%d:%d:%d|t"):format(tostring(texture), TEX, TEX, TEX, TEX,
        byte(tint[1]), byte(tint[2]), byte(tint[3]))
end

local memo = {}   -- section -> { icon, color, text }: the escape and the pick it was built from

--- Section `key`'s icon as an inline escape at the text's height, or "" for an unknown section.
--- `icons` and `colors` are the stored tables when the caller holds them, else read now.
--- @return string
function HI.Escape(key, icons, colors)
    if not HI.DEFAULTS[key] then return "" end
    local icon, color = HI.Pick(key, icons), HI.ColorOf(key, colors)
    local m = memo[key]
    if m and m.icon == icon and m.color == color then return m.text end
    local text = build(key, icon, color)
    memo[key] = { icon = icon, color = color, text = text }
    return text
end

--- `text` with section `key`'s icon in front (the heading's text alone for an unknown section).
--- @return string
function HI.Title(key, text, icons, colors)
    local e = HI.Escape(key, icons, colors)
    if e == "" then return text end
    return e .. " " .. text
end

--- Empty the escape memo (a suite's handle; a pick never needs it, the memo checks the pick).
function HI.Forget() memo = {} end

-- ── the rows' checks (settings/ItemSearchRows.lua) ───────────────────────────────────────────

local function usable(v)
    if type(v) == "number" then return v == v and v > 0 and v < math.huge and v == floor(v) end
    return type(v) == "string" and v:find("%S") ~= nil
end

--- `tooltip.icons`' check: a table of known sections, each a texture path or a FileDataID.
--- @return boolean
function HI.ValidIcons(v)
    if type(v) ~= "table" then return false end
    for key, icon in pairs(v) do
        if not HI.DEFAULTS[key] or not usable(icon) then return false end
    end
    return true
end

--- `tooltip.iconColors`' check: a table of known sections, each six lowercase hex digits.
--- @return boolean
function HI.ValidColors(v)
    if type(v) ~= "table" then return false end
    local valid = IB().ValidColor
    for key, color in pairs(v) do
        if not HI.DEFAULTS[key] then return false end
        if type(valid) == "function" and valid(color) ~= true then return false end
    end
    return true
end
