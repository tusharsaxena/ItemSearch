-- tests/test_item_search_tip_fonts.lua — the item tooltip block's text sizes and fonts (the owner,
-- 2026-11-28: the label 2 larger, the main text 1 smaller, configurable; modules/ItemSearchTip.lua):
-- each role's size, the client's own lines untouched, every font put back on a clear and a hide, no
-- compounding, a setting reaching the next paint, the tooltip font's own size and its shadow and
-- justification kept. Split out of tests/test_item_search_tip.lua (IS-45, layout-§1's cap); the
-- tooltip is tests/mock_tooltip_data.lua's double and ForeverDB the kit's fake.

local T = _G.IS_TEST
local test, assertEqual, assertTrue, assertFalse =
    T.test, T.assertEqual, T.assertTrue, T.assertFalse

local FDB = dofile("tests/_kit/mock_foreverdb.lua")
local TDP = dofile("tests/mock_tooltip_data.lua")
local IDS = FDB.IDS

local function tipSettings(NS) return NS.db.profile.tooltip end

-- The addon enabled with the ForeverDB fake and the tooltip double (as tests/test_item_search_tip.lua's),
-- ForeverDB loaded; the verdict badge off unless `badge` is true. Answers NS, the mock, the double.
local function enabled(opts)
    opts = opts or {}
    local tdp
    local NS, _, m = T.enableAddon{ mock = function(mm)
        FDB.install(mm, { preset = "present" })
        tdp = TDP.install(mm, { fonts = true })
        mm.GetCoinTextureString = function(copper) return ("%dc"):format(copper) end
    end }
    if NS.db then tipSettings(NS).badge = opts.badge == true end
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    NS.ForeverDB.Available()   -- ForeverDB loaded (the scheduler loads it; a lookup loads in the harness)
    return NS, m, tdp
end

-- ── the text sizes ──────────────────────────────────────────────────────────────────────────

-- Line n's left (or right) font string's face, size and flags on `tip` (the client's `<name>TextLeft<n>`).
local function fontOf(m, n, side)
    local face, size, flags = m["GameTooltipText" .. (side or "Left") .. n]:GetFont()
    return face, size, flags
end

-- Count IST.Lines' builds from here on (the post call reads it off the module table).
local function countBuilds(IST)
    local n, lines = { builds = 0 }, IST.Lines
    IST.Lines = function(...) n.builds = n.builds + 1; return lines(...) end
    return n
end

-- The first line of `tip` whose left text is `text`.
local function lineOf(tip, text)
    for n, line in ipairs(tip.__lines) do
        if line.text == text or (line.text or ""):gsub("^|T[^|]*|t ", "") == text then return n end
    end
    return nil
end

local function sizeOf(m, n, side) return select(2, fontOf(m, n, side)) end

-- Every line's left size on `tip` from line `from` on, joined, for a compact read of the block.
local function sizes(m, tip, from)
    local out = {}
    for n = from or 1, #tip.__lines do out[#out + 1] = tostring(sizeOf(m, n)) end
    return table.concat(out, ",")
end

-- One line past the label: a gap line beside a heading at the gap's size, a body line at the body size
-- ("and N more" at the note size), each side and the line's own flags; a heading is checked by the case.
local function checkTipLine(NS, m, tip, n, base, heads)
    local gapAt, isHead = false, false
    for _, h in ipairs(heads) do
        gapAt = gapAt or n == h + 1 or n == h - 1
        isHead = isHead or n == h
    end
    if gapAt then
        -- the gap line under a heading (FU-IS-HEADGAP) or above one (FU-IS-HEADGAP2), at its own size
        assertEqual(sizeOf(m, n), NS.Constants.ITEM_SEARCH.TIP_HEAD_GAP, "the gap under a heading")
    elseif not isHead then
        -- "and N more" in the library's note role, a step under the body (IR-IS-T5, LibKa0s#142)
        local want = tostring(tip.__lines[n].text):find("more$") and 10 or 11
        assertEqual(sizeOf(m, n), want, "a body line: " .. tostring(tip.__lines[n].text))
        if tip.__lines[n].right then assertEqual(sizeOf(m, n, "Right"), want, "and its right side") end
        assertEqual(select(3, fontOf(m, n)), base.flags, "the line's own flags")
    end
end

test("item search tip: each line is drawn at its role's size: label 14, headings 12, body 11, a note 10, the spacer untouched", function()
    local NS, m, tdp = enabled({ badge = true })
    local IST, D = NS.ItemSearchTip, NS.defaults.profile.tooltip
    local base = TDP.LINE_FONT
    assertEqual(D.labelSize, 14, "the client's 12, 2 larger (the owner)")
    assertEqual(D.headingSize, 12); assertEqual(D.bodySize, 11, "the main text 1 smaller (the owner)")
    assertTrue(NS.Constants.ITEM_SEARCH.LABEL_FONT_DELTA == nil, "the delta is the label setting now")
    local tip = tdp.tooltip("GameTooltip")
    tdp.show(tip, IDS.blade)
    -- line 1 the client's item name, 2 the separator's spacer, 3 the label, then the reasons and the sections
    assertEqual(tip.__lines[3].text, "Search Master")
    local face, size, flags = fontOf(m, 3)
    -- red under: the label at the old delta alone, or the rows left at the client's 12
    assertEqual(size, 14, "the label"); assertEqual(face, base.face, "the same face"); assertEqual(flags, base.flags)
    assertEqual(sizeOf(m, 3, "Right"), 14, "the label's right side (the badge's room) too")
    local drops, sold, quests = lineOf(tip, "Drops from"), lineOf(tip, "Sold by"), lineOf(tip, "Quests")
    assertTrue(drops ~= nil and sold ~= nil and quests ~= nil and drops > 4, "the reasons, then the sections")
    assertEqual(sizeOf(m, drops), 12, "a heading"); assertEqual(sizeOf(m, sold), 12, "every heading")
    assertEqual(sizeOf(m, quests), 12, "the Quests heading (IS-9: the blade's reward quest)")
    for n = 4, #tip.__lines do checkTipLine(NS, m, tip, n, base, { drops, sold, quests }) end
    assertEqual(sizeOf(m, 2), base.size, "the spacer untouched")
    assertTrue(m.GameTooltipTextLeft2.__face == nil, "never even set")
    -- the reasons and the hint are body lines too
    local reasons = IST.ReasonLines(NS.ItemSearchVerdict.For(IDS.blade, NS.ItemSearch.Get(IDS.blade), NS.ItemSearch.Me()))
    assertTrue(#reasons > 0, "the badge explains itself")
    assertEqual(tip.__lines[4].text, reasons[1].text, "the first reason under the label")
    assertEqual(sizeOf(m, 4), 11, "drawn at the body size")
    -- the badge still hangs from the label line's right side
    local badge = IST.BadgeOf(tip)
    local p = { badge.frame:GetPoint(1) }
    assertTrue(p[2] == m.GameTooltipTextRight3, "the badge on the label's line")
    assertTrue(badge.frame:IsShown() and badge.text:IsShown(), "and shown")
end)

test("item search tip: the client's own lines above the block are never touched", function()
    local NS, m, tdp = enabled({ badge = true })
    local tip = tdp.tooltip("GameTooltip")
    -- the client's item name line, in a header font of its own
    local header = { face = "Fonts\\MORPHEUS.TTF", size = 16, flags = "OUTLINE" }
    function header.GetFont(self) return self.face, self.size, self.flags end
    tdp.show(tip, IDS.blade)
    tip:ClearLines()
    m.GameTooltipTextLeft1:SetFontObject(header)
    tdp.show(tip, IDS.blade)
    -- red under: a paint that sized every line of the tooltip, the client's included
    assertTrue(m.GameTooltipTextLeft1.__face == nil, "the client's line never set")
    assertTrue(m.GameTooltipTextLeft1:GetFontObject() == header, "its font object kept")
    assertEqual(sizeOf(m, 1), 16)
    NS.SchemaRuntime.Set("tooltip.bodySize", 9)
    tip:ClearLines(); tdp.show(tip, IDS.blade)
    assertTrue(m.GameTooltipTextLeft1.__face == nil, "nor after a size change")
end)

test("item search tip: every font string the block sized is put back on a clear and on a hide", function()
    local NS, m, tdp = enabled({ badge = true })
    local F = NS.ItemSearchTip.Block
    local base = TDP.LINE_FONT
    local tip = tdp.tooltip("GameTooltip")
    tdp.show(tip, IDS.blade)
    local count = #tip.__lines
    assertTrue(F:Held(tip) > 0, "the block changed font strings")
    tip:ClearLines()
    -- red under: only the label put back (the old restore), the rows kept at 11 for the next tooltip
    for n = 1, count do
        assertEqual(sizeOf(m, n), base.size, "line " .. n .. " back to the line font")
        assertEqual(sizeOf(m, n, "Right"), base.size, "line " .. n .. "'s right side too")
        assertTrue(m["GameTooltipTextLeft" .. n]:GetFontObject() == base, "line " .. n .. "'s font object put back")
    end
    assertEqual(F:Held(tip), 0, "nothing held after the restore")
    tdp.show(tip, IDS.blade)
    assertEqual(sizeOf(m, 3), 14); assertEqual(sizeOf(m, 4), 11)
    tdp.hide(tip)
    for n = 1, count do assertEqual(sizeOf(m, n), base.size, "line " .. n .. " back on the hide") end
end)

test("item search tip: a repost or a refill never compounds a size; a moved label line goes back to normal", function()
    local NS, m, tdp = enabled({ badge = true })
    local IST = NS.ItemSearchTip
    local base = TDP.LINE_FONT
    local tip = tdp.tooltip("GameTooltip")
    tdp.show(tip, IDS.blade)
    local first = sizes(m, tip)
    -- a post call again without a clear (another addon's) writes nothing and grows nothing
    tdp.repost(tip, IDS.blade)
    assertEqual(sizes(m, tip), first, "the repost")
    -- red under: a size read from the already-sized string (the restore would keep 11 for good)
    IST.Block:LineFont(tip, m.GameTooltipTextLeft5, "body", 11)
    IST.Block:LineFont(tip, m.GameTooltipTextLeft5, "body", 9)
    IST.Block:LineFont(tip, m.GameTooltipTextLeft5, "body", 11)
    tip:ClearLines()
    assertEqual(sizeOf(m, 5), base.size, "put back to the client's, not to a size the block set")
    for _ = 1, 3 do
        tip:ClearLines(); tdp.show(tip, IDS.blade)
        assertEqual(sizes(m, tip), first, "every refill draws the same sizes")
    end
    -- the label on another line (the separator off): the old label line takes its new role's size
    NS.db.profile.tooltip.header = false
    tdp.hide(tip); tdp.show(tip, IDS.blade)
    assertEqual(tip.__lines[2].text, "Search Master", "the label on line 2 without the separator")
    assertEqual(sizeOf(m, 2), 14)
    assertEqual(sizeOf(m, 3), 11, "line 3 a reason now: the body size, never the label's")
    local p = { IST.BadgeOf(tip).frame:GetPoint(1) }
    assertTrue(p[2] == m.GameTooltipTextRight2, "the badge follows the label")
end)

test("item search tip: a size setting shows on the next paint, kept lines or not, clamped to its range", function()
    local NS, m, tdp = enabled({ badge = true })
    local IST, ISTF = NS.ItemSearchTip, NS.ItemSearchTipFonts
    local tip = tdp.tooltip("GameTooltip")
    local n = countBuilds(IST)
    tdp.show(tip, IDS.blade)
    NS.SchemaRuntime.Set("tooltip.labelSize", 18)
    NS.SchemaRuntime.Set("tooltip.headingSize", 15)
    tip:ClearLines(); tdp.show(tip, IDS.blade)
    -- red under: sizes read into the kept lines (a hit would paint the old ones)
    assertEqual(n.builds, 1, "the lines were kept")
    assertEqual(sizeOf(m, 3), 18, "the label's new size")
    assertEqual(sizeOf(m, lineOf(tip, "Drops from")), 15, "the heading's")
    NS.SchemaRuntime.Set("tooltip.bodySize", 9)
    tip:ClearLines(); tdp.show(tip, IDS.blade)
    assertEqual(sizeOf(m, 4), 9, "the body's")
    -- the seam refuses a size out of range; a stored one past it is clamped
    assertFalse((NS.SchemaRuntime.Set("tooltip.bodySize", 7)), "below 8")
    assertFalse((NS.SchemaRuntime.Set("tooltip.bodySize", 21)), "past 20")
    assertFalse((NS.SchemaRuntime.Set("tooltip.bodySize", 10.5)), "whole points")
    tipSettings(NS).bodySize = 40
    assertEqual(ISTF.Sizes().body, 20, "clamped")
    tipSettings(NS).bodySize = "large"
    assertEqual(ISTF.Sizes().body, 11, "not a number: the default")
end)

test("item search tip: after a hover and a clear, a change to the tooltip font's size reaches every line (review F-002)", function()
    local NS, m, tdp = enabled({ badge = true })
    local base = TDP.LINE_FONT   -- the double's GameTooltipText, shared by every case: put back below
    local was = base.size
    local ok, err = pcall(function()
        local tip = tdp.tooltip("GameTooltip")
        tdp.show(tip, IDS.blade)
        local count = #tip.__lines
        -- the lines are drawn through the block's role fonts: a size write repaints the shown lines
        NS.SchemaRuntime.Set("tooltip.bodySize", 9)
        assertEqual(sizeOf(m, 4), 9, "a body line follows the size row at once, no refill")
        tip:ClearLines()
        base.size = 15   -- the client's tooltip text grows (a font size or UI change)
        -- red under: a restore by SetFont (today's), a font of the string's own that beats its
        -- object, so the line keeps 12 for good and the client's change never reaches it
        for n = 1, count do
            local left, right = m["GameTooltipTextLeft" .. n], m["GameTooltipTextRight" .. n]
            assertEqual(sizeOf(m, n), 15, "line " .. n .. " follows the tooltip font")
            assertEqual(sizeOf(m, n, "Right"), 15, "line " .. n .. "'s right side too")
            assertTrue(left.__face == nil and right.__face == nil, "line " .. n .. " never given a font of its own")
            assertTrue(left:GetFontObject() == base, "line " .. n .. " back in the tooltip font")
        end
    end)
    base.size = was
    if not ok then error(err, 0) end
end)

test("item search tip: a line drawn in a role font keeps the tooltip font's shadow and justification (review T10, F1)", function()
    -- red under: a role font made with CreateFont and given only SetFont, so a line pointed at it
    -- draws flat beside the client's lines (GameTooltipText's shadow is 1,-1 in black)
    local _, m, tdp = enabled({ badge = true })
    local base = TDP.LINE_FONT
    local tip = tdp.tooltip("GameTooltip")
    tdp.show(tip, IDS.blade)
    local checked = 0
    for n = 1, #tip.__lines do
        local obj = m["GameTooltipTextLeft" .. n]:GetFontObject()
        if obj ~= base then
            checked = checked + 1
            local x, y = obj:GetShadowOffset()
            local r, g, b, a = obj:GetShadowColor()
            assertTrue(x == 1 and y == -1, "line " .. n .. " keeps the shadow offset: " .. tostring(x) .. "," .. tostring(y))
            assertTrue(r == 0 and g == 0 and b == 0 and a == 1, "line " .. n .. " keeps the shadow color")
            assertEqual(obj:GetJustifyH(), base:GetJustifyH(), "line " .. n .. " keeps the justification")
        end
    end
    assertTrue(checked >= 1, "some block line is drawn in a role font")
end)

-- ── the gap under a section heading (FU-IS-HEADGAP, the owner 2026-12-23) ─────────────────────

test("item search tip gap: a gap line under every section heading in TIP_HEAD_GAP points, the rows after it (FU-IS-HEADGAP)", function()
    local NS, m, tdp = enabled({ badge = true })
    local C = NS.Constants
    local tip = tdp.tooltip("GameTooltip")
    tdp.show(tip, IDS.blade)
    for _, h in ipairs({ "Drops from", "Sold by", "Quests" }) do
        local n = lineOf(tip, h)
        assertTrue(n ~= nil, h)
        -- red under: the first row flush under its heading
        assertEqual(tip.__lines[n + 1].text, " ", "a gap line under " .. h)
        assertEqual(sizeOf(m, n + 1), C.ITEM_SEARCH.TIP_HEAD_GAP, "drawn at the gap's size under " .. h)
        assertTrue(tip.__lines[n + 1].right == nil, "no right side on the gap")
        local after = tip.__lines[n + 2]
        assertTrue(after ~= nil and after.text ~= " ", "a row after the gap under " .. h)
        assertTrue(sizeOf(m, n + 2) == 11 or sizeOf(m, n + 2) == 10, "the row at the body (or note) size")
    end
    -- a size row's write repaints the rows; the gap keeps its size
    local drops = lineOf(tip, "Drops from")
    NS.SchemaRuntime.Set("tooltip.bodySize", 13)
    assertEqual(sizeOf(m, drops + 2), 13, "the row follows")
    assertEqual(sizeOf(m, drops + 1), C.ITEM_SEARCH.TIP_HEAD_GAP, "the gap stays")
end)

test("item search tip gap: one gap a drawn heading; a section switched off leaves none behind (FU-IS-HEADGAP)", function()
    local NS, _, tdp = enabled()
    local tip = tdp.tooltip("GameTooltip")
    local function gaps()
        local heads, gapLines = 0, 0
        for n, line in ipairs(tip.__lines) do
            local t = tostring(line.text):gsub("^|T[^|]*|t ", "")
            if t == "Drops from" or t == "Sold by" or t == "Quests" then heads = heads + 1 end
            -- the separator's spacer (line 2) is no gap
            if n > 2 and line.text == " " then gapLines = gapLines + 1 end
        end
        return heads, gapLines
    end
    tdp.show(tip, IDS.blade)
    local heads, gapLines = gaps()
    assertEqual(heads, 3); assertEqual(gapLines, 6, "a gap above and a gap under each heading")
    tipSettings(NS).sections = { drops = true, vendors = false, quests = false }
    tdp.hide(tip); tdp.show(tip, IDS.blade)
    heads, gapLines = gaps()
    assertEqual(heads, 1); assertEqual(gapLines, 2, "the switched-off sections leave no gap")
end)

-- ── the gap above a section heading (FU-IS-HEADGAP2, the owner 2026-12-23) ────────────────────

test("item search tip gap: the same small gap above every section heading as below it, one spacer each (FU-IS-HEADGAP2)", function()
    local NS, m, tdp = enabled({ badge = true })
    local C = NS.Constants
    local tip = tdp.tooltip("GameTooltip")
    tdp.show(tip, IDS.blade)
    for _, h in ipairs({ "Drops from", "Sold by", "Quests" }) do
        local n = lineOf(tip, h)
        assertTrue(n ~= nil, h)
        -- red under: "Drops from" flush under the last reason, "Sold by" under "and N more"
        assertEqual(tip.__lines[n - 1].text, " ", "a gap line above " .. h)
        assertEqual(sizeOf(m, n - 1), C.ITEM_SEARCH.TIP_HEAD_GAP, "drawn at the gap's size above " .. h)
        assertEqual(sizeOf(m, n + 1), C.ITEM_SEARCH.TIP_HEAD_GAP, "and the same under " .. h)
        assertTrue(tip.__lines[n - 2].text ~= " ", "one spacer above " .. h .. ", never two")
    end
    assertTrue(tip.__lines[#tip.__lines].text ~= " ", "the block never ends on a gap")
    -- a size write: the gaps above stay
    NS.SchemaRuntime.Set("tooltip.bodySize", 13)
    assertEqual(sizeOf(m, lineOf(tip, "Sold by") - 1), C.ITEM_SEARCH.TIP_HEAD_GAP, "the gap above keeps its size")
end)

test("item search tip gap: the first heading right under the label gets the gap too; no reasons, no hint (FU-IS-HEADGAP2)", function()
    local NS, m, tdp = enabled()
    local C = NS.Constants
    local s = tipSettings(NS)
    s.hint, s.sections = false, { drops = true, vendors = false, quests = false }
    local tip = tdp.tooltip("GameTooltip")
    tdp.show(tip, IDS.blade)
    local label, drops = lineOf(tip, "Search Master"), lineOf(tip, "Drops from")
    -- red under: the heading straight under the label
    assertEqual(drops, label + 2, "the label, a gap, the heading")
    assertEqual(sizeOf(m, label + 1), C.ITEM_SEARCH.TIP_HEAD_GAP)
    assertTrue(tip.__lines[#tip.__lines].text ~= " ", "the last line a row, never a gap")
end)
