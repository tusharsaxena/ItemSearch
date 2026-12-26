local _, NS = ...
-- modules/ItemSearchTip.lua — Search Master's block on every item tooltip (DropWatcher#17, Item Search
-- spec §4.4, mockup board 1; moved from Ka0s Drop Watcher, DropWatcher#19).
--
-- THE HOOK. One hook for the Item data type through LibKa0s-TooltipBlock-1.0 (TB.HookType, whose one
-- trampoline per session is the client's post call; TB-IS), installed at OnEnable on WoW Forever,
-- unhooked by a stand-down and hooked again by a stand-up, so it covers every tooltip
-- the client fills with an item: the bags, chat links (ItemRefTooltip), the loot window, the
-- comparison tooltips and other addons' GameTooltip uses. The client keeps a post call for the
-- session, so the call itself checks too, cheapest first: the addon stands up, the tooltip switch is
-- on, ForeverDB is LOADED (the owner: without ForeverDB, or before its load, no block at all, not
-- even Crafting; spec §1), the tooltip may be written, the data names an item, a comparison
-- tooltip only when that setting allows it (off by default, the owner), Shift held when the
-- Shift-only setting is on, and the block not already on this tooltip for this item.
--
-- NEVER TWICE, NEVER A LOAD. The block marks the tooltip with the item id it wrote (block:Mark) and
-- skips a second post call for the same item; the library drops the mark on the tooltip's OnHide and
-- OnTooltipCleared (hooked once per tooltip), so the client's own refresh, which clears the tooltip
-- first, writes it again. The facts come from NS.ItemSearch.Get, which reads ForeverDB only once it is loaded and
-- never loads it (spec §2), and keeps each item's static facts for the session (spec §4.3), so a
-- warm hover reads nothing from the database. The lines themselves are kept per tooltip
-- (NS.ItemSearchTipCache, modules/ItemSearchTipCache.lua, ItemSearch#4): a refill of a held item
-- whose inputs did not move paints the kept lines without ranking or building them again. The
-- refill rate this saves on ("about five times a second", below) is unmeasured in the client:
-- ItemSearch#5's in-game smoke owes the `/sm perf` capture of the `tooltipBlock` bucket.
--
-- SECRET-SAFE. The call reads the post call's data.id (else the id in data.hyperlink; TB.ItemID),
-- data.hyperlink as the variant the badge judges (NS.Compat.PlainLink, IS-39), and nothing else of
-- the tooltip: never another line's text (client-quirks: a tooltip's text can be
-- secret).
--
-- WHAT IT WRITES (IST.Lines, pure; IST.Paint writes it):
--   * the separator (round 3 spec §4.2, item 14b; the "Separator line" setting): one blank spacer
--     line with a hairline lying across its middle, the block's Separator (a texture of the
--     tooltip's own, one per tooltip, made on first use), C.ITEM_SEARCH.RULE_INSET in from each edge,
--     one physical pixel tall (LibKa0s-Core's PixelSize) and tinted the owner token `is.tipRule`. It never sets the
--     tooltip's width. It is ANCHORED, never measured (round 4, R4-DW-06): two zero-alpha edge
--     textures hang from the tooltip's top corners down to the spacer's left middle, and the line
--     hangs from their bottom corners, so the client places it in the same layout pass as the line
--     and nothing reads geometry inside the post call (where the lines have none yet). The client
--     rebuilds an item tooltip about five times a second (clear, sometimes a hide, refill), so a
--     clear or a hide only marks the line stale; the next block claims it again, and a line no
--     block claimed comes off on the next frame. Hiding it on every clear was the one-frame blink;
--     measuring it up to three times a rebuild from half-finished layouts was the dim ghost line;
--   * the label line, always (item 14a): "Search Master" (owner ruling R11) in the tooltip label's muted gold,
--     at the label size (the "Search Master label" setting, 14 by default; the owner, 2026-11-28);
--     see THE SIZES below. The
--     verdict badge on the line's right side (round 4, R4-DW-07; the "Show the Keep / Hold / Auction /
--     Vendor / Toss badge" setting): one rounded pill since R5-DW-02, the verdict's icon and "<Verdict> <score>" in
--     dark ink on its tone (Keep green, Hold yellow, Sell amber, Toss gray; NS.ItemSearchVerdict,
--     IST.Badge; see "the verdict badge's frames" below). The pill is textures and font strings on
--     one frame of the tooltip's own, which the block hangs (block:Hang) and keeps like the
--     separator: flush with the tooltip's right side (R5-DW-01, R5-DW-12), stale on a clear or a
--     hide, claimed again by a refill, off on the next frame when nothing claims it. The label line's right side is a transparent texture escape as wide as
--     the badge's estimate (IST.Blank), so the tooltip sizes itself to fit; nothing is measured.
--     The confidence tier is never shown (the owner); it still keeps a Low from saying Toss;
--   * the badge's reasons (the "Explain the badge" setting, under the badge): its top two and the
--     largest negative part (NS.ItemSearchVerdict), each "  · <reason>" with the bullet in muted
--     gold, then, below a High confidence, the fix, muted ("Open your profession window to rank
--     recipes");
--   * the switched-on sections in the settings' order (IST.ORDER by default), each a heading in
--     the library's heading role (gtip.title, IR-IS-T5), unbulleted, a gap line under it (FU-IS-HEADGAP)
--     and the same above it (FU-IS-HEADGAP2; the first one's between the label or reasons and it),
--     and its rows, an empty section left out. Every
--     row, the "+N ..." count lines included, starts with the badge reasons' bullet ("and N more" is
--     indented with no dot, FU-IS-ITEMMORE),
--     "  · " with the dot in muted gold (the owner, 2026-11-28); a quest's mark and a recipe's glyph
--     come after the bullet. Every section's rows
--     come in NS.ItemSearch.Rank's order for the player now (feedback spec §3) and stop at
--     `tooltip.rows` (3 by default since ISR3-DW-07, 1 to 20; §7), the rest one
--     "and N more" line:
--       Drops from    the sources (name, level range; chance on the right), then a World drop row
--                     with its minimum level, then "and N more"; a creature's name in its rank's
--                     color (round 3 item 6: elite gold, rare silver, rare elite pale blue, boss
--                     purple, a normal one plain);
--       Gathered from the herbs, veins and fishing nodes (round 3 item 7): the node on the left,
--                     "<Profession> <skill> · <chance>" on the right, the skill red above your rank;
--       Sold by       the vendors, each with its own price on the right (round 3 item 8: the one
--                     Search Master saw there, else ForeverDB's). With "Hide the other faction's
--                     vendors" on (R4-DW-08, the default) the vendors only the other side can buy
--                     from are left out and counted on one dim line, "+N other-faction vendors",
--                     after "and N more" (the heading and that line alone when every vendor is
--                     the other side's); off, they show "Horde only" / "Alliance only" in red;
--       Quests        every quest the item ties to (NS.ItemSearch.QuestLinks, IS-9), one per line,
--                     by relation (Starts quest, Drop for quest, Used in quest, Reward from), then
--                     ranked: the game's marks (IST.QuestMark, round 3 item 13): the yellow `!` not picked
--                     up (dimmed while your level is too low), the gray `?` in your log, the green
--                     `?` complete and waiting to be turned in, a green check turned in (left out
--                     while "Hide completed quests" is on), then the relation, muted ("Starts
--                     quest:"), and "<Title> (<Level>)" in the quest's
--                     difficulty tone; on the right "<Giver> - <Zone>" (R4-DW-09), muted: the first
--                     giver not test-named (NS.ItemSearch.QuestGiver, resolved once per item), its
--                     text memoized per giver and map. A quest's source item (ForeverDB's qx position
--                     18, the item the quest hands over and wants back, NS-FIX-6) reads Used in quest.
--                     A quest item (NS.ItemSearch.IsQuestItem) ForeverDB ties to no quest (no objective,
--                     source, start or reward) reads one muted "Quest item (quest unknown)" row;
--       Crafting      a table (R5-DW-09, R5-DW-10): the recipe glyph (IST.CraftMark, §5.7) and the
--                     name on the left; on the right the recipe's skill breakpoints, each in its
--                     skill-up hue (round 3 item 4, the window's Skill column's parts, memoized
--                     per recipe; none with "Show recipe skill levels" off), then, on every row,
--                     the profession in a column of its own: a font string of the tooltip's own,
--                     right-justified, hung (block:Hang) from the right end of the row's right text, whose
--                     blank room (IST.Blank) is as wide as the longest profession shown at
--                     IST.CraftChar a character (C.ITEM_SEARCH.CRAFT_COL.CHAR, scaled by the
--                     body text size), kept like the badge. With "Only professions
--                     you know" on (§4) the other professions' recipes are left out and counted on
--                     one dim line, "+N in professions you don't know", after "and N more" (the
--                     heading and that line alone when every recipe is filtered);
--       Skinned from  the creatures (name in its rank's color, level range; chance on the right);
--   * the hint "<key>: open in Search Master", naming the key bound to C.ITEM_SEARCH.BINDING as the
--     client writes it (GetBindingKey through GetBindingText, so `ALT-CTRL-D` reads `Alt-Ctrl-D`),
--     the key in the hint-key role's color in a hint-action line (IR-IS-T5), left out when nothing is bound (the "Show the key hint" setting, feedback spec §1).
-- An item with no row in any switched-on section gets no block at all, title and hint included.
--
-- THE SIZES (the owner, 2026-11-28; NS.ItemSearchTipFonts, modules/ItemSearchTipFonts.lua): IST.Paint
-- draws every line it writes at its role's size, the label's, a heading's or the body's (rows,
-- reasons, hint; 1 smaller than the client's 12 by default), through the block's LineFont: a font
-- object of the block's per role in the face and flags of the line's own (never a font set on the
-- client's string, review F-002), and the tooltip's clear or hide points every font string it changed
-- back at its own font object; the client's lines above the block are never touched.
--
-- THE ROLES (IR-IS-T5, LibKa0s#142). A line may name a LibKa0s-TooltipBlock-1.0 line role (`role`):
-- a side with no tone is drawn in the role's color (block:RoleColor, kept until the skin changes),
-- a tone given wins. Both blocks share the parts that carry one: a section heading (`heading`),
-- "and N more" (`note`, a step under the body) and the key hint (`hint-action`, the key in
-- `hint-key`). The creature block names one on every line (modules/NPCSearchTip.lua). Neither block
-- lays a rule between its sections: a heading's gap lines part them (FU-IS-HEADGAP3, the owner
-- 2026-12-23: the creature block like the item block).
--
-- THE MARKS are texture escapes, tinted through the escape: the tooltip's face draws no check mark,
-- arrow or padlock (the glyph guard's safe set), as NS.TipMarks' verdict marks. The recipe glyphs
-- are LibKa0s media icons (`ph:arrow-fat-up`, `dash` and `ph:lock`) at an explicit
-- C.ITEM_SEARCH.GLYPH_SIZE (14:14; the dash 14 wide, cropped to its bar and DASH_HEIGHT tall), so the
-- tooltip and the window's glyph column draw them at one size (round 3 spec §4.1, round 4 R4-DW-02). The quest marks are the client's own GossipFrame icons and the media
-- icon `ph:check-fat`, at C.ITEM_SEARCH.MARK_SIZE, the same in the tooltip and the window (§4.2).
-- With the media library absent every mark falls back to a character every face has.

NS.ItemSearchTip = NS.ItemSearchTip or {}
local IST = NS.ItemSearchTip
local IS  = NS.ItemSearch
local C   = NS.Constants
local F   = NS.ItemSearchTipFonts
local TB  = NS.ItemSearchTipBadge
local L   = NS.L

local Compat = NS.Compat
local Perf, PerfParent = NS.Perf, NS.PerfParent   -- load-time upvalues (performance-§2; core/PerfSetup.lua)

--- The sections' default order, and which are on by default (spec §4.7).
-- The Quests section holds every quest the item ties to, each line labeled with its relation (IS-9:
-- the old "also" section, Reward from and Starts quest, folded into it; schema v2 moved a stored
-- "also" onto "quests", core/Database.lua).
IST.ORDER = { "drops", "gathered", "vendors", "quests", "crafting", "skinned" }
IST.SECTIONS = { drops = true, gathered = true, vendors = true, quests = true, crafting = true, skinned = true }

-- The separator's texture: the client's plain white square, tinted `is.tipRule`.
IST.RULE_TEXTURE = "Interface\\Buttons\\WHITE8X8"

local SKILL_TONE = { orange = "skillOrange", yellow = "skillYellow", green = "skillGreen", gray = "skillGray" }

-- The recipe glyphs (round 3 spec §4.1, after feedback spec §5.7): each glyph's icon, its tone (the
-- skill-up's own for an up arrow), and the character it falls back to.
local GLYPH = {
    up     = { icon = "ph:arrow-fat-up", fallback = "^" },
    flat   = { icon = "dash", tone = "glyphKnown", fallback = "-" },
    locked = { icon = "ph:lock", tone = "glyphLocked", fallback = "x" },
}
local SKILL_UP = { orange = true, yellow = true, green = true }

-- The quest marks (round 3 spec §4.2, item 13), per ISC.QuestStatus' state: the client's own
-- GossipFrame icon (`gossip`, QUEST_ICON's word) or the media icon, the tint multiplied in (nil:
-- none, the texture's own colors; a C.TONE key; or "dim", the `!` at half its brightness), and the
-- character and tone of the fallback with the media library absent.
local QUEST_ICON = "Interface\\GossipFrame\\%sQuestIcon"
local QUEST_MARK = {
    can   = { gossip = "Available", fallback = "!", fallbackTone = "yellow" },
    high  = { gossip = "Available", tint = "dim", fallback = "!", fallbackTone = "muted" },
    log   = { gossip = "Incomplete", fallback = "?", fallbackTone = "muted" },
    ready = { gossip = "Active", tint = "good", fallback = "?", fallbackTone = "good" },
    done  = { icon = "ph:check-fat", tint = "good", fallback = "+", fallbackTone = "good" },
}
local DIM = 0.5
local INDENT = "  "
-- An unknown drop, gather or skinning rate (R6-DW-04, the owner): a muted ? on the row's right, as
-- the Search Master window's Chance column draws it; "rate unknown" was cut short there.
local UNKNOWN_RATE = "?"

-- The block (LibKa0s-TooltipBlock-1.0, TB-IS): the post-call hook, the never-twice mark, the
-- separator, the line fonts, the hung badge and columns, the clear and the re-entry guard. Its colors
-- are the addon's skin facade's; its Guard notes the `tooltipBlock` perf bucket. Nil without the
-- library (DEGRADED-1: ForeverDB is the library's too, so there is no block to draw then anyway).
-- The block's perf facade (PF-IS-01): Guard notes `tooltipBlock` with the bracket that was open when
-- the hover began (IST.OnTooltip sets tipParent), false at top level or windowRender for a scan
-- tooltip filled inside the window's verdict. TooltipBlock 3's perfParent is fixed per block, so it
-- cannot say which; the facade ignores Guard's third argument. `on` reads the capture's live flag.
local TipBlock = LibStub and LibStub("LibKa0s-TooltipBlock-1.0", true)
local tipParent = false
local blockPerf = setmetatable({
    Note = function(key, ms) Perf.Note(key, ms, tipParent) end,
}, { __index = function(_, k) if k == "on" then return Perf.on end end })
local block = TipBlock and TipBlock.NewBlock({
    name = "SearchMaster", perf = blockPerf, colorOf = function(token) return NS.SkinColor(token) end,
}) or nil
IST.Block = block

local badges = setmetatable({}, { __mode = "k" })    -- tooltip -> its verdict badge { icon, text, piece, regions, frame }
local columns = setmetatable({}, { __mode = "k" })   -- tooltip -> its crafting rows' profession column strings
local tipMe = {}   -- the hover's ranking context, refilled by IS.Me on each post call (never kept)

-- The memos a hover reads instead of building strings (round 3 spec §4.2): the quest marks per
-- size and state, and each recipe's colored skill parts. Both hold skin tones, so a skin switch
-- empties them.
-- The badge's strings and its reason lines (round 3 spec §4.5) are kept too, by what they show
-- rather than by answer, so a verdict worked out again draws the same strings: the badge per verdict,
-- tier and score, each reason's line per reason text and each confidence line per tier and fix (at
-- most C.ITEM_SEARCH.VERDICT.LINE_CAP reason lines, then emptied). They go with the skin's tones.
local markMemo, partsMemo, badgeMemo, reasonMemo, hintMemo, rightMemo, relationMemo = {}, {}, {}, {}, {}, {}, {}
-- The library roles' colors (IR-IS-T5, LibKa0s#142), per role, each side its own, read once a skin.
local roleMemo, roleMemoRight = {}, {}
local reasonCount = 0
local bulletText   -- the rows' bullet (bullet(), below), built on first use
local looksGeneration = 0   -- moves on every skin switch: the lines cache's key (ItemSearch#4)
local function forgetLooks()
    markMemo, partsMemo, badgeMemo, reasonMemo, hintMemo, rightMemo, relationMemo = {}, {}, {}, {}, {}, {}, {}
    roleMemo, roleMemoRight = {}, {}
    reasonCount, bulletText = 0, nil
    looksGeneration = looksGeneration + 1
    if block then block:Repaint() end   -- the separator in the new skin's is.tipRule
    if IST.RepaintFonts then IST.RepaintFonts() end   -- the role fonts follow the profile's sizes (F-002)
end
if NS.Skin and type(NS.Skin.OnLooksChanged) == "function" then NS.Skin.OnLooksChanged(forgetLooks) end

--- Empty the hover's memos (the quest marks, the recipes' skill parts and the badges): the skin's
--- OnLooksChanged listener, and a suite's handle.
function IST.ForgetLooks()
    forgetLooks()
end

--- How many times the hover's memos were emptied (a skin switch): the lines cache keys on it
--- (modules/ItemSearchTipCache.lua, ItemSearch#4), since the lines carry the skin's tones.
--- @return number
function IST.LooksGeneration()
    return looksGeneration
end

-- ── colors and marks ────────────────────────────────────────────────────────────────────────

-- A tone's r, g, b: "accent" is the skin's text.accent, read now; otherwise a C.TONE key.
local function rgb(tone)
    if tone == "accent" then
        local r, g, b = NS.SkinColor("text.accent")
        if r then return r, g, b end
        tone = "mutedGold"
    end
    local t = C.TONE[tone or "plain"] or C.TONE.plain
    return t.r, t.g, t.b
end

local function colored(text, tone)
    return NS.Colored(text, rgb(tone))
end

-- A library line role's color for `side` ("right" its value side, else its label side;
-- LibKa0s-TooltipBlock-1.0's ROLES through the block, so the skin's gtip tokens), kept until the
-- skin's looks change. Plain when the block reads no color for it.
local function roleRGB(role, side)
    local memo = side == "right" and roleMemoRight or roleMemo
    local c = memo[role]
    if not c then
        local r, g, b
        if block then r, g, b = block:RoleColor(role, side) end
        if type(r) ~= "number" then r, g, b = rgb("plain") end
        c = { r, g, b }
        memo[role] = c
    end
    return c[1], c[2], c[3]
end

-- A line side's color (IR-IS-T5): its tone when the line gives one (a meaning: in your log, good,
-- a quest's level, a dim qualifier), else its role's (`role`), else plain.
local function sideRGB(role, tone, side)
    if tone == nil and role then return roleRGB(role, side) end
    return rgb(tone)
end

-- The bullet every section row and the badge's reasons start with (the owner, 2026-11-28: "use the
-- bullet point under the Item Search section for all sections"): INDENT, a "·" in muted gold, a
-- space. Built on first use and again after a skin switch (forgetLooks), never per hover.
local function bullet()
    if not bulletText then bulletText = INDENT .. colored("·", "mutedGold") .. " " end
    return bulletText
end

-- A media icon as a tinted escape, or `fallback` without the library. `size` (pixels) fixes the
-- escape's size; nil draws it at the text's height (0:0).
local function icon(name, tone, fallback, size)
    local path = NS.Icon(name)
    if not path then return colored(fallback, tone) end
    local r, g, b = rgb(tone)
    return NS.TipMarks.Escape(path, r, g, b, size)
end

-- A mark's tint: its tone's color, or the texture's own colors scaled by 1 (none) or DIM.
local function tintOf(m)
    if m.tint and m.tint ~= "dim" then return rgb(m.tint) end
    local k = m.tint == "dim" and DIM or 1
    return k, k, k
end

local function questMark(m, size)
    if not NS.Icon(QUEST_MARK.done.icon) then return colored(m.fallback, m.fallbackTone) end
    local path = m.icon and NS.Icon(m.icon) or QUEST_ICON:format(m.gossip)
    local r, g, b = tintOf(m)
    return NS.TipMarks.Escape(path, r, g, b, size)
end

--- A quest's mark in the game's style (round 3 spec §4.2, item 13), the tooltip's and the window's
--- alike, by NS.ItemSearchCells.QuestStatus' state: "can" the yellow `!` (AvailableQuestIcon),
--- "high" the same `!` dimmed (your level is too low), "log" the gray `?` (IncompleteQuestIcon),
--- "ready" the `?` (ActiveQuestIcon) tinted green, "done" a plain fat check (`ph:check-fat`) in
--- green. `size` pixels square (C.ITEM_SEARCH.MARK_SIZE by default). Without the media library the
--- characters `!`, `?` and `+`, colored. An unknown state reads as "can".
--- @param state string
--- @param size number|nil
--- @return string
function IST.QuestMark(state, size)
    size = size or C.ITEM_SEARCH.MARK_SIZE
    local bySize = markMemo[size]
    if not bySize then bySize = {}; markMemo[size] = bySize end
    local key = QUEST_MARK[state] and state or "can"
    local mark = bySize[key]
    if not mark then
        mark = questMark(QUEST_MARK[key], size)
        bySize[key] = mark
    end
    return mark
end

--- A crafting row's glyph (feedback spec §5.7): "up" for a known recipe that can skill up (orange,
--- yellow or green), "flat" for a known one that cannot (gray, or no breakpoints to tell), "locked"
--- for one you don't know.
--- @param row table a crafting row (IS.Live's)
--- @return string
function IST.CraftGlyph(row)
    if not row.known then return "locked" end
    if SKILL_UP[row.color] then return "up" end
    return "flat"
end

-- LibKa0s' `dash` (tools/artwork/dash_icon.py): its bar's rows on the 64-pixel canvas, top and bottom.
local DASH_TOP, DASH_BOTTOM = 25, 39

-- The no-skill-up dash: the texture cropped to its bar, GLYPH_SIZE wide (the fat arrow's width) and
-- DASH_HEIGHT tall, a whole number of pixels, so the line never smears over two half-lit rows.
local function dashMark(g)
    local path = NS.Icon(g.icon)
    if not path then return colored(g.fallback, g.tone) end
    local r, gr, b = rgb(g.tone)
    local s, S = NS.TipMarks.TEX_SIZE, NS.TipMarks.Byte
    return ("|T%s:%d:%d:0:0:%d:%d:0:%d:%d:%d:%d:%d:%d|t"):format(path, C.ITEM_SEARCH.DASH_HEIGHT,
        C.ITEM_SEARCH.GLYPH_SIZE, s, s, s, DASH_TOP, DASH_BOTTOM, S(r), S(gr), S(b))
end

--- A crafting row's mark, in the tooltip and the window alike: a fat up arrow in the skill-up color,
--- a thick light gray dash (round 4, R4-DW-02), or a dark gray padlock (IST.CraftGlyph), each
--- C.ITEM_SEARCH.GLYPH_SIZE wide. The shapes differ as well as the colors, so a color-blind player
--- reads them too.
--- @param row table a crafting row (IS.Live's)
--- @return string
function IST.CraftMark(row)
    local glyph = IST.CraftGlyph(row)
    local g = GLYPH[glyph]
    if glyph == "flat" then return dashMark(g) end
    local tone = glyph == "up" and SKILL_TONE[row.color] or g.tone
    return icon(g.icon, tone, g.fallback, C.ITEM_SEARCH.GLYPH_SIZE)
end

--- A crafting row's skill breakpoints as one string, each part in its skill-up hue and your band
--- bracketed (IS.SkillParts, the window's Skill column's), memoized per recipe and band (IS.SkillBand,
--- round 4 R4-DW-05): the breakpoints are static, the band moves with your rank and the hues change
--- only with the skin (IST.ForgetLooks). Nil for a recipe with no breakpoints.
--- @param row table a crafting row
--- @return string|nil
function IST.SkillText(row)
    local spell = row.spell
    local band = IS.SkillBand(row)
    local bands
    if spell ~= nil then
        bands = partsMemo[spell]
        if not bands then bands = {}; partsMemo[spell] = bands end
        local memo = bands[band]
        if memo == false then return nil end
        if memo then return memo end
    end
    local parts = IS.SkillParts(row)
    local text
    for _, p in ipairs(parts) do
        local part = colored(p.text, p.tone)
        text = text and (text .. " " .. part) or part
    end
    if bands then bands[band] = text or false end
    return text
end

-- ── the verdict badge (round 3 spec §4.5, item 14c) ───────────────────────────────────────────

-- Each look's icon and tone (NS.ItemSearchAuction.Look's key): Keep a padlock in `good`, Hold an
-- hourglass in `yellow`, a Sell's Vendor coins in `warn` (amber: gold is the label's tone on the same
-- line) and its Auction LibKa0s' `transfer` (a trade's arrows) in `auction` (R5-DW-15: a gavel was
-- asked for; `ph:gavel` is in the library's catalog but not in this addon's vendored icon set, one
-- declaration and re-vendor away), Toss a bin in `bad`.
-- The tones are C.ITEM_SEARCH.BADGE.TONE's, which the badge colors' defaults read too.
local VERDICT_LOOK = {
    keep = { icon = "ph:lock" }, hold = { icon = "ph:hourglass" }, vendor = { icon = "ph:coins" },
    auction = { icon = "ph:gavel" }, toss = { icon = "ph:trash" },
}
for key, look in pairs(VERDICT_LOOK) do look.tone = C.ITEM_SEARCH.BADGE.TONE[key] end

local function verdictWord(look)
    if look == "keep" then return L["Keep"] end
    if look == "vendor" or look == "auction" then return NS.ItemSearchAuction.Word(look) end
    if look == "toss" then return L["Toss"] end
    return L["Hold"]
end

-- One pill's parts (R5-DW-02): the fill and the ink of the look (NS.ItemSearchTipBadge.Colors: the
-- verdict's tone and a deep shade of it, C.ITEM_SEARCH.BADGE.INK times the tone, while the badge
-- follows the skin; else the look's own colors), the text's size and flags, and the room it takes
-- (an estimate for the tooltip's width alone: the pill itself is laid out by anchors, never
-- measured) and its height, both following the size (ISTB.Width, ISTB.Height).
local function badgeText(v)
    local key = NS.ItemSearchAuction.Look(v)
    if not VERDICT_LOOK[key] then key = "hold" end
    local look = VERDICT_LOOK[key]
    local fill, ink = TB.Colors(key, rgb(look.tone))
    local word, score = verdictWord(key), tostring(v.score)
    local text = word .. " " .. score
    local size, flags = TB.Style()
    return { word = word, score = score, text = text, tone = look.tone, icon = NS.Icon(look.icon),
        fill = fill, ink = ink, size = size, flags = flags, height = TB.Height(size),
        width = TB.Width(text, size, flags) }
end

-- A memo's branch under `key`, made on first use.
local function branch(t, key)
    local b = t[key]
    if not b then b = {}; t[key] = b end
    return b
end

-- Blank room on a line: a texture escape cropped to one fully transparent corner texel of a shipped
-- icon (escapes carry no alpha, and no blank texture ships), `width` wide and `height` tall; spaces
-- without the media library. Kept per height and width.
local blankMemo = {}

--- A transparent texture escape `width` by `height` units (spaces without the media library), the
--- room the block reserves for what it hangs on a line: the badge, the crafting rows' profession
--- column (R5-DW-10).
--- @param width number
--- @param height number
--- @return string
function IST.Blank(width, height)
    local byHeight = branch(blankMemo, height)
    local out = byHeight[width]
    if out then return out end
    local path = NS.Icon("ph:lock")
    if path then
        local t = NS.TipMarks.TEX_SIZE
        out = ("|T%s:%d:%d:0:0:%d:%d:0:1:0:1|t"):format(path, height, width, t, t)
    else
        out = (" "):rep(math.ceil(width / 4))
    end
    byHeight[width] = out
    return out
end

--- The badge's parts for a verdict answer (NS.ItemSearch.Verdict's), one pill since R5-DW-02: `{ word,
--- score, text, tone, icon, fill, ink, width }`, `text` "<Verdict> <score>", `icon` the verdict's media
--- icon's path (nil without the library), `fill` the pill's r, g, b (its `tone`, a C.TONE key), `ink`
--- the icon's and the text's, `width` the room the tooltip reserves for it. No confidence tier. The same table for the same verdict and score until the skin's
--- looks change: read, never changed.
--- @param v table
--- @return table
function IST.Badge(v)
    local byScore = branch(badgeMemo, NS.ItemSearchAuction.Look(v))
    local badge = byScore[v.score]
    if not badge then
        badge = badgeText(v)
        byScore[v.score] = badge
    end
    return badge
end

local function reasonLine(text)
    local line = reasonMemo[text]
    if line then return line end
    if reasonCount >= C.ITEM_SEARCH.VERDICT.LINE_CAP then reasonMemo, reasonCount = {}, 0 end
    line = { text = bullet() .. text, tone = "plain" }
    reasonMemo[text], reasonCount = line, reasonCount + 1
    return line
end

local function hintLine(v)
    local line = hintMemo[v.hint]
    if not line then
        line = { text = v.hint, tone = "muted" }
        hintMemo[v.hint] = line
    end
    return line
end

-- Append a verdict's reason lines to `out`: no table of their own (the block runs on every hover).
local function addReasons(out, v)
    for _, text in ipairs(v.reasons or {}) do out[#out + 1] = reasonLine(text) end
    if v.hint then out[#out + 1] = hintLine(v) end
end

--- The badge's reason lines for a verdict answer, a new array: one "  · <reason>" per reason (the
--- bullet in muted gold), then the confidence's fix, muted and without the tier, below a High
--- confidence. Each line is the
--- same table for the same text until the skin's looks change: a line is read, never changed.
--- @param v table
--- @return table
function IST.ReasonLines(v)
    local out = {}
    addReasons(out, v)
    return out
end

-- ── the profession names ────────────────────────────────────────────────────────────────────

local PROFESSION
local function professionName(skillLine)
    PROFESSION = PROFESSION or {
        [129] = L["First Aid"], [164] = L["Blacksmithing"], [165] = L["Leatherworking"], [171] = L["Alchemy"],
        [185] = L["Cooking"], [197] = L["Tailoring"], [202] = L["Engineering"], [333] = L["Enchanting"],
        [755] = L["Jewelcrafting"],
        -- the gathering lines, which WoW Forever gives recipes too (round 4, R4-DW-03)
        [182] = L["Herbalism"], [186] = L["Mining"], [356] = L["Fishing"], [393] = L["Skinning"],
    }
    return skillLine and PROFESSION[skillLine] or nil
end

-- Each profession's name in its own tone (R4-DW-04), per skill line: the tones are fixed, so the
-- strings are built once, not on every hover. False for a line with no name.
local professionMemo = {}

local function professionText(skillLine)
    if skillLine == nil then return nil end
    local memo = professionMemo[skillLine]
    if memo == nil then
        local name = professionName(skillLine)
        memo = name and colored(name, C.PROFESSION_TONE[skillLine]) or false
        professionMemo[skillLine] = memo
    end
    return memo or nil
end

--- A recipe skill line's profession tone (C.PROFESSION_TONE, round 4 R4-DW-04), or nil: the
--- tooltip's crafting and gathering rows and the window's Profession columns color the name with it.
--- @param skillLine number|nil
--- @return string|nil a C.TONE key
function IST.ProfessionTone(skillLine)
    return skillLine and C.PROFESSION_TONE[skillLine] or nil
end

--- A recipe skill line's profession name (the nine crafting lines and the four gathering ones), or
--- nil. The Search Master window's Crafting rows name it too.
--- @param skillLine number|nil
--- @return string|nil
function IST.ProfessionName(skillLine)
    return professionName(skillLine)
end

-- ── the lines (pure over the facts and the options) ────────────────────────────────────────

-- A line: { text, tone, right, rightTone, role }. `role` names a LibKa0s-TooltipBlock-1.0 line role
-- (IR-IS-T5, LibKa0s#142): a side with no tone takes the role's color (IST.Paint), and a note or a
-- hint the small size (NS.ItemSearchTipFonts.Role).
-- The role is set after the constructor, so a line keeps its four-slot table (a role line leaves its
-- tone nil, a free slot): a cold build allocates no more than before roles.
local function add(out, text, tone, right, rightTone, role)
    local line = { text = text, tone = tone, right = right, rightTone = rightTone }
    if role then line.role = role end
    out[#out + 1] = line
end

-- The gap under a heading (FU-IS-HEADGAP, the owner 2026-12-23: "a minor gap below sub section
-- headers"): a tooltip line has no padding, so the gap is a spacer line of its own, " " drawn at
-- C.ITEM_SEARCH.TIP_HEAD_GAP points (NS.ItemSearchTipFonts' `gap` size): about 3 px with the
-- client's line spacing. No role, no right side, nothing hung on it; IST.Paint claims by line index,
-- so every icon, column and rule after it follows its own line.
local function gap(out)
    out[#out + 1] = { text = " ", headGap = true }
end

-- The gap above a heading (FU-IS-HEADGAP2, the owner 2026-12-23: "the gap above and below the sub
-- header text"): the same gap line, unless the line before is already one, so two never stack. A
-- block's first heading takes it too: the body is written apart from the label, so it lands between
-- the label (or the badge's reasons) and that heading. Both blocks part their sections by it alone
-- (FU-IS-HEADGAP3: no rule between the creature block's sections).
local function above(out)
    local last = out[#out]
    if last and last.headGap then return end
    gap(out)
end

-- A section's heading (Drops from, Crafting, ...): the gap above it, its icon (the player's pick or
-- the shipped one, NS.ItemSearchHeadIcons; IS-7), then the text, unbulleted, in the library's heading
-- role (gtip.title, IR-IS-T5), drawn at the heading size (IST.Paint, NS.ItemSearchTipFonts), then the
-- gap under it. Every caller writes a row after it, so the block never ends on a gap. Answers the
-- heading's line (out[#out] is the gap).
local function heading(out, text, key, o)
    above(out)
    add(out, NS.ItemSearchHeadIcons.Title(key, text, o.icons, o.iconColors), nil, nil, nil, "heading")
    local line = out[#out]
    line.heading = true
    gap(out)
    return line
end

local function levelRange(s)
    if not s.minLevel then return "" end
    if s.maxLevel and s.maxLevel ~= s.minLevel then return (" (%d-%d)"):format(s.minLevel, s.maxLevel) end
    return (" (%d)"):format(s.minLevel)
end

-- "and N more" under a capped section: the library's note role (IR-IS-T5), the indent alone with no
-- dot in both blocks (the creature block's FU-IS-MOREBULLET, the item block's FU-IS-ITEMMORE, the owner
-- 2026-12-23).
local function more(out, n)
    if n > 0 then add(out, INDENT .. L["and %d more"]:format(n), nil, nil, nil, "note") end
end

-- The key hint closing a block (both blocks): the key in the hint-key role's color inside a
-- hint-action line (IR-IS-T5, the library's one-line hint).
local function hint(out, keyText)
    local key = block and block:RoleText("hint-key", keyText) or keyText
    add(out, L["%s: open in Search Master"]:format(key), nil, nil, nil, "hint-action")
end

-- Each section writes from `f` (the facts) and `r` (IS.Ranked's answer for them), capped at o.rows.
-- How many of `rows` show under the cap `n` (IS.Cap's count, without its new array: the block is
-- written on every hover), and how many are past them.
local function capped(rows, n)
    local k = math.min(IS.ClampRows(n), #rows)
    return k, #rows - k
end

local function dropsLines(f, r, o, out)
    if #r.drops == 0 and not f.worldMinLevel then return end
    heading(out, L["Drops from"], "drops", o)
    local shown, rest = capped(r.drops, o.rows)
    for i = 1, shown do
        local s = r.drops[i]
        add(out, bullet() .. s.name .. levelRange(s), s.named and "plain" or "muted",
            IS.Percent(s.chance) or UNKNOWN_RATE, s.chance and "plain" or "muted")
    end
    if f.worldMinLevel then
        add(out, bullet() .. L["World drop"], "plain", L["level %d+"]:format(f.worldMinLevel), "muted")
    end
    more(out, rest)
end

-- A gathering row's right side: "<Profession> <skill> · <chance>", the skill in the Gathered from
-- tab's tone (NS.ItemSearchCells.GatherSkillCell), no skill for fishing.
local function gatherRight(g, ranks)
    local cells = NS.ItemSearchCells
    local right = professionText(IS.GATHER_LINE[g.gather]) or ""
    if g.gather ~= "fishing" then
        local skill = cells.GatherSkillCell(g, ranks)
        right = right .. " " .. colored(skill.text, skill.tone)
    end
    return right .. " " .. L["· %s"]:format(IS.Percent(g.chance) or colored(UNKNOWN_RATE, "muted"))
end

local function gatheredLines(_, r, o, out, me)
    local rows = r.gathered or {}
    if #rows == 0 then return end
    heading(out, L["Gathered from"], "gathered", o)
    local shown, rest = capped(rows, o.rows)
    local ranks = me and me.ranks
    for i = 1, shown do
        local g = rows[i]
        add(out, bullet() .. g.name, "plain", gatherRight(g, ranks), "plain")
    end
    more(out, rest)
end

-- A vendor row's right side (round 3 spec §4.4): "Horde only" or "Alliance only" in red when only
-- the other side can buy there, else its own price (recorded, else ForeverDB's), else nothing.
local function vendorRight(v, me)
    local only = me and NS.ItemSearchCells.SideOnly(v, me)
    if only then return only, "red" end
    if type(v.price) == "number" then return Compat.CoinText(v.price), "plain" end
    return nil, "plain"
end

-- The count of the other faction's vendors left out (R4-DW-08): one dim line.
local function otherFaction(out, n)
    if n == 1 then add(out, bullet() .. L["+1 other-faction vendor"], "muted")
    elseif n > 1 then add(out, bullet() .. L["+%d other-faction vendors"]:format(n), "muted") end
end

-- With `o.hideOtherFaction` (the "Hide the other faction's vendors" setting, R4-DW-08) the vendors
-- only the other side can buy from are left out and counted; one with no known side stays. Every
-- vendor the other side's: the heading and the count alone. No array is built: the block is
-- written on every hover.
local function vendorLines(_, r, o, out, me)
    local vendors = r.vendors
    if #vendors == 0 then return end
    heading(out, L["Sold by"], "vendors", o)
    local hide = o.hideOtherFaction and me ~= nil
    local cap, own, other = IS.ClampRows(o.rows), 0, 0
    for i = 1, #vendors do
        local v = vendors[i]
        if hide and IS.OtherSide(v, me) then
            other = other + 1
        else
            own = own + 1
            if own <= cap then
                local right, rightTone = vendorRight(v, me)
                add(out, bullet() .. v.name, "plain", right, rightTone)
            end
        end
    end
    more(out, own - math.min(own, cap))
    otherFaction(out, other)
end

-- A quest giver's "<Giver> - <Zone>" (NS.ItemSearchCells.GiverText, the window's Giver column's),
-- memoized per giver (kind and id) and map, so a hover builds no string and reads no spot or map
-- name once the giver was shown on that map. False in the memo: no text. Emptied when the spots
-- are (NS.ItemSearch.SpotsGeneration: ForeverDB's state moved, or ForeverDB_Full loaded).
local giverMemo, giverGeneration = { npc = {}, object = {} }, nil

local function giverZone(g, me, map)
    local spots = me and me.spots
    local where = type(spots) == "function"
        and NS.ItemSearchCells.Where(spots(g.kind, g.id), map, Compat.MapName) or nil
    return where and where.zone or nil
end

local function giverRight(g, me)
    if type(g) ~= "table" or not giverMemo[g.kind] then return nil end
    local generation = IS.SpotsGeneration()
    if giverGeneration ~= generation then giverMemo, giverGeneration = { npc = {}, object = {} }, generation end
    local map = me and me.mapID
    local byId = giverMemo[g.kind]
    local byMap = byId[g.id]
    if not byMap then byMap = {}; byId[g.id] = byMap end
    local text = byMap[map or 0]
    if text == nil then
        text = NS.ItemSearchCells.GiverText(g.name, giverZone(g, me, map)) or false
        byMap[map or 0] = text
    end
    return text or nil
end

-- A relation's label, muted, with its colon and a space (IS-9): "Starts quest: ". Memoized per
-- relation (the skin's muted tone, emptied with the marks), so a hover builds no string for it.
local function relationText(relation)
    if relation == nil then return "" end
    local text = relationMemo[relation]
    if not text then
        local label = NS.ItemSearchCells.RELATION_LABEL[relation]
        text = label and colored(L["%s:"]:format(label), "muted") .. " " or ""
        relationMemo[relation] = text
    end
    return text
end

-- A quest row (R4-DW-09, the owner's layout; IS-9 the relation): "<mark> <Relation>: <Title>
-- (<Level>)" on the left, the relation muted and the title in its difficulty tone
-- (NS.ItemSearchCells.LevelTone, the window's Quest cell's), "<Giver> - <Zone>" on the right, muted.
-- A quest item ForeverDB ties to no quest (IS-9, the owner's ruling): the heading and one muted
-- "Quest item (quest unknown)" row, never a seed of Search Master's own.
local function questLines(f, r, o, out, me)
    local rows = {}
    for _, q in ipairs(r.quests) do
        if not (o.hideCompleted and q.state == "done") then rows[#rows + 1] = q end
    end
    if #rows == 0 then
        if #r.quests == 0 and f.fdb == "loaded" and IS.IsQuestItem(f.item) then
            heading(out, L["Quests"], "quests", o)
            add(out, bullet() .. L["Quest item (quest unknown)"], "muted")
        end
        return
    end
    heading(out, L["Quests"], "quests", o)
    local shown, rest = capped(rows, o.rows)
    local cells, level = NS.ItemSearchCells, me and me.level
    for i = 1, shown do
        local q = rows[i]
        local mark = IST.QuestMark(cells.QuestStatus(q.state, q.minLevel, level), C.ITEM_SEARCH.MARK_SIZE)
        local text = bullet() .. mark .. " " .. relationText(q.relation) .. (q.title or L["Quest %d"]:format(q.id))
        if q.level then text = text .. L[" (%d)"]:format(q.level) end
        add(out, text, cells.LevelTone(q.level, level), giverRight(q.giver, me), "muted")
    end
    more(out, rest)
end

--- The units a character of a profession name is reckoned at in the crafting rows' column (R5-DW-10):
--- C.ITEM_SEARCH.CRAFT_COL.CHAR for tooltip text of BASE points, scaled by `size`, the points the
--- column is drawn at (the block's body text size, IST.Options; R5-REV), so a larger body text widens
--- the column rather than cutting "Leatherworking" short. Without `size`, the size the client's
--- tooltip text font (GameTooltipText) has now. Reads a font object, never a tooltip's text or
--- geometry; CHAR when there is no plain size.
--- @param size number|nil
--- @return number
function IST.CraftChar(size)
    local col = C.ITEM_SEARCH.CRAFT_COL
    if size == nil then
        local font = GameTooltipText
        if type(font) ~= "table" or type(font.GetFont) ~= "function" then return col.CHAR end
        size = select(2, font:GetFont())
    end
    if Compat.IsSecret(size) or type(size) ~= "number" or size <= 0 then return col.CHAR end
    return math.ceil(col.CHAR * size / col.BASE)
end

-- The profession column's width for the first `n` crafting rows (R5-DW-10): GAP and `char` units per
-- character of the longest profession name, a fixed estimate (the post call never measures text).
local function columnWidth(rows, n, char)
    local longest = 0
    for i = 1, n do
        local name = professionName(rows[i].skillLine)
        if name and #name > longest then longest = #name end
    end
    local col = C.ITEM_SEARCH.CRAFT_COL
    return col.GAP + (char or col.CHAR) * longest
end

-- A crafting row's right text (R5-DW-10): the skill parts when shown, then a transparent escape as
-- wide as the profession column, so the parts end where the column starts and the tooltip makes room
-- for it. The profession itself is a font string of the tooltip's own hung in that room (IST.Paint).
-- Kept per parts and width, so a hover builds no string.
local function craftRight(c, o, width)
    local parts = o.craftSkill and IST.SkillText(c) or ""
    local byWidth = branch(rightMemo, parts)
    local text = byWidth[width]
    if not text then
        text = parts .. IST.Blank(width, 1)
        byWidth[width] = text
    end
    return text
end

-- Each row (R5-DW-09, R5-DW-10): the glyph and the recipe's name on the left; on the right the skill
-- levels, then the profession in its own column, every row (mixed professions or not).
local function craftingLines(_, r, o, out)
    local hidden = r.craftHidden or 0
    if #r.crafting == 0 and hidden == 0 then return end
    heading(out, L["Crafting"], "crafting", o)
    local shown, rest = capped(r.crafting, o.rows)
    local width = columnWidth(r.crafting, shown, o.craftChar)
    for i = 1, shown do
        local c = r.crafting[i]
        add(out, bullet() .. IST.CraftMark(c) .. " " .. (c.name or L["Recipe %d"]:format(c.spell)),
            c.known and "plain" or "muted", craftRight(c, o, width), "plain")
        local line = out[#out]
        line.col, line.colWidth = professionText(c.skillLine), width
    end
    more(out, rest)
    if hidden > 0 then add(out, bullet() .. L["+%d in professions you don't know"]:format(hidden), "muted") end
end

local function skinnedLines(_, r, o, out)
    if #r.skinned == 0 then return end
    heading(out, L["Skinned from"], "skinned", o)
    local shown, rest = capped(r.skinned, o.rows)
    for i = 1, shown do
        local s = r.skinned[i]
        add(out, bullet() .. s.name .. levelRange(s), "plain", IS.Percent(s.chance) or UNKNOWN_RATE,
            s.chance and "plain" or "muted")
    end
    more(out, rest)
end

-- The line helpers the creature block (modules/NPCSearchTip.lua, ItemSearch#10) writes with, so both
-- blocks share one bullet, heading, cap and "and N more" (and their memos, emptied on a skin switch).
IST.Parts = { rgb = rgb, colored = colored, bullet = bullet, indent = INDENT, add = add, heading = heading, gap = gap, above = above,
    more = more, hint = hint, capped = capped, verdictLook = VERDICT_LOOK, unknownRate = UNKNOWN_RATE }

local SECTION = { drops = dropsLines, gathered = gatheredLines, vendors = vendorLines, quests = questLines, crafting = craftingLines,
    skinned = skinnedLines }

-- The block's head: the separator's spacer (the "Separator line" setting), the label line with the
-- badge after the label (the "Show the Keep / Hold / Auction / Vendor / Toss badge" setting; the line's `badge`,
-- IST.Badge's parts, which IST.Paint draws), and the badge's reasons (the "Explain the badge"
-- setting). While test mode is on (`o.test`), a line straight under the label says the sources are
-- made up: test mode's canned reader answers every hovered item, so the block is placeholder data on
-- a display that is not the window, and carries its own text marker (preview-mode, v2.86.0).
local function head(o, verdict)
    local out = {}
    if o.header then out[1] = { text = " ", rule = true } end
    verdict = o.badge and verdict or nil
    add(out, L["Search Master"], "mutedGold")
    out[#out].label = true
    if verdict then out[#out].badge = IST.Badge(verdict) end
    if o.test then add(out, L["Test data: these sources are made up"], "warn") end
    if verdict and o.reasons then addReasons(out, verdict) end
    return out
end

--- The block's lines for `facts` under the options `o` (IST.Options' shape), the bound key's text
--- (nil: unbound), the ranking's context `me` (NS.ItemSearch.Me's shape; nil ranks with no
--- context) and the item's verdict (NS.ItemSearch.Verdict's answer; nil or `o.badge` off: no badge,
--- no reasons). `{}` when no switched-on section has a row: no block at all.
--- @param facts table NS.ItemSearch.Get's answer
--- @param o table
--- @param keyText string|nil
--- @param me table|nil
--- @param verdict table|nil
--- @return table lines `{ { text, tone, right, rightTone, rule, badge, label, heading } ... }` (`rule`: the
--- separator's spacer; `badge`: the label line's badge, IST.Badge's parts; `label`: the label line and
--- `heading` a section's heading, which IST.Paint draws at their sizes, NS.ItemSearchTipFonts)
function IST.Lines(facts, o, keyText, me, verdict)
    local ranked = IS.Ranked(facts, me or {}, o.mine)
    local body = {}
    for _, key in ipairs(o.order) do
        if o.sections[key] and SECTION[key] then SECTION[key](facts, ranked, o, body, me) end
    end
    if #body == 0 then return body end
    local out = head(o, verdict)
    for _, line in ipairs(body) do out[#out + 1] = line end
    if o.hint and keyText then hint(out, keyText) end
    return out
end

-- ── the options ─────────────────────────────────────────────────────────────────────────────

local function setting(key, default)
    local v = NS.GetSetting("tooltip." .. key)
    if v == nil then return default end
    return v
end

-- The last stored order (a copy) and sections (the values read) with their answers: Options runs
-- on every hover, so an unchanged setting answers the same table again rather than a new one.
local lastOrder = { stored = nil, out = nil }
local lastSections = { seen = {}, out = nil }

local function sameOrder(stored)
    local copy = lastOrder.stored
    if not copy or #copy ~= #stored then return false end
    for i = 1, #stored do
        if copy[i] ~= stored[i] then return false end
    end
    return true
end

-- The order as stored, known keys once each, then any missing key in the default order.
local function orderOf(stored)
    if type(stored) ~= "table" then return IST.ORDER end
    if sameOrder(stored) then return lastOrder.out end
    local out, seen = {}, {}
    for _, key in ipairs(stored) do
        if SECTION[key] and not seen[key] then seen[key] = true; out[#out + 1] = key end
    end
    for _, key in ipairs(IST.ORDER) do
        if not seen[key] then out[#out + 1] = key end
    end
    local copy = {}
    for i, key in ipairs(stored) do copy[i] = key end
    lastOrder.stored, lastOrder.out = copy, out
    return out
end

local function sameSections(stored)
    if not lastSections.out then return false end
    for key in pairs(IST.SECTIONS) do
        if lastSections.seen[key] ~= stored[key] then return false end
    end
    return true
end

local function sectionsOf(stored)
    if type(stored) ~= "table" then return IST.SECTIONS end
    if sameSections(stored) then return lastSections.out end
    local out, seen = {}, {}
    for key, on in pairs(IST.SECTIONS) do
        seen[key] = stored[key]
        if stored[key] == nil then out[key] = on else out[key] = stored[key] == true end
    end
    lastSections.seen, lastSections.out = seen, out
    return out
end

-- The one table IST.Options answers, refilled per call.
local opts = {}

--- The tooltip block's settings, read now (spec §4.7; every key under tooltip):
--- `{ enabled, shiftOnly, header, hint, comparison, hideCompleted, craftSkill, badge, reasons, rows,
--- mine, hideOtherFaction, craftChar, sections, order, icons, iconColors, test }` (`mine`: myProfessionsOnly, feedback spec
--- §4; `hideOtherFaction`: hideOtherFaction, R4-DW-08; `craftSkill`: round 3 §4.2;
--- `badge` and `reasons`: round 3 §4.5; `craftChar`: IST.CraftChar at the body text size, read now,
--- R5-REV; `test`:
--- test mode is on, so the block carries its test-data line).
--- ONE TABLE, REFILLED (review F-003): every call answers the same module-level table, filled in
--- place, so a hover allocates nothing for it. A caller reads it within the call and never keeps it
--- across another call.
--- @return table
function IST.Options()
    local o = opts
    o.enabled, o.shiftOnly = setting("enabled", true) == true, setting("shiftOnly", false) == true
    o.header, o.hint = setting("header", true) == true, setting("hint", true) == true
    o.comparison, o.hideCompleted = setting("comparison", false) == true, setting("hideCompleted", true) == true
    o.craftSkill, o.badge = setting("craftSkill", true) == true, setting("badge", true) == true
    o.reasons, o.rows = setting("reasons", true) == true, IS.ClampRows(setting("rows", IS.TIP_ROWS))
    o.mine, o.hideOtherFaction = IS.MyProfessionsOnly(), IS.HideOtherFaction()
    o.craftChar = IST.CraftChar(F.Sizes().body)
    o.sections, o.order = sectionsOf(setting("sections")), orderOf(setting("order"))
    -- The headings' icon picks (IS-7): the stored tables themselves, so the lines cache sees a write.
    o.icons, o.iconColors = setting("icons"), setting("iconColors")
    o.test = NS.IsTestMode ~= nil and NS.IsTestMode() == true
    return o
end

-- ── the block's kept content (LibKa0s-TooltipBlock-1.0, TB-IS) ─────────────────────────────
-- The separator, the line fonts, the hung badge and crafting columns, the never-twice mark, the
-- clear hooks and the re-entry guard are the library block's (IST.Block): each is made once per
-- tooltip, claimed again by every refill, and taken down only by the next frame's sweep when no
-- refill claimed it (R4-DW-06). What stays here is the content: which lines, in which tones, which
-- role each line's font takes, and the badge and columns themselves (regions of Search Master's own).

-- The separator's look, one constant table (the block sets a part again only when it moved):
-- WHITE8X8 tinted `is.tipRule`, C.ITEM_SEARCH.RULE_INSET in from each edge.
local RULE = { token = "is.tipRule", inset = C.ITEM_SEARCH.RULE_INSET, texture = IST.RULE_TEXTURE }
-- The badge's frame and each crafting column hang by their right edge from the line's right text.
local ON_RIGHT = { side = "right", point = "RIGHT" }

-- ── the verdict badge's frames (round 4 R4-DW-07; one rounded pill since R5-DW-02) ──────────
-- The pill's look and regions are NS.ItemSearchTipBadge's (modules/ItemSearchTipBadge.lua), one
-- builder for the tooltip and the window's verdict panel; IST.MakeBadge and its kin hand them on, so
-- a caller of the tooltip's names reads the same regions. On a tooltip the pill's regions live on one
-- frame of the tooltip's own (`st.frame`), so the block hangs and sweeps the pill as one region.

--- The pill's fill art (NS.ItemSearchTipBadge.Art): LibKa0s' `Ka0s Glass`, else the white square.
--- @return string
function IST.BadgeArt() return TB.Art() end

local function showBadge(st, on) TB.Show(st, on) end

--- The verdict badge's regions on `parent` (NS.ItemSearchTipBadge.Make): `{ icon, text, piece,
--- regions }`, hidden; nil for a parent that makes no texture or font string.
--- @param parent table
--- @return table|nil
function IST.MakeBadge(parent) return TB.Make(parent) end

--- Hang a badge by its left edge (NS.ItemSearchTipBadge.Place).
--- @param st table
--- @param rel table
--- @param relPoint string
--- @param x number
--- @param y number|nil
function IST.PlaceBadge(st, rel, relPoint, x, y) TB.Place(st, rel, relPoint, x, y) end

--- Hang a badge by its right edge (NS.ItemSearchTipBadge.PlaceRight; R5-DW-12).
--- @param st table
--- @param rel table
--- @param relPoint string
--- @param x number
--- @param y number|nil
function IST.PlaceBadgeRight(st, rel, relPoint, x, y) TB.PlaceRight(st, rel, relPoint, x, y) end

--- Show or hide a badge's regions (IST.MakeBadge's).
--- @param st table
--- @param on boolean
function IST.ShowBadge(st, on)
    showBadge(st, on)
end

-- The tooltip's badge, made on its first badge: a frame of the tooltip's own, one unit square, with
-- the pill's regions on it, the text's right edge PAD inside the frame's right (IST.PlaceBadgeRight),
-- so the frame hangs where the text's right edge hung before.
local function badgeOf(tip)
    local st = badges[tip]
    if st then return st end
    if type(CreateFrame) ~= "function" then return nil end
    local frame = CreateFrame("Frame", nil, tip)
    if type(frame) ~= "table" then return nil end
    frame:SetSize(1, 1)
    st = IST.MakeBadge(frame)
    if not st then return nil end
    st.frame = frame
    IST.PlaceBadgeRight(st, frame, "RIGHT", 0, 0)
    frame:Hide()
    badges[tip] = st
    return st
end

local fillBadge = TB.Fill

--- Draw `badge` (IST.Badge's parts) on `st` (IST.MakeBadge's regions; NS.ItemSearchTipBadge.Fill):
--- its fill, its ink, its size and flags. Sets nothing when `st` already shows those parts. Answers
--- the room the tooltip reserves for it (C.ITEM_SEARCH.BADGE.GAP included).
--- @param st table
--- @param badge table
--- @return number
function IST.FillBadge(st, badge)
    return fillBadge(st, badge)
end

-- The block hangs the badge's frame on its label line `n`: the frame's right edge on the right edge of
-- the line's right text (the room reserved for it, which the tooltip lays out flush with its right
-- side: R5-DW-12), anchored again only when the line moved, and shown.
local function claimBadge(tip, st, n)
    showBadge(st, true)
    if not (n and block:Hang(tip, n, st.frame, ON_RIGHT)) then st.frame:Hide() end
end

--- The tooltip's badge `{ icon, text, piece, regions, frame }`, or nil before its first badge (for the
--- tests and diagnostics).
--- @param tip table
--- @return table|nil
function IST.BadgeOf(tip)
    return badges[tip]
end

-- ── the crafting rows' profession column (R5-DW-10) ────────────────────────────────────────
-- One font string of the tooltip's own per crafting row, in the tooltip's own font, right-justified
-- and as wide as the column, hung by the block from the right end of the row's right text (the
-- blank room craftRight reserved), so the professions line up on the right and the skill levels end
-- where the column starts. Anchored, never measured; kept and swept like the badge.

local function columnsOf(tip)
    local list = columns[tip]
    if list then return list end
    if type(tip.CreateFontString) ~= "function" then return nil end
    list = {}
    columns[tip] = list
    return list
end

-- The k-th column font string, made on first use.
local function columnString(tip, list, k)
    local fs = list[k]
    if fs then return fs end
    fs = tip:CreateFontString(nil, "OVERLAY", "GameTooltipText")
    if type(fs) ~= "table" then return nil end
    fs:SetJustifyH("RIGHT")
    if type(fs.SetWordWrap) == "function" then fs:SetWordWrap(false) end
    list[k] = fs
    return fs
end

-- Claim the k-th column for line `n` at the body text's `size`: hung (again only when the line
-- moved), sized and filled again only when that moved, so a warm hover sets nothing.
local function claimColumn(tip, list, k, n, line, size)
    local fs = columnString(tip, list, k)
    if not fs then return end
    if not (n and block:Hang(tip, n, fs, ON_RIGHT)) then fs:Hide(); return end
    local w = line.colWidth - C.ITEM_SEARCH.CRAFT_COL.GAP
    if fs._width ~= w then fs:SetWidth(w); fs._width = w end
    if fs._text ~= line.col then fs:SetText(line.col); fs._text = line.col end
    if fs._size ~= size then F.SizeOwn(fs, size); fs._size = size end
end

-- After a paint that claimed `k` columns: the rest come down now, rather than at the next frame's
-- sweep. The client clears a tooltip before it fills it again and onTooltip's mark gate refuses the
-- item already marked, so a paint follows a clear, which unclaimed every hung region: the columns
-- hidden here are ones the library's record already counts out (block:Hung stays exact; the badge's
-- hide in IST.Paint likewise).
local function settleColumns(tip, k)
    local list = columns[tip]
    if not list then return end
    for i = k + 1, #list do list[i]:Hide() end
end

-- ── painting and the hook ───────────────────────────────────────────────────────────────────

-- One row, refilled per line (a hover allocates nothing for it), and the one-row list the block's
-- AppendRows reads.
local row, oneRow = {}, {}
oneRow[1] = row

-- Write one line through the block (AppendRows: AddDoubleLine with a right side, else AddLine, each
-- in its tone); `text` and `right` in place of the line's own when given (the label's right side: the
-- badge's room). Answers the line's index, or nil when the tooltip's line count is not a plain number.
local function addTo(tip, line, text, right)
    row.left, row.right = text or line.text, right or line.right
    row.lr, row.lg, row.lb = sideRGB(line.role, line.tone)
    if row.right then
        row.rr, row.rg, row.rb = sideRGB(line.role, line.rightTone, "right")
    else
        row.rr, row.rg, row.rb = nil, nil, nil
    end
    local n = block:AppendRows(tip, oneRow, nil, 1)
    return type(n) == "number" and n or nil
end

-- Per tooltip, the line font strings the block's last paint on it sized and their roles, with the
-- item it marked the tooltip with: `{ key, n, fs = {}, role = {} }`, refilled by each paint (a hover
-- allocates nothing for it once the tooltip has one). A size row's write and a skin switch draw those
-- strings again at their role's new size (IST.RepaintFonts), which repaints the role's one font
-- object, so every line on screen in that role follows at once (review F-002). The record is per
-- tooltip, never one shared "last drawn": a string is only ever handed back to LineFont with the
-- tooltip it was drawn on, and only while that tooltip still carries the mark (no clear since), so
-- the repaint never reaches a line the client has since given to someone else's tooltip, and every
-- tooltip still showing its block follows, not only the last one painted (TB-IS review, 2026-12-01).
local drewOn = setmetatable({}, { __mode = "k" })

-- `tip`'s record, emptied for a paint marked `key`.
local function drawRecord(tip, key)
    local rec = drewOn[tip]
    if not rec then
        rec = { n = 0, fs = {}, role = {} }
        drewOn[tip] = rec
    end
    rec.key, rec.n = key, 0
    return rec
end

-- Line `n`'s font string `fs` drawn in `role` at `size` (the block's LineFont), recorded on the paint's
-- record `rec` for IST.RepaintFonts. Recorded whether drawn or not: a string at its own size now is
-- left in its own font, and a later size write draws it in the role's.
local function lineFont(tip, fs, role, size, rec)
    block:LineFont(tip, fs, role, size)
    if rec and fs then
        local k = rec.n + 1
        rec.n, rec.fs[k], rec.role[k] = k, fs, role
    end
end

-- The line `n` just written on `tip` at its role's size (NS.ItemSearchTipFonts): the label's, a
-- heading's or the body's; its right font string too when it has a right side (the badge's room on
-- the label line). The separator's spacer keeps its font.
local function sizeLine(tip, line, p, n)
    local role = F.Role(line)
    if not (role and n) then return end
    local size = p.sizes[role]
    lineFont(tip, TipBlock.LeftLine(tip, n), role, size, p.rec)
    if line.right or line.badge then lineFont(tip, TipBlock.RightLine(tip, n), role, size, p.rec) end
end

--- Draw the block's lines again at their role's size setting now, on every tooltip that still shows the
--- item its last paint was for (block:Marked: no clear since): each role's font object is repainted,
--- so every line on screen in that role follows at once, and a line drawn at its own size takes the
--- role's font when the size moves off it. A tooltip cleared since keeps the client's fonts. The size
--- rows' writes (settings/ItemSearchRows.lua) and IST.ForgetLooks call it.
function IST.RepaintFonts()
    if not block then return end
    local s = F.Sizes()
    for tip, rec in pairs(drewOn) do
        if block:Marked(tip, rec.key) then
            for k = 1, rec.n do block:LineFont(tip, rec.fs[k], rec.role[k], s[rec.role[k]]) end
        end
    end
end

-- A rule line's separator, claimed (the pass keeps the first it got).
local function claimRule(tip, p, n)
    p.rule = block:Separator(tip, n, RULE) or p.rule
end

-- A crafting line's column, claimed when the tooltip has its columns.
local function claimCol(tip, line, p, n)
    p.ct = p.ct or columnsOf(tip)
    if not p.ct then return end
    p.k = p.k + 1
    claimColumn(tip, p.ct, p.k, n, line, p.sizes.body)
end

-- One line onto `tip`: its text (a badge line with its pill's room reserved), drawn at its role's
-- size, and the separator, the badge, an item icon (IR-IS-T3) or a crafting column claimed for it.
-- `p` carries the pass's state: the badge `bt`, whether a rule was claimed `rule`, the columns `ct`,
-- the columns claimed so far `k`, the item icons claimed `ik`, the item `key`, the sizes
-- (NS.ItemSearchTipFonts.Sizes) and the tooltip's font record `rec` (IST.RepaintFonts'; its key nil
-- for a paint with no item).
local function paintLine(tip, line, p)
    p.bt = line.badge and badgeOf(tip) or p.bt
    local n, roomSize
    if line.badge and p.bt then
        n = addTo(tip, line, nil, IST.Blank(fillBadge(p.bt, line.badge), line.badge.height))
        claimBadge(tip, p.bt, n)
    elseif line.icon or line.underIcon then
        -- a creature row's item icon (IR-IS-T3): the text after its room, the icon hung on the line; its
        -- sub-line (underIcon) takes the same room and no icon, so it starts under the name (FU-IS-GAP)
        local ISTI = NS.ItemSearchTipIcons
        roomSize = ISTI.Size(p.sizes.body)
        n = addTo(tip, line, ISTI.Spaced(line, roomSize, ISTI.Asked(tip, roomSize)))
        if line.icon then
            p.ik = p.ik + 1
            ISTI.Claim(tip, block, p.ik, n, line.icon, roomSize)
        end
    elseif line.underMark then
        -- an In your log objective sub-line: it starts under its quest title's first letter (ItemSearch#17)
        n = addTo(tip, line, NS.ItemSearchTipIcons.LeadSpaced(line, NS.ItemSearchTipIcons.LeadAsked(tip, line.underMark)))
    else
        n = addTo(tip, line)
    end
    sizeLine(tip, line, p, n)
    -- the room measured in the font the line now has, the line written again if it asks otherwise (FU-IS-GAP2)
    if roomSize and n then NS.ItemSearchTipIcons.Fit(tip, line, roomSize, TipBlock.LeftLine(tip, n)) end
    if line.underMark and n then NS.ItemSearchTipIcons.FitLead(tip, line, TipBlock.LeftLine(tip, n)) end
    if line.rule then claimRule(tip, p, n) end
    if line.col then claimCol(tip, line, p, n) end
end

-- The pass's state, one table refilled per paint (a hover allocates nothing for it).
local pass = {}
-- The tooltips a block (an item's or a creature's) was painted on, for the item hover's timing line.
local blockedTips = setmetatable({}, { __mode = "k" })

--- Write `lines` onto `tip`, each in its tone, the separator claimed for its spacer line (anchored,
--- so the client places it). `filling`: the client is filling the tooltip now (the post call), and
--- shows it itself once every post call has run (TooltipDataHandler); otherwise a shown tooltip is
--- shown again, so it lays itself out around the new lines. The post call never shows it mid-fill:
--- that resized the tooltip before later post calls added their lines (R4-DW-06). `key`: the item
--- the block marked the tooltip with (the post call's).
--- @param tip table
--- @param lines table IST.Lines' answer
--- @param filling boolean|nil
--- @param key number|nil
function IST.Paint(tip, lines, filling, key)
    if not block then return end
    local p = pass
    p.bt, p.rule, p.ct, p.k, p.ik, p.key, p.sizes = nil, false, nil, 0, 0, key, F.Sizes()
    p.rec = drawRecord(tip, key)
    blockedTips[tip] = true
    for _, line in ipairs(lines) do paintLine(tip, line, p) end
    settleColumns(tip, p.k)
    NS.ItemSearchTipIcons.Settle(tip, p.ik)
    if not p.rule then block:Separator(tip, nil) end
    if not p.bt and badges[tip] then badges[tip].frame:Hide() end
    if not filling and type(tip.IsShown) == "function" and tip:IsShown() and type(tip.Show) == "function" then
        tip:Show()
    end
end

--- Whether a block may be written now: WoW Forever, the addon up, the tooltip switch on, and
--- ForeverDB loaded (the owner: nothing before that, spec §1). Never loads anything.
--- @return boolean
function IST.Active()
    if not IS.Enabled() or (NS.IsStoodDown and NS.IsStoodDown()) then return false end
    if NS.GetSetting("tooltip.enabled") ~= true then return false end
    return IS.State() == "loaded"
end

-- The tooltip's first ask for ForeverDB (clients-§11): an item hover the block would draw on, with
-- the addon up, the switch on and the load not answered yet. IS.Ask asks the scheduler, which loads
-- on a later frame, so this post call never waits on it; the block shows from the next hover on. Once the load
-- has answered (or ForeverDB is missing), the first test returns.
local function askOnHover(tip, data)
    if IS.PeekState() ~= "loading" or NS.GetSetting("tooltip.enabled") ~= true then return false end
    if (NS.IsStoodDown and NS.IsStoodDown()) or not TipBlock.Writable(tip) then return false end
    if not TipBlock.ItemID(data) then return false end
    local o = IST.Options()
    if not o.comparison and TipBlock.IsComparison(tip) then return false end
    if o.shiftOnly and not Compat.ShiftDown() then return false end
    IS.Ask(true)
    return false
end

-- THE ITEM HOVER'S TIMING LINE (FU-IS-STUT2), with debug logging on (one nil test a hover when off):
-- "[TIMING] item hover <id>: <ms> ms (facts, verdict, lines, paint) heap <+MB> recipes ready before the
-- hover yes|no, gear snapshot taken here yes|no, lines=<n>, first block on this tooltip yes|no", and
-- after the session's first item block the next frames' lengths (NS.Timing.TraceFrames).
local firstItemBlock = true

local function yes(b) return b and "yes" or "no" end

-- Whether the options leave this tooltip alone: a comparison tooltip with comparison off, or no Shift
-- held with Shift only on.
local function optionsSkip(tip, o)
    if not o.comparison and TipBlock.IsComparison(tip) then return true end
    return o.shiftOnly and not Compat.ShiftDown()
end

local function onTooltip(tip, data)
    if not IST.Active() then return askOnHover(tip, data) end
    if not TipBlock.Writable(tip) then return false end
    local itemID = TipBlock.ItemID(data)
    if not itemID or block:Marked(tip, itemID) then return false end
    local o = IST.Options()
    if optionsSkip(tip, o) then return false end
    local t = NS.Timing.Start(("item hover %d"):format(itemID))
    local ready, reads = t and NS.Recipes.IndexReady(), NS.VerdictGearReads
    local facts = IS.Get(itemID)
    NS.Timing.Mark(t, "facts")
    if not facts then NS.Timing.Done(t, "(no facts)"); return false end
    local me = IS.Me(facts.ranks, tipMe)
    -- the badge judges the hovered variant (its item level, suffix), not the base item (IS-39)
    local verdict = o.badge and NS.ItemSearchVerdict.For(itemID, facts, me, Compat.PlainLink(data)) or nil
    NS.Timing.Mark(t, "verdict")
    local lines = NS.ItemSearchTipCache.Lines(tip, itemID, facts, o, me, verdict)
    NS.Timing.Mark(t, "lines")
    if #lines == 0 then NS.Timing.Done(t, "(no rows: no block)"); return false end
    block:Mark(tip, itemID)
    local firstOnTip = not blockedTips[tip]
    IST.Paint(tip, lines, true, itemID)
    if t then
        NS.Timing.Mark(t, "paint")
        NS.Timing.Done(t, ("recipes ready before the hover %s, gear snapshot taken here %s, lines=%d,"
            .. " first block on this tooltip %s"):format(yes(ready), yes(NS.VerdictGearReads ~= reads), #lines,
            yes(firstOnTip)))
        if firstItemBlock then NS.Timing.TraceFrames("first item block") end
    end
    firstItemBlock = false
    return true
end

-- NEVER RE-ENTERED (R5-DW-00). The verdict reads Pawn (NS.Compat.PawnItemValue), and Pawn's
-- PawnGetItemData fills its own hidden PawnPrivateTooltip1 with SetHyperlink. That fill runs every Item
-- post call, this one included, on that tooltip, which asked Pawn again: a C stack overflow. The
-- block's Guard refuses a post call that arrives while one is running (another addon's scan inside
-- ours), releases itself before an error is raised again, and brackets the call into the
-- `tooltipBlock` perf bucket. The observed parent (NS.PerfParent, performance-§3) is set around it and
-- put back on the exit and on an error, so the verdict's notes inside name the hover; the bracket's
-- own note names the parent that was open on entry (tipParent, the block's perf facade above).

--- The item tooltip post call (see the header). Answers whether it wrote a block, for the tests.
--- A call made while another runs (a scan tooltip filled from inside it) answers false.
--- @param tip table
--- @param data table|nil the post call's tooltip data
--- @return boolean
function IST.OnTooltip(tip, data)
    if not block then return false end
    local prev, prevTip = PerfParent.key, tipParent
    tipParent = prev or false
    if Perf.on then PerfParent.key = "tooltipBlock" end
    local ok, wrote = pcall(block.Guard, block, onTooltip, tip, data)
    PerfParent.key, tipParent = prev, prevTip
    if not ok then error(wrote, 0) end
    return wrote
end

local function postCall(tip, data) IST.OnTooltip(tip, data) end
local installed = false

--- Register the post call (core/SearchMaster.lua's OnEnable): the library's one Item trampoline per
--- session calls it while the addon stands up; a stand-down unhooks it and a stand-up hooks it again.
--- Answers whether the hook is in (false without the library or without the client's post calls).
--- @return boolean
function IST.Install()
    if installed or not TipBlock then return installed end
    installed = TipBlock.HookType("Item", postCall)
    if installed and NS.IsStoodDown and NS.IsStoodDown() then TipBlock.UnhookType("Item", postCall) end
    return installed
end

-- The stand-down (slash-commands-§7): the hook comes out and everything the block holds comes down now
-- (every rule, badge and column hidden, every line font put back, every mark dropped).
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
    if not TipBlock then return end
    TipBlock.UnhookType("Item", postCall)
    block:ReleaseAll()
end
NS.STAND_UP[#NS.STAND_UP + 1] = function()
    if installed then TipBlock.HookType("Item", postCall) end
end
