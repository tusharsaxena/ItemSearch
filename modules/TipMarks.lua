local _, NS = ...
-- modules/TipMarks.lua — the shapes a tooltip line takes (moved with Item Search from Ka0s Drop
-- Watcher, DropWatcher#19): an inline texture escape tinted through its own color fields (TM.Escape:
-- the tooltip's face has no verdict glyphs, so a mark in a tooltip is a LibKa0s media icon), a row,
-- a hint and a grid.
--
-- A NON-WRAPPING LINE. A tooltip line is a string (it wraps at the tooltip's width) or
-- `{ text, wrap = false }`, which does not wrap, so the tooltip grows to fit it (NS.Chrome's
-- showTooltip reads strings, these and TM.Grid's lines). TM.Text answers any of them as its string.
--
-- A GRID. A line `{ grid = { row, ... } }` (TM.Grid), each row a list of cells, a cell a string
-- (colors in its own codes) or `{ text, tone, glyph }`, painted as columns by modules/TipGrid.lua;
-- TM.Text reads one as plain text for the suites.
--
-- THE ROWS. A tooltip is its title, then one row per data point, never a sentence: `• Label: value`
-- (TM.Row), the bullet and the label in the muted gold (C.TONE.mutedGold), the value plain or in a
-- C.TONE tone; the label's colon is a routed format, so a locale can space it. A short closing hint
-- is the one free text a tooltip keeps: TM.Hint, unbulleted and in the tooltip's muted gray
-- (`is.tipHint`). The bullet is TM.BULLET, the `•` character, which the tooltip face draws.
--
-- TM.ItemName puts a name in its quality color (the skin's q.*, else the client's, else the link's
-- own color code); plain when none is known. Nothing here reads a module's state or a saved
-- variable, so test_tip_marks pins every escape string. TM.Chars counts what a text draws (an
-- escape as two characters, a color code as none), for a width estimated before the client measures.

NS.TipMarks = NS.TipMarks or {}
local TM = NS.TipMarks
local C  = NS.Constants
local L  = NS.L

local floor = math.floor

-- Every media icon is 64 x 64; the escape crops nothing.
TM.TEX_SIZE = 64

local function byte(v) return floor(math.max(0, math.min(1, v)) * 255 + 0.5) end

--- A 0..1 channel as 0..255, rounded.
TM.Byte = byte

--- The inline escape of texture `path`, tinted `r, g, b` (0..1), drawn `size` pixels square (0 or
--- nil: the line's height).
--- @return string
function TM.Escape(path, r, g, b, size)
    local s = TM.TEX_SIZE
    local px = type(size) == "number" and floor(size + 0.5) or 0
    return ("|T%s:%d:%d:0:0:%d:%d:0:%d:0:%d:%d:%d:%d|t"):format(path, px, px, s, s, s, s, byte(r), byte(g), byte(b))
end

--- How many characters `text` draws: an escape as two, a color code as none, a UTF-8 character as
--- one.
--- @param text string|nil
--- @return number
function TM.Chars(text)
    local s = tostring(text or "")
    local n
    s, n = s:gsub("|T.-|t", "")
    s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[^|:]+:", ""):gsub("|r", "")
    s = s:gsub("[\128-\191]", "")   -- a UTF-8 continuation byte draws nothing of its own
    return #s + 2 * n
end

--- A tooltip line's text: a string as it is, a non-wrapping line by its text, a grid as its rows on
--- lines of their own, each row's drawn cells two spaces apart.
--- @param line string|table
--- @return string
function TM.Text(line)
    if TM.IsGrid(line) then
        local rows = {}
        for i, row in ipairs(line.grid) do
            local cells = {}
            for _, cell in ipairs(row) do
                local t = TM.CellText(cell)
                if t ~= "" then cells[#cells + 1] = t end
            end
            rows[i] = table.concat(cells, "  ")
        end
        return table.concat(rows, "\n")
    end
    if type(line) == "table" then return tostring(line.text) end
    return tostring(line)
end

--- `name` in its quality's color (NS.QualityColor), else the link's own color code, else plain.
--- @param name string
--- @param quality number|nil
--- @param link string|nil
--- @return string
function TM.ItemName(name, quality, link)
    local r, g, b
    if quality ~= nil then r, g, b = NS.QualityColor(quality) end
    if type(r) == "number" then return NS.Colored(name, r, g, b) end
    if type(link) ~= "string" then return name end
    local code = link:match("^(|c%x%x%x%x%x%x%x%x)") or link:match("^(|cn[^|:]+:)")
    if code then return code .. name .. "|r" end
    return name
end

-- ── rows ────────────────────────────────────────────────────────────────────────────────────

TM.BULLET = "•"

local function idle(text) return NS.Colored(text, NS.Skin.Color("is.tipHint")) end
local function label(text)
    local t = C.TONE.mutedGold
    return NS.Colored(text, t.r, t.g, t.b)
end

--- The row bullet, in the label's muted gold.
--- @return string
function TM.Bullet() return label(TM.BULLET) end

--- One row: `• Label: value`, the bullet and label in the muted gold, the value plain or in `tone`
--- (a C.TONE key). With no `name`, `• value`. Nil when `value` is nil.
--- @param name string|nil
--- @param value any
--- @param tone string|nil
--- @return string|nil
function TM.Row(name, value, tone)
    if value == nil then return nil end
    local text, t = tostring(value), C.TONE[tone]
    if t then text = NS.Colored(text, t.r, t.g, t.b) end
    if name == nil then return ("%s %s"):format(TM.Bullet(), text) end
    return ("%s %s"):format(label(("%s %s"):format(TM.BULLET, L["%s:"]:format(name))), text)
end

--- A closing hint: unbulleted, in the tooltip's muted gray.
--- @param text string
--- @return string
function TM.Hint(text) return idle(text) end

-- ── grids ───────────────────────────────────────────────────────────────────────────────────

--- A grid line: `rows`, each a list of cells.
--- @param rows table
--- @return table
function TM.Grid(rows) return { grid = rows } end

--- Whether `line` is a grid.
--- @return boolean
function TM.IsGrid(line) return type(line) == "table" and type(line.grid) == "table" end

--- A cell's drawn text: a string as it is, a `{ glyph, text }` cell's glyph before its text.
--- @return string
function TM.CellText(cell)
    if type(cell) ~= "table" then return tostring(cell or "") end
    return (cell.glyph or "") .. tostring(cell.text or "")
end
