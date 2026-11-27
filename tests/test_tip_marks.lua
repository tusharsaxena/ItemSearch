-- tests/test_tip_marks.lua — the shapes a tooltip line takes (modules/TipMarks.lua, moved with Item
-- Search from Ka0s Drop Watcher): a mark is an inline texture escape of a LibKa0s media icon, tinted
-- through the escape's color fields, never a font glyph the tooltip's face draws as a box; a line may
-- be non-wrapping (the tooltip then grows to fit it) or a grid (painted by modules/TipGrid.lua); a row
-- is `• Label: value`, a closing hint is gray and unbulleted; TM.Chars counts what a text draws.

local T = _G.IS_TEST
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

-- The width and height of a TGA file, from its header (little-endian at bytes 13..16).
local function tgaSize(path)
    local f = assert(io.open(path, "rb"))
    local h = f:read(18)
    f:close()
    return h:byte(13) + h:byte(14) * 256, h:byte(15) + h:byte(16) * 256
end

-- ── the escape (pure) ───────────────────────────────────────────────────────────────────────

test("tip marks: the escape is the whole 64x64 canvas at the text's height, tinted as 0..255", function()
    local TM = T.newAddon().TipMarks
    assertEqual(TM.Escape("Interface\\X", 1, 0.5, 0), "|TInterface\\X:0:0:0:0:64:64:0:64:0:64:255:128:0|t")
    assertEqual(TM.Escape("p", 2, -1, 0.3), "|Tp:0:0:0:0:64:64:0:64:0:64:255:0:77|t", "clamped, rounded")
    -- an optional size draws it size x size; nil keeps 0:0
    assertEqual(TM.Escape("p", 1, 1, 1, 14), "|Tp:14:14:0:0:64:64:0:64:0:64:255:255:255|t", "an explicit size")
    assertEqual(TM.Escape("p", 1, 1, 1, nil), TM.Escape("p", 1, 1, 1), "no size: the text's height")
    -- every mark the tooltip draws is a whole 64 x 64 icon of the vendored set
    for _, name in ipairs({ "dash", "phosphor/lock", "phosphor/arrow-fat-up", "phosphor/check-fat",
        "phosphor/hourglass", "phosphor/coins", "phosphor/gavel", "phosphor/trash" }) do
        local w, h = tgaSize("libs/LibKa0s/media/icons/" .. name .. ".tga")
        assertEqual(w, TM.TEX_SIZE, name .. "'s width is the escape's texture size")
        assertEqual(h, TM.TEX_SIZE, name .. "'s height too")
    end
end)

test("tip marks: a non-wrapping line and its text; a grid reads row by row; names in quality colors", function()
    local NS, _, m = T.newAddon()
    local TM = NS.TipMarks
    local line = { text = "Seta wears 283", wrap = false }
    assertEqual(TM.Text(line), "Seta wears 283"); assertEqual(TM.Text("plain"), "plain")
    local grid = TM.Grid({ { "Copper Vein", { glyph = "^", text = "65" } }, { "", "Tin Vein" } })
    assertTrue(TM.IsGrid(grid) and not TM.IsGrid(line), "a grid is told apart from a line")
    assertEqual(TM.Text(grid), "Copper Vein  ^65\nTin Vein", "each row's drawn cells, two spaces apart")
    m.ITEM_QUALITY_COLORS = { [4] = { r = 0xa3 / 255, g = 0x35 / 255, b = 0xee / 255 } }
    local q = TM.ItemName("Treads", 4)
    assertTrue(q:find("Treads|r", 1, true) ~= nil and q:sub(1, 2) == "|c", "the quality's color: " .. q)
    m.ITEM_QUALITY_COLORS = nil
    assertEqual(TM.ItemName("Treads", nil, "|cffa335ee|Hitem:1::|h[Treads]|h|r"), "|cffa335eeTreads|r",
        "else the link's own color")
    assertEqual(TM.ItemName("Treads", nil, "|cnIQ4:|Hitem:1::|h[Treads]|h|r"), "|cnIQ4:Treads|r", "a named color too")
    assertEqual(TM.ItemName("Treads", nil, nil), "Treads", "else plain")
end)

-- THE ROW SHAPE: after its title a tooltip is rows (`• Label: value`, the bullet and the label in
-- the muted gold), grids, and at the end a closing hint (unbulleted, gray); never a line of prose.
local IDLE = "|cff9e9ea3"    -- is.tipHint under Ka0s Default
local LABEL = "|cffccad5c"   -- C.TONE.mutedGold (is.tipLabel) under Ka0s Default
local function isRow(line) return line:sub(1, #LABEL + #"•") == LABEL .. "•" end
local function isHint(line) return not isRow(line) and line:sub(1, #IDLE) == IDLE and line:sub(-2) == "|r" end

test("tip marks: a row is `• Label: value`, the bullet and label muted gold, the value plain or in its tone", function()
    local TM = T.newAddon{ skin = "ka0s" }.TipMarks
    assertEqual(TM.BULLET, "•", "a character the tooltip face draws: the media library has no dot-like icon")
    assertEqual(TM.Bullet(), "|cffccad5c•|r", "the bullet in the label's muted gold")
    assertEqual(TM.Row("Rule", "personal loot"), "|cffccad5c• Rule:|r personal loot")
    assertEqual(TM.Row("Inspected", 40), "|cffccad5c• Inspected:|r 40", "a value need not be a string")
    assertEqual(TM.Row("Ending soon", "then Seta keeps it", "warn"), "|cffccad5c• Ending soon:|r |cffffa626then Seta keeps it|r")
    assertEqual(TM.Row("Rule", "x", "nope"), "|cffccad5c• Rule:|r x", "an unknown tone: plain")
    assertTrue(TM.Row("Rule", nil) == nil, "no value: the row drops out")
    assertEqual(TM.Row(nil, "Pawn: on"), "|cffccad5c•|r Pawn: on", "no label: the bullet and the value")
    assertEqual(TM.Hint("Click to cancel it."), "|cff9e9ea3Click to cancel it.|r", "the closing hint: gray, no bullet")
    assertEqual(T.tipPlain(TM.Row("Rule", "personal loot")), "• Rule: personal loot")
    assertEqual(TM.Chars(TM.Row("Rule", "x")), #"• Rule: x" - 2, "color codes draw nothing (the bullet is 3 bytes, 1 character)")
    assertTrue(isRow(TM.Row("Rule", "x")) and isHint(TM.Hint("x")) and not isHint(TM.Row("Rule", "x")))
end)

test("tip marks: Chars counts what a text draws: an escape two, a color code none, a UTF-8 character one", function()
    local TM = T.newAddon().TipMarks
    assertEqual(TM.Chars("UPGRADE"), 7)
    assertEqual(TM.Chars(TM.Escape("p", 1, 1, 1) .. " UPGRADE"), 10)
    assertEqual(TM.Chars("|cffa335eeTreads|r"), 6); assertEqual(TM.Chars("|cnIQ4:Treads|r"), 6)
    assertEqual(TM.Chars("… –"), 3)
    assertEqual(TM.Chars(nil), 0)
end)
