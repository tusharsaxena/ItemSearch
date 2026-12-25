-- tests/test_item_search_tip.lua — Search Master's block on every item tooltip (DropWatcher#17, Item
-- Search spec §4.4, mockup board 1; modules/ItemSearchTip.lua). The client's TooltipDataProcessor is
-- this addon's own test double (tests/mock_tooltip_data.lua): the kit models none. Every ForeverDB
-- value is the kit fake's invented data (tests/_kit/mock_foreverdb.lua); the Crafting rows read the
-- shipped recipe table (Blizzard client DB2 data, LibKa0s-Recipes-1.0).

local T = _G.IS_TEST
local test, assertEqual, assertTrue, assertFalse, assertNil =
    T.test, T.assertEqual, T.assertTrue, T.assertFalse, T.assertNil

local FDB = dofile("tests/_kit/mock_foreverdb.lua")
local TDP = dofile("tests/mock_tooltip_data.lua")
local IDS = FDB.IDS


local LINEN = 2589   -- Linen Cloth: a First Aid and Tailoring reagent in the shipped table

local function tipSettings(NS) return NS.db.profile.tooltip end

-- The addon enabled with the ForeverDB fake and the tooltip double; `load` makes the first ask (IS.Ask).
-- `setup(m)` runs on the mock before the load. The verdict badge (round 3 spec §4.5) is switched
-- off unless `badge` is true, so the cases about the sections read their lines where they were;
-- tests/test_item_search_verdict.lua covers the badge on the tooltip. Answers NS, the mock, the
-- double, the fake.
local function enabled(opts)
    opts = opts or {}
    local tdp, fake
    local NS, _, m = T.enableAddon{ mock = function(mm)
        fake = FDB.install(mm, { preset = opts.preset or "present" })
        tdp = TDP.install(mm, { fonts = true })
        mm.GetCoinTextureString = function(copper) return ("%dc"):format(copper) end
        if opts.setup then opts.setup(mm) end
    end }
    if NS.db then tipSettings(NS).badge = opts.badge == true end
    if opts.load ~= false then
        m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
        NS.ForeverDB.Available()   -- ForeverDB loaded (the scheduler loads it; a lookup loads in the harness)
    end
    return NS, m, tdp, fake
end

-- A block line's text with the rows' bullet ("·" in muted gold, the owner's 2026-11-28 bullet for every
-- section) written plain, so a case reads "  · <row>".
-- A heading's icon (IS-7, NS.ItemSearchHeadIcons) is dropped too, so a case reads the heading's words;
-- tests/test_item_search_head_icons.lua pins the icon itself.
local function bare(s) return (s:gsub("^|T[^|]*|t ", "")) end
local function plain(s) return (bare(s):gsub("|cff%x%x%x%x%x%x·|r", "·")) end

-- The block's lines on `tip` (the double writes one client line first: the item's name), the bullet plain.
local function block(tdp, tip)
    local out = tdp.texts(tip)
    table.remove(out, 1)
    for i, s in ipairs(out) do out[i] = plain(s) end
    return out
end

local function find(lines, needle)
    for i, s in ipairs(lines) do
        if s:find(needle, 1, true) then return i end
    end
    return nil
end

-- ── the hook ────────────────────────────────────────────────────────────────────────────────

test("item search tip: one Item post call is registered at OnEnable, once a session", function()
    local NS, _, tdp = enabled({ load = false })
    -- red under: no Install at OnEnable, or a second registration on a second Install
    assertEqual(tdp.count(), 1)
    assertTrue(NS.ItemSearchTip.Install())
    assertEqual(tdp.count(), 1, "Install again registers nothing")
end)

-- ── the owner's rule: nothing before ForeverDB loads, or without it ─────────────────────────

test("item search tip: the first item hover loads ForeverDB the next frame, never in the post call; the block from the next hover (clients-§11)", function()
    local _, m, tdp, fake = enabled({ load = false })
    local tip = tdp.tooltip("GameTooltip")
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    m.advance(60)
    assertEqual(fake.loads, 0, "login loads nothing")
    tdp.show(tip, LINEN)
    tdp.show(tip, IDS.blade)
    -- red under: a block before the load (even Crafting: the owner), or a load inside the post call
    assertEqual(#block(tdp, tip), 0); assertEqual(fake.loads, 0)
    m.advance(0)
    -- red under: a hover that never asks (ForeverDB would wait for the window)
    assertEqual(fake.loads, 1, "two hovers in one frame: one load, the next frame")
    tdp.hide(tip)
    tdp.show(tip, IDS.blade)
    assertTrue(#block(tdp, tip) > 0, "after the load the block shows")
    tdp.hide(tip)
    tdp.show(tip, LINEN)
    m.advance(1)
    assertEqual(fake.loads, 1, "a later hover loads nothing again")
end)

test("item search tip: a hover asks only for the block it would draw: switch off, Shift-only without Shift, or test mode ask nothing", function()
    local NS, m, tdp, fake = enabled({ load = false })
    local tip = tdp.tooltip("GameTooltip")
    NS.SchemaRuntime.Set("tooltip.enabled", false)
    tdp.show(tip, IDS.blade); m.advance(1)
    -- red under: a hover asking for a block switched off (the window alone is on)
    assertEqual(fake.loads, 0, "tooltip switch off")
    NS.SchemaRuntime.Set("tooltip.enabled", true)
    tipSettings(NS).shiftOnly = true
    m.shift = false
    tdp.hide(tip); tdp.show(tip, IDS.blade); m.advance(1)
    assertEqual(fake.loads, 0, "Shift-only, Shift up")
    NS.ToggleTestMode()
    m.shift = true
    tdp.hide(tip); tdp.show(tip, IDS.blade); m.advance(1)
    assertEqual(fake.loads, 0, "test mode: the canned reader stands in")
    NS.ToggleTestMode()
    tdp.hide(tip); tdp.show(tip, IDS.blade); m.advance(1)
    assertEqual(fake.loads, 1, "Shift held, test mode off: the hover asks")
end)

test("item search tip: without ForeverDB (or a failed load) no block, not even Crafting", function()
    for _, preset in ipairs({ "missing", "loadfails" }) do
        local _, _, tdp = enabled({ preset = preset })
        local tip = tdp.tooltip("GameTooltip")
        tdp.show(tip, LINEN)
        -- red under: the shipped table's Crafting rows drawn without ForeverDB
        assertEqual(#block(tdp, tip), 0, preset)
    end
end)

-- ── what it writes ──────────────────────────────────────────────────────────────────────────

test("item search tip: separator, label line, Drops from, Sold by and Quests, in order; no hint unbound", function()
    local _, _, tdp = enabled()
    local tip = tdp.tooltip("GameTooltip")
    tdp.show(tip, IDS.blade)
    local b = block(tdp, tip)
    -- red under: the old 160-wide rule escape (round 3 spec §4.2, item 14b: it set the tooltip's width)
    assertEqual(b[1], " ", "the separator's spacer line, no escape")
    -- owner ruling R11: the label line reads Search Master, and no other line names the addon
    assertEqual(b[2], "Search Master", "the label line, nothing at its right yet")
    assertEqual(find(b, "Search Master"), 2, "no title line")
    assertEqual(b[4], "Drops from")
    -- a gap line above and under every heading (FU-IS-HEADGAP, FU-IS-HEADGAP2): Drops from's (the
    -- one above it under the label), Sold by's and Quests'
    assertEqual(b[3], " "); assertEqual(b[5], " "); assertEqual(b[11], " "); assertEqual(b[13], " ")
    assertEqual(b[16], " "); assertEqual(b[18], " ")
    -- ranked for a level-80 player standing nowhere (feedback spec §3): the object and the
    -- container (no level) before the creatures far below the band, each tier by chance
    assertEqual(b[6], "  · Fixture Crate | 100%")
    assertEqual(b[7], "  · Fixture Coffer | 5.0%")
    assertEqual(b[8], "  · Fixture Gnoll (10-12) | 25%")
    -- red under: the old default of 5 rows per section (ISR3-DW-07: 3), which listed the Kobold too
    assertEqual(b[9], "  · World drop | level 8+")
    assertEqual(b[10], "  and 1 more")
    assertEqual(b[12], "Sold by")
    -- neither vendor is in your zone or on your continent: the cheaper first, each with its own
    -- price (round 3 spec §4.4: the trainer's vp 1200, the vendor's vendx 1400)
    assertEqual(b[14], "  · Fixture Trainer | 1200c"); assertEqual(b[15], "  · Fixture Vendor | 1400c")
    -- IS-9: the quest that rewards the blade is a Quests line of its own, labeled (the old Also
    -- section, off by default, folded in)
    assertEqual(b[17], "Quests")
    assertTrue(b[19]:find("Reward from:|r Fixture Errand (12)", 1, true) ~= nil, b[19])
    -- red under: a hint with nothing bound
    assertEqual(#b, 19)
    assertTrue(find(b, "open in Search Master") == nil)
end)

test("item search tip: an unknown drop rate reads a ? on the right, never \"rate unknown\" (R6-DW-04)", function()
    local NS, _, tdp = enabled()
    tipSettings(NS).rows = 5
    local tip = tdp.tooltip("GameTooltip")
    tdp.show(tip, IDS.blade)
    local b = block(tdp, tip)
    local kobold
    for _, line in ipairs(b) do
        if line:find("^  · Fixture Kobold") then kobold = kobold or line end
        -- red under: the owner's "rate unknown which gets cut off (same in tooltip)"
        assertTrue(line:find("rate unknown", 1, true) == nil, "no rate unknown: " .. line)
    end
    assertTrue(kobold ~= nil and kobold:find(" | %?$") ~= nil, "the Kobold's unknown rate as a ?: " .. tostring(kobold))
end)

test("item search tip: a Horde player's Sold by hides the Alliance trainer by default and counts it (R4-DW-08)", function()
    local NS, _, tdp = enabled({ setup = function(mm) mm.UnitFactionGroup = function() return "Horde", "Horde" end end })
    local tip = tdp.tooltip("GameTooltip")
    assertTrue(NS.ItemSearchTip.Options().hideOtherFaction, "on by default (the owner)")
    tdp.show(tip, IDS.blade)
    local b = block(tdp, tip)
    local s = find(b, "Sold by")
    -- red under: "Fixture Trainer | Alliance only" in red (the trainer is ForeverDB's "A")
    assertEqual(b[s + 2], "  · Fixture Vendor | 1400c")
    assertEqual(b[s + 3], "  · +1 other-faction vendor")
    assertTrue(find(b, "Fixture Trainer") == nil)
    NS.db.profile.hideOtherFaction = false
    assertFalse(NS.ItemSearchTip.Options().hideOtherFaction)
    tdp.hide(tip)
    tdp.show(tip, IDS.blade)
    b = block(tdp, tip)
    assertTrue(find(b, "Fixture Trainer | Alliance only") ~= nil, "off: the other side's vendor in red")
    assertTrue(find(b, "other-faction") == nil)
end)

test("item search tip: the hint names the bound key as the client writes it, and its switch hides it", function()
    local NS, m, tdp = enabled()
    m.bindKey("ALT-CTRL-S", NS.Constants.ITEM_SEARCH.BINDING)
    -- the client names the chord in its own order; the hint writes Ctrl, Alt, Shift (R11)
    m.GetBindingText = function(key) return key == "ALT-CTRL-S" and "Alt-Ctrl-S" or key end
    local tip = tdp.tooltip("GameTooltip")
    tdp.show(tip, IDS.blade)
    -- the key in the library's hint-key role, inside a hint-action line (IR-IS-T5, LibKa0s#142)
    local IST = NS.ItemSearchTip
    assertEqual(tip.__lines[#tip.__lines].text, IST.Block:RoleText("hint-key", "Ctrl-Alt-S") .. ": open in Search Master")
    tipSettings(NS).hint = false
    tdp.show(tip, IDS.blade)
    local b = block(tdp, tip)
    assertTrue(find(b, "open in Search Master") == nil, "the hint's switch")
end)

-- The separator texture's first two points, as { point, relative, relPoint, x, y } each.
local function rulePoints(tex)
    return { tex:GetPoint(1) }, { tex:GetPoint(2) }
end

local function pointText(p, rel)
    return table.concat({ p[1], tostring(p[2] == rel), p[3], p[4], p[5] }, ",")
end

test("item search tip: the separator stays one physical pixel when the UI scale moves between two shows (R4-REV)", function()
    local NS, m, tdp = enabled()
    local factor = 0.5
    m.PixelUtil = { GetPixelToUIUnitFactor = function() return factor end }
    local tip = tdp.tooltip("GameTooltip")
    tip.GetEffectiveScale = function() return 1 end
    tdp.show(tip, IDS.blade)
    local tex = NS.ItemSearchTip.Block:RuleOf(tip)
    assertEqual(tex:GetHeight(), 0.5, "one physical pixel at the first scale")
    tdp.hide(tip)
    m.advance(0)
    -- red under: the height set once, when the line was made (a UI or tooltip scale change later in
    -- the session left it 0.5 units: two pixels, or none once snapped)
    factor = 0.75
    tdp.show(tip, IDS.blade)
    assertEqual(tex:GetHeight(), 0.75, "re-read on the next claim")
    local sets, set = 0, tex.SetHeight
    tex.SetHeight = function(self, h) sets = sets + 1; return set(self, h) end
    tdp.hide(tip)
    m.advance(0)
    tdp.show(tip, IDS.blade)
    assertEqual(sets, 0, "an unchanged scale sets nothing")
    tex.SetHeight = set
    m.PixelUtil = nil
end)

-- RV124A-IS (LibKa0s v1.124.0, CorePixel minor 2): the pixel is Core's public PixelSize.
test("item search tip: the separator's pixel is LibKa0s-Core's public PixelSize", function()
    local NS, m, tdp = enabled()
    local core = m.LibStub("LibKa0s-Core-1.0")
    local pub, priv = core.PixelSize, core.__PixelSize
    core.PixelSize = function(_, n) return 0.25 * (n or 1) end
    core.__PixelSize = nil
    local tip = tdp.tooltip("GameTooltip")
    local ok, err = pcall(tdp.show, tip, IDS.blade)
    core.PixelSize, core.__PixelSize = pub, priv
    assertTrue(ok, tostring(err))
    -- red under: the private __PixelSize read (1 without it)
    assertEqual(NS.ItemSearchTip.Block:RuleOf(tip):GetHeight(), 0.25, "the public reader's pixel")
end)

test("item search tip: the separator hangs from the spacer line on two invisible edges, 8 in, one pixel, is.tipRule", function()
    local NS, m, tdp = enabled()
    local IST, C = NS.ItemSearchTip, NS.Constants
    local tip = tdp.tooltip("GameTooltip")
    assertNil(IST.Block:RuleOf(tip), "no texture before the first block")
    tdp.show(tip, IDS.blade)
    local tex = IST.Block:RuleOf(tip)
    assertTrue(tex ~= nil and tex.__owner == tip, "a texture of the tooltip's own")
    -- red under: a measured line (R4-DW-06: two zero-alpha edge textures carry it, no geometry read)
    assertEqual(#tdp.textures(tip), 3, "the line and its two edges")
    assertTrue(tex:IsShown(), "shown with the block")
    assertEqual(C.ITEM_SEARCH.RULE_INSET, 8)
    local left, right = rulePoints(tex)
    local edgeL, edgeR = left[2], right[2]
    assertTrue(edgeL ~= tip and edgeR ~= tip and edgeL ~= edgeR, "hung from the edges, not from the tooltip")
    assertEqual(pointText(left, edgeL), "TOPLEFT,true,BOTTOMLEFT,8,0")
    assertEqual(pointText(right, edgeR), "TOPRIGHT,true,BOTTOMRIGHT,-8,0")
    -- the spacer is line 2 (the client's item name is line 1): each edge's bottom is its left middle
    local spacer = m.GameTooltipTextLeft2
    assertEqual(pointText({ edgeL:GetPoint(1) }, tip), "TOPLEFT,true,TOPLEFT,0,0")
    assertEqual(pointText({ edgeL:GetPoint(2) }, spacer), "BOTTOMRIGHT,true,LEFT,0,0")
    assertEqual(pointText({ edgeR:GetPoint(1) }, tip), "TOPRIGHT,true,TOPRIGHT,0,0")
    assertEqual(pointText({ edgeR:GetPoint(2) }, spacer), "BOTTOMLEFT,true,LEFT,0,0")
    assertEqual(edgeL:GetAlpha(), 0, "an invisible edge"); assertEqual(edgeR:GetAlpha(), 0)
    assertEqual(tex:GetHeight(), 1, "one physical pixel (no PixelUtil in the harness: 1)")
    assertEqual(tex.__texture, "Interface\\Buttons\\WHITE8X8")
    assertTrue(tex.__snap == true, "snapped to the pixel grid: the client places it, so the client rounds it")
    local want = NS.SKIN_TOKENS["is.tipRule"].default
    assertEqual(table.concat(want, ","), "0.55,0.46,0.25,0.9", "a dim gold")
    assertEqual(NS.SKIN_TOKENS["is.tipRule"].follow, "divider")
    local r, g, b, a = NS.SkinColor("is.tipRule")
    assertEqual(table.concat(tex.__vertex, ","), table.concat({ r, g, b, a or 1 }, ","), "tinted is.tipRule")
    -- a hide or a clear marks it stale; nobody claims it, so it comes off on the next frame
    tdp.hide(tip)
    assertTrue(tex:IsShown(), "kept through the hide, for a refill of the same item")
    m.advance(0)
    assertFalse(tex:IsShown(), "unclaimed: off on the next frame")
    tdp.show(tip, IDS.blade)
    assertTrue(tex:IsShown())
    tip:ClearLines()
    assertTrue(tex:IsShown(), "kept through the clear")
    m.advance(0)
    -- red under: a stale line left on a tooltip that shows something else now
    assertFalse(tex:IsShown(), "unclaimed after a clear: off on the next frame")
    tdp.show(tip, IDS.blade)
    assertEqual(#tdp.textures(tip), 3, "made once per tooltip")
end)

-- The client's refill (R4-DW-06, recon (g) H1): about five times a second it clears the tooltip,
-- sometimes hides it (SetOwner on a bag-slot refill), and fills it again, before the lines are laid out.
local function refill(m, tdp, tip, itemID)
    tip:ClearLines()
    tdp.hide(tip)
    tip.__top = nil
    tdp.show(tip, itemID)
    return m
end

test("item search tip: a refill of the same item keeps the separator up: no one-frame gap", function()
    local NS, m, tdp = enabled()
    local tip = tdp.tooltip("GameTooltip")
    tdp.show(tip, IDS.blade)
    local tex = NS.ItemSearchTip.Block:RuleOf(tip)
    local hides, hide = 0, tex.Hide
    tex.Hide = function(self) hides = hides + 1; return hide(self) end
    refill(m, tdp, tip, IDS.blade)
    -- red under: hidden on the clear or the hide, and put back only once the tooltip is laid out
    assertTrue(tex:IsShown(), "shown through the refill, before the next frame")
    assertEqual(hides, 0, "never hidden on a refill of the same item")
    m.advance(0)
    assertTrue(tex:IsShown(), "claimed again: still up after the next frame")
    assertEqual(hides, 0)
    -- another item with no block: the stale line comes off on the next frame
    refill(m, tdp, tip, IDS.pebble)
    m.advance(0)
    assertFalse(tex:IsShown(), "an item with no block: off")
end)

test("item search tip: a refill never draws the separator at a second height: no ghost line", function()
    local NS, m, tdp = enabled()
    local tip = tdp.tooltip("GameTooltip")
    tdp.show(tip, IDS.blade)
    local tex = NS.ItemSearchTip.Block:RuleOf(tip)
    -- the spacer's font string answers the previous pass's rect while the tooltip's top moves, and a
    -- later post call (another addon's) adds a line and shows the tooltip again, which resizes it
    local spacer = m.GameTooltipTextLeft2
    spacer.GetTop = function() return 476 end
    spacer.GetBottom = function() return 464 end
    m.TooltipDataProcessor.AddTooltipPostCall(m.Enum.TooltipDataType.Item, function(t)
        t:AddLine("Another addon")
        t.__top = 513
        tdp.resize(t)
    end)
    local ys, seen = {}, 0
    local setPoint = tex.SetPoint
    tex.SetPoint = function(self, ...)
        local y = select(5, ...)
        if not ys[tostring(y)] then ys[tostring(y)] = true; seen = seen + 1 end
        return setPoint(self, ...)
    end
    tip.__top = 520
    tdp.refresh(tip, IDS.blade)
    m.advance(0)
    -- red under: measured three times a rebuild from half-finished layout passes (recon (g) H2)
    assertTrue(seen <= 1, "one height a refill, got " .. seen)
    assertTrue(tex:IsShown())
end)

test("item search tip: the post call never shows the tooltip mid-fill; a paint outside a fill does", function()
    local NS, _, tdp = enabled()
    local IST = NS.ItemSearchTip
    local tip = tdp.tooltip("GameTooltip")
    tdp.show(tip, IDS.blade)
    local before = tip.shows
    tdp.refresh(tip, IDS.blade)
    -- red under: DW's own Show inside the client's fill (it resized the tooltip before later post calls)
    assertEqual(tip.shows - before, 1, "the client's own show alone")
    before = tip.shows
    IST.Paint(tip, { { text = "x", tone = "plain" } })
    assertEqual(tip.shows - before, 1, "a shown tooltip painted outside a fill lays itself out again")
end)

test("item search tip: Separator line off: no spacer and no hairline; the label line stays", function()
    local NS, _, tdp = enabled()
    local tip = tdp.tooltip("GameTooltip")
    tdp.show(tip, IDS.blade)
    local tex = NS.ItemSearchTip.Block:RuleOf(tip)
    tipSettings(NS).header = false
    tdp.show(tip, IDS.blade)
    local b = block(tdp, tip)
    -- red under: the label line tied to the separator's switch (14a: always drawn with the block)
    assertEqual(b[1], "Search Master"); assertEqual(b[2], " ", "the gap above the first heading"); assertEqual(b[3], "Drops from")
    assertFalse(tex:IsShown(), "no hairline")
    local label = tip.__lines[2]
    local t = NS.Constants.TONE.mutedGold
    assertEqual(table.concat({ label.r, label.g, label.b }, ","), table.concat({ t.r, t.g, t.b }, ","), "the label's muted gold")
    -- the settings row's name and words (spec §5)
    local row = NS.SchemaRuntime.FindRow("tooltip.header")
    assertEqual(row.label, "Separator line")
    assertTrue(row.tooltip:find("thin line", 1, true) ~= nil)
end)

test("item search tip: sections follow their switches and the stored order; Quests labels each quest's relation (IS-9)", function()
    local NS, _, tdp = enabled()
    local p = tipSettings(NS)
    p.header, p.sections.drops = false, false
    p.order = { "quests", "bogus", "vendors", "quests", "also" }
    local tip = tdp.tooltip("GameTooltip")
    tdp.show(tip, IDS.blade)
    local b = block(tdp, tip)
    -- red under: a switched-off section drawn, an unknown key (or the retired "also") failing, or the
    -- stored order ignored
    assertEqual(b[1], "Search Master")
    assertEqual(b[3], "Quests")
    -- red under: the old Also section's "Reward from | <Title>", the relation as a heading to infer
    assertTrue(b[5]:find("|t |c%x+Reward from:|r Fixture Errand %(12%)") ~= nil, b[5])
    assertEqual(b[7], "Sold by")
    assertTrue(find(b, "Drops from") == nil)
    assertTrue(find(b, "Also") == nil, "no Also section")
    tdp.show(tip, IDS.letter)
    assertTrue(block(tdp, tip)[5]:find("|t |c%x+Starts quest:|r Fixture Summons %(15%)") ~= nil, block(tdp, tip)[5])
    -- two quests: each its own line, by level
    tdp.show(tip, IDS.cloak)
    b = block(tdp, tip)
    assertTrue(b[5]:find("Reward from:|r Fixture Errand (12)", 1, true) ~= nil, b[5])
    assertTrue(b[6]:find("Reward from:|r Fixture Hunt (14)", 1, true) ~= nil, b[6])
    -- an objective with no drop row: Used in quest
    tdp.show(tip, IDS.leather)
    assertTrue(block(tdp, tip)[5]:find("Used in quest:|r Fixture", 1, true) ~= nil, block(tdp, tip)[5])
end)

-- A facts table for IST.Lines (ForeverDB loaded), every section empty but what `extra` sets.
local function bareFacts(extra)
    local f = { fdb = "loaded", item = {}, drops = {}, gathered = {}, vendors = {}, quests = {}, crafting = {},
        rewardFrom = {}, skinnedFrom = {} }
    for k, v in pairs(extra or {}) do f[k] = v end
    return f
end

local function texts(lines)
    local out = {}
    for _, l in ipairs(lines) do out[#out + 1] = plain(l.text) end
    return out
end

test("item search tip: an objective that drops reads Drop for quest; a quest the item starts and needs reads Starts quest, once (IS-9)", function()
    local NS = enabled()
    local IST = NS.ItemSearchTip
    local o = IST.Options()
    o.header, o.hint = false, false
    local q = { id = 7, title = "Invented Hunt", level = 10, state = "todo" }
    local b = texts(IST.Lines(bareFacts({ drops = { { name = "Invented Wolf", chance = 0.5 } }, quests = { q } }), o))
    -- red under: the objective read as Used in quest though a creature drops it
    assertTrue(b[find(b, "Quests") + 2]:find("Drop for quest:|r Invented Hunt (10)", 1, true) ~= nil)
    -- the quest the item starts is also one of its objectives: one line, Starts quest (the precedence)
    b = texts(IST.Lines(bareFacts({ quests = { q }, startsQuest = { id = 7, title = "Invented Hunt", level = 10 },
        rewardFrom = { { id = 8, title = "Invented Errand", level = 4 } } }), o))
    local at = find(b, "Quests")
    assertTrue(b[at + 2]:find("Starts quest:|r Invented Hunt (10)", 1, true) ~= nil, b[at + 2])
    -- the relation before the level: Starts before a lower Reward from
    assertTrue(b[at + 3]:find("Reward from:|r Invented Errand (4)", 1, true) ~= nil, b[at + 3])
    assertEqual(#b, at + 3, "the started quest once")
end)

test("item search tip: a quest item ForeverDB ties to no quest reads Quest item (quest unknown) (IS-9, the owner)", function()
    local NS = enabled()
    local IST = NS.ItemSearchTip
    local o = IST.Options()
    o.header, o.hint = false, false
    -- Wanted Notice 221314's shape: a drop row and bind type 4, but no start, rew or qx row
    local f = bareFacts({ item = { bindType = 4 }, drops = { { name = "Invented Patrol", chance = 0.1 } } })
    local b = texts(IST.Lines(f, o))
    local at = find(b, "Quests")
    -- red under: the quest item with no Quests line at all (the issue's screenshot)
    assertTrue(at ~= nil, "a Quests section")
    assertEqual(b[at + 2], "  · Quest item (quest unknown)")
    f.item = { classID = 12 }
    assertTrue(find(texts(IST.Lines(f, o)), "quest unknown") ~= nil, "class 12 too")
    -- not a quest item, or ForeverDB not read: nothing
    f.item = { classID = 7 }
    assertNil(find(texts(IST.Lines(f, o)), "Quests"), "not a quest item")
    f.item, f.fdb = { classID = 12 }, "missing"
    assertNil(find(texts(IST.Lines(f, o)), "Quests"), "ForeverDB not loaded")
end)

test("item search tip: every section's rows start with the reasons' muted gold bullet; headings stay bare (the owner, 2026-11-28)", function()
    local NS, _, tdp = enabled({ setup = function(mm)
        local lines = { { skillLineID = 197, rank = 50 }, { skillLineID = 129, rank = 1 } }
        mm.C_SkillInfo = { GetNumSkillLines = function() return #lines end,
            GetSkillLineInfo = function(i) return lines[i] end }
    end })
    local IST, C = NS.ItemSearchTip, NS.Constants
    local gold = C.TONE.mutedGold
    local bullet = "  " .. NS.Colored("·", gold.r, gold.g, gold.b) .. " "
    local HEADINGS = { ["Drops from"] = true, ["Gathered from"] = true, ["Sold by"] = true, ["Quests"] = true,
        ["Crafting"] = true, ["Skinned from"] = true }
    local p = tipSettings(NS)
    p.header, p.rows = false, 1
    local tip = tdp.tooltip("GameTooltip")
    local seen = {}
    for _, id in ipairs({ IDS.blade, IDS.leather, IDS.letter, LINEN }) do
        tdp.hide(tip); tdp.show(tip, id)
        local section
        for n = 3, #tip.__lines do   -- 1 the item's name, 2 the label
            local text = tip.__lines[n].text
            if HEADINGS[bare(text)] then
                text = bare(text)
                section = text
                seen[text] = true
            elseif text == " " then
                -- the gap line under a heading (FU-IS-HEADGAP) or above one (FU-IS-HEADGAP2), never a row
                local next = tip.__lines[n + 1]
                assertTrue(HEADINGS[bare(tip.__lines[n - 1].text)] == true or (next ~= nil and HEADINGS[bare(next.text)] == true),
                    "a gap only beside a heading")
            else
                assertTrue(section ~= nil, "a line under a heading: " .. text)
                -- red under: the rows' old bare two-space indent; "and N more" alone is indented with no
                -- dot (FU-IS-ITEMMORE, the owner 2026-12-23)
                if text:find("^  and %d+ more$") then
                    assertEqual(text:sub(1, 2), "  ", section .. ": " .. text)
                else
                    assertEqual(text:sub(1, #bullet), bullet, section .. ": " .. text)
                end
                if section == "Crafting" and not text:find("professions you don't know", 1, true)
                    and not text:find("more$") then
                    assertEqual(text:sub(#bullet + 1, #bullet + 2), "|T", "the recipe's glyph after the bullet: " .. text)
                end
                if section == "Quests" and not text:find("more$") then
                    assertEqual(text:sub(#bullet + 1, #bullet + 2), "|T", "the quest's mark after the bullet: " .. text)
                end
            end
        end
    end
    for _, h in ipairs({ "Drops from", "Sold by", "Quests", "Crafting" }) do
        assertTrue(seen[h], h .. " drawn (and its heading unbulleted)")
    end
    -- the badge's reasons share the one bullet
    local v = { reasons = { "Invented reason" } }
    assertEqual(IST.ReasonLines(v)[1].text, bullet .. "Invented reason")
end)

test("item search tip: the drop count setting caps the rows, the rest is \"and N more\"", function()
    local NS, _, tdp = enabled()
    tipSettings(NS).rows = 1
    local tip = tdp.tooltip("GameTooltip")
    tdp.show(tip, IDS.blade)
    local b = block(tdp, tip)
    assertEqual(b[6], "  · Fixture Crate | 100%"); assertEqual(b[7], "  · World drop | level 8+")
    assertEqual(b[8], "  and 3 more")
end)

-- The quest-log double: `states[id]` is "log", "ready" (in the log and ReadyForTurnIn) or "done".
local function questLog(mm, states)
    mm.UnitRace = function() return "R", "R", 1 end
    mm.UnitClass = function() return "C", "C", 4 end
    mm.C_QuestLog = {
        GetLogIndexForQuestID = function(id) if states[id] == "log" or states[id] == "ready" then return 2 end end,
        IsQuestFlaggedCompleted = function(id) return states[id] == "done" end,
        ReadyForTurnIn = function(id) return states[id] == "ready" end,
    }
end

local GOSSIP = "Interface\\GossipFrame\\"

test("item search tip: a quest row reads mark, Title (Level) in its tone on the left, Giver - Zone on the right (R4-DW-09)", function()
    local maps = 0
    local NS, m, tdp = enabled({ setup = function(mm)
        questLog(mm, {})
        mm.C_Map = { GetMapInfo = function(id)
            maps = maps + 1
            return ({ [IDS.mapA] = { name = "Fixture Vale" } })[id]
        end }
    end })
    local tip = tdp.tooltip("GameTooltip")
    tipSettings(NS).header = false
    m.__context.level = 12
    tdp.show(tip, IDS.leather)
    local b = block(tdp, tip)
    local q = find(b, "Quests")
    local errand, hunt
    for i = q + 2, q + 3 do   -- under the heading's gap (FU-IS-HEADGAP)
        if b[i]:find("Fixture Errand", 1, true) then errand = b[i] else hunt = b[i] end
    end
    -- red under: the old "level 12" on the right, and no giver (the owner: "[Quest Icon] [Quest Name]
    -- ([Quest Level])    [Giver - e.g. Odd Child - Westfall]")
    -- IS-9: the relation between the mark and the title, muted
    assertTrue(errand:find("Used in quest:|r Fixture Errand (12) | Fixture Gnoll - Fixture Vale", 1, true) ~= nil, errand)
    assertEqual(hunt:sub(-#"Used in quest:|r Fixture Hunt (14)"), "Used in quest:|r Fixture Hunt (14)", "no giver: nothing on the right")
    assertTrue(find(b, "level 12") == nil and find(b, "level 14") == nil, "no level on the right")
    -- the level in the title's difficulty tone: the line's own color (the mark keeps its tint)
    local lines = NS.ItemSearchTip.Lines(NS.ItemSearch.Get(IDS.leather), NS.ItemSearchTip.Options(), nil,
        NS.ItemSearch.Me())
    local tones = {}
    for _, l in ipairs(lines) do
        if l.text:find("Fixture Errand", 1, true) then tones.errand = l.tone end
        if l.text:find("Fixture Hunt", 1, true) then tones.hunt = l.tone end
    end
    assertEqual(tones.errand, "skillYellow", "level 12 at 12: yellow")
    assertEqual(tones.hunt, "skillYellow", "level 14 at 12: yellow (within two)")
    m.__context.level = 80
    lines = NS.ItemSearchTip.Lines(NS.ItemSearch.Get(IDS.leather), NS.ItemSearchTip.Options(), nil, NS.ItemSearch.Me())
    for _, l in ipairs(lines) do
        if l.text:find("Fixture Errand", 1, true) then assertEqual(l.tone, "skillGray", "gray at 80") end
    end
    -- the zone is memoized per giver and map: a warm hover asks the client for no map name
    tdp.hide(tip)
    tdp.show(tip, IDS.leather)
    local before = maps
    tdp.hide(tip)
    tdp.show(tip, IDS.leather)
    assertEqual(maps, before, "warm: no map read")
end)

test("item search tip: quest marks in the game's style: yellow !, dim !, gray ?, green ?, a green check; completed hidden by default", function()
    local states = {}
    local NS, m, tdp = enabled({ setup = function(mm) questLog(mm, states) end })
    local IST, C = NS.ItemSearchTip, NS.Constants
    local muted = C.TONE.muted
    -- the mark, then the relation, muted (IS-9), then the title
    local USED = "|t " .. NS.Colored("Used in quest:", muted.r, muted.g, muted.b) .. " "
    local tip = tdp.tooltip("GameTooltip")
    tipSettings(NS).header = false
    tdp.show(tip, IDS.leather)
    local b = block(tdp, tip)
    local q = find(b, "Quests")
    assertTrue(q ~= nil, "a Quests section")
    -- red under: the old text `?` for a quest not picked up (round 3 item 13: the game's yellow `!`)
    assertTrue(b[q + 2]:find(GOSSIP .. "AvailableQuestIcon:14:14:0:0:64:64:0:64:0:64:255:255:255" .. USED .. "Fixture Errand", 1, true) ~= nil,
        "not picked up: the yellow !, untinted, 14 px")
    assertTrue(b[q + 3]:find("AvailableQuestIcon:14:14:", 1, true) ~= nil and b[q + 3]:find("Fixture Hunt", 1, true) ~= nil)
    m.__context.level = 9
    tdp.hide(tip)
    tdp.show(tip, IDS.leather)
    b = block(tdp, tip)
    q = find(b, "Quests")
    -- red under: the tooltip not telling can from high (it reads the quest's minimum level now)
    assertTrue(b[q + 3]:find("AvailableQuestIcon:14:14:0:0:64:64:0:64:0:64:128:128:128" .. USED .. "Fixture Hunt", 1, true) ~= nil,
        "level 9 under the hunt's 10: the ! dimmed by half")
    m.__context.level = 80
    states[IDS.errand], states[IDS.hunt] = "done", "log"
    tdp.show(tip, IDS.leather)
    b = block(tdp, tip)
    q = find(b, "Quests")
    -- red under: a completed quest shown with Hide completed quests on, or the state cached
    assertTrue(b[q + 2]:find(GOSSIP .. "IncompleteQuestIcon:14:14:0:0:64:64:0:64:0:64:255:255:255" .. USED .. "Fixture Hunt", 1, true) ~= nil,
        "in the log: the gray ?")
    assertTrue(find(b, "Fixture Errand") == nil, "completed: hidden")
    tipSettings(NS).hideCompleted = false
    states[IDS.hunt] = "ready"
    tdp.show(tip, IDS.leather)
    b = block(tdp, tip)
    q = find(b, "Quests")
    local function tinted(tone)
        local t = C.TONE[tone]
        return (":%d:%d:%d|t"):format(math.floor(t.r * 255 + 0.5), math.floor(t.g * 255 + 0.5), math.floor(t.b * 255 + 0.5))
    end
    -- ranked: the quest in your log first, the completed one last (feedback spec §3)
    assertTrue(b[q + 2]:find(GOSSIP .. "ActiveQuestIcon:14:14:", 1, true) ~= nil and b[q + 2]:find(tinted("good"), 1, true) ~= nil
        and b[q + 2]:find("Fixture Hunt", 1, true) ~= nil, "complete, not turned in: the ? tinted green")
    -- red under: the boxed `confirm` (the owner: a check with no background)
    assertTrue(b[q + 3]:find("phosphor\\check-fat:14:14:", 1, true) ~= nil and b[q + 3]:find(tinted("good"), 1, true) ~= nil
        and b[q + 3]:find("Fixture Errand", 1, true) ~= nil, "turned in: the green fat check")
    assertTrue(find(b, "icons\\confirm:") == nil, "confirm is no longer a quest mark")
    T.assertGlyphSafe(table.concat(b, "\n"), "the quest marks")
    assertEqual(C.ITEM_SEARCH.MARK_SIZE, C.ITEM_SEARCH.GLYPH_SIZE, "one size for marks and glyphs")
    -- the media library absent: the characters, colored
    local icon = NS.Icon
    NS.Icon = function() return nil end
    IST.ForgetLooks()
    local chars = {}
    for _, state in ipairs({ "can", "high", "log", "ready", "done" }) do chars[#chars + 1] = IST.QuestMark(state):match("|c%x%x%x%x%x%x%x%x(.)|r") end
    NS.Icon = icon
    IST.ForgetLooks()
    assertEqual(table.concat(chars, ""), "!!??+", "the fallbacks")
end)

test("item search tip: the window's quest marks are the tooltip's, at MARK_SIZE", function()
    local NS = enabled()
    local IST, C = NS.ItemSearchTip, NS.Constants
    assertEqual(IST.QuestMark("can"), IST.QuestMark("can", C.ITEM_SEARCH.MARK_SIZE), "the default size is MARK_SIZE")
    assertTrue(IST.QuestMark("log", 20):find("IncompleteQuestIcon:20:20:", 1, true) ~= nil, "a size is honored")
    assertEqual(IST.QuestMark("bogus"), IST.QuestMark("can"), "an unknown state reads as can")
    assertTrue(IST.QuestMark("ready") ~= IST.QuestMark("log"), "ready and log differ")
end)

test("item search tip: crafting glyphs: a fat up arrow for a skill-up, a thick gray dash for none, a dark gray lock for not known", function()
    local known
    local NS, _, tdp = enabled({ setup = function(mm)
        mm.IsPlayerSpell = function(spell) return spell == known end
    end })
    local rows = NS.ItemSearch.Get(LINEN).crafting
    known = rows[1].spell
    local tip = tdp.tooltip("GameTooltip")
    tdp.show(tip, LINEN)
    local b = block(tdp, tip)
    local c = find(b, "Crafting")
    assertTrue(c ~= nil, "a Crafting section")
    -- red under: the old dots (feedback spec §5.7, T4), the known mark on an unknown recipe, or a
    -- glyph the tooltip's face cannot draw. No rank here, so no skill-up color: the dash (R4-DW-02).
    assertTrue(b[c + 2]:find("icons\\dash:3:14:", 1, true) ~= nil, "known, no skill-up: the thick dash, 14 px wide")
    assertTrue(b[c + 2]:find(rows[1].name, 1, true) ~= nil, "a known recipe ranks first")
    assertTrue(b[c + 3]:find("phosphor\\lock:", 1, true) ~= nil, "not known: the padlock")
    assertTrue(find(b, "circle") == nil, "no dot or ring is left")
    T.assertGlyphSafe(table.concat(b, "\n"), "the block")
    -- the right side: the recipe's skill breakpoints (round 3 item 4); its profession has its own
    -- column since R5-DW-10 (the crafting columns case at the end)
    assertTrue(b[c + 2]:find(" | |cff", 1, true) ~= nil, "the colored parts on the right")
    local IST = NS.ItemSearchTip
    local C = NS.Constants
    local function tinted(mark, tone)
        local g = C.TONE[tone]
        return mark:find((":%d:%d:%d|t"):format(math.floor(g.r * 255 + 0.5), math.floor(g.g * 255 + 0.5),
            math.floor(g.b * 255 + 0.5)), 1, true) ~= nil
    end
    for color, tone in pairs({ orange = "skillOrange", yellow = "skillYellow", green = "skillGreen" }) do
        local mark = IST.CraftMark({ known = true, color = color })
        -- red under: the thin ph:arrow-up (round 3 item 1), or no explicit size (item 2)
        assertTrue(mark:find("phosphor\\arrow-fat-up:14:14:", 1, true) ~= nil and tinted(mark, tone), color .. ": the fat up arrow in its hue")
    end
    local gray = IST.CraftMark({ known = true, color = "gray" })
    -- red under: the two-way arrow (owner feedback round 4, "choose a thick dash instead", R4-DW-02).
    -- LibKa0s' `dash` cropped to its opaque rows (25..39 of 64), 14 px wide like the arrow and a whole
    -- 3 px tall, so it is one solid line rather than a smear over two half-lit rows.
    assertEqual(gray:match("^|T[^:]*\\icons\\dash:(%d+:%d+:%d+:%d+:%d+:%d+:%d+:%d+:%d+:%d+):"),
        "3:14:0:0:64:64:0:64:25:39", "gray: the dash, cropped to its bar, 3 px tall and 14 wide")
    assertTrue(tinted(gray, "glyphKnown"), "gray: in the light gray")
    assertTrue(not gray:find("arrows-horizontal", 1, true), "the two-way arrow is gone")
    assertEqual(C.ITEM_SEARCH.DASH_HEIGHT, 3, "a whole number of pixels")
    local locked = IST.CraftMark({ known = false, color = "orange" })
    assertTrue(locked:find("phosphor\\lock:14:14:", 1, true) ~= nil and tinted(locked, "glyphLocked"), "not known: the dark gray lock")
    assertEqual(C.ITEM_SEARCH.GLYPH_SIZE, 14, "one size for every glyph")
    assertTrue(not IST.CraftMark({ known = true, color = "gray" }):find("phosphor\\minus", 1, true), "the dash is gone")
    -- the media library absent: the characters every face has (`=` for no skill-up, was `-`)
    local icon = NS.Icon
    NS.Icon = function() return nil end
    local up, flat, lock = IST.CraftMark({ known = true, color = "orange" }), IST.CraftMark({ known = true, color = "gray" }),
        IST.CraftMark({ known = false })
    NS.Icon = icon
    assertTrue(up:find("^", 1, true) ~= nil and flat:find("-", 1, true) ~= nil and lock:find("x", 1, true) ~= nil,
        "the fallbacks: ^ - x")
    assertEqual(C.TONE.glyphKnown.r, 176 / 255, "#b0b0b0"); assertEqual(C.TONE.glyphLocked.r, 90 / 255, "#5a5a5a")
    assertEqual(IST.CraftGlyph({ known = true }), "flat", "no breakpoints: no skill-up to show")
end)

test("item search tip: recipe rows show their skill breakpoints in their hues, memoized per recipe and emptied by a skin switch", function()
    local NS, m, tdp = enabled()
    local IS, IST, C = NS.ItemSearch, NS.ItemSearchTip, NS.Constants
    local row
    for _, r in ipairs(IS.Get(LINEN).crafting) do
        if #IS.SkillParts(r) > 0 then row = r; break end
    end
    assertTrue(row ~= nil, "a Linen recipe with breakpoints")
    -- the window's Skill column and the tooltip read one function (item 3 stays dropped)
    assertEqual(NS.ItemSearchCells.SkillParts, IS.SkillParts)
    local want = {}
    for _, p in ipairs(IS.SkillParts(row)) do
        local t = C.TONE[p.tone]
        want[#want + 1] = NS.Colored(p.text, t.r, t.g, t.b)
    end
    assertEqual(IST.SkillText(row), table.concat(want, " "), "each part in its skill-up hue")
    assertNil(IST.SkillText({ spell = -1 }), "no breakpoints: nothing")
    -- red under: the parts rebuilt on every hover (the warm path's new strings)
    local real, calls = IS.SkillParts, 0
    IS.SkillParts = function(r) calls = calls + 1; return real(r) end
    IST.SkillText(row)
    assertEqual(calls, 0, "memoized per recipe")
    -- red under: a memo kept across a skin switch (the hues are the skin's palette)
    m.LibStub("LibKa0s-Skin-1.0"):SetChoice("SearchMaster", "ka0s", "obsidian")
    IST.SkillText(row)
    IS.SkillParts = real
    assertEqual(calls, 1, "a skin switch empties the memo")
    -- round 4 (R4-DW-05): the memo is per recipe AND band, so a skill-up redraws the cue
    local banded = {}
    for k, v in pairs(row) do banded[k] = v end
    banded.rank = (banded.yellow or 1)
    local before = IST.SkillText(banded)
    assertTrue(before:find("[" .. banded.yellow .. "]", 1, true) ~= nil, "the band bracketed: " .. before)
    banded.rank = banded.gray
    local after = IST.SkillText(banded)
    assertTrue(after ~= before and after:find("[" .. banded.gray .. "]", 1, true) ~= nil, "a new band, a new string: " .. after)
    -- Show recipe skill levels off: no breakpoints on the right (the profession keeps its own column,
    -- R5-DW-10: the crafting columns case at the end)
    local tip = tdp.tooltip("GameTooltip")
    tipSettings(NS).craftSkill = false
    tdp.show(tip, LINEN)
    local b = block(tdp, tip)
    local c = find(b, "Crafting")
    local line = tip.__lines[c + 3]
    assertTrue(line.right:find("|cff", 1, true) == nil, "no colored parts: " .. line.right)
    assertEqual(NS.ItemSearchTip.Options().craftSkill, false)
end)

test("item search tip: an item with nothing to show gets no block, title and hint included", function()
    local NS, m, tdp = enabled()
    m.bindKey("ALT-CTRL-S", NS.Constants.ITEM_SEARCH.BINDING)
    local tip = tdp.tooltip("GameTooltip")
    tdp.show(tip, IDS.pebble)
    assertEqual(#block(tdp, tip), 0)
end)

-- ── never twice ─────────────────────────────────────────────────────────────────────────────

test("item search tip: never twice per show; the client's refresh, a hide and another item write it again", function()
    local _, _, tdp = enabled()
    local tip = tdp.tooltip("GameTooltip")
    tdp.show(tip, IDS.blade)
    local n = #block(tdp, tip)
    tdp.repost(tip, IDS.blade)
    -- red under: no guard (another processing of the same data adds a second block)
    assertEqual(#block(tdp, tip), n, "a second post call for the same show adds nothing")
    tdp.refresh(tip, IDS.blade)
    assertEqual(#block(tdp, tip), n, "the refresh clears first, so the block is written once again")
    tdp.hide(tip)
    tdp.repost(tip, IDS.blade)
    -- red under: the mark kept past OnHide
    assertEqual(#block(tdp, tip), 2 * n, "after a hide the mark is gone")
    tdp.show(tip, IDS.leather)
    assertTrue(#block(tdp, tip) > 0)
end)

-- ── which tooltips ──────────────────────────────────────────────────────────────────────────

test("item search tip: every item tooltip, comparison tooltips only with their setting", function()
    local NS, _, tdp = enabled()
    for _, name in ipairs({ "GameTooltip", "ItemRefTooltip", "SomeAddonTooltip" }) do
        local tip = tdp.tooltip(name)
        tdp.show(tip, IDS.blade)
        assertTrue(#block(tdp, tip) > 0, name)
    end
    local shop, ref = tdp.tooltip("ShoppingTooltip1"), tdp.tooltip("ItemRefShoppingTooltip2")
    tdp.show(shop, IDS.blade); tdp.show(ref, IDS.blade)
    -- red under: the comparison tooltips on by default (the owner: off)
    assertEqual(#block(tdp, shop), 0); assertEqual(#block(tdp, ref), 0)
    tipSettings(NS).comparison = true
    tdp.show(shop, IDS.blade)
    assertTrue(#block(tdp, shop) > 0, "Comparison tooltips too")
end)

test("item search tip: Shift-only writes the block only while Shift is held", function()
    local NS, m, tdp = enabled()
    tipSettings(NS).shiftOnly = true
    local tip = tdp.tooltip("GameTooltip")
    m.shift = false
    tdp.show(tip, IDS.blade)
    assertEqual(#block(tdp, tip), 0)
    m.shift = true
    tdp.show(tip, IDS.blade)
    assertTrue(#block(tdp, tip) > 0)
end)

test("item search tip: the tooltip switch, a stand-down and a forbidden tooltip write nothing", function()
    local NS, _, tdp = enabled()
    local tip = tdp.tooltip("GameTooltip")
    tipSettings(NS).enabled = false
    tdp.show(tip, IDS.blade)
    assertEqual(#block(tdp, tip), 0, "switched off")
    tipSettings(NS).enabled = true
    NS.SchemaRuntime.Set("enabled", false)
    tdp.show(tip, IDS.blade)
    assertEqual(#block(tdp, tip), 0, "stood down")
    NS.SchemaRuntime.Set("enabled", true)
    tip.forbidden = true
    tdp.show(tip, IDS.blade)
    assertEqual(#block(tdp, tip), 0, "forbidden")
end)

test("item search tip: a fill nested in the post call (Pawn's private scan tooltip) is skipped, never recursed (R5-DW-00)", function()
    local NS, _, tdp = enabled({ badge = true })
    local tip, scan = tdp.tooltip("GameTooltip"), tdp.tooltip("PawnPrivateTooltip1")
    local For, calls = NS.ItemSearchVerdict.For, 0
    -- Pawn's PawnGetItemData fills its private tooltip (SetHyperlink), so every Item post call runs
    -- again on it from inside the verdict's Pawn read; the nested call must not score again.
    NS.ItemSearchVerdict.For = function(...)
        calls = calls + 1
        if calls > 5 then error("recursed") end
        tdp.show(scan, IDS.blade)
        return For(...)
    end
    tdp.show(tip, IDS.blade)
    NS.ItemSearchVerdict.For = For
    -- red under: no re-entry guard (C stack overflow in game; here, "recursed")
    assertEqual(calls, 1, "the nested fill does not score")
    assertEqual(#block(tdp, scan), 0, "the nested tooltip gets no block")
    assertTrue(#block(tdp, tip) > 0, "the outer tooltip keeps its block")
    tdp.show(scan, IDS.blade)
    assertTrue(#block(tdp, scan) > 0, "a later fill of that tooltip is not blocked: the guard is released")
end)

test("item search tip: an error inside the post call releases the guard (R5-DW-00)", function()
    local NS, m, tdp = enabled({ badge = true })
    local tip = tdp.tooltip("GameTooltip")
    local For = NS.ItemSearchVerdict.For
    NS.ItemSearchVerdict.For = function() error("boom") end
    -- the post call raises it again; the library's dispatcher hands it to the error handler, and the
    -- next addon's post call still runs (LibKa0s-TooltipBlock-1.0 rule 1)
    local handled = {}
    local handler = m.geterrorhandler
    m.geterrorhandler = function() return function(e) handled[#handled + 1] = tostring(e) end end
    local ok, err = pcall(NS.ItemSearchTip.OnTooltip, tip, { id = IDS.blade })
    tdp.hide(tip)
    local shown = pcall(tdp.show, tip, IDS.blade)
    m.geterrorhandler = handler
    NS.ItemSearchVerdict.For = For
    assertFalse(ok, "the error is raised again")
    assertTrue(tostring(err):find("boom", 1, true) ~= nil, tostring(err))
    assertTrue(shown, "a client fill never sees it")
    assertTrue(handled[1] ~= nil and handled[1]:find("boom", 1, true) ~= nil, "the error handler has it")
    tdp.hide(tip)
    tdp.show(tip, IDS.blade)
    -- red under: the guard left set by the error (no block ever again this session)
    assertTrue(#block(tdp, tip) > 0, "the next fill writes its block")
end)

-- ── secret-safe ─────────────────────────────────────────────────────────────────────────────

test("item search tip: it reads only data.id and data.hyperlink, and a secret id writes nothing", function()
    local _, _, tdp = enabled()
    local tip = tdp.tooltip("GameTooltip")
    local read = {}
    local data = setmetatable({}, { __index = function(_, k)
        read[#read + 1] = tostring(k)
        if k == "hyperlink" then return ("|cffffffff|Hitem:%d::::::::|h[x]|h|r"):format(IDS.blade) end
        return nil
    end })
    tdp.show(tip, IDS.blade, data)
    -- red under: a read of any other field (the line texts can be secret). The hyperlink is read
    -- twice: once for the id, once as the link the badge judges (IS-39).
    local fields, seen = {}, {}
    for _, k in ipairs(read) do
        if not seen[k] then seen[k] = true; fields[#fields + 1] = k end
    end
    assertEqual(table.concat(fields, ","), "id,hyperlink")
    assertTrue(#block(tdp, tip) > 0, "the hyperlink's id")
    tdp.show(tip, IDS.blade, { id = T.secret(IDS.blade) })
    assertEqual(#block(tdp, tip), 0, "a secret id")
end)

-- ── the feedback run: ranked, capped, my professions (Item Search feedback spec §3, §4, §7) ─────

-- The player's skill list (C_SkillInfo): `{ [skillLine] = rank }`.
local function skills(mm, ranks)
    local lines = {}
    for line, rank in pairs(ranks) do lines[#lines + 1] = { skillLineID = line, rank = rank } end
    mm.C_SkillInfo = { GetNumSkillLines = function() return #lines end,
        GetSkillLineInfo = function(i) return lines[i] end }
end

test("item search tip: the rows follow the player: the level band and the zone move a creature up", function()
    local NS, m, tdp = enabled()
    tipSettings(NS).header = false
    local tip = tdp.tooltip("GameTooltip")
    m.__context.level = 11
    tdp.show(tip, IDS.blade)
    local b = block(tdp, tip)
    -- red under: the old chance-only order (Gnoll after Coffer) for a level-11 player
    assertEqual(b[5], "  · Fixture Crate | 100%")
    assertEqual(b[6], "  · Fixture Gnoll (10-12) | 25%", "in the band [6, 14]: with the object and the container, by chance")
    assertEqual(b[7], "  · Fixture Coffer | 5.0%")
    m.C_Map = { GetBestMapForUnit = function() return IDS.mapA end,
        GetMapInfo = function(id) if id == IDS.mapA then return { mapType = 3 } end end }
    m.__context.level = 80
    tdp.hide(tip)
    tdp.show(tip, IDS.blade)
    b = block(tdp, tip)
    assertEqual(b[5], "  · Fixture Gnoll (10-12) | 25%", "a spot in your zone first, whatever its level")
    assertEqual(NS.ItemSearch.Me().mapID, IDS.mapA)
end)

test("item search tip: every section stops at Rows per section, the rest one \"and N more\" line", function()
    local NS, _, tdp = enabled()
    local p = tipSettings(NS)
    p.header, p.rows = false, 1
    local tip = tdp.tooltip("GameTooltip")
    tdp.show(tip, IDS.blade)
    local b = block(tdp, tip)
    local v = find(b, "Sold by")
    -- red under: the cap on Drops from alone (the old dropsShown)
    assertEqual(b[v + 2], "  · Fixture Trainer | 1200c"); assertEqual(b[v + 3], "  and 1 more")
    tdp.show(tip, IDS.leather)
    b = block(tdp, tip)
    local sk = find(b, "Skinned from")
    assertTrue(sk ~= nil, "the Skinned from section, on by default")
    assertEqual(b[sk + 2], "  · Fixture Kobold (5-6) | 75%"); assertEqual(b[sk + 3], "  and 1 more")
    tdp.hide(tip)
    tdp.show(tip, LINEN)
    b = block(tdp, tip)
    local c = find(b, "Crafting")
    assertTrue(b[c + 3]:find("^  and %d+ more$") ~= nil, "Crafting capped too: " .. tostring(b[c + 3]))
    p.sections.skinned = false
    tdp.show(tip, IDS.leather)
    assertTrue(find(block(tdp, tip), "Skinned from") == nil, "its switch")
end)

test("item search tip: only the professions you know: the rest counted on one dim line, or that line alone", function()
    local NS, m, tdp = enabled({ setup = function(mm) skills(mm, { [197] = 50 }) end })
    local p = tipSettings(NS)
    p.header, p.rows = false, 20
    local all = NS.ItemSearch.Get(LINEN).crafting
    local tailoring = 0
    for _, r in ipairs(all) do if r.skillLine == 197 then tailoring = tailoring + 1 end end
    assertTrue(tailoring > 0 and tailoring < #all, "the shipped table has Linen in Tailoring and elsewhere")
    local tip = tdp.tooltip("GameTooltip")
    tdp.show(tip, LINEN)
    local b = block(tdp, tip)
    local c = find(b, "Crafting")
    -- red under: other professions' recipes shown, or the count left out. The right text holds the
    -- skill parts alone: the profession is in its own column (R5-DW-10)
    local tailored = {}
    for _, r in ipairs(all) do if r.skillLine == 197 then tailored[r.name] = true end end
    for i = c + 2, c + 1 + tailoring do
        local name = b[i]:match("|t (.-) | ")
        assertTrue(tailored[name] == true, b[i])
        assertTrue(b[i]:find("Tailoring", 1, true) == nil, "no name in the right text: " .. b[i])
    end
    assertEqual(b[c + tailoring + 2], ("  · +%d in professions you don't know"):format(#all - tailoring))
    skills(m, { [999] = 1 })
    tdp.hide(tip)
    tdp.show(tip, LINEN)
    b = block(tdp, tip)
    c = find(b, "Crafting")
    assertTrue(c ~= nil, "every recipe filtered: the heading stays")
    assertEqual(b[c + 2], ("  · +%d in professions you don't know"):format(#all), "and the line alone")
    NS.db.profile.myProfessionsOnly = false
    tdp.hide(tip)
    tdp.show(tip, LINEN)
    b = block(tdp, tip)
    assertTrue(find(b, "professions you don't know") == nil, "off: nothing filtered")
end)

-- ── owner feedback round 5: the crafting rows as a table (R5-DW-09, R5-DW-10) ────────────────

-- Count every width read of the font strings `tip` makes from here on: the block anchors its columns
-- and never measures (R4-DW-06's rule, the owner's R5-DW-01).
local function countWidthReads(tip)
    local reads = { n = 0 }
    local make = tip.CreateFontString
    tip.CreateFontString = function(self, ...)
        local fs = make(self, ...)
        fs.GetStringWidth = function() reads.n = reads.n + 1; return 0 end
        fs.GetUnboundedStringWidth = fs.GetStringWidth
        return fs
    end
    return reads
end

-- The column font string anchored on `rel` (a line's right font string), or nil.
local function columnOn(tip, rel)
    for _, fs in ipairs(tip.__strings) do
        local p = { fs:GetPoint(1) }
        if p[2] == rel and fs:IsShown() then return fs, p end
    end
    return nil
end

test("item search tip: crafting rows are a table: glyph and name left, skill levels and profession right in fixed columns (R5-DW-09, R5-DW-10)", function()
    local NS, m, tdp = enabled({ setup = function(mm) skills(mm, { [197] = 50, [129] = 1 }) end })
    local IS, IST, C = NS.ItemSearch, NS.ItemSearchTip, NS.Constants
    local col = C.ITEM_SEARCH.CRAFT_COL
    local p = tipSettings(NS)
    p.header, p.rows = false, 20
    local tip = tdp.tooltip("GameTooltip")
    local reads = countWidthReads(tip)
    tdp.show(tip, LINEN)
    local b = block(tdp, tip)
    local c = find(b, "Crafting")
    local rows = IS.Ranked(IS.Get(LINEN), IS.Me(), IS.MyProfessionsOnly()).crafting
    assertTrue(#rows > 1, "Linen has recipes in your professions")
    -- the profession column is as wide as the longest name shown, by a fixed width per character
    local longest = 0
    for _, r in ipairs(rows) do longest = math.max(longest, #(IST.ProfessionName(r.skillLine) or "")) end
    local width = col.GAP + col.CHAR * longest
    for i, r in ipairs(rows) do
        local n = c + 2 + i   -- the tooltip's line (the double's first line is the item's name)
        local line = tip.__lines[n]
        local name = IST.ProfessionName(r.skillLine)
        -- red under: the profession after the parts in one right-aligned string ("[1] 55 75 95 · Alchemy"),
        -- so the parts never lined up (R5-DW-10), or no profession when the rows share one (R5-DW-09)
        assertTrue(line.right:find(name, 1, true) == nil, "the profession is not in the right text: " .. line.right)
        local parts = IST.SkillText(r)
        local reserve = ("|T[^|]+:1:%d:0:0:%d:%d:0:1:0:1|t$"):format(width, NS.TipMarks.TEX_SIZE, NS.TipMarks.TEX_SIZE)
        assertTrue(line.right:find(reserve) ~= nil, "the profession column reserved at the right: " .. line.right)
        if parts then assertEqual(line.right:sub(1, #parts), parts, "the skill levels, then the reserve") end
        local fs, pt = columnOn(tip, m["GameTooltipTextRight" .. n])
        assertTrue(fs ~= nil, "row " .. i .. ": a column of the tooltip's own on the line's right text")
        assertEqual(table.concat({ pt[1], pt[3], pt[4], pt[5] }, ","), "RIGHT,RIGHT,0,0", "hung from its right end")
        local tone = C.TONE[IST.ProfessionTone(r.skillLine)]
        assertEqual(fs:GetText(), NS.Colored(name, tone.r, tone.g, tone.b), "every row names its profession")
        assertEqual(fs.__justify, "RIGHT"); assertEqual(fs:GetWidth(), width - col.GAP, "one fixed column")
        assertEqual(fs.__template, "GameTooltipText", "in the tooltip's own font")
        assertTrue(b[c + 1 + i]:find(IST.CraftMark(r), 1, true) ~= nil, "the glyph first on the left")
    end
    assertEqual(reads.n, 0, "nothing measured in the post call")
    -- kept through the client's refill of the same item, as the badge and the separator are
    local first = columnOn(tip, m["GameTooltipTextRight" .. (c + 3)])
    tip:ClearLines(); tdp.hide(tip); tdp.show(tip, LINEN)
    m.advance(0)
    assertTrue(first:IsShown(), "claimed again by the refill")
    -- Show recipe skill levels off: the reserve alone on the right, the profession still in its column
    p.craftSkill = false
    tdp.hide(tip); tdp.show(tip, LINEN)
    local line = tip.__lines[c + 3]
    assertTrue(line.right:find("^|T[^|]+:1:%d+:") ~= nil, "no skill levels: " .. line.right)
    assertTrue(columnOn(tip, m["GameTooltipTextRight" .. (c + 3)]) ~= nil, "the profession stays")
    -- an item with no Crafting row: every column comes down
    tdp.hide(tip); tdp.show(tip, IDS.blade)
    m.advance(0)
    for _, fs in ipairs(tip.__strings) do
        if fs.__justify == "RIGHT" then assertFalse(fs:IsShown(), "no column left up") end
    end
end)

test("item search tip: a larger body text widens the crafting profession column instead of cutting the name short (R5-REV)", function()
    -- the column is drawn at the body text size (the owner, 2026-11-28); a player who sets it to 18
    local NS, m, tdp = enabled({ setup = function(mm)
        skills(mm, { [197] = 50, [129] = 1 })
        mm.GameTooltipText = { GetFont = function() return "Fonts\\FRIZQT__.TTF", 16, "" end }
    end })
    local IS, IST, C = NS.ItemSearch, NS.ItemSearchTip, NS.Constants
    local col = C.ITEM_SEARCH.CRAFT_COL
    local p = tipSettings(NS)
    p.header, p.rows, p.bodySize = false, 20, 18
    local tip = tdp.tooltip("GameTooltip")
    tdp.show(tip, LINEN)
    local b = block(tdp, tip)
    local c = find(b, "Crafting")
    local rows = IS.Ranked(IS.Get(LINEN), IS.Me(), IS.MyProfessionsOnly()).crafting
    local longest = 0
    for _, r in ipairs(rows) do longest = math.max(longest, #(IST.ProfessionName(r.skillLine) or "")) end
    local char = math.ceil(col.CHAR * 18 / col.BASE)
    -- red under: CHAR units a character whatever the font's size, so "Leatherworking" at 18 points
    -- runs past its column and the client cuts it to "Leatherwor..."
    assertTrue(char > col.CHAR, "18 points is wider than the base")
    local fs = columnOn(tip, m["GameTooltipTextRight" .. (c + 3)])
    assertTrue(fs ~= nil, "a column on the first row")
    assertEqual(fs:GetWidth(), char * longest, "the column scaled to the body text size")
    assertEqual(select(2, fs:GetFont()), 18, "and drawn at it, in GameTooltipText's face")
    assertEqual(IST.CraftChar(18), char)
    -- no size given: the client's tooltip text font's (16 here)
    assertEqual(IST.CraftChar(), math.ceil(col.CHAR * 16 / col.BASE))
    -- no font object (or no size): the base estimate
    m.GameTooltipText = nil
    assertEqual(IST.CraftChar(), col.CHAR)
end)

test("item search tip: the options are one table, refilled from the settings on every call (review F-003)", function()
    local NS = enabled()
    local IST = NS.ItemSearchTip
    local o = IST.Options()
    assertTrue(o.hint, "the hint is on by default")
    tipSettings(NS).hint = false
    -- red under: a fresh table per hover (the allocation), or one kept table that is never refilled
    assertTrue(IST.Options() == o, "the same table")
    assertFalse(o.hint, "refilled: the hint setting's new value")
end)

-- ── the lines cache (ItemSearch#4) ──────────────────────────────────────────────────────────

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

local function sizeOf(m, n, side) return select(2, fontOf(m, n, side)) end

-- The client's refill of `tip` with `itemID` (cleared, then filled), and the block's lines.
local function refilled(tdp, tip, itemID)
    tip:ClearLines(); tdp.show(tip, itemID)
    return block(tdp, tip)
end

test("item search tip: a held item's refill reuses its lines and still paints them (ItemSearch#4)", function()
    local NS, m, tdp = enabled({ badge = true })
    local IST = NS.ItemSearchTip
    local tip = tdp.tooltip("GameTooltip")
    local n = countBuilds(IST)
    tdp.show(tip, IDS.blade)
    local first = block(tdp, tip)
    assertEqual(n.builds, 1, "the first hover builds")
    local kept = NS.ItemSearchTipCache.Of(tip)
    assertTrue(kept ~= nil and #kept > 0, "kept for the tooltip")
    for _ = 1, 5 do
        local b = refilled(tdp, tip, IDS.blade)
        assertEqual(table.concat(b, "\n"), table.concat(first, "\n"), "painted again, the same block")
    end
    -- red under: the never-twice mark reset by the clear rebuilt the block on every refill
    assertEqual(n.builds, 1, "five refills, no rebuild")
    assertTrue(NS.ItemSearchTipCache.Of(tip) == kept, "the same lines")
    assertTrue(IST.BadgeOf(tip).frame:IsShown(), "the badge claimed again")
    assertEqual(sizeOf(m, 3), NS.defaults.profile.tooltip.labelSize, "the label drawn at its size from the kept lines too")
    assertEqual(sizeOf(m, 4), NS.defaults.profile.tooltip.bodySize, "and the body lines at theirs")
end)

test("item search tip: every input the lines read forces a rebuild (ItemSearch#4)", function()
    local NS, m, tdp = enabled({ badge = true })
    local IS, IST, IVD = NS.ItemSearch, NS.ItemSearchTip, NS.ItemSearchVerdict
    local tip = tdp.tooltip("GameTooltip")
    local n = countBuilds(IST)
    tdp.show(tip, IDS.blade)
    local function rebuilt(why, change)
        local before = n.builds
        change()
        refilled(tdp, tip, IDS.blade)
        assertEqual(n.builds, before + 1, why .. ": rebuilt")
        refilled(tdp, tip, IDS.blade)
        assertEqual(n.builds, before + 1, why .. ": then kept again")
    end
    -- red under each: a cache keyed on the item id alone
    rebuilt("the facts' state (IS.Invalidate: ForeverDB's state, a recipe learned, a price seen)", function() IS.Invalidate() end)
    rebuilt("a verdict event (the quest log, a skill, a level)", function() m.fireEvent("QUEST_LOG_UPDATE") end)
    rebuilt("an option", function() tipSettings(NS).rows = 1 end)
    rebuilt("the section order", function() tipSettings(NS).order = { "vendors", "drops" } end)
    rebuilt("the skin's looks", function() IST.ForgetLooks() end)
    rebuilt("the spots (ForeverDB_Full loaded)", function() IS.ForgetSpots() end)
    rebuilt("the player's level", function() m.__context.level = (m.__context.level or 1) + 1 end)
    rebuilt("the player's zone", function()
        m.C_Map = { GetBestMapForUnit = function() return IDS.mapA end,
            GetMapInfo = function(id) if id == IDS.mapA then return { mapType = 3 } end end }
    end)
    local real = IVD.For
    local other = { verdict = "keep", score = 99, use = 80, confidence = 100, tier = "high", reasons = {} }
    rebuilt("another verdict (the gear snapshot moved, a retry answered)", function()
        IVD.For = function() return other end
    end)
    IVD.For = real
    -- test mode's line alone (the flag without its edge's IS.Invalidate): the option key
    rebuilt("test mode's line on", function() NS.State.testMode = true end)
    rebuilt("test mode's line off", function() NS.State.testMode = false end)
end)

test("item search tip: test mode's edges rebuild the canned item's lines; facts not kept are never cached (ItemSearch#4)", function()
    local NS, _, tdp = enabled()
    local IS, IST, ISC = NS.ItemSearch, NS.ItemSearchTip, NS.ItemSearchTipCache
    local tip = tdp.tooltip("GameTooltip")
    local n = countBuilds(IST)
    -- Linen Cloth outside test mode: the fake names no such item, so its facts are not kept
    tdp.show(tip, LINEN); refilled(tdp, tip, LINEN)
    assertNil(IS.Kept(LINEN), "not kept: the client has not named it")
    -- red under: lines kept for facts that are built again on every read
    assertEqual(n.builds, 2, "built on every refill")
    assertNil(ISC.Of(tip), "nothing kept")
    -- test mode's canned Linen Cloth is named: kept, then each edge builds it again
    NS.ToggleTestMode()
    refilled(tdp, tip, LINEN); refilled(tdp, tip, LINEN)
    assertTrue(IS.Kept(LINEN) ~= nil, "the canned item's facts are kept")
    assertEqual(n.builds, 3, "one build in test mode")
    NS.ToggleTestMode(); NS.ToggleTestMode()
    refilled(tdp, tip, LINEN)
    assertEqual(n.builds, 4, "test mode off and on again: rebuilt")
    NS.ToggleTestMode()
end)

test("item search tip: the lines cache holds one entry per tooltip: another item replaces it (ItemSearch#4)", function()
    local NS, _, tdp = enabled()
    local IST = NS.ItemSearchTip
    local tip, ref = tdp.tooltip("GameTooltip"), tdp.tooltip("ItemRefTooltip")
    local n = countBuilds(IST)
    tdp.show(tip, IDS.blade)
    tdp.show(ref, IDS.leather)
    assertEqual(n.builds, 2, "one build per tooltip")
    refilled(tdp, tip, IDS.blade); refilled(tdp, ref, IDS.leather)
    assertEqual(n.builds, 2, "each tooltip keeps its own")
    -- red under: a cache that never lets an item go (unbounded), or one that answers the old item
    refilled(tdp, tip, IDS.leather)
    assertEqual(n.builds, 3, "another item: rebuilt")
    assertEqual(block(tdp, tip)[1], block(tdp, ref)[1])
    refilled(tdp, tip, IDS.blade)
    assertEqual(n.builds, 4, "one entry: the first item is gone")
    local blade = NS.ItemSearchTipCache.Of(tip)
    refilled(tdp, tip, IDS.blade)
    assertTrue(NS.ItemSearchTipCache.Of(tip) == blade and n.builds == 4, "and kept again")
end)
