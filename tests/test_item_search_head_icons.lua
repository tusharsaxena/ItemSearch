-- tests/test_item_search_head_icons.lua — each section heading's icon (IS-7, ItemSearch#7;
-- modules/ItemSearchHeadIcons.lua): the shipped icon in front of every tooltip heading and the
-- window's section header, the player's pick and a glyph's color stored whole (`tooltip.icons`,
-- `tooltip.iconColors`), a pick equal to the shipped icon stored as none, a color kept only with a
-- glyph, the rows' checks, the Section icons rows (one LibKa0s O.IconChooser per section) and the
-- page's Defaults. Every ForeverDB value is the kit fake's invented data (tests/_kit/mock_foreverdb.lua).

local T = _G.IS_TEST
local test, assertEqual, assertTrue, assertFalse, assertNil =
    T.test, T.assertEqual, T.assertTrue, T.assertFalse, T.assertNil

local FDB = dofile("tests/_kit/mock_foreverdb.lua")
local TDP = dofile("tests/mock_tooltip_data.lua")
local IDS = FDB.IDS

local function enabled()
    local tdp
    local NS, _, m = T.enableAddon{ mock = function(mm)
        FDB.install(mm, { preset = "present" })
        tdp = TDP.install(mm, { fonts = true })
        mm.GetCoinTextureString = function(copper) return ("%dc"):format(copper) end
    end }
    NS.db.profile.tooltip.badge = false
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    NS.ForeverDB.Available()   -- ForeverDB loaded (the scheduler loads it; a lookup loads in the harness)
    return NS, m, tdp
end

-- The tooltip line whose words (its icon dropped) are `words`, or nil.
local function headingOf(tip, words)
    for _, line in ipairs(tip.__lines) do
        local text = line.text or ""
        if text:gsub("^|T[^|]*|t ", "") == words and text ~= words then return text end
    end
    return nil
end

-- A game icon through LibKa0s-Widgets-1.0's IconText: the library's ICON_CROP (0.08) a side on a 100 grid
-- (skinning-§11, IR-IS-ADOPT); a hand-written 4 of 64 (0.0625) before.
local GAME = "|T%s:0:0:0:0:100:100:8:92:8:92|t"

test("head icons: every section ships an icon, drawn cropped at the text's height in front of its tooltip heading", function()
    local NS, _, tdp = enabled()
    local HI, IST = NS.ItemSearchHeadIcons, NS.ItemSearchTip
    for _, key in ipairs(IST.ORDER) do
        assertTrue(type(HI.DEFAULTS[key]) == "string", key .. " has a shipped icon")
        -- red under: an escape at a fixed size, or a game icon drawn with its border
        assertEqual(HI.Escape(key), GAME:format(HI.DEFAULTS[key]), key)
    end
    assertEqual(HI.Escape("loot"), "", "an unknown section draws no icon")
    assertEqual(HI.Title("loot", "Loot"), "Loot")
    local tip = tdp.tooltip("GameTooltip")
    tdp.show(tip, IDS.blade)
    -- red under: a heading drawn bare (the icon left out of IST.Lines' heading)
    assertEqual(headingOf(tip, "Drops from"), GAME:format(HI.DEFAULTS.drops) .. " Drops from")
    assertEqual(headingOf(tip, "Sold by"), GAME:format(HI.DEFAULTS.vendors) .. " Sold by")
end)

test("head icons: a pick shows on the next tooltip and the window header; the shipped icon is stored as none", function()
    local NS, _, tdp = enabled()
    local HI = NS.ItemSearchHeadIcons
    local tip = tdp.tooltip("GameTooltip")
    tdp.show(tip, IDS.blade)
    local pick = "Interface\\Icons\\INV_Misc_Gem_01"
    assertTrue(HI.Set("drops", pick, "ff0000"))
    assertEqual(NS.GetSetting("tooltip.icons").drops, pick)
    -- red under: a color kept on a game icon (only a glyph takes one)
    assertNil(NS.GetSetting("tooltip.iconColors").drops, "no color on a game icon")
    assertFalse(HI.SetColor("drops", "00ff00"), "the swatch is refused on a game icon")
    tdp.hide(tip); tdp.show(tip, IDS.blade)
    -- red under: the lines cache keeping the old heading (IST.Options' icons not in its key)
    assertEqual(headingOf(tip, "Drops from"), GAME:format(pick) .. " Drops from")
    local W = NS.ItemSearchWindow
    W.ShowItem(IDS.blade)
    assertEqual(W.Frame().section.title:GetText(), GAME:format(pick) .. " Drops from", "the window's header follows")
    -- The shipped icon chosen again: stored as none, so Reset icon reads "default in use".
    assertTrue(HI.Set("drops", HI.DEFAULTS.drops))
    assertNil(NS.GetSetting("tooltip.icons").drops)
    assertEqual(HI.Escape("drops"), GAME:format(HI.DEFAULTS.drops))
end)

test("head icons: a glyph keeps its color, drawn whole and tinted; a reset drops both", function()
    local NS = enabled()
    local HI = NS.ItemSearchHeadIcons
    local glyph = NS.Icon("ph:coins")
    assertTrue(glyph ~= nil and HI.IsGlyph(glyph), "ph:coins ships as a glyph (LibKa0s icons: all)")
    assertTrue(HI.Set("vendors", glyph, "ff8000"))
    assertEqual(NS.GetSetting("tooltip.iconColors").vendors, "ff8000")
    -- red under: a glyph cropped like a game icon, or drawn untinted
    assertEqual(HI.Escape("vendors"), ("|T%s:0:0:0:0:64:64:0:64:0:64:255:128:0|t"):format(glyph))
    assertTrue(HI.SetColor("vendors", nil), "white is none")
    assertNil(NS.GetSetting("tooltip.iconColors").vendors)
    assertTrue(HI.Set("vendors", nil, nil))
    assertNil(NS.GetSetting("tooltip.icons").vendors)
    assertEqual(HI.Escape("vendors"), GAME:format(HI.DEFAULTS.vendors))
end)

test("head icons: the rows refuse an unknown section, an empty pick and a color not six lowercase hex digits", function()
    local NS = enabled()
    local Set = NS.SchemaRuntime.Set
    assertFalse((Set("tooltip.icons", { loot = "Interface\\Icons\\INV_Misc_Gem_01" })), "an unknown section")
    assertFalse((Set("tooltip.icons", { drops = "" })), "an empty pick")
    assertFalse((Set("tooltip.icons", { drops = 1.5 })), "a fractional FileDataID")
    assertTrue((Set("tooltip.icons", { drops = 134400 })), "a FileDataID")
    assertFalse((Set("tooltip.iconColors", { drops = "FF0000" })), "uppercase")
    assertFalse((Set("tooltip.iconColors", { loot = "ff0000" })), "an unknown section")
    assertTrue((Set("tooltip.iconColors", { drops = "ff0000" })))
end)

test("head icons: Contents draws Section icons, one icon chooser per section; the page's Defaults resets the picks", function()
    local NS = enabled()
    local H, HI = NS.Helpers, NS.ItemSearchHeadIcons
    local labels = {}
    local real = H.IconChooser
    assertTrue(type(real) == "function", "the Options instance has O.IconChooser")
    H.IconChooser = function(ctx, spec, parent)
        labels[#labels + 1] = spec.label
        return real(ctx, spec, parent)
    end
    local ctx = H.__panelFor("itemSearch")
    ctx.panel:Show(); ctx.panel:__fire("OnShow")
    ctx.activeTab = "Contents"
    H.RefreshPanel(ctx, true)
    H.IconChooser = real
    -- red under: no afterSubgroup hook for Section icons
    assertEqual(table.concat(labels, ","), "Drops from,Gathered from,Sold by,Quests,Crafting,Skinned from")
    -- A row's spec writes through NS.ItemSearchHeadIcons and draws the shipped icon for none.
    local spec = NS.addon.Settings.ItemSearchPage.IconSpec(NS.addon.Settings.ITEM_SEARCH_SECTIONS[1])
    -- the browser's title is the bare name (standalone-windows, the window-titles run's owed follow-up)
    -- red under: the branded "Ka0s Search Master"
    assertEqual(spec.title, "Search Master")
    assertEqual(spec.default(), HI.DEFAULTS.drops)
    spec.choose("Interface\\Icons\\INV_Misc_Gem_01", nil)
    assertEqual((spec.get()), "Interface\\Icons\\INV_Misc_Gem_01")
    H.RestoreDefaults("itemSearch", ctx)
    assertNil((spec.get()), "the page's Defaults puts the shipped icon back")
end)

test("head icons: the addon's stand-down stands the icon browser down until the stand-up", function()
    local NS = enabled()
    local H = NS.Helpers
    assertFalse(H.IconChooserIsStoodDown())
    NS.SetByPath("enabled", false)
    -- red under: no NS.STAND_DOWN step for the choosers' leases
    assertTrue(H.IconChooserIsStoodDown(), "stood down with the addon")
    NS.SetByPath("enabled", true)
    assertFalse(H.IconChooserIsStoodDown(), "stood up again")
end)
