-- tests/test_item_search_badge.lua — the verdict badge's look (the owner, 2026-11-28: "the badge font
-- is not very readable - give it an outline (make this text configurable - font color, font flags,
-- background colors per verdict type, etc)"; modules/ItemSearchTipBadge.lua): its rows on the Item
-- tooltip tab's Badge heading, defaults that draw the badge as it was drawn before (bar the outline),
-- each look's colors on the tooltip's pill and the window's verdict panel's, and the pill following
-- its text's size and flags. Every ForeverDB value is the kit fake's invented data.

local T = _G.IS_TEST
local test, assertEqual, assertTrue, assertFalse, assertNil =
    T.test, T.assertEqual, T.assertTrue, T.assertFalse, T.assertNil

local FDB = dofile("tests/_kit/mock_foreverdb.lua")
local TDP = dofile("tests/mock_tooltip_data.lua")
local IDS = FDB.IDS

local LOOKS = { "keep", "hold", "auction", "vendor", "toss" }

-- The addon up with the ForeverDB fake and the tooltip double; `held[id] = { bags, bank }` is what
-- C_Item.GetItemCount answers, so the window's verdict panel shows for a held item.
local function enabled()
    local tdp, held = nil, {}
    local NS, _, m = T.enableAddon{ mock = function(mm)
        FDB.install(mm, { preset = "present" })
        tdp = TDP.install(mm)
        mm.GetCoinTextureString = function(copper) return ("%dc"):format(copper) end
        mm.STANDARD_TEXT_FONT = "Fonts\\FRIZQT__.TTF"
        mm.C_Item.GetItemCount = function(id, bank)
            local h = held[id]
            if not h then return 0 end
            return h[1] + (bank and h[2] or 0)
        end
    end }
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    NS.ForeverDB.Available()   -- ForeverDB loaded (the scheduler loads it; a lookup loads in the harness)
    return NS, m, tdp, held
end

local function rgb3(t) return ("%.3f,%.3f,%.3f"):format(t[1] or t.r, t[2] or t.g, t[3] or t.b) end

local function faceOf(fs) return fs.__face or fs.__font end

-- A font string's text color, the tooltip double's or the kit's.
local function inkOf(fs) return fs.__color or fs.__textColor end

-- The tooltip's badge and the window panel's, each painted for the blade (held, so the panel shows).
local function bothBadges(NS, tdp, held)
    held[IDS.blade] = { 1, 0 }
    local tip = tdp.tooltip("GameTooltip")
    tdp.hide(tip); tdp.show(tip, IDS.blade)
    local W = NS.ItemSearchWindow
    W.ShowItem(IDS.blade)
    W.Refresh()
    return NS.ItemSearchTip.BadgeOf(tip), W.Frame().verdict.badge, tip
end

test("badge look: the Look rows on the Badge tab, their ranges and values", function()
    local NS = enabled()
    local R = NS.SchemaRuntime.FindRow
    local size = R("tooltip.badgeSize")
    assertEqual(size.group, "Badge"); assertEqual(size.subgroup, "Look"); assertEqual(size.label, "Font size")
    assertEqual(size.min, 8); assertEqual(size.max, 16); assertEqual(size.step, 1); assertEqual(size.default, 10)
    local flags = R("tooltip.badgeFlags")
    assertEqual(flags.label, "Font flags"); assertEqual(flags.default, "")
    local values = {}
    for i, v in ipairs(flags.values) do values[i] = v.value .. "=" .. v.text end
    assertEqual(table.concat(values, ","), "=None,OUTLINE=Outline,THICKOUTLINE=Thick outline")
    local Set = NS.SchemaRuntime.Set
    assertFalse((Set("tooltip.badgeSize", 7)), "below 8"); assertFalse((Set("tooltip.badgeSize", 17)), "past 16")
    assertFalse((Set("tooltip.badgeSize", 10.5)), "a whole number")
    assertFalse((Set("tooltip.badgeFlags", "MONOCHROME")), "not one of the three")
    assertTrue(R("tooltip.badgeColorsFromSkin").default == true, "the colors follow the skin")
    for _, look in ipairs(LOOKS) do
        for _, part in ipairs({ "text", "background" }) do
            local row = R("tooltip.badgeColors." .. look .. "." .. part)
            assertTrue(row ~= nil, look .. "." .. part)
            assertEqual(row.type, "color"); assertEqual(row.subgroup, "Look")
            -- the narrow reading of options-ui-§17 (standard v2.122.0): a swatch wholly unread while
            -- the skin's colors are on is dimmed then, and only then
            assertTrue(row.disabledIf(), look .. "." .. part .. ": unread while the skin's colors are on, so dimmed")
        end
    end
    assertTrue((Set("tooltip.badgeColorsFromSkin", false)))
    for _, look in ipairs(LOOKS) do
        assertFalse(R("tooltip.badgeColors." .. look .. ".text").disabledIf(), look .. ": read, so live")
    end
    -- the tooltip block's switch dims none of them: the window's verdict panel reads them too
    assertTrue((Set("tooltip.enabled", false)))
    assertFalse(R("tooltip.badgeColors.keep.background").disabledIf() or (size.disabledIf and size.disabledIf())
        or (flags.disabledIf and flags.disabledIf()) or false, "not dimmed with the block off")
    -- both shapes a swatch writes: keyed, and the panel's positional { r, g, b, a }
    assertTrue((Set("tooltip.badgeColors.keep.text", { r = 0.1, g = 0.2, b = 0.3 })), "keyed")
    assertTrue((Set("tooltip.badgeColors.keep.text", { 0.1, 0.2, 0.3, 1 })), "positional, as the panel encodes it")
    assertFalse((Set("tooltip.badgeColors.keep.text", { 2, 0, 0 })), "a channel past 1")
end)

test("badge look: the defaults draw today's colors, the swatches hold them; flags default none", function()
    local NS, _, tdp, held = enabled()
    local C, IST = NS.Constants, NS.ItemSearchTip
    local B = C.ITEM_SEARCH.BADGE
    local D = NS.defaults.profile.tooltip
    assertEqual(D.badgeFlags, ""); assertEqual(D.badgeSize, 10)
    for _, look in ipairs(LOOKS) do
        -- each swatch's default is the color Ka0s Default draws today: the look's owner token's
        local token = NS.SKIN_TOKENS[C.TONE_TOKEN[B.TONE[look]]].default
        assertEqual(rgb3(D.badgeColors[look].background), rgb3(token), look .. "'s background")
        assertEqual(rgb3(D.badgeColors[look].text), rgb3({ token[1] * B.INK, token[2] * B.INK, token[3] * B.INK }),
            look .. "'s text: the tone's dark ink")
    end
    -- the badge itself: today's tone and ink, read through the skin, on both surfaces
    local tipBadge, panelBadge = bothBadges(NS, tdp, held)
    for _, st in ipairs({ tipBadge, panelBadge }) do
        local t = C.TONE[st.badge.tone]
        assertEqual(rgb3(st.piece.c.__vertex), rgb3({ t.r, t.g, t.b }), "the fill in the verdict's tone")
        assertEqual(rgb3(inkOf(st.text)), rgb3({ t.r * B.INK, t.g * B.INK, t.b * B.INK }), "dark ink")
        assertEqual(faceOf(st.text)[3], "", "no outline by default")
    end
    assertTrue(IST.Badge({ verdict = "keep", score = 50, reasons = {} }).flags == "")
end)

test("badge look: each look's own colors, the skin's off, on the tooltip's pill and the panel's", function()
    local NS, _, tdp, held = enabled()
    local Set = NS.SchemaRuntime.Set
    local tipBadge, panelBadge = bothBadges(NS, tdp, held)
    assertEqual(tipBadge.badge.tone, "yellow", "the blade (no item info) is a Hold")
    assertTrue(panelBadge.badge ~= nil, "the panel's pill drawn")
    -- red under: a stored color that no surface reads
    assertTrue((Set("tooltip.badgeColors.hold.background", { r = 0.2, g = 0.4, b = 0.6 })))
    assertTrue((Set("tooltip.badgeColors.hold.text", { 0.9, 0.8, 0.7, 1 })))
    assertTrue((Set("tooltip.badgeColors.keep.background", { r = 0.1, g = 0.1, b = 0.1 })))
    local t = NS.Constants.TONE.yellow
    tipBadge, panelBadge = bothBadges(NS, tdp, held)
    assertEqual(rgb3(panelBadge.piece.c.__vertex), rgb3({ t.r, t.g, t.b }), "the panel's too")
    assertEqual(rgb3(tipBadge.piece.c.__vertex), rgb3({ t.r, t.g, t.b }), "still the skin's while Use the skin's colors is on")
    assertTrue((Set("tooltip.badgeColorsFromSkin", false)))
    tipBadge, panelBadge = bothBadges(NS, tdp, held)
    for name, st in pairs({ tooltip = tipBadge, panel = panelBadge }) do
        for piece, tex in pairs(st.piece) do
            assertEqual(rgb3(tex.__vertex), "0.200,0.400,0.600", name .. " " .. piece .. ": Hold's background")
        end
        assertEqual(rgb3(inkOf(st.text)), "0.900,0.800,0.700", name .. ": Hold's text color")
        assertEqual(rgb3(st.icon.__vertex), "0.900,0.800,0.700", name .. ": the icon in the text's color")
    end
    -- another look reads its own pair, the others' defaults untouched
    local keep = NS.ItemSearchTip.Badge({ verdict = "keep", score = 60, reasons = {} })
    assertEqual(rgb3(keep.fill), "0.100,0.100,0.100", "Keep's own background")
    local toss = NS.ItemSearchTip.Badge({ verdict = "toss", score = 60, reasons = {} })
    assertEqual(rgb3(toss.fill), rgb3(NS.defaults.profile.tooltip.badgeColors.toss.background), "Toss's default")
end)

test("badge look: a size or flags change resizes the pill and the room the tooltip keeps for it", function()
    local NS, _, tdp, held = enabled()
    local B = NS.Constants.ITEM_SEARCH.BADGE
    local Set = NS.SchemaRuntime.Set
    local tipBadge = bothBadges(NS, tdp, held)
    local small = tipBadge.badge
    assertEqual(small.height, B.HEIGHT)
    assertTrue((Set("tooltip.badgeSize", 16)))
    local tipBig, panelBig, tip = bothBadges(NS, tdp, held)
    local big = tipBig.badge
    -- red under: parts memoized across the change (the same width, the old face)
    assertTrue(big ~= small, "the parts built again")
    assertEqual(big.width, small.width + math.ceil(#big.text * 16 * B.EM) - math.ceil(#small.text * 10 * B.EM))
    assertEqual(big.height, 16 + B.TEXT_PAD, "the pill as tall as its text and TEXT_PAD")
    for name, st in pairs({ tooltip = tipBig, panel = panelBig }) do
        assertEqual(faceOf(st.text)[2], 16, name .. ": the text at 16 points")
        local p = st.piece.tl.__points[#st.piece.tl.__points]
        assertEqual(p[5], big.height / 2, name .. ": the fill hung for the taller pill")
        assertEqual(#st.piece.tl.__points, 1, name .. ": hung again, not twice")
    end
    local h, w = tip.__lines[3].right:match("^|T[^:]+:(%d+):(%d+):")
    assertEqual(tonumber(w), big.width, "the tooltip keeps the wider room"); assertEqual(tonumber(h), big.height)
    assertTrue((Set("tooltip.badgeFlags", "THICKOUTLINE")))
    local thick = bothBadges(NS, tdp, held)
    assertEqual(thick.badge.width, big.width + B.FLAG_PAD.THICKOUTLINE, "a thick outline wider")
    assertEqual(faceOf(thick.text)[3], "THICKOUTLINE")
    assertTrue((Set("tooltip.badgeFlags", "")))
    local plain = bothBadges(NS, tdp, held)
    assertEqual(faceOf(plain.text)[3], "", "no outline")
    assertNil(plain.text.__shadow and plain.text.__shadow[1] ~= 0 or nil, "never a shadow")
end)

test("badge look: a profile switch builds the badge from the new profile's look", function()
    local NS = enabled()
    local IST = NS.ItemSearchTip
    local v = { verdict = "keep", score = 40, reasons = {} }
    assertTrue((NS.SchemaRuntime.Set("tooltip.badgeSize", 14)))
    assertTrue((NS.SchemaRuntime.Set("tooltip.badgeFlags", "OUTLINE")))
    local before = IST.Badge(v)
    assertEqual(before.size, 14); assertEqual(before.flags, "OUTLINE")
    -- red under: the badge's parts kept from the old profile (no row reaction runs on a switch)
    NS.db:SetProfile("Other")
    local after = IST.Badge(v)
    assertTrue(after ~= before, "built again")
    assertEqual(after.size, 10, "the new profile's default 10 points"); assertEqual(after.flags, "", "no outline")
end)
