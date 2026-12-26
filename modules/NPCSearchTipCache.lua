local _, NS = ...
-- modules/NPCSearchTipCache.lua — the creature tooltip block's lines cache (ItemSearch#10, NS-IS-02),
-- the twin of the item block's (modules/ItemSearchTipCache.lua).
--
-- WHY. The client refills a held unit's tooltip again and again, and each clear takes off the block's
-- never-twice mark, so every refill would run NS.NPCSearch.Live (the player's quests, drops, badges,
-- vendor and trainer reads) and NT.Lines again for the same creature. A hit skips both; the block is
-- painted again all the same (IST.Paint), so the separator and the line fonts are claimed again.
--
-- WHAT IT KEEPS. Per tooltip (weak keys), the lines of its last C.ITEM_SEARCH.TIP_LINES_KEEP creatures
-- (ItemSearch#14: a hover back and forth between creatures builds nothing) and what each was built
-- from. The key, each part compared, never hashed:
--   * the creature id and its kept static facts' table (NS.NPCSearch.Kept: a new table after
--     IS.Invalidate: ForeverDB's state, ForeverDB_Full, test mode, a recipe learned; and after the
--     auction scan stamp moves, IR-IS-T4: the drops' worth is priced at Auctionator's). Facts that are
--     not kept are never cached;
--   * Still need's arrivals' generation (NS.NPCSearch.NeedGeneration, ItemSearch#16, IS16-3: an uncached
--     candidate the client was asked for came in);
--   * the verdict memo's generation (NS.ItemSearchVerdict.Generation: every quest log, quest turned
--     in, skill, trade skill, level, recipe, spell learned and collectible event moves it, and those are what the live
--     half reads: the quest states, the ranks, the known spells, the collection), the skin's looks
--     (IST.LooksGeneration), the key hint's text and the player's level;
--   * every option the lines read: the item block's (header, hint, hideCompleted, badge, rows, icons,
--     iconColors, test) and the creature block's (order, hideGray, otherFaction, groupRepeat, worldDrops,
--     the sections' order, FU-IS-SECTLIST: NT.Options answers the same table while it is unchanged, and
--     each section's switch; hideCommon and the questHide and questShow sets, ItemSearch#15: each the
--     same set while its stored list is unchanged; stillNeedWorld, ItemSearch#16).

NS.NPCSearchTipCache = NS.NPCSearchTipCache or {}
local NTC = NS.NPCSearchTipCache
local NPC = NS.NPCSearch
local C   = NS.Constants

local Compat = NS.Compat

local cache = setmetatable({}, { __mode = "k" })   -- tooltip -> { last, by = { [npcID] = entry }, order }

local OPTIONS = { "header", "hint", "hideCompleted", "badge", "rows", "icons", "iconColors", "test" }
local CREATURE = { "order", "hideGray", "otherFaction", "groupRepeat", "worldDrops", "sectionOrder", "hideCommon",
    "questHide", "questShow", "stillNeedWorld" }

local function same(seen, t, keys)
    for i = 1, #keys do
        local k = keys[i]
        if seen[k] ~= t[k] then return false end
    end
    return true
end

local function sameSections(seen, sections)
    for key in pairs(NS.NPCSearchTip.SECTIONS) do
        if seen[key] ~= sections[key] then return false end
    end
    return true
end

local function copyInto(into, t, keys)
    for i = 1, #keys do into[keys[i]] = t[keys[i]] end
end

-- The live context's options (NS.NPCSearch.Me's `opts`), one table refilled per build.
local meOpts = {}

local function build(npcID, static, o, co, keyText)
    meOpts.order, meOpts.rows, meOpts.otherFaction = co.order, o.rows, co.otherFaction
    meOpts.groupRepeat, meOpts.hideGray, meOpts.badge = co.groupRepeat, co.hideGray, o.badge
    -- the section off asks none of Still need's collect reads (IS13-R2); the key holds the sections
    meOpts.worldDrops, meOpts.stillNeed = co.worldDrops, co.sections.stillNeed ~= false
    meOpts.hideCommon, meOpts.questHide, meOpts.questShow = co.hideCommon, co.questHide, co.questShow
    meOpts.stillNeedWorld = co.stillNeedWorld
    local me = NPC.Me(meOpts)
    local facts = NPC.Live(static, me)
    facts.id = npcID
    return NS.NPCSearchTip.Lines(facts, o, co, keyText, me)
end

-- Whether kept entry `e` was built from what this call reads (the facts, generations, key text, level,
-- options and sections).
local function stillGood(e, static, gen, need, looks, keyText, level, o, co)
    if e.static ~= static or e.gen ~= gen or e.need ~= need or e.looks ~= looks then return false end
    if e.keyText ~= keyText or e.level ~= level then return false end
    return same(e.o, o, OPTIONS) and same(e.co, co, CREATURE) and sameSections(e.sections, co.sections)
end

-- A new kept entry for `npcID` on the tooltip's record `per`; the oldest creature's lines go past the keep.
local function newEntry(per, npcID)
    local e = { o = {}, co = {}, sections = {} }
    per.by[npcID] = e
    per.order[#per.order + 1] = npcID
    while #per.order > C.ITEM_SEARCH.TIP_LINES_KEEP do per.by[table.remove(per.order, 1)] = nil end
    return e
end

--- The creature block's lines for this post call on `tip`: the tooltip's kept ones when nothing they
--- read moved, else built now (NS.NPCSearch.Live, NT.Lines) and kept, when the static facts are.
--- @param tip table
--- @param npcID number
--- @param static table NS.NPCSearch.Static's answer
--- @param o table IST.Options' answer
--- @param co table NT.Options' answer
--- @return table lines NT.Lines' answer
function NTC.Lines(tip, npcID, static, o, co)
    local keyText = o.hint and Compat.BindingKeyText(C.ITEM_SEARCH.BINDING) or nil
    local gen, looks = NS.ItemSearchVerdict.Generation(), NS.ItemSearchTip.LooksGeneration()
    local level, need = Compat.UnitLevel("player"), NPC.NeedGeneration()
    local per = cache[tip]
    if not per then per = { by = {}, order = {} }; cache[tip] = per end
    local e = per.by[npcID]
    if e and stillGood(e, static, gen, need, looks, keyText, level, o, co) then
        per.last = npcID
        return e.lines
    end
    local lines = build(npcID, static, o, co, keyText)
    if NPC.Kept(npcID) ~= static then per.by[npcID], per.last = nil, nil; return lines end
    e = e or newEntry(per, npcID)
    e.npc, e.static, e.gen, e.looks, e.keyText, e.level, e.need = npcID, static, gen, looks, keyText, level, need
    copyInto(e.o, o, OPTIONS)
    copyInto(e.co, co, CREATURE)
    for key in pairs(NS.NPCSearchTip.SECTIONS) do e.sections[key] = co.sections[key] end
    e.lines = lines
    per.last = npcID
    return lines
end

--- The lines kept for `tip` (its last creature block's), or nil (for the tests and diagnostics).
--- @param tip table
--- @return table|nil
function NTC.Of(tip)
    local per = cache[tip]
    local e = per and per.last and per.by[per.last]
    return e and e.lines or nil
end
