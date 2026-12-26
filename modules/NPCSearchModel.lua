local _, NS = ...
-- modules/NPCSearchModel.lua — NPC Search's pure creature model (ItemSearch#10; the run's spec,
-- Ka0sAddonsCommonTasks docs/2026-12-18-NPC_SEARCH/03_SPEC.md §4 and §5): everything Search Master
-- knows about one creature, for the creature tooltip block and the window's creature and quest views.
-- No client call and no setting read here: every input arrives in `ctx`, so a case drives it with
-- invented values. modules/NPCSearch.lua builds the contexts, caches the static half and gates it.
--
-- THE TWO HALVES, as the item model's (modules/ItemSearchModel.lua). NPC.StaticFacts(npcID, ctx) is what
-- cannot change in a session (ForeverDB is static data): the creature's row, its rank word, its
-- spawn count, services, rare row, money, drops (with each drop's class, sell price, worth per kill
-- and the quests it is an objective of), quests, vendor stock, trainer spells and skins.
-- NPC.Live(static, me) copies what it changes and adds the player now: each quest's status and
-- whether it is left out, the drops ranked with the in-log quest drops first, the verdict badges,
-- what you still need, the vendor's best three for you, the trainer's counts and the skinning skill.
--
-- THE STATIC CONTEXT:
--   fdb        "loaded" | "loading" | "missing" | "failed" | "off" (ForeverDB's state); the reader is
--              read only when "loaded" (a read never loads)
--   db         the LibKa0s-ForeverDB-1.0 reader (NS.ForeverDB, or test mode's canned one). Each
--              creature member is resolved with a type check, so a reader without them (test mode's,
--              an older payload) answers an empty creature rather than raising.
--   clientItem function(itemID) -> the client's cached item (NS.Compat.ItemInfoByID's shape) or nil:
--              its sell price comes first for the worth per kill, ForeverDB's `iprice` after. Live it
--              is NS.Compat.LoadedItemInfo: it never makes the client load a drop (FU-IS-FLOOD), so
--              an unloaded drop, and every drop where the client cannot say, prices from `iprice`
--   auctionRule  NS.ItemSearchAuction's rule ({ on, duration, cut, margin }, IAU.Rule's copy) the
--              drops are judged by, read only with `auctionFacts`
--   auctionFacts function(itemID, sell, info) -> the facts IAU.Via judges a drop on (sellPrice,
--              bindType, stackCount, auctionPrice), or nil (`info` the clientItem answer the sell price
--              read, handed on so the link is not read twice). Nil (the comparison off, or no
--              Auctionator) prices every drop at the vendor's. With it, a drop counts at its auction
--              net (the price after the cut and the deposit) when the Keep or Sell verdict's own rule
--              says Auction (IAU.Via, its margin, a bound item and no price all Vendor), else at the
--              vendor's (FU-IS-WORTH, owner call C4, lead call W1)
--   recipes    the LibKa0s-Recipes-1.0 reader (NS.Recipes: ByReagent), for the vendor's reagents
--   (the reader's IsToy, ForeverDB 11, marks each drop ForeverDB's `toy` table lists `toy = true`, read
--   once per drop that is not a recipe, pet or mount, at this build; a reader without it, test mode's or
--   an older payload's, marks none)
--
-- THE LIVE CONTEXT (`me`), every field optional:
--   level, race, class, faction ("A" | "H"), ranks ({ [skillLine] = rank })
--   knows(spell)      -> boolean: a spell (a trainer's, a recipe's) the player knows
--   questState(id)    -> "done" | "ready" | "log" | "todo" (the item model's words)
--   objectives(id)    -> a quest's log objectives (NS.Compat.QuestObjectives' list) or nil: read
--                        only for a quest in your log, for its progress from this creature
--   collect(itemID)   -> true when the verdict's collection part says the player lacks it (a recipe
--                        for one of their professions they do not know, a pet, mount or toy); a second
--                        answer true when it cannot judge yet: the client has not loaded the item
--   want(itemID)      asks the client to load a candidate Still need judged and could not (collect's
--                     second answer, ItemSearch#16, IS16-3); NS.NPCSearch's asks each id once a session
--   badge(itemID)     -> the verdict badge's answer (NS.ItemSearchVerdict's IVD.For), or nil
--   order             "chance" (the default) | "quality" | "value" | "quests": the drops' order
--   rows              how many drops get a badge and are "shown" (nil: every drop)
--   otherFaction      true keeps the quests another faction, race or class takes (marked `other`)
--   groupRepeat       false lists each repeatable on its own row (default: grouped by title)
--   hideGray          true leaves out the gray (poor) drops that no quest wants
--   worldDrops        false leaves out the world drops (NPC.IsWorldDrop, ItemSearch#13): no row, no badge;
--                     only counted, and their Still need candidates (recipes, pets, mounts: IS16-1;
--                     toys: IS-TOY-2) kept
--                     aside for Still need, which lists world recipes whatever this says (IS13-7, the
--                     owner's ruling). Nil or true keeps every drop
--   dropCount(itemID) -> how many creatures drop the item (ForeverDB.ItemSourceCounts' `creatures`), or nil:
--                     the common turn-in rule's count (NPC.CommonTurnIn, ItemSearch#15); none, no rule
--   hideCommon        false keeps the common turn-ins (default: left out, while dropCount answers)
--   questHide         `{ [questID] = true }`: quests always left out (creatures.questHide, IS15-2)
--   questShow         `{ [questID] = true }`: quests never left out (creatures.questShow), over questHide
--   keepCommon        true keeps the quests these leave out, marked `common` (the window's Quests tab
--                     hides them behind its filter)
--   stillNeedWorld    true lets Still need judge the world-drop recipes (NPC.WorldRecipe, ItemSearch#16,
--                     IS16-2), after the creature's own finds; default: left out
--
-- SAME FAMILY, OTHER LEVELS AND QUEST-ITEM DROPPERS (NPC.Related) and THE QUEST VIEW
-- (NPC.QuestStatic, NPC.QuestStatus) read the reader too and are pure the same way; the window asks
-- for them, never a hover.

NS.NPCSearch = NS.NPCSearch or {}
local NPC = NS.NPCSearch
local L = NS.L
local C = NS.Constants

local floor = math.floor

-- Item classes and subclasses (the client's enum, as ForeverDB's `item` rows carry them).
local CLASS = { consumable = 0, projectile = 6, recipe = 9, quest = 12, misc = 15 }
local FOOD_SUBCLASS = 5
-- The skinning skill line (the client's).
NPC.SKINNING_LINE = 393

local function num(v)
    if type(v) == "number" and v == v then return v end
    return nil
end

local function list(v)
    if type(v) == "table" then return v end
    return {}
end

local function str(v)
    if type(v) == "string" and v ~= "" then return v end
    return nil
end

-- A reader member, or nil when the reader has none (test mode's canned reader, an older payload).
local function member(db, name)
    local fn = type(db) == "table" and db[name] or nil
    return type(fn) == "function" and fn or nil
end

local function call(db, name, ...)
    local fn = member(db, name)
    if not fn then return nil end
    return fn(...)
end

local function copy(t)
    local out = {}
    for k, v in pairs(t) do out[k] = v end
    return out
end

-- ── small rules ─────────────────────────────────────────────────────────────────────────────

-- ForeverDB's `npc` rank (0 normal, 1 elite, 2 rare elite, 3 boss, 4 rare) as its word.
local RANK_WORD = { [0] = "Normal", [1] = "Elite", [2] = "Rare Elite", [3] = "Boss", [4] = "Rare" }

--- A creature's rank word: `rareRank` (`rarenpc`'s 2 or 4) when the creature is a rare, else its
--- `npc` rank's; "Normal" for an unknown rank.
--- @param rank number|nil
--- @param rareRank number|nil
--- @return string
function NPC.RankWord(rank, rareRank)
    local key = RANK_WORD[num(rareRank) or -1] and rareRank or rank
    return L[RANK_WORD[num(key) or 0] or "Normal"]
end

--- The skinning skill a creature of `level` needs, by the classic rule (ForeverDB carries no column):
--- level 20 or under, (level - 10) x 10 and at least 1; above 20, level x 5. Nil for no level.
--- @param level number|nil
--- @return number|nil
function NPC.SkinSkill(level)
    level = num(level)
    if not level or level < 1 then return nil end
    level = floor(level)
    if level <= 20 then
        local need = (level - 10) * 10
        return need < 1 and 1 or need
    end
    return level * 5
end

--- How many spawn points a Spots answer holds, and per map: `count, { [uiMapID] = n }`.
--- @param spots table|nil `{ [uiMapID] = { { x, y }, ... } }`
--- @return number, table
function NPC.SpawnCount(spots)
    local total, zones = 0, {}
    for map, points in pairs(list(spots)) do
        local n = num(map) and type(points) == "table" and #points or 0
        if n > 0 then
            zones[map] = n
            total = total + n
        end
    end
    return total, zones
end

--- Whether drop row `d` counted at its auction net (the verdict's rule said Auction, FU-IS-WORTH):
--- its per kill is over chance x its vendor price. The rule says Auction only for a net over the
--- vendor price (by the margin), and the model then counts the net, so no field more is kept for it.
--- @param d table a static or live drop row (`perKill`, `chance`, `sell`, `auction`)
--- @return boolean
function NPC.AtAuction(d)
    local perKill = num(d.perKill)
    if not (perKill and num(d.auction)) then return false end
    return perKill > (num(d.chance) or 0) * (num(d.sell) or 0)
end

--- The worth of one kill: Σ each drop's per kill (chance x its vendor price, or its auction net when
--- the verdict's rule says Auction, FU-IS-WORTH; a quest item, a drop with no known chance or no
--- price counts 0) plus `money`'s average copper. A new `{ drops, money, total }`, each sum whole
--- copper (rounded), with `best` true and `vendor` (the counted drops at the vendor's price alone,
--- chance x `sell`) only when at least one counted drop counted at its auction net (NPC.AtAuction),
--- so the words can say the sum takes auction prices in (with none, `drops` is the vendor's sum).
--- Only `auction` (the net, when a price was compared) is on the row: a field more on every drop
--- row, or on this table, grows every creature's static and live copies (tests/perf_budgets.lua's
--- npcHoverColdAuction: a `via` field measured some 113 KB more a cold hover over 200 drops).
--- @param drops table the static drop rows (`perKill`, `chance`, `sell`, `auction`)
--- @param money table|nil the reader's Money answer
--- @return table
function NPC.Worth(drops, money)
    local sum, vendor, best = 0, 0, false
    for _, d in ipairs(list(drops)) do
        local perKill = num(d.perKill)
        if perKill then
            sum = sum + perKill
            vendor = vendor + (num(d.chance) or 0) * (num(d.sell) or 0)
            best = best or NPC.AtAuction(d)
        end
    end
    local avg = type(money) == "table" and num(money.average) or 0
    local fromDrops = floor(sum + 0.5)
    local out = { drops = fromDrops, money = avg, total = fromDrops + avg }
    if best then out.best, out.vendor = true, floor(vendor + 0.5) end
    return out
end

-- ── the static half ─────────────────────────────────────────────────────────────────────────

-- The creature's own row, a new table, or nil.
local function npcRow(db, id)
    local n = call(db, "NPC", id)
    if type(n) ~= "table" then return nil end
    return { name = str(n.name), subname = str(n.subname), minLevel = num(n.minLevel), maxLevel = num(n.maxLevel),
        rank = num(n.rank), faction = str(n.faction) }
end

-- An item's sell price: the client's (its cached item info), else ForeverDB's `iprice` sell, with
-- where it came from (nil, nil when neither knows), and the client's item read (or nil).
local function sellOf(db, itemID, ctx)
    local info = type(ctx.clientItem) == "function" and ctx.clientItem(itemID) or nil
    if type(info) ~= "table" then info = nil end
    if info and num(info.sellPrice) then return info.sellPrice, "client", info end
    local p = call(db, "ItemPrice", itemID)
    if type(p) == "table" and num(p.sell) then return p.sell, "iprice", info end
    return nil, nil, info
end

-- What a drop counts at (FU-IS-WORTH, owner call C4): its auction net when the Keep or Sell
-- verdict's rule (IAU.Via over ctx.auctionFacts' facts) says Auction, else its vendor price (nil when
-- neither is known), and the net compared (nil when none was).
local function valueOf(ctx, itemID, sell, info)
    if type(ctx.auctionFacts) ~= "function" or type(ctx.auctionRule) ~= "table" then return sell, nil end
    local facts = ctx.auctionFacts(itemID, sell, info)
    if type(facts) ~= "table" then return sell, nil end
    local via, net = NS.ItemSearchAuction.Via(facts, ctx.auctionRule)
    if via == "auction" then return net, net end
    return sell, net
end

-- The item's class, subclass and required level from ForeverDB's row.
local function itemClass(db, itemID)
    local it = call(db, "Item", itemID)
    if type(it) ~= "table" then return nil, nil, nil end
    return num(it.classID), num(it.subclassID), num(it.requiredLevel)
end

-- { [itemID] = { questID, ... } } from QuestsOf's "drop" rows, quest ids once each, ascending.
local function questItems(quests)
    local out = {}
    for _, q in ipairs(quests) do
        if q.relation == "drop" and num(q.id) then
            for _, it in ipairs(list(q.items)) do
                local id = type(it) == "table" and num(it.id) or nil
                if id then
                    local ids = out[id] or {}
                    local seen = false
                    for _, qid in ipairs(ids) do seen = seen or qid == q.id end
                    if not seen then ids[#ids + 1] = q.id end
                    out[id] = ids
                end
            end
        end
    end
    for _, ids in pairs(out) do table.sort(ids) end
    return out
end

-- The miscellaneous subclasses Still need judges: companion pets (2) and mounts (5).
local NEED_MISC = { [2] = true, [5] = true }

-- Whether the class alone makes a drop a Still need candidate: a recipe, a companion pet or a mount.
local function byClass(classID, subclassID)
    return classID == CLASS.recipe or (classID == CLASS.misc and NEED_MISC[subclassID] == true)
end

local function dropRows(db, id, ctx, quests)
    local rows, origin = call(db, "DropsOf", id)
    local byItem = questItems(quests)
    local out = {}
    for _, d in ipairs(list(rows)) do
        if type(d) == "table" and num(d.id) then
            local classID, subclassID, requiredLevel = itemClass(db, d.id)
            local sell, sellOrigin, info = sellOf(db, d.id, ctx)
            local chance = num(d.chance)
            local counted = classID ~= CLASS.quest and chance
            -- a toy by ForeverDB's `toy` table (IS-TOY-2): the class files one with lockboxes, junk, armor
            -- and consumables. A recipe, pet or mount is a candidate already, so it is not asked.
            local toy = not byClass(classID, subclassID) and call(db, "IsToy", d.id) == true or nil
            local value, auction = sell, nil
            if counted then value, auction = valueOf(ctx, d.id, sell, info) end
            out[#out + 1] = {
                id = d.id, chance = chance, name = str(d.name), quality = num(d.quality), classID = classID,
                subclassID = subclassID, requiredLevel = requiredLevel, sell = sell, sellOrigin = sellOrigin,
                auction = auction, perKill = counted and value and chance * value or nil, quests = byItem[d.id] or {},
                toy = toy,
            }
        end
    end
    return out, origin
end

local function vendorRows(db, id, ctx)
    local rows, origin = call(db, "VendorItems", id)
    local R = type(ctx.recipes) == "table" and type(ctx.recipes.ByReagent) == "function" and ctx.recipes or nil
    local out = {}
    for _, v in ipairs(list(rows)) do
        if type(v) == "table" and num(v.id) then
            local row = copy(v)
            row.classID, row.subclassID, row.requiredLevel = itemClass(db, v.id)
            -- the recipes that take it (the shipped table's index list, only read)
            row.reagentOf = R and R.ByReagent(v.id) or {}
            out[#out + 1] = row
        end
    end
    return out, origin
end

local function plainRows(rows)
    local out = {}
    for _, r in ipairs(list(rows)) do
        if type(r) == "table" and num(r.id) then out[#out + 1] = r end
    end
    return out
end

-- A rare ForeverDB has no spots for: rarenpc's own per-map spawn counts, into `out.zones` and `out.spawns`.
local function rareSpawns(out)
    for map, n in pairs(list(out.rare.zones)) do
        if num(map) and num(n) and n > 0 then out.zones[map] = n; out.spawns = out.spawns + n end
    end
end

-- `{}, nil` from an index-backed member is "cannot say now" (its index not built, in combat);
-- a reader without the members (test mode's) says nothing at all and is not partial.
local function partialRead(db, dropsOrigin, vendorOrigin, skinsOrigin)
    return (member(db, "DropsOf") ~= nil and dropsOrigin == nil)
        or (member(db, "VendorItems") ~= nil and vendorOrigin == nil)
        or (member(db, "SkinsInto") ~= nil and skinsOrigin == nil)
end

-- NPC.StaticFacts' ForeverDB part, filled into `out` from the loaded reader `db`.
local function staticFromDb(out, db, npcID, ctx)
    out.npc = npcRow(db, npcID)
    out.rare = call(db, "Rare", npcID)
    out.services = call(db, "Services", npcID)
    out.money = call(db, "Money", npcID)
    out.trains = call(db, "Trains", npcID)
    out.rankWord = NPC.RankWord(out.npc and out.npc.rank, type(out.rare) == "table" and out.rare.rank or nil)
    out.spawns, out.zones = NPC.SpawnCount(call(db, "Spots", "npc", npcID))
    if out.spawns == 0 and type(out.rare) == "table" then rareSpawns(out) end
    out.quests = plainRows(call(db, "QuestsOf", npcID))
    local dropsOrigin, vendorOrigin, skinsOrigin
    out.drops, dropsOrigin = dropRows(db, npcID, ctx, out.quests)
    out.vendor, vendorOrigin = vendorRows(db, npcID, ctx)
    local skins
    skins, skinsOrigin = call(db, "SkinsInto", npcID)
    out.skins = plainRows(skins)
    out.dropsOrigin = dropsOrigin
    out.partial = partialRead(db, dropsOrigin, vendorOrigin, skinsOrigin)
    out.worth = NPC.Worth(out.drops, out.money)
end

--- The facts about creature `npcID` that cannot change in a session (see the header for `ctx`), or
--- nil for no creature id. ForeverDB's parts are empty unless ctx.fdb is "loaded". `partial` is true
--- when the reader could not say now (an index refused in combat): the caller does not keep it.
--- @param npcID number
--- @param ctx table
--- @return table|nil
function NPC.StaticFacts(npcID, ctx)
    npcID = num(npcID)
    if not npcID or npcID < 1 or npcID ~= floor(npcID) then return nil end
    ctx = ctx or {}
    local out = {
        id = npcID, fdb = ctx.fdb or "missing", npc = nil, rankWord = L["Normal"], spawns = 0, zones = {},
        drops = {}, quests = {}, vendor = {}, skins = {}, worth = NPC.Worth(nil, nil), partial = false,
    }
    local db = ctx.fdb == "loaded" and type(ctx.db) == "table" and ctx.db or nil
    if not db then return out end
    staticFromDb(out, db, npcID, ctx)
    return out
end

-- ── quests, live ────────────────────────────────────────────────────────────────────────────

-- Whether the quest is in the player's log (in it, or ready to turn in), by `me.questState`.
local function questInLog(q, me)
    if type(me.questState) ~= "function" then return false end
    local state = me.questState(q.id)
    return state == "log" or state == "ready"
end

--- Why a quest is left out for the player: "gone" (`qgone`), "unobtainable" (`qflag` u), "other"
--- (another faction's, race's or class's), or nil when it is theirs to take. The masks are read as the
--- item model reads them (NS.ItemSearch.RaceAllows: Skyborne's own race bits, FU-IS-RACEBIT), and a
--- quest in the player's log is never another's: it is theirs to finish, whatever its masks say.
--- @param q table a QuestsOf / QuestInfo row
--- @param me table
--- @return string|nil
function NPC.QuestExcluded(q, me)
    local flags = type(q.flags) == "table" and q.flags or {}
    if flags.gone then return "gone" end
    if flags.unobtainable then return "unobtainable" end
    local IS = NS.ItemSearch
    local other = not (IS.RaceAllows(q.races, me.race) and IS.MaskAllows(q.classes, me.class))
        or (flags.allianceOnly and me.faction == "H") or (flags.hordeOnly and me.faction == "A")
    if other and not questInLog(q, me) then return "other" end
    return nil
end

--- A quest's status for the player: "log" or "ready" (in the log; ready to turn in), "done",
--- "available" (not taken, its minimum level met or unknown) or "later" (its minimum level above yours).
--- @param q table `{ id, minLevel }`
--- @param me table
--- @return string
function NPC.QuestStatus(q, me)
    local state = type(me.questState) == "function" and me.questState(q.id) or "todo"
    if state == "log" or state == "ready" or state == "done" then return state end
    local minLevel, level = num(q.minLevel), num(me.level)
    if minLevel and level and minLevel > level then return "later" end
    return "available"
end

-- The id of a quest row's linking item entry, or nil.
local function linkedId(it) return type(it) == "table" and num(it.id) or nil end

-- Whether every relation in `rels` (at least one) is `drop`.
local function dropsOnly(rels)
    rels = list(rels)
    for _, rel in ipairs(rels) do
        if rel ~= "drop" then return false end
    end
    return #rels > 0
end

-- Whether one of `items` is a quest item by the creature's drop rows' classes.
local function anyQuestItem(items, classes)
    if not classes then return false end
    for _, it in ipairs(items) do
        local id = linkedId(it)
        if id and classes[id] == CLASS.quest then return true end
    end
    return false
end

-- Whether `items` hold at least one id and every one is dropped by COMMON_DROPPERS or more creatures.
local function allCommon(items, me)
    local least, any = C.ITEM_SEARCH.COMMON_DROPPERS, false
    for _, it in ipairs(items) do
        local id = linkedId(it)
        if id then
            local n = num(me.dropCount(id))
            if not n or n < least then return false end
            any = true
        end
    end
    return any
end

--- Whether merged quest row `q` is a common turn-in for this creature (ItemSearch#15, IS15-1, the owner's
--- live rule of 2026-12-24): every relation it has with the creature is `drop` (the creature is not its
--- giver, ender or kill target), and it has linking items, every one a common drop: not a quest item
--- (its class read from `classes`, the creature's own drop rows; unknown, the count alone decides) and
--- dropped by C.ITEM_SEARCH.COMMON_DROPPERS or more creatures (`me.dropCount`). An item whose count is
--- not known keeps the quest. False without `me.dropCount` (test mode's reader has no counts). ForeverDB's
--- repeatable flag is not read: it marks only the follow-ups ("Additional Runecloth", not "A Donation of
--- Runecloth"). Counts are asked only for a quest that reaches the creature by its drops alone.
--- @param q table a merged quest row (`relations`, `items`)
--- @param me table
--- @param classes table|nil `{ [itemID] = classID }`
--- @return boolean
function NPC.CommonTurnIn(q, me, classes)
    if type(me.dropCount) ~= "function" or not dropsOnly(q.relations) then return false end
    local items = list(q.items)
    -- the classes first, so no count is read for a quest a quest item already keeps
    if anyQuestItem(items, classes) then return false end
    return allCommon(items, me)
end

local STATUS_TIER = { log = 1, ready = 1, available = 2, later = 3, done = 4 }
local RELATION_ORDER = { kill = 1, drop = 2, gives = 3, ends = 4 }

local function inLog(status) return status == "log" or status == "ready" end

-- One row per quest: its relations merged, the first by RELATION_ORDER its `relation`.
local function mergeQuests(rows)
    local byId, order = {}, {}
    for _, q in ipairs(rows) do
        local m = byId[q.id]
        if not m then
            m = { id = q.id, title = q.title, level = q.level, minLevel = q.minLevel, races = q.races,
                classes = q.classes, flags = q.flags, relations = {}, items = {} }
            byId[q.id] = m
            order[#order + 1] = m
        end
        m.relations[#m.relations + 1] = q.relation
        for _, it in ipairs(list(q.items)) do m.items[#m.items + 1] = it end
    end
    for _, m in ipairs(order) do
        table.sort(m.relations, function(a, b) return (RELATION_ORDER[a] or 9) < (RELATION_ORDER[b] or 9) end)
        m.relation = m.relations[1]
    end
    return order
end

-- The rows' tier: in your log first (a grouped repeatable too: the quest you are on), then available,
-- later and done, and the other grouped repeatables last.
local function tierOf(q)
    if q.grouped and not q.inLog then return 9 end
    return STATUS_TIER[q.status] or 5
end

local function questBefore(a, b)
    local ta, tb = tierOf(a), tierOf(b)
    if ta ~= tb then return ta < tb end
    local la, lb = num(a.level) or 0, num(b.level) or 0
    if la ~= lb then return la < lb end
    return a.id < b.id
end

-- Repeatables (`qflag` p) with one title become one row: the best status among them, every id.
local function groupRepeatables(rows)
    local out, groups = {}, {}
    for _, q in ipairs(rows) do
        if q.repeatable then
            local key = q.title or ("#" .. q.id)
            local g = groups[key]
            if not g then
                g = copy(q)
                g.grouped, g.ids, g.count = true, {}, 0
                groups[key] = g
                out[#out + 1] = g
            end
            g.ids[#g.ids + 1] = q.id
            g.count = g.count + 1
            -- common only when every one of them is (one in your log is not, IS15-1)
            if g.common and not q.common then g.common, g.commonWhy = false, nil end
            if (STATUS_TIER[q.status] or 5) < (STATUS_TIER[g.status] or 5) then
                g.status, g.inLog, g.progress = q.status, q.inLog, q.progress
            end
            if q.id < g.id then g.id = q.id end
        else
            out[#out + 1] = q
        end
    end
    for _, g in ipairs(out) do if g.ids then table.sort(g.ids) end end
    return out
end

local function lowered(s) return type(s) == "string" and s:lower() or nil end

-- Whether a quest-log objective's name is the creature's kill: its name, or "<name> slain" (the
-- 1.12-style log's QUEST_MONSTERS_KILLED), any case. Another creature's ("Yeti Matriarch slain" for
-- "Yeti") never is.
local function killOf(o, creature)
    local name, want = lowered(o.name), lowered(creature)
    if not (name and want) or (o.type ~= nil and o.type ~= "monster") then return false end
    return name == want or name == want .. " slain"
end

-- The quest's item this creature drops that the objective is for, by the item's name: its id, or nil
-- (the In your log section reads the creature's drop chance for it, ItemSearch#17, IS17-1).
local function lootOf(o, q, items)
    local name = lowered(o.name)
    if not name or (o.type ~= nil and o.type ~= "item") then return nil end
    for _, it in ipairs(list(q.items)) do
        local id = type(it) == "table" and num(it.id) or nil
        if id and lowered(items[id]) == name then return id end
    end
    return nil
end

--- A quest's progress from this creature (IR-IS-T2, ruling R2): for each of its `kill` and `drop`
--- relations in order, the quest-log objectives it answers, `{ relation, have, need, finished, name,
--- itemID }` (`name` the objective's own text without its counts, `itemID` a drop's item: the In your log
--- section's sub-lines, ItemSearch#17, IS17-1). A kill matches a "monster" objective by the creature's
--- name, a drop an "item" objective by the name of one of `q.items`. A new list, empty when nothing
--- matches.
--- @param q table a LiveQuests row (`relations`, `items`)
--- @param objectives table|nil NS.Compat.QuestObjectives' list
--- @param names table|nil `{ creature = name, items = { [itemID] = name } }`
--- @return table
function NPC.QuestProgress(q, objectives, names)
    local out = {}
    if type(objectives) ~= "table" or type(names) ~= "table" then return out end
    local items, used = list(names.items), {}
    for _, rel in ipairs(list(q.relations)) do
        for i, o in ipairs(objectives) do
            local itemID = not used[i] and type(o) == "table" and rel == "drop" and lootOf(o, q, items) or nil
            if itemID or (not used[i] and type(o) == "table" and rel == "kill" and killOf(o, names.creature)) then
                used[i] = true
                out[#out + 1] = { relation = rel, have = num(o.have), need = num(o.need), finished = o.finished == true,
                    name = str(o.name), itemID = itemID }
            end
        end
    end
    return out
end

local function listed(set, id) return type(set) == "table" and set[id] == true end

-- Why the player's quest row `q` (its status read) is left out of the creature's quests (ItemSearch#15,
-- the owner's precedence, highest first): a quest in your log always shows (nil); then Never hide
-- (me.questShow: nil); then Always hide (me.questHide: "always"); then the rule while me.hideCommon is
-- not false (NPC.CommonTurnIn: "common").
local function commonOut(q, me, names)
    if q.inLog or listed(me.questShow, q.id) then return nil end
    if listed(me.questHide, q.id) then return "always" end
    if me.hideCommon == false then return nil end
    return NPC.CommonTurnIn(q, me, type(names) == "table" and names.classes or nil) and "common" or nil
end

-- Merged row `q` read for the player (`why` NPC.QuestExcluded's answer): `other`, `status`, `inLog` and
-- `repeatable` set; answers why ItemSearch#15 leaves it out (commonOut), or nil.
local function playerRow(q, why, me, names)
    q.other = why == "other"
    q.status = NPC.QuestStatus(q, me)
    q.inLog = inLog(q.status)
    q.repeatable = type(q.flags) == "table" and q.flags.repeatable == true or false
    return commonOut(q, me, names)
end

-- A row kept: its `common` mark (`cut`, commonOut's answer) and, in your log, its progress.
local function keepRow(q, cut, me, names)
    q.common, q.commonWhy = cut ~= nil, cut
    if q.status == "log" and type(me.objectives) == "function" then
        q.progress = NPC.QuestProgress(q, me.objectives(q.id), names)
    end
end

--- The creature's quests for the player: one row per quest, `{ id, title, level, minLevel,
--- relation, relations, items, status, inLog, progress, repeatable, other, common, commonWhy, grouped,
--- ids, count }`, in your log first, then available, later, done, and the grouped repeatables last; how
--- many were left out (gone, unobtainable, another's); and the quests ItemSearch#15 leaves out (the
--- common turn-ins, NPC.CommonTurnIn, and Always hide's, never one in your log or on Never hide), their
--- rows aside, so the drops still name them (Top drops, Worth per kill and the in-log line do not
--- change). With me.keepCommon they are kept instead, marked `common` (`commonWhy` "common" or
--- "always"), and nothing is aside. `progress` (NPC.QuestProgress) only on a quest in your log not yet
--- ready, read through `me.objectives(questID)` with `names` (the creature's and its drops' names, and
--- the drops' classes). New rows; `quests` is QuestsOf's.
--- @param quests table
--- @param me table
--- @param names table|nil
--- @return table rows, number hidden, table aside
function NPC.LiveQuests(quests, me, names)
    local kept, hidden, aside = {}, 0, {}
    for _, q in ipairs(mergeQuests(list(quests))) do
        local why = NPC.QuestExcluded(q, me)
        if why and not (why == "other" and me.otherFaction) then
            hidden = hidden + 1
        else
            local cut = playerRow(q, why, me, names)
            if cut and not me.keepCommon then
                aside[#aside + 1] = q
            else
                keepRow(q, cut, me, names)
                kept[#kept + 1] = q
            end
        end
    end
    local rows = me.groupRepeat == false and kept or groupRepeatables(kept)
    table.sort(rows, questBefore)
    return rows, hidden, aside
end

-- ── drops, live ─────────────────────────────────────────────────────────────────────────────

local function chanceKey(c) return num(c) or -1 end

-- A Still need candidate (ItemSearch#16, IS16-1, the owner's ruling of 2026-12-24): a recipe, a
-- companion pet, a mount or a toy, the drops the verdict's collection part can call new. Lockboxes, junk
-- and items of unknown class are not judged, so the scan's asks reach further. A toy (IS-TOY-2, the
-- owner's rulings of 2026-12-24) is a drop the static build marked `toy` from ForeverDB's `toy` table
-- (the reader's IsToy), since its class cannot tell one (a toy is a misc junk or other item, as a lockbox
-- is); whether the player lacks it stays the verdict engine's call (me.collect: C_ToyBox.GetToyInfo,
-- PlayerHasToy). Like a pet or a mount it has no world-drop rule (NPC.WorldRecipe is recipes alone).
local function candidate(d)
    return d.toy == true or byClass(d.classID, d.subclassID)
end

--- Whether a static drop row is a world drop (ItemSearch#13): not a quest drop (no quest rows) and its
--- chance unknown or under C.ITEM_SEARCH.DROP_FLOOR (0.1%). ForeverDB gives every creature of a level
--- band its world drops (the band's recipes, ores and gems under 0.1%, the world epics and set greens
--- with no chance), so the rule reads the chance alone, never ForeverDB's `world` table: a creature's
--- own drop is never hidden, and a drop at exactly the floor shows.
--- @param d table a static drop row (`chance`, `quests`)
--- @return boolean
function NPC.IsWorldDrop(d)
    if type(d) ~= "table" or #list(d.quests) > 0 then return false end
    local chance = num(d.chance)
    return not (chance and chance >= C.ITEM_SEARCH.DROP_FLOOR)
end

local ORDER_KEY = {
    chance  = function(d) return chanceKey(d.chance), 0 end,
    quality = function(d) return num(d.quality) or -1, chanceKey(d.chance) end,
    value   = function(d) return num(d.perKill) or -1, chanceKey(d.chance) end,
    quests  = function(d) return d.questDrop and 1 or 0, chanceKey(d.chance) end,
}

--- The drops' orders, the setting's values.
NPC.DROP_ORDERS = { "chance", "quality", "value", "quests" }

local function dropBefore(keyOf)
    return function(a, b)
        local la, lb = a.forQuest and 1 or 0, b.forQuest and 1 or 0
        if la ~= lb then return la > lb end
        local a1, a2 = keyOf(a)
        local b1, b2 = keyOf(b)
        if a1 ~= b1 then return a1 > b1 end
        if a2 ~= b2 then return a2 > b2 end
        return a.id < b.id
    end
end

-- The quests a drop is wanted for that the player sees, the first of those in their log, and the
-- first one's status (its mark on the drop row, IR-IS-T1).
local function dropQuests(d, shown)
    local ids, logged, first = {}, nil, nil
    for _, qid in ipairs(d.quests) do
        local q = shown[qid]
        if q then
            ids[#ids + 1] = qid
            first = first or q
            if not logged and q.inLog then logged = q end
        end
    end
    return ids, logged, first and first.status
end

-- NPC.LiveDrops' quest by item id: each quest's items (its `ids`, or its own id), then the aside rows'
-- where no quest has claimed the id.
local function shownQuests(quests, also)
    local shown = {}
    for _, q in ipairs(quests) do
        for _, id in ipairs(q.ids or { q.id }) do shown[id] = q end
    end
    for _, q in ipairs(also or {}) do shown[q.id] = shown[q.id] or q end
    return shown
end

-- One kept drop's row onto `out`: a copy of `d` with its quests, unless it is a gray (me.hideGray) no
-- quest asks for.
local function liveDropRow(out, d, world, shown, me)
    local ids, logged, status = dropQuests(d, shown)
    if me.hideGray and d.quality == 0 and #ids == 0 then return end
    local row = copy(d)
    row.questIDs, row.questDrop, row.worldDrop, row.questStatus = ids, #ids > 0, world, status
    row.forQuest = logged and { id = logged.id, title = logged.title, status = logged.status } or nil
    out[#out + 1] = row
end

-- The rows' badges, up to me.rows: me.badge for the first me.badgeNow (or marked pending when it puts
-- one off), me.badgeKept for the rest (or marked pending).
local function dropBadges(out, me)
    local cap = math.min(num(me.rows) or #out, #out)
    local now = math.min(num(me.badgeNow) or cap, cap)
    for i = 1, now do
        local badge, later = me.badge(out[i].id)
        if later then out[i].badgePending = true else out[i].badge = badge end
    end
    for i = now + 1, cap do
        local badge, kept = me.badgeKept(out[i].id)
        if kept then out[i].badge = badge else out[i].badgePending = true end
    end
end

--- The drops for the player, a new array of new rows: each static row plus `questIDs` (the quests
--- you see it is an objective of), `questDrop`, `questStatus` (the first of those quests' status),
--- `forQuest` (`{ id, title, status }`, the first of them in your log) and `badge` (for the first me.rows rows). The in-log quest drops always first, then
--- by me.order (chance by default); a gray drop no quest wants is left out with me.hideGray.
--- With me.badgeNow (the window's, NS-FIX-8) only the first me.badgeNow badges are worked out
--- (me.badge; one that answers a second value true put it off: its time budget is spent); past them,
--- or put off, a row takes the kept one (me.badgeKept answers it and whether it is kept) or is marked
--- `badgePending`, for the window's badge pass to fill (NS-FIX-9). With me.worldDrops false the world
--- drops (NPC.IsWorldDrop) are left out before anything else, and only counted (ItemSearch#13: no row
--- copied, sorted or badged for them); a world drop kept is marked `worldDrop`. While they are left out
--- and Still need is asked for (me.collect, me.stillNeed not false), its candidates among them (recipes,
--- pets and mounts, IS16-1; toys, IS-TOY-2) are kept aside,
--- the static rows themselves, in the drops' order: Still need lists world recipes whatever the cut
--- (IS13-7, the owner's ruling).
--- `also` (NPC.LiveQuests' third answer, ItemSearch#15) are the common turn-ins left out of the quests:
--- a drop still names them (`questIDs`, `questDrop`, `questStatus`), so Top drops' order and marks do not
--- change with the Quests section's rule.
--- @param drops table the static rows
--- @param quests table NPC.LiveQuests' rows
--- @param me table
--- @param also table|nil NPC.LiveQuests' aside rows
--- @return table rows, number hidden the world drops left out, table|nil their Still need candidates
function NPC.LiveDrops(drops, quests, me, also)
    local shown = shownQuests(quests, also)
    local out, hidden, cut = {}, 0, me.worldDrops == false
    local aside = cut and type(me.collect) == "function" and me.stillNeed ~= false and {} or nil
    local before = dropBefore(ORDER_KEY[me.order] or ORDER_KEY.chance)
    for _, d in ipairs(list(drops)) do
        local world = NPC.IsWorldDrop(d)
        if world and cut then
            hidden = hidden + 1
            if aside and candidate(d) and not (me.hideGray and d.quality == 0) then aside[#aside + 1] = d end
        else
            liveDropRow(out, d, world, shown, me)
        end
    end
    table.sort(out, before)
    if aside then table.sort(aside, before) end
    if type(me.badge) == "function" then dropBadges(out, me) end
    return out, hidden, aside
end

--- Whether a drop row is a world-drop recipe (ItemSearch#16, IS16-2, the owner's ruling of 2026-12-24): a
--- recipe that is a world drop (NPC.IsWorldDrop: no quest wants it, its chance unknown or under
--- C.ITEM_SEARCH.DROP_FLOOR) and that C.ITEM_SEARCH.WORLD_DROPPERS or more creatures drop (`me.dropCount`,
--- the common turn-in rule's memoized counts). A count nobody knows keeps it the creature's own (false), and
--- so does a reader with no counts (test mode's). The count is read only for a recipe that is a world drop.
--- @param d table a drop row (`classID`, `chance`, `quests`, `id`)
--- @param me table
--- @return boolean
function NPC.WorldRecipe(d, me)
    if type(d) ~= "table" or d.classID ~= CLASS.recipe or type(me.dropCount) ~= "function" then return false end
    if not NPC.IsWorldDrop(d) then return false end
    local n = num(me.dropCount(d.id))
    return n ~= nil and n >= C.ITEM_SEARCH.WORLD_DROPPERS
end

-- Ask me.collect over `rows` from `from` on, candidates only (IS16-1), while `left` asks remain; the
-- new ones go to `out`. `world` false judges the creature's own finds and skips the world-drop recipes
-- (IS16-2: they spend no ask), true judges those alone. Answers the asks left.
local function scanNeed(rows, from, left, me, out, world)
    for i = from, #rows do
        if left <= 0 then break end
        local d = rows[i]
        if candidate(d) and NPC.WorldRecipe(d, me) == world then
            left = left - 1
            local new, pending = me.collect(d.id)
            if new == true then
                out[#out + 1] = d
            elseif pending == true and type(me.want) == "function" then
                me.want(d.id)   -- an uncached candidate it judged: the client is asked for it (IS16-3)
            end
        end
    end
    return left
end

--- What the player still needs from the creature: the drops past the first me.rows (every drop when
--- me.rows is nil) the verdict's collection part calls new (me.collect), at any chance, most likely
--- first as `drops` is ordered, then the world drops' candidates LiveDrops kept aside (`world`, when
--- it left the world drops out), most likely first: world recipes stay in Still need whatever the World
--- drops setting (IS13-7, the owner's ruling). Only recipes, companion pets, mounts (ItemSearch#16, IS16-1)
--- and toys (IS-TOY-2) are judged. A world-drop recipe (NPC.WorldRecipe) is left out unless me.stillNeedWorld
--- is on, and then judged after every one of the creature's own finds, wherever the order put it (IS16-2).
--- At most me.stillNeedScan candidates are asked in all (NS-FIX-8: a hover over a creature with hundreds
--- asked every one); none with me.stillNeed false. A judged candidate the client has not loaded is handed
--- to me.want (IS16-3), so nothing past the asks is ever loaded.
--- The same rows as `drops` and `world`, not copies.
--- @param drops table NPC.LiveDrops' rows
--- @param me table
--- @param world table|nil NPC.LiveDrops' third answer
--- @return table
function NPC.StillNeed(drops, me, world)
    local out = {}
    if type(me.collect) ~= "function" or me.stillNeed == false then return out end
    local from = (num(me.rows) or 0) + 1
    local left = scanNeed(drops, from, num(me.stillNeedScan) or math.huge, me, out, false)
    if world then left = scanNeed(world, 1, left, me, out, false) end
    if me.stillNeedWorld == true then
        left = scanNeed(drops, from, left, me, out, true)
        if world then scanNeed(world, 1, left, me, out, true) end
    end
    return out
end

-- ── vendor, trainer, skinning, live ─────────────────────────────────────────────────────────

local function knowsAny(spells, me)
    if type(me.knows) ~= "function" then return false end
    for _, spell in ipairs(list(spells)) do
        if me.knows(spell) == true then return true end
    end
    return false
end

local function supply(v, me)
    local level = num(me.level)
    if not level or (num(v.requiredLevel) or 0) > level then return false end
    return v.classID == CLASS.projectile or (v.classID == CLASS.consumable and v.subclassID == FOOD_SUBCLASS)
end

-- 1 a recipe you lack, 2 a reagent of a recipe you know, 3 ammo, food or drink for your level, 4 the rest.
local function vendorTier(v, me)
    if v.classID == CLASS.recipe and type(me.collect) == "function" and me.collect(v.id) == true then return 1 end
    if knowsAny(v.reagentOf, me) then return 2 end
    if supply(v, me) then return 3 end
    return 4
end

--- The vendor's stock for the player: `{ count, rows, best }`, `rows` a new array of new rows, each
--- the static row plus `tier` (see vendorTier), best for you first (in a tier the higher required
--- level, then the name, then the id), and `best` its first three. Limited stock keeps its `limited`.
--- @param vendor table the static rows
--- @param me table
--- @return table
function NPC.LiveVendor(vendor, me)
    local rows = {}
    for _, v in ipairs(list(vendor)) do
        local row = copy(v)
        row.tier = vendorTier(v, me)
        rows[#rows + 1] = row
    end
    table.sort(rows, function(a, b)
        if a.tier ~= b.tier then return a.tier < b.tier end
        local ra, rb = num(a.requiredLevel) or 0, num(b.requiredLevel) or 0
        if ra ~= rb then return ra > rb end
        local na, nb = a.name or "", b.name or ""
        if na ~= nb then return na < nb end
        return a.id < b.id
    end)
    local best = {}
    for i = 1, math.min(3, #rows) do best[i] = rows[i] end
    return { count = #rows, rows = rows, best = best }
end

-- Whether the player could learn a trainer's spell now: not known, the level met and the skill met
-- (a class trainer's spell only for its class).
local function learnable(s, trains, me)
    local level = num(me.level) or 0
    if (num(s.level) or 0) > level then return false end
    if trains.kind == "class" and num(trains.class) and num(me.class) and trains.class ~= me.class then return false end
    if num(s.skillLine) then
        local rank = type(me.ranks) == "table" and num(me.ranks[s.skillLine]) or nil
        if not rank or rank < (num(s.skill) or 0) then return false end
    end
    return true
end

--- What a trainer teaches the player: `{ total, now, next }`: how many spells it teaches, how many
--- the player could learn now (not known, level and skill met), and the first one by the trainer's
--- order they cannot learn yet (a row of `trains.spells`), or nil. Nil when it trains nothing.
--- @param trains table|nil the reader's Trains answer
--- @param me table
--- @return table|nil
function NPC.TrainerCounts(trains, me)
    if type(trains) ~= "table" or type(trains.spells) ~= "table" or #trains.spells == 0 then return nil end
    local out = { total = #trains.spells, now = 0, next = nil }
    for _, s in ipairs(trains.spells) do
        local known = num(s.id) and type(me.knows) == "function" and me.knows(s.id) == true
        if not known then
            if learnable(s, trains, me) then
                out.now = out.now + 1
            elseif not out.next then
                out.next = s
            end
        end
    end
    return out
end

--- The skinning facts: `{ need, needMax, yours }`, the skill the creature's lowest and highest
--- level need (NPC.SkinSkill) and the player's skinning rank; nil when it skins into nothing.
--- @param static table
--- @param me table
--- @return table|nil
function NPC.Skinning(static, me)
    if #list(static.skins) == 0 then return nil end
    local n = static.npc or {}
    local yours = type(me.ranks) == "table" and num(me.ranks[NPC.SKINNING_LINE]) or nil
    return { need = NPC.SkinSkill(n.minLevel), needMax = NPC.SkinSkill(n.maxLevel or n.minLevel), yours = yours }
end

-- The names per static facts table, built once (a kept creature's facts live for the session; the
-- window's show and every hover build would otherwise map every drop again).
local namesMemo = setmetatable({}, { __mode = "k" })

--- The names a quest's progress is matched by (NPC.QuestProgress): `{ creature = the creature's
--- name, items = { [itemID] = name }, classes = { [itemID] = classID } }` from its static row and drop
--- rows (the classes the common turn-in rule reads, NPC.CommonTurnIn), kept per `static`. Read only.
--- @param static table NPC.StaticFacts' answer
--- @return table
function NPC.Names(static)
    local kept = namesMemo[static]
    if kept then return kept end
    local items, classes = {}, {}
    for _, d in ipairs(list(static.drops)) do
        if type(d) == "table" and num(d.id) then
            if str(d.name) then items[d.id] = d.name end
            if num(d.classID) then classes[d.id] = d.classID end
        end
    end
    kept = { creature = type(static.npc) == "table" and static.npc.name or nil, items = items, classes = classes }
    namesMemo[static] = kept
    return kept
end

--- A new facts table: `static`'s fields with the player's added (see the header for `me`):
--- `quests` (NPC.LiveQuests), `hiddenQuests`, `commonHidden` (the common turn-ins left out, ItemSearch#15;
--- the tooltip says nothing of them), `drops` (NPC.LiveDrops), `worldHidden` (the world drops it
--- left out, ItemSearch#13) and `worldShown` (whether they were asked for: me.worldDrops not false), `stillNeed`,
--- `vendorLive` (NPC.LiveVendor, with services' vendor or any stock), `trainer` (NPC.TrainerCounts)
--- and `skinning`. `static` itself is never changed, so a cached one can be read again.
--- @param static table NPC.StaticFacts' answer
--- @param me table|nil
--- @return table
function NPC.Live(static, me)
    me = me or {}
    local out = copy(static)
    local common, aside
    out.quests, out.hiddenQuests, common = NPC.LiveQuests(static.quests, me, NPC.Names(static))
    out.commonHidden = #common
    out.drops, out.worldHidden, aside = NPC.LiveDrops(static.drops, out.quests, me, common)
    out.worldShown = me.worldDrops ~= false
    out.stillNeed = NPC.StillNeed(out.drops, me, aside)
    out.vendorLive = #list(static.vendor) > 0 and NPC.LiveVendor(static.vendor, me) or nil
    out.trainer = NPC.TrainerCounts(static.trains, me)
    out.skinning = NPC.Skinning(static, me)
    return out
end

-- ── related creatures (the window's Related tab) ────────────────────────────────────────────

local function isTest(name)
    return NS.ItemSearch and NS.ItemSearch.IsTestSource and NS.ItemSearch.IsTestSource(name) or false
end

local function firstWord(name)
    return type(name) == "string" and name:match("^(%S+)") or nil
end

-- The maps a creature spawns on: its spots', else its rare row's.
local function zonesOf(db, id)
    local _, zones = NPC.SpawnCount(call(db, "Spots", "npc", id))
    if next(zones) == nil then
        local rare = call(db, "Rare", id)
        for map, n in pairs(type(rare) == "table" and list(rare.zones) or {}) do
            if num(map) and num(n) and n > 0 then zones[map] = n end
        end
    end
    return zones
end

local function shareZone(a, b)
    for map in pairs(a) do if b[map] then return true end end
    return false
end

local function byName(a, b)
    local na, nb = a.name or "", b.name or ""
    if na ~= nb then return na < nb end
    return a.id < b.id
end

-- Others that drop the creature's quest items: one row per creature, its best chance.
-- One dropper `c` of quest item `d` into `best` (by creature id): a new row, or the better chance.
local function offerDropper(best, db, d, c, id)
    local row = best[id]
    local chance = num(c.chance)
    if not row then
        local n = npcRow(db, id) or {}
        best[id] = { id = id, name = n.name, minLevel = n.minLevel, maxLevel = n.maxLevel,
            rank = n.rank, item = d.id, itemName = d.name, chance = chance }
    elseif (chance or -1) > (row.chance or -1) then
        row.chance, row.item, row.itemName = chance, d.id, d.name
    end
end

-- Best chance first, then by name.
local function byChance(a, b)
    if (a.chance or -1) ~= (b.chance or -1) then return (a.chance or -1) > (b.chance or -1) end
    return byName(a, b)
end

local function questItemDroppers(db, static)
    local best = {}
    for _, d in ipairs(list(static.drops)) do
        if #list(d.quests) > 0 then
            local src = call(db, "ItemSources", d.id)
            for _, c in ipairs(type(src) == "table" and list(src.creatures) or {}) do
                local id = type(c) == "table" and num(c.id) or nil
                if id and id ~= static.id then offerDropper(best, db, d, c, id) end
            end
        end
    end
    local out = {}
    for _, row in pairs(best) do if row.name and not isTest(row.name) then out[#out + 1] = row end end
    table.sort(out, byChance)
    return out
end

local function searchRow(r)
    return { id = r.id, name = r.name, minLevel = num(r.minLevel), maxLevel = num(r.maxLevel), rank = num(r.rank) }
end

-- A name search's row that is another creature (`static` aside) with a string name.
local function otherNamed(r, static)
    return type(r) == "table" and num(r.id) and r.id ~= static.id and type(r.name) == "string"
end

-- By level, then by id.
local function byLevel(a, b)
    if (a.minLevel or 0) ~= (b.minLevel or 0) then return (a.minLevel or 0) < (b.minLevel or 0) end
    return a.id < b.id
end

-- NPC.Related's `sameName`: the creatures named `name` at other levels, by level.
local function sameNameRows(db, static, name, limit)
    local out, lower = {}, name:lower()
    for _, r in ipairs(list(call(db, "SearchNPCs", name, limit))) do
        if otherNamed(r, static) and r.name:lower() == lower then out[#out + 1] = searchRow(r) end
    end
    table.sort(out, byLevel)
    return out
end

-- NPC.Related's `family`: the creatures whose name shares `name`'s first word `word`, spawning on one of
-- its maps (`mine`), by name; test-named ones left out.
local function familyRows(db, static, name, word, mine, limit)
    local out, lower, w = {}, name:lower(), word:lower()
    for _, r in ipairs(list(call(db, "SearchNPCs", word, limit))) do
        if otherNamed(r, static) and r.name:lower() ~= lower and (firstWord(r.name) or ""):lower() == w
            and not isTest(r.name) and shareZone(mine, zonesOf(db, r.id)) then
            out[#out + 1] = searchRow(r)
        end
    end
    table.sort(out, byName)
    return out
end

--- The creature's related groups, each a new array (empty when none): `questItems`, the others that
--- drop the quest items it drops (best chance first); `family`, the creatures whose name shares its
--- first word with a spawn on one of its maps; `sameName`, the same name at other levels (by level).
--- Test-named creatures are left out. `limit` bounds each name search (50).
--- @param static table NPC.StaticFacts' answer
--- @param db table the reader
--- @param limit number|nil
--- @return table { questItems, family, sameName }
function NPC.Related(static, db, limit)
    local out = { questItems = {}, family = {}, sameName = {} }
    local name = type(static) == "table" and static.npc and static.npc.name or nil
    if not (name and type(db) == "table") then return out end
    limit = num(limit) or 50
    out.questItems = questItemDroppers(db, static)
    out.sameName = sameNameRows(db, static, name, limit)
    local word = firstWord(name)
    local mine = static.zones or {}
    if word and next(mine) ~= nil then out.family = familyRows(db, static, name, word, mine, limit) end
    return out
end

-- ── the quest view ──────────────────────────────────────────────────────────────────────────

local function named(db, kind, id)
    local row
    if kind == "npc" then row = call(db, "NPC", id) elseif kind == "object" then row = call(db, "Object", id) end
    return type(row) == "table" and str(row.name) or nil
end

local function people(db, list_)
    local out = {}
    for _, g in ipairs(list(list_)) do
        if type(g) == "table" and num(g.id) then
            out[#out + 1] = { kind = g.kind, id = g.id, name = named(db, g.kind, g.id) }
        end
    end
    return out
end

-- An item objective's droppers: its creatures, most likely first, named, at most `n`.
local function droppers(db, itemID, n)
    local out = {}
    local src = call(db, "ItemSources", itemID)
    for _, c in ipairs(type(src) == "table" and list(src.creatures) or {}) do
        if #out >= n then break end
        if type(c) == "table" and num(c.id) then
            local name = named(db, "npc", c.id)
            if name and not isTest(name) then out[#out + 1] = { id = c.id, name = name, chance = num(c.chance) } end
        end
    end
    return out
end

-- "A" or "H" for a one-faction quest's flags, else nil.
local function factionOf(flags)
    flags = type(flags) == "table" and flags or {}
    return flags.allianceOnly and "A" or flags.hordeOnly and "H" or nil
end

-- A quest's item objectives, each with its droppers (at most `n`).
local function objectiveItems(db, obj, n)
    local items = {}
    for _, it in ipairs(list(obj.items)) do
        if type(it) == "table" and num(it.id) then
            items[#items + 1] = { id = it.id, name = it.name, droppers = droppers(db, it.id, n) }
        end
    end
    return items
end

--- One quest's static facts for the quest view: the reader's QuestInfo answer plus `faction`
--- ("A" or "H" for a one-faction quest), named `givers` and `enders` (`{ kind, id, name }`), and each
--- item objective's `droppers` (at most `n`, 5, most likely first). Nil when the reader knows no
--- such quest or ForeverDB is not loaded.
--- @param questID number
--- @param ctx table the static context (`fdb`, `db`)
--- @param n number|nil
--- @return table|nil
function NPC.QuestStatic(questID, ctx, n)
    ctx = ctx or {}
    local db = ctx.fdb == "loaded" and type(ctx.db) == "table" and ctx.db or nil
    if not (db and num(questID)) then return nil end
    local info = call(db, "QuestInfo", questID)
    if type(info) ~= "table" then return nil end
    local q = copy(info)
    q.faction = factionOf(q.flags)
    q.givers, q.enders = people(db, info.givers), people(db, info.enders)
    local obj = type(info.objectives) == "table" and info.objectives or {}
    q.objectives = { creatures = list(obj.creatures), objects = list(obj.objects),
        items = objectiveItems(db, obj, num(n) or 5) }
    return q
end
