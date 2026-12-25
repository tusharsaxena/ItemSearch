-- tests/test_item_search_tip_block.lua — the item tooltip block's kept content, end to end (TB-IS,
-- LibKa0s v1.124.0 re-vendor run): what the block draws on a tooltip someone else owns, and what it
-- keeps across the client's refills. Characterization first (what is drawn: the rows, the rule, the
-- line fonts, the hung badge and crafting column, their survival through a refill and their sweep,
-- the comparison tooltips, the stand-down), then the port onto LibKa0s-TooltipBlock-1.0. Every case
-- reads what a player would see (a region drawn, a line's font), so it holds on either side of the
-- port. The tooltip is tests/mock_tooltip_data.lua's double; ForeverDB is the kit's fake.

local T = _G.IS_TEST
local test, assertEqual, assertTrue, assertFalse =
    T.test, T.assertEqual, T.assertTrue, T.assertFalse

local FDB = dofile("tests/_kit/mock_foreverdb.lua")
local TDP = dofile("tests/mock_tooltip_data.lua")
local IDS = FDB.IDS

local LINEN = 2589   -- Linen Cloth: a First Aid and Tailoring reagent in the shipped table

local function enabled(opts)
    opts = opts or {}
    local tdp
    local NS, _, m = T.enableAddon{ mock = function(mm)
        FDB.install(mm, { preset = "present" })
        tdp = TDP.install(mm, { fonts = true })
        mm.GetCoinTextureString = function(copper) return ("%dc"):format(copper) end
        if opts.setup then opts.setup(mm) end
    end }
    NS.db.profile.tooltip.badge = opts.badge == true
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    NS.ForeverDB.Available()   -- ForeverDB loaded (the scheduler loads it; a lookup loads in the harness)
    return NS, m, tdp
end

-- Whether `region` is drawn: shown, and every frame it hangs in shown, up to the tooltip itself
-- (whose own hide is the client's, not the block's).
local function drawn(region)
    local r = region
    while r and not r.__lines do
        if type(r.IsShown) == "function" and not r:IsShown() then return false end
        r = r.__owner or r.__parent
    end
    return region ~= nil
end

-- The separator the block drew on `tip`: its shown, visible rule texture (WHITE8X8, not an invisible
-- edge), or nil.
local function ruleDrawn(tip)
    for _, t in ipairs(tip.__textures) do
        if t.__texture == "Interface\\Buttons\\WHITE8X8" and t:GetAlpha() ~= 0 and t:IsShown() then return t end
    end
    return nil
end

local function badgeDrawn(NS, tip)
    local st = NS.ItemSearchTip.BadgeOf(tip)
    return st ~= nil and drawn(st.text)
end

-- How many of the block's lines on `tip` are drawn in another font object than the client's line font.
local function sized(m, tip)
    local n = 0
    for i = 1, #tip.__lines do
        local fs = m[tip.__name .. "TextLeft" .. i]
        if fs and fs:GetFontObject() ~= TDP.LINE_FONT then n = n + 1 end
    end
    return n
end

local function skills(mm, ranks)
    mm.C_SkillInfo = { GetSkillLineInfo = function(id)
        local r = ranks[id]
        if r then return { skillLineRank = r, skillLineMaxRank = 300 } end
        return nil
    end }
end

-- ── characterization: what the block draws today ────────────────────────────────────────────

test("tip block: a fill draws the rule, the label and rows in role fonts, and the badge on the label line", function()
    local NS, m, tdp = enabled({ badge = true })
    local tip = tdp.tooltip("GameTooltip")
    tdp.show(tip, IDS.blade)
    assertEqual(tip.__lines[3].text, "Search Master", "item name, spacer, label")
    local rule = ruleDrawn(tip)
    assertTrue(rule ~= nil, "the separator drawn")
    assertEqual(select(2, rule:GetPoint(1)):GetAlpha(), 0, "hung from an invisible edge")
    assertTrue(sized(m, tip) >= 3, "the label and the rows drawn in role fonts")
    assertTrue(m.GameTooltipTextLeft1:GetFontObject() == TDP.LINE_FONT, "the client's line untouched")
    assertTrue(m.GameTooltipTextLeft2:GetFontObject() == TDP.LINE_FONT, "the spacer untouched")
    assertTrue(badgeDrawn(NS, tip), "the badge drawn")
    assertEqual(select(2, m.GameTooltipTextLeft3:GetFont()), 14, "the label at its size")
end)

test("tip block: the badge and the crafting column survive a refill of the same item and are swept after another", function()
    local NS, m, tdp = enabled({ badge = true, setup = function(mm) skills(mm, { [197] = 50, [129] = 1 }) end })
    NS.db.profile.tooltip.header, NS.db.profile.tooltip.rows = false, 20
    local tip = tdp.tooltip("GameTooltip")
    tdp.show(tip, LINEN)
    local col
    for _, fs in ipairs(tip.__strings) do
        if fs.__justify == "RIGHT" and drawn(fs) then col = fs; break end
    end
    assertTrue(col ~= nil, "a crafting column drawn")
    assertTrue(badgeDrawn(NS, tip), "the badge drawn")
    -- the client's refill: clear, hide, fill again
    tip:ClearLines(); tdp.hide(tip); tdp.show(tip, LINEN)
    assertTrue(drawn(col) and badgeDrawn(NS, tip), "through the refill, before the next frame")
    m.advance(0)
    -- red under: hidden by the clear (the one-frame blink, R4-DW-06) or never claimed again
    assertTrue(drawn(col) and badgeDrawn(NS, tip), "claimed again: up after the next frame")
    -- an item with no block: the clear leaves them up for one frame, the sweep takes them down
    tip:ClearLines(); tdp.hide(tip); tdp.show(tip, IDS.pebble)
    m.advance(0)
    -- red under: a badge or column left on a tooltip that shows something else
    assertFalse(drawn(col), "the column swept")
    assertFalse(badgeDrawn(NS, tip), "the badge swept")
    assertTrue(ruleDrawn(tip) == nil, "no rule")
end)

test("tip block: a comparison tooltip draws nothing by default, the whole block with its setting", function()
    local NS, m, tdp = enabled()
    local shop = tdp.tooltip("ShoppingTooltip1")
    tdp.show(shop, IDS.blade)
    -- red under: the comparison tooltips on by default (the owner: off)
    assertEqual(#shop.__lines, 1, "the client's line alone")
    assertTrue(ruleDrawn(shop) == nil, "no rule")
    NS.db.profile.tooltip.comparison = true
    shop:ClearLines(); tdp.show(shop, IDS.blade)
    assertTrue(#shop.__lines > 3, "the block")
    assertTrue(ruleDrawn(shop) ~= nil, "its rule")
    assertTrue(sized(m, shop) >= 2, "its fonts")
    shop:ClearLines()
    assertEqual(sized(m, shop), 0, "every font put back on the clear")
end)

test("tip block: stood down, a fill draws nothing; stood up again, the next fill draws the block", function()
    local NS, _, tdp = enabled()
    local tip = tdp.tooltip("GameTooltip")
    NS.SchemaRuntime.Set("enabled", false)
    tdp.show(tip, IDS.blade)
    assertEqual(#tip.__lines, 1, "nothing written while stood down")
    NS.SchemaRuntime.Set("enabled", true)
    tdp.hide(tip); tdp.show(tip, IDS.blade)
    -- red under: a stand-up that never puts the post call back
    assertTrue(#tip.__lines > 3, "the block after the stand-up")
    assertTrue(ruleDrawn(tip) ~= nil)
end)

-- ── the port: LibKa0s-TooltipBlock-1.0 (TB-IS) ──────────────────────────────────────────────

test("tip block: the block is LibKa0s-TooltipBlock-1.0's, one hook in its Item list, read through RuleOf, Held and Hung", function()
    local NS, m, tdp = enabled({ badge = true, setup = function(mm) skills(mm, { [197] = 50, [129] = 1 }) end })
    NS.db.profile.tooltip.rows = 20
    local TBL = m.LibStub("LibKa0s-TooltipBlock-1.0")
    local block = NS.ItemSearchTip.Block
    -- red under: the host's own post call, separator, fonts and kept regions (before the port)
    assertTrue(block ~= nil and TBL.__blocks.SearchMaster == block, "the library's block, named after the addon")
    assertEqual(#(TBL.__hooks.Item or {}), 1, "one hook in the library's Item list")
    assertEqual(tdp.count(), 1, "one trampoline with the client")
    local tip = tdp.tooltip("GameTooltip")
    tdp.show(tip, LINEN)
    assertTrue(block:RuleOf(tip) ~= nil and block:RuleOf(tip) == ruleDrawn(tip), "the drawn rule is the block's")
    assertEqual(block:Held(tip), sized(m, tip) + (function()
        local n = 0
        for i = 1, #tip.__lines do
            local fs = m["GameTooltipTextRight" .. i]
            if fs and fs:GetFontObject() ~= TDP.LINE_FONT then n = n + 1 end
        end
        return n
    end)(), "every line font the block drew is held")
    local cols = 0
    for _, fs in ipairs(tip.__strings) do
        if fs.__justify == "RIGHT" and drawn(fs) then cols = cols + 1 end
    end
    assertTrue(cols > 0, "crafting columns drawn")
    assertEqual(block:Hung(tip), cols + 1, "the badge and every column hung")
    tip:ClearLines()
    assertEqual(block:Held(tip), 0, "the clear put every font back")
    assertEqual(block:Hung(tip), 0, "and unclaimed every hung region")
end)

test("tip block: a stand-down takes the block down at once and unhooks it; a stand-up hooks it again", function()
    local NS, m, tdp = enabled({ badge = true })
    local TBL = m.LibStub("LibKa0s-TooltipBlock-1.0")
    local tip = tdp.tooltip("GameTooltip")
    tdp.show(tip, IDS.blade)
    assertTrue(ruleDrawn(tip) ~= nil and badgeDrawn(NS, tip) and sized(m, tip) > 0)
    NS.SchemaRuntime.Set("enabled", false)
    -- red under: a stand-down that leaves the rule, the badge and the line fonts up until the next clear
    assertTrue(ruleDrawn(tip) == nil, "the rule down now")
    assertFalse(badgeDrawn(NS, tip), "the badge down now")
    assertEqual(sized(m, tip), 0, "every line font put back now")
    assertEqual(#(TBL.__hooks.Item or {}), 0, "unhooked: a stood-down addon runs nothing on a hover")
    NS.SchemaRuntime.Set("enabled", true)
    assertEqual(#(TBL.__hooks.Item or {}), 1, "hooked again")
    assertEqual(tdp.count(), 1, "still one trampoline with the client")
end)

test("tip block: the key reads an item tooltip that answers only its tooltip data", function()
    local NS, _, tdp = enabled()
    local tip = tdp.tooltip("GameTooltip")
    tdp.show(tip, IDS.blade)
    tip.GetItem = nil
    tip.GetTooltipData = function() return { type = 0, id = IDS.blade } end
    -- red under: the host's GetItem-only read
    assertEqual(NS.ItemSearchKey.HoveredItem(), IDS.blade)
    tdp.hide(tip)
    assertTrue(NS.ItemSearchKey.HoveredItem() == nil, "hidden: no hover")
end)

-- The two cases of the TB-IS review (2026-12-01): the size rows' repaint draws only the block's own
-- lines, on the tooltips that still show their item, and every one of them follows.

-- How many of `tip`'s lines, left or right, are drawn at `size` points.
local function atSize(m, tip, size)
    local n = 0
    for i = 1, #tip.__lines do
        for _, side in ipairs({ "TextLeft", "TextRight" }) do
            local fs = m[tip.__name .. side .. i]
            if fs and fs:GetFontObject() ~= TDP.LINE_FONT and select(2, fs:GetFont()) == size then n = n + 1 end
        end
    end
    return n
end

-- Every line font string of `tip`'s, left and right, drawn in another object than the client's: every
-- one the client made, shown or not (a cleared tooltip still owns its font strings).
local function sizedBoth(m, tip)
    local n = 0
    for i = 1, 60 do
        for _, side in ipairs({ "TextLeft", "TextRight" }) do
            local fs = m[tip.__name .. side .. i]
            if fs and fs:GetFontObject() ~= TDP.LINE_FONT then n = n + 1 end
        end
    end
    return n
end

test("tip block: a repaint after a hover on one tooltip and a block on another never touches the first one's lines", function()
    local NS, m, tdp = enabled()
    local IST, block, T2 = NS.ItemSearchTip, NS.ItemSearchTip.Block, NS.db.profile.tooltip
    T2.headingSize = 13
    local gt = tdp.tooltip("GameTooltip")
    tdp.show(gt, IDS.blade)
    T2.headingSize = 12
    IST.RepaintFonts()
    gt:ClearLines(); tdp.hide(gt)
    assertEqual(sizedBoth(m, gt), 0, "the clear put GameTooltip's lines back")
    local ir = tdp.tooltip("ItemRefTooltip")
    tdp.show(ir, IDS.blade)
    T2.headingSize = 13
    IST.RepaintFonts()
    -- red under: one shared last tooltip and key for every role (the heading's string on GameTooltip)
    assertEqual(sizedBoth(m, gt), 0, "the hidden GameTooltip's lines keep the client's font")
    assertEqual(block:Held(ir), sizedBoth(m, ir), "ItemRefTooltip holds only its own lines")
    assertTrue(atSize(m, ir, 13) >= 1, "ItemRefTooltip's heading follows the size row")
end)

test("tip block: a size row's repaint reaches a pinned tooltip after a hover on another one cleared", function()
    local NS, m, tdp = enabled()
    local IST = NS.ItemSearchTip
    local ir = tdp.tooltip("ItemRefTooltip")
    tdp.show(ir, IDS.blade)
    local gt = tdp.tooltip("GameTooltip")
    tdp.show(gt, IDS.blade)
    gt:ClearLines(); tdp.hide(gt)
    NS.db.profile.tooltip.labelSize = 16
    IST.RepaintFonts()
    -- red under: a repaint that returns unless the last tooltip drawn still shows its item
    assertEqual(select(2, m.ItemRefTooltipTextLeft3:GetFont()), 16, "the pinned label grows at once")
    assertEqual(sizedBoth(m, gt), 0, "the cleared GameTooltip stays put back")
end)

test("tip block: a paint after a clear hangs exactly what it draws (no region of the last item counted)", function()
    local NS, _, tdp = enabled({ badge = true, setup = function(mm) skills(mm, { [197] = 50, [129] = 1 }) end })
    NS.db.profile.tooltip.rows = 20
    local block = NS.ItemSearchTip.Block
    local tip = tdp.tooltip("GameTooltip")
    tdp.show(tip, LINEN)
    assertTrue(block:Hung(tip) > 1, "the badge and the columns hung")
    tip:ClearLines(); tdp.hide(tip)
    NS.db.profile.tooltip.badge = false
    tdp.show(tip, IDS.blade)
    -- red under: a column or the badge the host hid but still counted as claimed
    assertEqual(block:Hung(tip), 0, "the blade hangs nothing with the badge off")
end)
