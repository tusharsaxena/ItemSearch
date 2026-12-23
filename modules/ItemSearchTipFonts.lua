local _, NS = ...
-- modules/ItemSearchTipFonts.lua — the item tooltip block's text sizes (the owner, 2026-11-28: "reduce
-- main text font size (not header text) by 1 px - make this and all tooltip font sizes configurable").
--
-- THE ROLES. Every line the block writes (modules/ItemSearchTip.lua, IST.Paint) is drawn at its
-- role's size, a setting on the Item tooltip tab (settings/ItemSearchRows.lua, Text size):
--   * the "Item Search" label line           tooltip.labelSize   (14: the client's 12, 2 larger)
--   * a section's heading (Drops from, ...)   tooltip.headingSize (12)
--   * every other line: the rows, the badge's reasons and the test-data line
--                                             tooltip.bodySize    (11: the client's 12, 1 smaller)
--   * a line in a library role a step under the body (IR-IS-T5, LibKa0s#142: "and N more", the note
--     role, and the key hint, the hint roles)  the body size plus TooltipBlock's SIZES.small (-1),
--     never under C.ITEM_SEARCH.TIP_FONT.MIN
--   * the gap line under a section heading (FU-IS-HEADGAP), the one above it and a creature section
--     rule's spacer, the gap above its heading (FU-IS-HEADGAP2)  C.ITEM_SEARCH.TIP_HEAD_GAP (1), never a
--     setting: about 3 px with the client's line spacing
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
local TipBlock = LibStub and LibStub("LibKa0s-TooltipBlock-1.0", true)
-- The library's step for its small roles (note, hint-key, hint-action), -1 without the library.
local SMALL_STEP = TipBlock and type(TipBlock.SIZES) == "table" and TipBlock.SIZES.small or -1
local SMALL_ROLE = { note = true, ["hint-key"] = true, ["hint-action"] = true }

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

--- The block's text sizes, read now: `{ label, heading, body, small, gap }`, each in points, clamped to
--- C.ITEM_SEARCH.TIP_FONT's MIN..MAX; `small` is the body's plus the library's small step (IR-IS-T5);
--- `gap` the heading gap line's, C.ITEM_SEARCH.TIP_HEAD_GAP (FU-IS-HEADGAP), under MIN on purpose.
--- ONE TABLE, REFILLED: read within the call, never kept.
--- @return table
function ISTF.Sizes()
    sizes.label, sizes.heading, sizes.body = sizeOf("labelSize"), sizeOf("headingSize"), sizeOf("bodySize")
    sizes.small = math.max(C.ITEM_SEARCH.TIP_FONT.MIN, sizes.body + SMALL_STEP)
    sizes.gap = C.ITEM_SEARCH.TIP_HEAD_GAP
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

--- The size a block line is drawn in: "label", "heading", "small" (a library note or hint role,
--- IR-IS-T5), "gap" (the gap line under or above a heading and a section rule's spacer, FU-IS-HEADGAP,
--- FU-IS-HEADGAP2) or "body" (ISTF.Sizes' keys); nil for the separator's spacer (its font is left as it is).
--- @param line table IST.Lines' line
--- @return string|nil
function ISTF.Role(line)
    if line.rule then return nil end
    -- a section rule's spacer is the gap above its heading (FU-IS-HEADGAP2): the gap's size, never
    -- left in whatever font the client's line string holds (the full blank line above Top drops)
    if line.headGap or line.sectionRule then return "gap" end
    if line.label then return "label" end
    if line.heading then return "heading" end
    if SMALL_ROLE[line.role] then return "small" end
    return "body"
end
