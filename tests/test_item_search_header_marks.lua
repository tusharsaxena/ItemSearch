-- tests/test_item_search_header_marks.lua — the section headers' marks (modules/ItemSearchGrid.lua,
-- ISG.Header and ISG.PaintHeader): Filter · Sort · Reset, left to right, packed to the header's right
-- edge, a hidden Reset leaving no hole, the note left of the leftmost shown mark, and the filled badge
-- on the funnel while a filter narrows the rows (drawn in `text.accent`, the funnel on it in `win.bg`,
-- and kept across a skin switch). Every ForeverDB value is the kit fake's invented data
-- (tests/_kit/mock_foreverdb.lua).

local T = _G.IS_TEST
local test, assertEqual, assertTrue, assertFalse =
    T.test, T.assertEqual, T.assertTrue, T.assertFalse

local FDB = dofile("tests/_kit/mock_foreverdb.lua")
local IDS = FDB.IDS

local function enabled()
    local NS, _, m = T.enableAddon{ mock = function(mm)
        FDB.install(mm, { preset = "present" })
        mm.GetCoinTextureString = function(copper) return ("%dc"):format(copper) end
    end }
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    NS.ForeverDB.Available()   -- ForeverDB loaded (the scheduler loads it; a lookup loads in the harness)
    -- the indexes built, the item names included: from LibKa0s v1.138.0 (ForeverDB 10.3.2) a host
    -- that steps never has SearchItems build on first use (IndexReady("itemNames"))
    NS.ForeverDB.PrepareIndexes()
    return NS, m
end

local function shown(r) return r ~= nil and r:IsShown() end

local function widthOf(f)
    local w = f.GetWidth and f:GetWidth() or 0
    return (type(w) == "number" and w > 0) and w or (f.__width or 0)
end

-- Where a header child's right edge lands, as an x from the header's right edge (negative is
-- inward), by following its RIGHT anchor: to the header's RIGHT, or to another child's LEFT.
local function rightX(h, f, depth)
    depth = (depth or 0) + 1
    assertTrue(depth < 10, "an anchor chain that ends at the header")
    local pt = f.__points and f.__points[1]
    assertTrue(pt ~= nil, "the child is anchored")
    local point, rel, relPoint, x = pt[1], pt[2], pt[3], pt[4] or 0
    assertEqual(point, "RIGHT", "anchored by its right edge")
    if rel == h then
        assertEqual(relPoint, "RIGHT", "to the header's right edge")
        return x
    end
    assertEqual(relPoint, "LEFT", "to the left edge of the mark outward of it")
    return rightX(h, rel, depth) - widthOf(rel) + x
end

-- The marks of `h` shown, left to right by where they land, with each one's right edge.
local function laidOut(h)
    local out = {}
    for key, b in pairs(h.marks) do
        if b:IsShown() then out[#out + 1] = { key = key, x = rightX(h, b) } end
    end
    table.sort(out, function(a, b) return a.x < b.x end)
    return out
end

local function keysOf(list)
    local k = {}
    for i, e in ipairs(list) do k[i] = e.key end
    return table.concat(k, ",")
end

local function rgb(c) return c and { c[1], c[2], c[3] } or nil end

local function sameColor(got, want, what)
    assertTrue(got ~= nil, what .. ": painted")
    for i = 1, 3 do
        assertTrue(math.abs((got[i] or -1) - want[i]) < 1e-6, what .. (": channel %d"):format(i))
    end
end

local function token(NS, name) local r, g, b = NS.SkinColor(name); return { r, g, b } end

-- The badge's square, and the art drawn on the mark, whichever region carries them.
local function badgeOf(b) return b.badge end
local function artOf(b) return b.icon or b.art end
local function squareColor(sq) return rgb(rawget(sq, "__colorTexture") or rawget(sq, "__color")) end
local function inkColor(t) return rgb(rawget(t, "__vertex")) end

-- ── characterization: what the section header draws ─────────────────────────────────────────

test("header marks: Filter · Sort read left to right, packed right, a hidden Reset leaving no hole", function()
    local NS = enabled()
    local W = NS.ItemSearchWindow
    W.ShowItem(IDS.blade)
    local h = W.Frame().section
    assertFalse(shown(h.marks.reset), "nothing to reset")
    local marks = laidOut(h)
    assertEqual(keysOf(marks), "filter,sort")
    assertTrue(marks[2].x < 0, "the outermost mark sits inside the header's right edge")
    local pitch = marks[2].x - marks[1].x
    assertTrue(pitch > 18 and pitch < 30, "the next one a mark and a gap inward, no hole where Reset would be")
    -- the note's right edge sits left of the leftmost shown mark
    assertTrue(rightX(h, h.note) < marks[1].x - 18, "the note clears the marks")
    W.SetFilter("drops", "npc", false)
    marks = laidOut(h)
    assertEqual(keysOf(marks), "filter,sort,reset", "Reset joins at the right")
    assertEqual(marks[3].x - marks[2].x, pitch, "at the same pitch")
    assertEqual(marks[2].x - marks[1].x, pitch)
    assertTrue(rightX(h, h.note) < marks[1].x - 18, "the note moves left with them")
end)

-- HB-IS (owner ruling, option A): the marks are the library's HeaderButtons strip on the header, so
-- they take its spacing (HEADER.PAD from the edge, HEADER.GAP apart: 6 and 6, where the host's own
-- repack spent 4 and 2) and the strip's answer rides on the header.
test("header marks: the marks are the library's strip, at its pad and gap", function()
    local NS = enabled()
    local W = NS.ItemSearchWindow
    W.ShowItem(IDS.blade)
    local h = W.Frame().section
    local HB = NS.Widgets.HEADER
    local hb = h.headerButtons
    -- red under: ISG.Mark's own repack (x -4, then -2 apart) and no strip on the header
    assertTrue(type(hb) == "table" and hb.extras.filter == h.marks.filter, "the header's marks are the strip's")
    assertEqual(table.concat(hb.order, ","), "filter,sort,reset", "every mark named, left to right")
    assertTrue(hb.close == nil and hb.settings == nil, "a section header draws no close and no settings mark")
    local marks = laidOut(h)
    assertEqual(marks[2].x, -HB.PAD, "the outermost mark sits the strip's pad in")
    assertEqual(marks[1].x, -HB.PAD - HB.SIZE - HB.GAP, "the next one a mark and a gap inward")
    assertEqual(rightX(h, h.note), -HB.PAD - 2 * HB.SIZE - HB.GAP - 6, "the note 6 left of the leftmost mark")
    W.SetFilter("drops", "npc", false)
    marks = laidOut(h)
    assertEqual(marks[1].x, -HB.PAD - 2 * (HB.SIZE + HB.GAP), "Reset shown: the strip re-laid")
    assertEqual(rightX(h, h.note), -HB.PAD - 3 * HB.SIZE - 2 * HB.GAP - 6, "the note follows the re-lay")
    -- the badge is the mark's own (WidgetsHeader 3), in text.accent
    assertEqual(h.marks.filter:GetBadge(), "text.accent")
    assertEqual(h.marks.sort:GetBadge(), nil)
    assertTrue(h.marks.reset:GetShownState(), "Reset's shown flag")
    -- the badged art refits to the library's badge art, and back to the mark's art unbadged
    local art, sized = artOf(h.marks.filter), nil
    rawset(art, "SetSize", function(_, w) sized = w end)
    W.ResetView("drops")
    assertEqual(sized, HB.ART, "unbadged: the mark's art")
    W.SetFilter("drops", "npc", false)
    assertEqual(sized, HB.BADGE_ART, "badged: the badge's art")
    rawset(art, "SetSize", nil)
end)

test("header marks: with the library absent the section header draws no marks and still paints", function()
    local NS2 = dofile("tests/degraded_env.lua")()
    NS2.addon:OnInitialize()
    NS2.addon:OnEnable()
    NS2.Window.Toggle()
    local f = NS2.ItemSearchWindow.Frame()
    assertTrue(f ~= nil and f.section ~= nil, "the window and its section header are built")
    assertEqual(next(f.section.marks), nil, "no strip without the library (as the title bar's lock)")
    NS2.ItemSearchGrid.PaintHeader(f.section, { title = "T", note = "n", marks = { filter = { badge = true } } })
    assertEqual(f.section.note:GetText(), "n")
    assertEqual(rightX(f.section, f.section.note), -6, "the note at the header's edge")
end)

test("header marks: the matches' header carries Sort alone, the verdict panel's none", function()
    local NS = enabled()
    local W = NS.ItemSearchWindow
    W.SlashSearch("blade")
    local f = W.Frame()
    assertEqual(keysOf(laidOut(f.matchHead)), "sort")
    assertEqual(next(f.verdict.head.marks), nil, "the verdict panel's header draws no mark")
end)

test("header marks: a narrowing filter fills the funnel in text.accent, the funnel in win.bg, through a skin switch", function()
    local NS = enabled()
    local W = NS.ItemSearchWindow
    W.ShowItem(IDS.blade)
    local h = W.Frame().section
    local filter = h.marks.filter
    assertFalse(shown(badgeOf(filter)), "no filter narrows: no square")
    sameColor(inkColor(artOf(filter)), token(NS, "icon.tint"), "the funnel at rest")
    W.SetFilter("drops", "npc", false)
    assertTrue(shown(badgeOf(filter)), "a narrowing filter draws the square")
    sameColor(squareColor(badgeOf(filter)), token(NS, "text.accent"), "the square")
    sameColor(inkColor(artOf(filter)), token(NS, "win.bg"), "the funnel on it")
    assertFalse(shown(badgeOf(h.marks.sort)), "Sort carries no square")
    local was = NS.GetSetting("skin.skin")
    local other = was == "obsidian" and "ka0s" or "obsidian"
    NS.SetByPath("skin.skin", other)
    assertTrue(shown(badgeOf(filter)), "the square survives the switch")
    sameColor(squareColor(badgeOf(filter)), token(NS, "text.accent"), "the square in the new skin")
    sameColor(inkColor(artOf(filter)), token(NS, "win.bg"), "the funnel in the new skin")
    NS.SetByPath("skin.skin", was)
    W.ResetView("drops")
    assertFalse(shown(badgeOf(filter)), "the reset takes the square off")
end)

test("header marks: each mark keeps its chrome tooltip and its click", function()
    local NS = enabled()
    local W = NS.ItemSearchWindow
    W.ShowItem(IDS.blade)
    local h = W.Frame().section
    W.SetFilter("drops", "npc", false)
    assertEqual(NS.Chrome.TooltipOf(h.marks.reset)[1], "Reset")
    assertTrue(#NS.Chrome.TooltipOf(h.marks.filter) >= 2, "the filter's tooltip names what narrows")
    h.marks.reset:__fire("OnClick", "LeftButton")
    assertFalse(shown(h.marks.reset), "the click reset the tab and hid itself")
    assertEqual(keysOf(laidOut(h)), "filter,sort")
end)
