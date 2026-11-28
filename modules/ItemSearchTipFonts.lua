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
-- the line has a right side, take the size; the face and the flags stay the string's own (read before
-- the change). The crafting rows' profession column, font strings of the block's own, take the body
-- size too (ISTF.SizeOwn).
--
-- PUT BACK. A tooltip line's font strings are the client's own (`<name>TextLeft<n>` and
-- `<name>TextRight<n>`), reused by every later tooltip on that line, so each string the block changed
-- is put back when the tooltip clears or hides (IST's OnTooltipCleared and OnHide hook,
-- ISTF.Restore): the font it had (face, size and flags) and its font object. Both, because the client
-- lets a font set with SetFont beat a font object (the kit's FontString, revision 50), so the font
-- object alone might not undo it. A string is read once per fill: drawn at another size before a clear
-- (a repost, a refill without one) it keeps its first reading, so nothing compounds and the restore
-- always puts back the client's font. A string already at its role's size is left alone, and one
-- with no plain font (or a secret one) too. The client's own lines above the block are never
-- touched: only the lines the block wrote are passed here.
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

--- The size a block line is drawn at under `s` (ISTF.Sizes' answer): the label's, a heading's or the
--- body's; nil for the separator's spacer (its font is left as it is).
--- @param line table IST.Lines' line
--- @param s table
--- @return number|nil
function ISTF.RoleSize(line, s)
    if line.rule then return nil end
    if line.label then return s.label end
    if line.heading then return s.heading end
    return s.body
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

-- ── the tooltip's lines: drawn at a size, put back on the clear ────────────────────────────

local function recordOf(tip)
    local st = held[tip]
    if not st then
        st = { n = 0, at = {}, fs = {}, face = {}, size = {}, flags = {}, obj = {}, now = {} }
        held[tip] = st
    end
    return st
end

--- Draw `fs`, a font string of a line the block wrote on `tip`, at `size` points in its own face and
--- flags, read (and kept for ISTF.Restore) the first time this fill. Already at `size`: nothing. A
--- string with no plain font, or no string: nothing.
--- @param tip table
--- @param fs table|nil
--- @param size number|nil
function ISTF.Apply(tip, fs, size)
    if not (fs and size and type(fs.SetFont) == "function") then return end
    local st = held[tip]
    local k = st and st.at[fs]
    if k then
        if st.now[k] ~= size then fs:SetFont(st.face[k], size, st.flags[k]); st.now[k] = size end
        return
    end
    local face, own, flags = ISTF.PlainFont(fs)
    if not face or own == size then return end
    st = st or recordOf(tip)
    k = st.n + 1
    st.n = k
    st.at[fs], st.fs[k], st.face[k], st.size[k], st.flags[k], st.now[k] = k, fs, face, own, flags, size
    st.obj[k] = type(fs.GetFontObject) == "function" and fs:GetFontObject() or false
    fs:SetFont(face, size, flags)
end

--- Put back every font string the block changed on `tip` since its last clear: its font, then its
--- font object (see the header). The tooltip's OnTooltipCleared and OnHide call it.
--- @param tip table
function ISTF.Restore(tip)
    local st = held[tip]
    if not st or st.n == 0 then return end
    for k = 1, st.n do
        local fs, obj = st.fs[k], st.obj[k]
        fs:SetFont(st.face[k], st.size[k], st.flags[k])
        if obj and type(fs.SetFontObject) == "function" then fs:SetFontObject(obj) end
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
