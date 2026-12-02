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
-- THE ROLE FONTS (review 2026-11-28-2, F-002 / C-2; LibKa0s-TooltipBlock-1.0 since TB-IS). A tooltip
-- line's font strings are the client's own (`<name>TextLeft<n>` and `<name>TextRight<n>`), reused by
-- every later tooltip on that line, so the block never gives one a font of its own (SetFont). The
-- library block's LineFont points the line at a font object of the block's per role, in the face,
-- flags, shadow and justification of the object the string came in and at the role's size, records
-- the string's own object and puts it back on the tooltip's clear or hide; modules/ItemSearchTip.lua
-- passes it the role (ISTF.Role) and the size (ISTF.Sizes). A size row's write and a skin or profile
-- change draw the block's lines again at their role's new size on every tooltip still showing its item
-- (IST.RepaintFonts, per tooltip), which repaints the role's one font object, so the lines on screen
-- follow at once.
--
-- The sizes are read per paint (ISTF.Sizes, one table refilled), after the lines cache
-- (modules/ItemSearchTipCache.lua), so a size change shows on the next paint whether the lines are
-- kept or built again.

NS.ItemSearchTipFonts = NS.ItemSearchTipFonts or {}
local ISTF = NS.ItemSearchTipFonts
local C = NS.Constants

local Compat = NS.Compat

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

-- ── the roles ──────────────────────────────────────────────────────────────────────────────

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
