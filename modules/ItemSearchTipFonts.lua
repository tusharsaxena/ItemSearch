local _, NS = ...
-- modules/ItemSearchTipFonts.lua — the item tooltip block's text sizes (the owner, 2026-11-28: "reduce
-- main text font size (not header text) by 1 px - make this and all tooltip font sizes configurable").
--
-- THE ROLES. Every line the block writes (modules/ItemSearchTip.lua, IST.Paint) is drawn at its
-- role's size, a setting on the Item tooltip tab (settings/ItemSearchRows.lua, Text size):
--   * the "Item Search" label line           tooltip.labelSize   (14: the client's 12, 2 larger)
--   * a section's heading (Drops from, ...)   tooltip.headingSize (12)
--   * every other line: the rows, "and N more", the badge's reasons, the test-data line and the
--     key hint                                tooltip.bodySize    (11: the client's 12, 1 smaller)
-- The separator's spacer line keeps its own font. A line's left font string, and its right one when
-- the line has a right side, take the size. The crafting rows' profession column, font strings of
-- the block's own, take the body size too (ISTF.SizeOwn).
--
-- THE ROLE FONTS (review 2026-11-28-2, F-002 / C-2). A tooltip line's font strings are the client's
-- own (`<name>TextLeft<n>` and `<name>TextRight<n>`), reused by every later tooltip on that line, so
-- the block never gives one a font of its own (SetFont): the client lets such a font beat the
-- string's font object for good, and a later change to the tooltip's font (its size, a UI scale or
-- font change) would never reach the line again. Instead each role has one font object of the
-- block's, made once with CreateFont (`ItemSearchTipLabelFont`, `...HeadingFont`, `...BodyFont`),
-- in the face, flags, shadow and justification of the font object the string came in (a fresh
-- CreateFont is flat, and the tooltip's lines carry GameTooltipText's shadow) and at its role's
-- size, and a line
-- is pointed at it (SetFontObject). The objects are painted again when they would draw otherwise:
-- on each line drawn (the string's own object's face and flags read anew), and on a size row's
-- write (settings/ItemSearchRows.lua, Text size) and a skin or profile change (IST.ForgetLooks),
-- those two through ISTF.Repaint, so the lines on screen follow at once. One object per role serves
-- every tooltip: it carries the face and flags of the string it last drew (the client's tooltips
-- share one face). A client that makes no font object leaves the lines as they are.
--
-- PUT BACK. On the first touch in a fill a string's font OBJECT is recorded, and the tooltip's clear
-- or hide (IST's OnTooltipCleared and OnHide hook, ISTF.Restore) points the string at it again, and
-- does nothing else. A string is read once per fill: drawn at another size before a clear (a repost,
-- a refill without one) it keeps its first reading, so the restore always puts back the client's
-- object. Left alone: a string already at its role's size, one with no plain font (or a secret
-- one), one with no font object, and one whose font is not its object's (an explicit font someone
-- else set). The client's own lines above the block are never touched: only the lines the block
-- wrote are passed here.
--
-- ONE RECORD PER TOOLTIP, refilled: parallel arrays and an index by font string, emptied in place on
-- the restore, so a warm hover allocates nothing. The sizes are read per paint (ISTF.Sizes, one
-- table refilled), after the lines cache (modules/ItemSearchTipCache.lua), so a size change shows on
-- the next paint whether the lines are kept or built again.

NS.ItemSearchTipFonts = NS.ItemSearchTipFonts or {}
local ISTF = NS.ItemSearchTipFonts
local C = NS.Constants

local Compat = NS.Compat

local held = setmetatable({}, { __mode = "k" })   -- tooltip -> the font strings changed since its last clear

-- ── the sizes ───────────────────────────────────────────────────────────────────────────────

-- A size setting, read now: a whole number in C.ITEM_SEARCH.TIP_FONT's range, else its default
-- (defaults/Profile.lua's, read rather than written again).
local function sizeOf(key)
    local F = C.ITEM_SEARCH.TIP_FONT
    local v = NS.GetSetting("tooltip." .. key)
    if Compat.IsSecret(v) or type(v) ~= "number" or v ~= v then v = NS.defaults.profile.tooltip[key] end
    v = math.floor(v + 0.5)
    if v < F.MIN then return F.MIN end
    if v > F.MAX then return F.MAX end
    return v
end

local sizes = {}

--- The block's text sizes, read now: `{ label, heading, body }`, each in points, clamped to
--- C.ITEM_SEARCH.TIP_FONT's MIN..MAX. ONE TABLE, REFILLED: read within the call, never kept.
--- @return table
function ISTF.Sizes()
    sizes.label, sizes.heading, sizes.body = sizeOf("labelSize"), sizeOf("headingSize"), sizeOf("bodySize")
    return sizes
end

-- ── a font string's font ────────────────────────────────────────────────────────────────────

--- A font string's (or a font object's) face, size and flags when it has a plain font; nil for a
--- secret one or none. Flags that are not a plain string read "".
--- @param fs table|nil
--- @return string|nil, number|nil, string|nil
function ISTF.PlainFont(fs)
    if not (fs and type(fs.GetFont) == "function") then return nil end
    local face, size, flags = fs:GetFont()
    if Compat.IsSecret(face) or Compat.IsSecret(size) or type(face) ~= "string" or type(size) ~= "number" then return nil end
    if Compat.IsSecret(flags) or type(flags) ~= "string" then flags = "" end
    return face, size, flags
end

--- A font string of the block's own (the crafting rows' profession column) at `size`, in its own face
--- and flags, else GameTooltipText's (a fresh string from that template answers no font yet). Nothing
--- to put back: the string is no one else's.
--- @param fs table
--- @param size number
function ISTF.SizeOwn(fs, size)
    if not (fs and size and type(fs.SetFont) == "function") then return end
    local face, own, flags = ISTF.PlainFont(fs)
    if not face then face, own, flags = ISTF.PlainFont(GameTooltipText) end
    if face and own ~= size then fs:SetFont(face, size, flags) end
end

-- ── the role fonts ──────────────────────────────────────────────────────────────────────────

local ROLE_NAME = { label = "Label", heading = "Heading", body = "Body" }
local roles = {}      -- role -> its font object, made once; false: the client makes none
local isRole = {}     -- a role font object -> true
local roleBase = {}   -- role -> the font object its face and flags were last read from
local roleFace, roleSize, roleFlags = {}, {}, {}

local function made(role)
    local obj = roles[role]
    if obj ~= nil then return obj end
    obj = type(CreateFont) == "function" and CreateFont("ItemSearchTip" .. ROLE_NAME[role] .. "Font") or nil
    if type(obj) ~= "table" or type(obj.SetFont) ~= "function" then obj = false end
    roles[role] = obj
    if obj then isRole[obj] = true end
    return obj
end

-- `base`'s look beyond its font, onto `obj`: its shadow (GameTooltipText's is 1,-1 in black, and a
-- fresh CreateFont is flat) and its justification, each where both sides answer it.
local function copyLook(obj, base)
    if type(base.GetShadowOffset) == "function" and type(obj.SetShadowOffset) == "function" then
        obj:SetShadowOffset(base:GetShadowOffset())
    end
    if type(base.GetShadowColor) == "function" and type(obj.SetShadowColor) == "function" then
        obj:SetShadowColor(base:GetShadowColor())
    end
    if type(base.GetJustifyH) == "function" and type(obj.SetJustifyH) == "function" then
        obj:SetJustifyH(base:GetJustifyH())
    end
end

-- `role`'s font object at `size` in `base`'s face, flags, shadow and justification, painted only
-- when one of them (or `base` itself) moved; nil when the client makes none or `base` has no plain
-- font.
local function paint(role, size, base)
    local obj = made(role)
    local face, _, flags = ISTF.PlainFont(base)
    if not (obj and face) then return nil end
    if roleBase[role] ~= base then
        copyLook(obj, base)
        roleFace[role] = nil   -- a new base: set the font again too
    end
    if roleFace[role] ~= face or roleSize[role] ~= size or roleFlags[role] ~= flags then
        obj:SetFont(face, size, flags)
        roleFace[role], roleSize[role], roleFlags[role] = face, size, flags
    end
    roleBase[role] = base
    return obj
end

--- The role a block line is drawn in: "label", "heading" or "body" (ISTF.Sizes' keys); nil for the
--- separator's spacer (its font is left as it is).
--- @param line table IST.Lines' line
--- @return string|nil
function ISTF.Role(line)
    if line.rule then return nil end
    if line.label then return "label" end
    if line.heading then return "heading" end
    return "body"
end

--- Paint every role font made so far again at its size setting now, in the face and flags of the
--- font object it last read: the size rows' writes and IST.ForgetLooks (a skin or profile change)
--- call it, so the lines on screen follow at once.
function ISTF.Repaint()
    local s = ISTF.Sizes()
    for role in pairs(ROLE_NAME) do
        if roles[role] and roleBase[role] then paint(role, s[role], roleBase[role]) end
    end
end

-- ── the tooltip's lines: drawn in a role font, put back on the clear ────────────────────────

local function recordOf(tip)
    local st = held[tip]
    if not st then
        st = { n = 0, at = {}, fs = {}, obj = {} }
        held[tip] = st
    end
    return st
end

-- The font object `fs` is drawn in, when the block may take the string: a plain font that is its
-- object's own (no explicit font another addon set), not already at `size`, and not a role font.
local function ownObject(fs, size)
    local obj = fs:GetFontObject()
    if not obj or isRole[obj] then return nil end
    local face, own, flags = ISTF.PlainFont(fs)
    if not face or own == size then return nil end
    local f, s, fl = ISTF.PlainFont(obj)
    if f ~= face or s ~= own or fl ~= flags then return nil end
    return obj
end

--- Draw `fs`, a font string of a line the block wrote on `tip`, in `role`'s font object (default
--- "body") at `size` points, in the face and flags of the font object it came in; that object is
--- recorded for ISTF.Restore the first time this fill. Left alone: see the header.
--- @param tip table
--- @param fs table|nil
--- @param size number|nil
--- @param role string|nil "label", "heading" or "body"
function ISTF.Apply(tip, fs, size, role)
    if not (fs and size and type(fs.SetFontObject) == "function" and type(fs.GetFontObject) == "function") then return end
    local st = held[tip]
    local k = st and st.at[fs]
    local base
    if k then base = st.obj[k] else base = ownObject(fs, size) end
    local obj = base and paint(ROLE_NAME[role] and role or "body", size, base)
    if not obj then return end
    if not k then
        st = st or recordOf(tip)
        k = st.n + 1
        st.n = k
        st.at[fs], st.fs[k], st.obj[k] = k, fs, base
    end
    if fs:GetFontObject() ~= obj then fs:SetFontObject(obj) end
end

--- Point every font string the block drew on `tip` since its last clear at the font object it came
--- in, and nothing more (see the header). The tooltip's OnTooltipCleared and OnHide call it.
--- @param tip table
function ISTF.Restore(tip)
    local st = held[tip]
    if not st or st.n == 0 then return end
    for k = 1, st.n do
        local fs = st.fs[k]
        fs:SetFontObject(st.obj[k])
        st.at[fs], st.fs[k], st.obj[k] = nil, nil, nil
    end
    st.n = 0
end

--- How many font strings of `tip` the block holds changed now (for the tests and diagnostics).
--- @param tip table
--- @return number
function ISTF.Held(tip)
    local st = held[tip]
    return st and st.n or 0
end
