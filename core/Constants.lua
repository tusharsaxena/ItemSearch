local addonName, NS = ...
-- core/Constants.lua — the brand, the logo paths, the monospace face and the one layers table.
NS.Constants = NS.Constants or {}
local C = NS.Constants

-- The brand in plain text (launcher-§1): the LDB label, the skin picker's owner label, the chat
-- lines' subject, the Options parent title and the settings strings, the key binding's section and
-- the diagnostics markers, the surfaces that list this addon among others. Never the TOC ## Title,
-- never the folder name.
C.BRAND = "Ka0s Search Master"
-- The bare addon name, the brand inside this addon's own windows and HUD strips: the Search Master
-- window's title (its test-mode variant too), the debug console's and the perf window's. Ka0s
-- stays in the TOC Title and on the top-level settings page (owner ruling, 2026-12-04).
C.BRAND_SHORT = "Search Master"

-- A real client font as the last rung, never nil (debug-logging-§2).
C.FALLBACK_FONT = "Fonts\\FRIZQT__.TTF"
C.FONT_MONO_NAME = "JetBrains Mono"
C.FONT_MONO = NS.MediaFont and NS.MediaFont(C.FONT_MONO_NAME) or C.FALLBACK_FONT

-- The landing page's logo (300x300) and the icon-sized one (128x128, uncompressed 32-bit) that is
-- also the TOC's ## IconTexture, the minimap button and the broker icon (layout-§4, launcher-§4).
C.LOGO_PATH = ("Interface\\AddOns\\%s\\media\\logos\\%s.logo.tga"):format(addonName, addonName:lower())
C.LOGO_ICON_PATH = ("Interface\\AddOns\\%s\\media\\logos\\%s.logo.128.tga")
    :format(addonName, addonName:lower())

-- The minimap button's visibility as the CLI path reads it (launcher-§3). The stored key stays
-- LibDBIcon's own `global.minimap.hide`; the row's get/set invert onto it.
C.MINIMAP_PATH = "global.minimap.shown"

-- The layers table (frame-layering-§5). Every SetFrameStrata / SetFrameLevel in this addon reads it.
-- This addon's stack, bottom to top (frame-layering-§1 tiers):
--   T4 window  the Search Master window (modules/Window.lua), MEDIUM, toplevel, clamped; its title-bar
--              marks + CHROME and its test strip + OVERLAY over the window's own level
-- Library- and Blizzard-owned tiers this addon relies on (frame-layering-§6): the debug console
-- and perf panel DIALOG, toplevel; the icon browser DIALOG (the Section icons rows' lease, its
-- popup tier FULLSCREEN, IS-7); the copy window FULLSCREEN; the skin picker and menus
-- FULLSCREEN_DIALOG; the Settings panel HIGH; GameTooltip TOOLTIP.
C.LAYERS = {
    STRATA = { WINDOW = "MEDIUM" },
    LEVEL  = { CONTENT = 2, OVERLAY = 4, CHROME = 10 },
}

-- The window's metrics (the Search Master window, modules/ItemSearchWindow.lua, and its rows,
-- modules/Chrome.lua): the title band, the tab strip, the body's margin, a control's height, the
-- column labels, the scroll gutter, an item tooltip's gap beside the window and a row's height
-- and item button.
C.WINDOW = {
    TITLE_H   = 30,
    TAB_H     = 26,
    TAB_GAP   = 4,
    INSET     = 6,      -- the body's side margin
    CONTROL_H = 20,     -- a flat button, the search box
    ICON      = 18,     -- a title-bar mark's square slot
    COLHEAD_H = 18,     -- the column labels above the rows
    SCROLL_W  = 22,     -- the scroll bar's gutter on the right of the rows
    TIP_GAP   = 2,      -- between the window and an item tooltip beside it
    ROW_H     = 18,     -- one table row
    ROW_ICON  = 20,     -- a row's item button at most
}

-- ---------------------------------------------------------------------------------------------
-- The tones (the verdict's, the tables' and the tooltip's). Each skinned tone reads an owner token
-- (core/SkinSetup.lua's NS.SKIN_TOKENS) and is refilled IN PLACE on every skin switch
-- (NS.RefillPalette), so a table a file took at load stays the one repainted.
-- `good` a Keep and an upgrade; `yellow` a Hold and a sidegrade; `red` a downgrade; `bad` the not
-- wanted gray; `cyan` information; `redMuted` a Can't use; `mutedGold` a tooltip row's label and
-- bullet; `plain` the tables' text; `muted` a dim line; `auction` a Sell's Auction answer; `inLog` a
-- quest in your log on the creature block (ItemSearch#10); `objTodo`, `objProgress`, `objDone` and
-- `objTurnIn` an In your log objective line's progress: not started, under way, done, and "turn in"
-- under a ready quest (ItemSearch#17, IS17-1, the owner's option A of 2026-12-24).
-- ---------------------------------------------------------------------------------------------
C.TONE_TOKEN = {
    good = "is.upgrade", bad = "is.notWanted", warn = "is.urgent", yellow = "is.sidegrade",
    red = "is.downgrade", cyan = "is.offer", redMuted = "is.cantUse", greenMuted = "is.statGain",
    mutedGold = "is.tipLabel", plain = "is.plain", muted = "text.muted", auction = "is.auction",
    inLog = "is.inLog", objTodo = "is.objTodo", objProgress = "is.objProgress", objDone = "is.objDone",
    objTurnIn = "is.objTurnIn",
}

C.TONE = {}
for key in pairs(C.TONE_TOKEN) do C.TONE[key] = {} end

-- NOT SKIN COLORS: a recipe's skill-up color, a source's Type and a profession's name are hues
-- every player reads the same under every skin, as an item quality's is. Kept as values.
local FIXED_TONE = {
    -- A recipe's skill-up color (the client's own trade-skill difficulty hues), and the same four
    -- dimmed: the breakpoints outside the band your rank is in.
    skillOrange = { r = 1.00, g = 0.50, b = 0.25 },
    skillYellow = { r = 1.00, g = 1.00, b = 0.00 },
    skillGreen  = { r = 0.25, g = 0.75, b = 0.25 },
    skillGray   = { r = 0.50, g = 0.50, b = 0.50 },
    skillOrangeDim = { r = 0.62, g = 0.31, b = 0.16 },
    skillYellowDim = { r = 0.62, g = 0.62, b = 0.00 },
    skillGreenDim  = { r = 0.16, g = 0.47, b = 0.16 },
    skillGrayDim   = { r = 0.34, g = 0.34, b = 0.34 },
    -- The recipe glyphs past the skill-ups: a known recipe with no skill-up (light gray) and one
    -- you don't know (dark gray). Each glyph's shape differs too.
    glyphKnown  = { r = 176 / 255, g = 176 / 255, b = 176 / 255 },
    glyphLocked = { r = 90 / 255,  g = 90 / 255,  b = 90 / 255 },
    -- A drop source's Type on the Drops from tab: Creature white, Elite gold, Rare teal, Rare Elite
    -- pale blue, Boss rose, Object tan, Container lavender.
    typeCreature  = { r = 1.00, g = 1.00, b = 1.00 },
    typeElite     = { r = 1.00, g = 0.82, b = 0.00 },
    typeRare      = { r = 0.302, g = 0.851, b = 0.788 },
    typeRareElite = { r = 0.620, g = 0.800, b = 1.000 },
    typeBoss      = { r = 1.000, g = 0.435, b = 0.569 },
    typeObject    = { r = 0.788, g = 0.647, b = 0.478 },
    typeContainer = { r = 0.702, g = 0.616, b = 1.000 },
    -- A profession's name (C.PROFESSION_TONE): none a skill-up hue or red, none a Type tone, each
    -- readable on the dark tooltip.
    profAlchemy        = { r = 0.310, g = 0.765, b = 0.969 },
    profBlacksmithing  = { r = 0.557, g = 0.643, b = 0.784 },
    profEngineering    = { r = 0.431, g = 0.608, b = 1.000 },
    profEnchanting     = { r = 0.824, g = 0.490, b = 1.000 },
    profJewelcrafting  = { r = 1.000, g = 0.361, b = 0.882 },
    profTailoring      = { r = 1.000, g = 0.604, b = 0.804 },
    profCooking        = { r = 0.910, g = 0.706, b = 1.000 },
    profFirstAid       = { r = 1.000, g = 0.788, b = 0.839 },
    profLeatherworking = { r = 0.725, g = 0.506, b = 0.310 },
    profSkinning       = { r = 0.690, g = 0.416, b = 0.376 },
    profHerbalism      = { r = 0.369, g = 0.902, b = 0.659 },
    profMining         = { r = 0.100, g = 0.560, b = 0.580 },
    profFishing        = { r = 0.541, g = 0.490, b = 1.000 },
}
for key, c in pairs(FIXED_TONE) do C.TONE[key] = c end

-- The C.TONE key of each profession's name by its skill line.
C.PROFESSION_TONE = {
    [171] = "profAlchemy", [164] = "profBlacksmithing", [202] = "profEngineering", [333] = "profEnchanting",
    [755] = "profJewelcrafting", [197] = "profTailoring", [185] = "profCooking", [129] = "profFirstAid",
    [165] = "profLeatherworking", [393] = "profSkinning", [182] = "profHerbalism", [186] = "profMining",
    [356] = "profFishing",
}

-- ---------------------------------------------------------------------------------------------
-- Item Search's tunables (moved from Ka0s Drop Watcher's C.ITEM_SEARCH, DropWatcher#19).
-- ---------------------------------------------------------------------------------------------
C.ITEM_SEARCH = {
    -- The search box's debounce and the profession window's read delay (modules/ItemSearchLearn.lua),
    -- in seconds.
    DEBOUNCE    = 0.25,
    LEARN_DELAY = 1,
    -- The Search Master key's binding (Bindings.xml's second row, modules/Window.lua's button).
    BINDING     = "CLICK SearchMasterKey:LeftButton",
    -- The separator's inset from the tooltip's left and right edges, in UI units.
    RULE_INSET  = 8,
    -- The recipe glyphs' size in pixels, the tooltip's and the window's alike: an explicit escape
    -- size, so both faces draw them the same.
    GLYPH_SIZE  = 14,
    -- The no-skill-up dash's height in pixels: LibKa0s' `dash` is 14 of its 64 rows tall, so at
    -- GLYPH_SIZE wide its bar is about 3 px; the escape crops the texture to the bar.
    DASH_HEIGHT = 3,
    -- The quest marks' size in pixels, GLYPH_SIZE's, so a mark and a glyph read as one family.
    MARK_SIZE   = 14,
    -- The creature tooltip's item icons on Top drops and Still need (IR-IS-T3, R4): a hung frame
    -- INDENT units in from the line's left, PAD units taller than the body text (the line's height),
    -- GAP units before the name and its "for <quest>" sub-line (FU-IS-GAP, F1); its 1 px edge in the
    -- verdict's tone (BADGE.TONE), NEUTRAL with the badge off or no verdict. FALLBACK is the media icon an item with no icon of its own draws.
    -- STRETCH caps the measured spacer's correction (FU-IS-GAP2, ISTI.Correct) at twice the wanted
    -- width; PROBE_TRIES paints try the measure before a font with no width keeps the wanted one.
    -- LEAD is the room an In your log objective sub-line asks before its quest title's lead (indent, mark,
    -- space) is measured, and when no measure answers (ItemSearch#17, IS17-1: ISTI's THE LEAD).
    TIP_ICON    = { INDENT = 6, PAD = 2, GAP = 4, FALLBACK = "gi:help", STRETCH = 2, PROBE_TRIES = 3, LEAD = 22 },
    -- The tooltip's Crafting rows as a table: the profession in a column of its own at the right, as
    -- wide as the longest profession name shown at CHAR units a character for tooltip text of BASE
    -- points, scaled by the column font's size now, GAP more between it and the skill levels.
    CRAFT_COL   = { CHAR = 7, BASE = 12, GAP = 10 },
    -- Each section heading's shipped icon (IS-7, ItemSearch#7; modules/ItemSearchHeadIcons.lua), the
    -- tooltip's headings and the window's section header alike: the icon a section draws until the
    -- player picks another (tooltip.icons), and what Reset icon puts back. Game icons present on WoW
    -- Forever since the original game, drawn with their built-in border cropped.
    HEAD_ICONS  = {
        drops    = "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01",
        gathered = "Interface\\Icons\\Trade_Herbalism",
        vendors  = "Interface\\Icons\\INV_Misc_Coin_01",
        quests   = "Interface\\Icons\\INV_Misc_Note_01",
        crafting = "Interface\\Icons\\Trade_BlackSmithing",
        skinned  = "Interface\\Icons\\INV_Misc_Pelt_Wolf_01",
    },
    -- The verdict badge, the tooltip's and the verdict panel's: at least HEIGHT tall (the text's size
    -- plus TEXT_PAD, when that is more) with RADIUS corners, PAD inside either end, GAP from the label;
    -- the icon ICON square and ICON_GAP before the text; the text in INK times the fill's tone while
    -- the badge follows the skin; EM the width a character is reckoned at, in units of the text's
    -- size, FLAG_PAD the pixels an outline adds to it. LINE is a tooltip line's pitch. The text's size
    -- and flags are settings (tooltip.badgeSize, SIZE.MIN to SIZE.MAX; tooltip.badgeFlags), and so are
    -- each verdict's colors (modules/ItemSearchTipBadge.lua). TONE is each look's tone, a C.TONE key.
    BADGE       = { HEIGHT = 14, LINE = 14, RADIUS = 4, PAD = 5, GAP = 6, ICON = 10, ICON_GAP = 3, TEXT_PAD = 2,
        INK = 0.15, EM = 0.62, SIZE = { MIN = 8, MAX = 16 }, FLAG_PAD = { OUTLINE = 2, THICKOUTLINE = 4 },
        TONE = { keep = "good", hold = "yellow", auction = "auction", vendor = "warn", toss = "bad" },
        LOOKS = { "keep", "hold", "auction", "vendor", "toss" } },
    -- The tooltip block's text size settings' range, in points (tooltip.labelSize, headingSize and
    -- bodySize; modules/ItemSearchTipFonts.lua): MIN to MAX, whole points.
    TIP_FONT    = { MIN = 8, MAX = 20 },
    -- The gap under a section heading in both tooltip blocks (FU-IS-HEADGAP, the owner 2026-12-23): a
    -- tooltip line has no padding of its own, so a heading is followed by a spacer line of " " drawn
    -- at this size in points (ItemSearchTipFonts' `gap` size), under any text size. The client lays
    -- its lines 2 units apart, so the spacer adds its own 2 units of line spacing and a line about
    -- 1 unit tall: about 3 px more between the heading and its first row (at UI scale 1).
    TIP_HEAD_GAP = 1,
    -- The window's verdict panel (modules/ItemSearchVerdictPanel.lua): SPLIT of the left column under
    -- the search tabs, the Matches list above it the rest (FU-IS-PANE, modules/ItemSearchPaneSplit.lua),
    -- GAP between its parts, a bag, bank or verdict change repainting it at most once each THROTTLE
    -- seconds, a breakdown still loading worked out again RETRIES times at most.
    PANEL       = { SPLIT = 0.4, GAP = 4, THROTTLE = 0.5, RETRIES = 4 },
    -- The Keep / Hold / Auction / Vendor / Toss badge (modules/ItemSearchVerdict.lua): the use
    -- value's bars, each part's points and caps, the dampers, the poor-quality cap, the quest item's
    -- floor and a new collectible's use value; then the confidence's tiers and each input's weight,
    -- the reason lines shown, the retry wait and the reason lines kept drawn. Constants, not settings.
    VERDICT = {
        KEEP = 50, HOLD = 20,
        QUEST_LOG = 60, QUEST_CAN = 35, QUEST_CAN_ABOVE = 3, STARTS = 50, QUESTS_CAP = 80,
        CRAFT = { orange = 30, yellow = 20, green = 8, gray = 0 }, LEARN = 10, CRAFT_CAP = 50,
        OTHERS = 3, OTHERS_CAP = 9, UPGRADE = 70, SIDEGRADE = 20,
        REBUY = -20, REBUY_VENDORS = 3, REBUY_PRICE = 500, TRIVIAL = -15,
        POOR_CAP = 15, QUEST_FLOOR = 20, COLLECT = 100,
        HIGH = 80, MEDIUM = 50,
        WEIGHT = { fdb = 3, quests = 3, ranks = 3, item = 2, gear = 2, source = 1 },
        REASONS = 2, RETRY = 1, LINE_CAP = 500,
        -- The score on the badge: how sure Search Master is of the word, round(100 x E x D), D the
        -- confidence as a fraction and E the evidence for the word, EDGE + (1 - EDGE) x p.
        SURE = { EDGE = 0.5, FALLBACK = 0.25, KEEP_FULL = 50, HOLD_FULL = 15, USE_FULL = 20,
            MONEY_FULL = 100, BOUND = 1, NO_PRICE = 0.8, ABSENT = 0.6 },
    },
    -- A Sell verdict's Auction or Vendor answer (modules/ItemSearchAuction.lua): the price
    -- Auctionator last saw (its public API, asked as CALLER) against the vendor's, per unit. WoW
    -- Forever lists 2, 8 or 24 hours at 5%, 20% and 60% of the vendor price as the deposit (the
    -- Classic faction house's rule; ASSUMED, never measured), at least MIN_DEPOSIT a listing. The
    -- cut and the margin are settings (`auction.*`), each within its MAX. BOUND: the bind types an
    -- auction never takes.
    AUCTION = {
        CALLER = "SearchMaster",
        DURATIONS = { 2, 8, 24 },
        DEPOSIT = { [2] = 0.05, [8] = 0.20, [24] = 0.60 },
        DURATION = 8,
        MIN_DEPOSIT = 100,
        CUT = 5, CUT_MAX = 50,
        MARGIN = 10, MARGIN_MAX = 200,
        BOUND = { [1] = true, [4] = true, [7] = true, [8] = true, [9] = true },
    },
    -- The vendor prices Search Master records (modules/ItemSearchPrices.lua): at most PRICE_CAP
    -- entries over every vendor (past it the oldest tenth goes), MERCHANT_UPDATE read PRICE_DEBOUNCE
    -- seconds after its last fire.
    PRICE_CAP      = 5000,
    PRICE_DEBOUNCE = 0.5,
    -- The Search Master key's one-time default (modules/ItemSearchKey.lua, owner ruling R11): set once
    -- per character, and only while the key runs nothing and the binding has no key. Written in the
    -- client's canonical modifier order, ALT-CTRL-SHIFT-META: a press of Ctrl+Alt+S arrives as
    -- ALT-CTRL-S.
    DEFAULT_KEY = "ALT-CTRL-S",
    -- The Wowhead link (modules/Wowhead.lua, the owner's request of 2026-12-19): the address base of
    -- WoW Forever's pages on Wowhead (BASE .. "item=" .. id, "npc=", "quest="), the Wowhead key's
    -- binding (Bindings.xml's third row, modules/Window.lua's button) and its one-time default, set as
    -- the Search Master key's is (modules/ItemSearchKey.lua), in the client's modifier order.
    WOWHEAD = {
        BASE        = "https://www.wowhead.com/forever/",
        BINDING     = "CLICK SearchMasterWowheadKey:LeftButton",
        DEFAULT_KEY = "ALT-CTRL-W",
    },
    -- The window (modules/ItemSearchWindow.lua): its global name (the UISpecialFrames entry), its
    -- default size and its least one, the left pane's width, the matches a name search lists, the
    -- item header's icon, a row pin's size and the retry delay for an item still loading.
    -- The creature lookups' stepped index build (modules/NPCSearch.lua, NS-FIX-3): BUDGET ms of the
    -- library's PrepareIndexesStep a frame. At 5 ms the base's six indexes take some 25 frames and
    -- ForeverDB_Full's rebuild some 140, each frame's step near the budget (docs/performance.md).
    INDEX_STEP = { BUDGET = 5 },
    -- The window's creature badges (modules/NPCSearchBadges.lua, NS-FIX-8, NS-FIX-9): at most FIRST
    -- badges are worked out in the show's own frame, and none past SHOW_BUDGET ms of them (the owner's
    -- 2026-12-19 log: 20 badges 39 ms in the show's frame, some 19 ms a badge after it). After the show,
    -- only the rows in view, under a hard average cap on the real clock: VIEW's RATE ms of credit a
    -- frame for the rows in view (at 19 ms a badge, one every third frame). FILL, the rest while the
    -- Drops tab is sorted by Badge (NS-FIX-13): SHARE of the real time since the last frame (at least
    -- FLOOR ms a frame), at most BANK ms banked, and no badge past the first that would carry a frame's
    -- work past SLICE ms (at 4 ms a badge some 4.6 s over 577 drops at 300 fps, two a frame at 60 fps).
    -- MOST badges a frame at most. SHOW_BUDGET, RATE and SLICE are the owner's 5 ms a step
    -- (performance-§13, 2026-12-19; 8, 6 and 8 before PL-R-ItemSearch). MEMO_CAP answers kept before the memo empties. The creature
    -- tooltip's Still need scans at most STILL_NEED_SCAN collectible drops, most likely first (the
    -- collection judge is a client read).
    BADGE_STEP = { FIRST = 20, SHOW_BUDGET = 5, VIEW = { RATE = 5, MOST = 10 },
        FILL = { SHARE = 0.5, FLOOR = 0.25, BANK = 8, SLICE = 5, MOST = 16, BLIND = 2 },
        MEMO_CAP = 4096 },
    STILL_NEED_SCAN = 12,
    -- ItemSearch#14 (PL-IS-14): the creature tooltip keeps the lines of its last TIP_LINES_KEEP creatures
    -- (a warm hover back and forth builds nothing), and a cold hover's facts are followed, on the next
    -- frame, by one collector step of GC_STEP_KB (the garbage paid in a small step, not a later pause).
    TIP_LINES_KEEP = 8,
    GC_STEP_KB = 256,
    -- A creature's own drops (ItemSearch#13): a known chance of DROP_FLOOR (0.1%) or more, or a quest drop
    -- at any chance. Every other drop (an unknown chance, or one under the floor) is a world drop, which
    -- ForeverDB lists for every creature of a level band; the window and the creature tooltip hide them
    -- unless creatures.worldDrops or the Drops tab's filter shows them (NS.NPCSearch.IsWorldDrop).
    DROP_FLOOR = 0.001,
    -- A common turn-in (ItemSearch#15, IS15-1, the owner's live rule of 2026-12-24): a quest reaches a
    -- creature only through drops that COMMON_DROPPERS or more creatures drop (ForeverDB.ItemSourceCounts'
    -- `creatures`, read from whatever is loaded), none of them a quest item. 100 sits between the trade goods
    -- (the 2026-12-23 build: Runecloth 279 creatures on the base, 785 with ForeverDB_Full; Silk 495 and 1181;
    -- Mageweave 275 and 855) and a creature's own turn-ins (Poacher's Den's parts and Heavy Junkbox, 11 each).
    COMMON_DROPPERS = 100,
    -- A world-drop recipe (ItemSearch#16, IS16-2, the owner's ruling of 2026-12-24): a world drop (above) that
    -- WORLD_DROPPERS or more creatures drop (the same counts). Still need leaves these out unless
    -- creatures.stillNeedWorld is on. 20 sits between the band's patterns (the 2026-12-23 build: War Reaver's
    -- and Black Drake's drop from about 40 creatures on the base, 540 to 670 with ForeverDB_Full) and a
    -- creature's own recipes (1 to 5 creatures each, 844 recipes).
    WORLD_DROPPERS = 20,
    WINDOW = {
        NAME = "SearchMasterWindow", WIDTH = 1180, HEIGHT = 680, MIN_W = 900, MIN_H = 520,
        LEFT_W = 260, MATCHES = 50, ICON = 32, PIN = 14, LOAD_RETRY = 0.5,
        -- the left pane's search tabs (R6): their height, the gap above (under the search box) and below
        -- (over the Matches header)
        SEARCH_TABS = { H = 22, TOP = 6, GAP = 4 },
    },
}

-- An equip slot's plan on WoW Forever (LibKa0s-Verdict-1.0's constants): an equippable item is one
-- whose equip location has a plan. Empty without the library.
do
    local V = LibStub and LibStub("LibKa0s-Verdict-1.0", true)
    C.SLOT_PLAN = V and V.C and V.C.SlotPlanFor and V.C.SlotPlanFor("forever") or {}
end
