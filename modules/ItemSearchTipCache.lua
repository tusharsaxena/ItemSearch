local _, NS = ...
-- modules/ItemSearchTipCache.lua — the item tooltip block's lines cache (ItemSearch#4; review F-003).
--
-- WHY. The client refills a held item's tooltip again and again (clear, sometimes a hide, refill),
-- and the clear takes off the block's never-twice mark (modules/ItemSearchTip.lua), so every refill
-- ran IS.Ranked and IST.Lines again for the same item. The rate is unmeasured in the client: the
-- header of modules/ItemSearchTip.lua says "about five times a second", and ItemSearch#5's in-game
-- smoke owes the `/sm perf` capture of the `tooltipBlock` bucket that would measure it. The cache
-- was built ahead of that capture (the owner, 2026-11-28: build it now).
--
-- WHAT IT KEEPS. One entry per tooltip (weak keys, so it is bounded by the tooltips there are): the
-- last lines IST.Lines built on it and everything they were built from. A hit skips IS.Ranked and
-- IST.Lines; the block is painted again all the same (IST.Paint), so the separator, the badge, the
-- label's size and the crafting columns are claimed again on every refill. The facts are still read
-- on every post call (NS.ItemSearch.Get, the verdict and IS.Me need them); only the lines are kept.
--
-- THE KEY, each part compared, never hashed (a hover allocates nothing once its tooltip has an entry):
--   * the item id and its static facts' table (NS.ItemSearch.Kept: a new table after IS.Invalidate,
--     which ForeverDB's state, ForeverDB_Full, a recipe learned, a vendor price and test mode all
--     call). Facts that are not kept (an item the client has not named yet) are never cached;
--   * the verdict memo's generation (NS.ItemSearchVerdict.Generation: every quest log, quest turned
--     in, skill, trade skill, level, recipe, collectible and auction house event, and IS.Invalidate)
--     and the verdict answer itself (the same table while it stands, so a gear snapshot that moved
--     or a retry that answered is a new one);
--   * NS.ItemSearch.SpotsGeneration (the quest givers' zones), the skin's looks
--     (IST.LooksGeneration), the key hint's text, the player's level, zone, faction and spots reader
--     (IS.Me's: the ranking reads them with no event of its own), and every option the lines read
--     (IST.Options; test mode's line among them).

NS.ItemSearchTipCache = NS.ItemSearchTipCache or {}
local ISC = NS.ItemSearchTipCache
local IST = NS.ItemSearchTip
local IS  = NS.ItemSearch
local C   = NS.Constants

local Compat = NS.Compat

local cache = setmetatable({}, { __mode = "k" })   -- tooltip -> its last block's lines and their key

-- The options the lines read (IST.Options' keys): `enabled`, `shiftOnly` and `comparison` only
-- decide whether a block is written at all.
local OPTIONS = { "header", "hint", "hideCompleted", "craftSkill", "badge", "reasons", "rows", "mine",
    "hideOtherFaction", "craftChar", "sections", "order", "icons", "iconColors", "test" }

local function sameOptions(seen, o)
    for i = 1, #OPTIONS do
        local k = OPTIONS[i]
        if seen[k] ~= o[k] then return false end
    end
    return true
end

local function samePlayer(e, me)
    return e.level == me.level and e.map == me.mapID and e.faction == me.faction and e.reader == me.spots
end

local function sameState(e, static, verdict, keyText)
    return e.static == static and e.verdict == verdict and e.keyText == keyText
        and e.gen == NS.ItemSearchVerdict.Generation() and e.spots == IS.SpotsGeneration()
        and e.looks == IST.LooksGeneration()
end

-- The entry's key refilled in place for these inputs.
local function keyEntry(e, itemID, static, o, keyText, me, verdict)
    e.item, e.static, e.verdict, e.keyText = itemID, static, verdict, keyText
    e.gen, e.spots, e.looks = NS.ItemSearchVerdict.Generation(), IS.SpotsGeneration(), IST.LooksGeneration()
    e.level, e.map, e.faction, e.reader = me.level, me.mapID, me.faction, me.spots
    for i = 1, #OPTIONS do
        local k = OPTIONS[i]
        e.o[k] = o[k]
    end
end

--- The block's lines for this post call on `tip`: the tooltip's kept ones when nothing they read
--- moved, else built now (IST.Lines) and kept, when the item's static facts are (see the header).
--- @param tip table
--- @param itemID number
--- @param facts table NS.ItemSearch.Get's answer
--- @param o table IST.Options' answer
--- @param me table NS.ItemSearch.Me's answer
--- @param verdict table|nil NS.ItemSearchVerdict.For's answer (nil: no badge)
--- @return table lines IST.Lines' answer
function ISC.Lines(tip, itemID, facts, o, me, verdict)
    local keyText = o.hint and Compat.BindingKeyText(C.ITEM_SEARCH.BINDING) or nil
    local static = IS.Kept(itemID)
    local e = cache[tip]
    if e and static and e.item == itemID and sameState(e, static, verdict, keyText) and samePlayer(e, me)
        and sameOptions(e.o, o) then
        return e.lines
    end
    local lines = IST.Lines(facts, o, keyText, me, verdict)
    if not static then cache[tip] = nil; return lines end
    e = e or { o = {} }
    keyEntry(e, itemID, static, o, keyText, me, verdict)
    e.lines = lines
    cache[tip] = e
    return lines
end

--- The lines kept for `tip` (its last block's), or nil (for the tests and diagnostics).
--- @param tip table
--- @return table|nil
function ISC.Of(tip)
    local e = cache[tip]
    return e and e.lines or nil
end
