local _, NS = ...
-- modules/NPCSearchCells.lua — the creature's and the quest's table rows and header words, pure (NPC
-- Search, ItemSearch#10, NS-IS-04; the run's spec, Ka0sAddonsCommonTasks docs/2026-12-18-NPC_SEARCH/
-- 03_SPEC.md §5, mockup boards NPCWindow and NPCTabs). One builder per tab of modules/NPCSearchTabs.lua
-- turns NS.NPCSearch's facts into rows of the item tabs' shape (modules/ItemSearchCells.lua's header:
-- `best`, `cells`, `sort`, `tip`, `spot`, `itemID`, `npcID`, plus `questID`, which opens that quest),
-- drawn by modules/ItemSearchGrid.lua. No client call and no setting read: every input arrives in
-- `me` (NS.ItemSearch.Me's shape) and `ctx`.
--
-- `ctx`, each optional (a missing one leaves its cell at the dim dash):
--   spots(kind, id)      ForeverDB's spots, `{ [uiMapID] = { { x, y }, ... } }` (x, y 0..1)
--   mapName(map)         a map's name
--   coin(copper)         money as text
--   yards(map, x, y)     how far a map point is from the player, or nil (another continent, no API)
--   badgeText(badge)     the verdict badge's glyph and word for a drop
--   quest(questID)       NS.NPCSearch.Quest's facts (the quest's givers, for the Given by column)
--   related              NS.NPCSearch.RelatedOf's groups, for the Related tab
--   badge(itemID)        an item's verdict badge answer, and true while it is pending (the Skinned into
--                        and Rewards tabs' Verdict, IR-IS-W5: NS.NPCSearchBadges.Badge in the window)
--
-- THE ONE COLUMN GRAMMAR (IR-IS-W5, ruling R9, spec §3.5): every item name carries the item's icon
-- (`iconItem`), a trainer's spell its made item's or its own (`iconSpell`); a quest's mark sits in its
-- Quest cell (`mark`); a level is in its difficulty tone; a creature's rank is its name's tag
-- (ISC.CreatureCell). A quest row's pin is its giver's spawn, a Related row's the creature's, read when
-- the grid first paints it (`lazySpot`).
--
-- NEAREST SPAWN (NC.Nearest): the spot nearest the player by `yards` where it answers; else, in your
-- zone, its first spot; else the map with the most spawn points, `far` when that map is on another
-- continent than yours (named with no distance, spec §5).
--
-- ONE TAB AT A TIME (IS13-8): NC.CreatureTab and NC.QuestTab build one tab's rows, and NC.CreatureCounts
-- and NC.QuestCounts say how many rows each tab would have from the raw lists' sizes, with no row built,
-- so the window builds the shown tab alone and labels every tab with its count. NC.Creature and NC.Quest
-- build every tab at once (the tests and the offline harnesses).

NS.NPCSearchCells = NS.NPCSearchCells or {}
local NC  = NS.NPCSearchCells
local ISC = NS.ItemSearchCells
local ISV = NS.ItemSearchView
local L   = NS.L

local floor = math.floor
local DASH = "–"

local function num(v)
    if type(v) == "number" and v == v then return v end
    return nil
end

local function list(v)
    if type(v) == "table" then return v end
    return {}
end

local function call(fn, ...)
    if type(fn) == "function" then return fn(...) end
    return nil
end

local function lower(s) return type(s) == "string" and s:lower() or nil end

local function textCell(text, tone)
    if text == nil or text == "" then return { text = DASH, tone = "muted" } end
    return { text = text, tone = tone or "plain" }
end

local function coinText(copper, ctx)
    copper = num(copper)
    if not copper or copper <= 0 then return nil end
    return call(ctx.coin, copper) or tostring(floor(copper + 0.5))
end

-- An item's name cell in its quality color, with the item's icon before it (IR-IS-W5, ruling R9: every
-- item name carries its icon, read at paint by the grid).
local function itemCell(name, quality, id)
    return { text = name or L["Item %d"]:format(id), quality = num(quality), iconItem = num(id) }
end

-- A level cell from one level (a quest's, a spell's need): the level in its difficulty tone.
local function oneLevelCell(level, myLevel)
    level = num(level)
    if not level then return { text = DASH, tone = "muted" } end
    return { text = tostring(level), tone = ISC.LevelTone(level, myLevel) }
end

local function levelCell(minLevel, maxLevel, myLevel)
    local text = ISV.LevelText(minLevel, maxLevel)
    if not text then return { text = DASH, tone = "muted" } end
    return { text = text, tone = ISC.LevelTone(minLevel, myLevel) }
end

local function chanceCell(chance, top)
    chance = num(chance)
    return { pct = NS.ItemSearch.Percent(chance) or "?", fraction = (chance and top > 0) and chance / top or 0,
        known = chance ~= nil }
end

local function topChance(rows)
    local top = 0
    for _, r in ipairs(list(rows)) do
        if num(r.chance) and r.chance > top then top = r.chance end
    end
    return top
end

-- ── where it stands ─────────────────────────────────────────────────────────────────────────

local function point(map, p)
    if type(p) ~= "table" or not (num(p.x) and num(p.y)) then return nil end
    return { map = map, x = p.x, y = p.y }
end

-- The nearest of one map's points by ctx.yards: the spot and its yards, or the first spot and nil.
local function nearestOn(map, points, ctx)
    local best, bestYards
    for _, p in ipairs(list(points)) do
        local spot = point(map, p)
        local yards = spot and num(call(ctx.yards, map, spot.x, spot.y)) or nil
        if spot and yards and (not bestYards or yards < bestYards) then best, bestYards = spot, yards end
    end
    if best then return best, bestYards end
    for _, p in ipairs(list(points)) do
        local spot = point(map, p)
        if spot then return spot, nil end
    end
    return nil, nil
end

--- The creature's nearest spawn for the player (see the header): `{ map, x, y, yards, zone, far }`,
--- or nil with no spot at all.
--- @param spots table|nil
--- @param me table `mapID`, `continentID`, `continentOf(map)`
--- @param ctx table
--- @return table|nil
-- The nearest spot over every map that ctx.yards measures: the spot and its yards, or nil.
local function measured(spots, ctx)
    local best, bestYards
    for map, points in pairs(list(spots)) do
        local spot, yards
        if num(map) then spot, yards = nearestOn(map, points, ctx) end
        if yards and (not bestYards or yards < bestYards) then best, bestYards = spot, yards end
    end
    return best, bestYards
end

function NC.Nearest(spots, me, ctx)
    me, ctx = me or {}, ctx or {}
    local best, bestYards = measured(spots, ctx)
    if not best then
        local own = me.mapID and list(spots)[me.mapID]
        best = own and (nearestOn(me.mapID, own, ctx)) or ISV.SpotOf(spots)
    end
    if not best then return nil end
    local cont = call(me.continentOf, best.map)
    best.yards = bestYards and floor(bestYards + 0.5) or nil
    best.zone = call(ctx.mapName, best.map) or L["Map %d"]:format(best.map)
    best.far = bestYards == nil and cont ~= nil and me.continentID ~= nil and cont ~= me.continentID
    return best
end

--- The nearest spawn as the header's tooltip and the Where tab say it: "120 yd", "Elwynn Forest
--- (another continent)", or the zone alone.
--- @param n table|nil NC.Nearest's
--- @return string|nil
function NC.NearestText(n)
    if not n then return nil end
    if n.yards then return L["%d yd"]:format(n.yards) end
    if n.far then return L["%s (another continent)"]:format(n.zone) end
    return n.zone
end

--- The map the creature mostly stands on for the player: your zone when it spawns there, else the
--- one with the most spawn points (the lower id on a tie); its name, or nil.
--- @param zones table `{ [uiMapID] = n }` (the static facts' `zones`)
--- @param me table
--- @param mapName function|nil
--- @return string|nil
function NC.MainZone(zones, me, mapName)
    zones = list(zones)
    local map = me and me.mapID and num(zones[me.mapID]) and me.mapID or nil
    if not map then
        local bestN
        for m, n in pairs(zones) do
            if num(m) and num(n) and (not map or n > bestN or (n == bestN and m < map)) then map, bestN = m, n end
        end
    end
    if not map then return nil end
    return call(mapName, map) or L["Map %d"]:format(map)
end

--- Whether the creature is friendly to the player: ForeverDB's `nfac` names the factions it is friendly
--- to ("A", "H", "AH"); a creature it names no faction for is a hostile one.
--- @param npc table|nil the creature's row (`faction`)
--- @param me table `faction` ("A" | "H")
--- @return string "Friendly" or "Hostile"
function NC.Reaction(npc, me)
    local f = type(npc) == "table" and npc.faction or nil
    if type(f) == "string" and me and me.faction and f:find(me.faction, 1, true) then return L["Friendly"] end
    return L["Hostile"]
end

--- The worth of one kill as the header says it: "Worth per kill: <money>", or nil when it is nothing.
--- @param worth table|nil NPC.Worth's `{ drops, money, total }`
--- @param ctx table
--- @return string|nil
function NC.WorthText(worth, ctx)
    local total = type(worth) == "table" and coinText(worth.total, ctx or {}) or nil
    if not total then return nil end
    return L["Worth per kill: %s"]:format(total)
end

--- The worth figure's tooltip rows: the drops' part at the vendor's price, then with the auction nets
--- counted when the verdict's rule said Auction for a drop (FU-IS-WORTH), the money's average and its
--- range (spec §8: the range shows here), and how many kills ForeverDB's money figure rests on.
--- `{ { label, value } }`.
--- @param facts table NS.NPCSearch's facts (`worth`, `money`)
--- @param ctx table
--- @return table
function NC.WorthRows(facts, ctx)
    ctx = ctx or {}
    local w = type(facts.worth) == "table" and facts.worth or {}
    local money = type(facts.money) == "table" and facts.money or {}
    local rows = { { L["Drops (vendor)"], coinText(w.best and w.vendor or w.drops, ctx) or DASH } }
    if w.best then rows[#rows + 1] = { L["Drops (with auction)"], coinText(w.drops, ctx) or DASH } end
    rows[#rows + 1] = { L["Money"], coinText(w.money, ctx) or DASH }
    local lo, hi = coinText(money.smallest, ctx), coinText(money.largest, ctx)
    if lo and hi then rows[#rows + 1] = { L["Money range"], L["%s to %s"]:format(lo, hi) } end
    if num(money.kills) then rows[#rows + 1] = { L["Kills recorded"], tostring(money.kills) } end
    return rows
end

-- ── Drops ───────────────────────────────────────────────────────────────────────────────────

-- The quest a drop is for: the one in your log first, else the first quest you see, `{ id, title }`.
local function dropQuest(d, byId)
    if d.forQuest then return d.forQuest, true end
    local q = byId[(d.questIDs or {})[1]]
    return q and { id = q.id, title = q.title } or nil, false
end

local LOOK_ORDER = { keep = 1, auction = 2, vendor = 3, hold = 4, toss = 5 }

-- A badge the window's badge pass has not worked out yet (NS-FIX-8, NS-FIX-9): a muted placeholder,
-- and no sort key, so the Badge sort puts it last until the pass lands it.
local function pendingCell() return { text = L["..."], tone = "muted" } end

--- A drop row's Badge cell and its sort key (the verdict's look in LOOK_ORDER): the placeholder and
--- no key while its badge is pending (NS-FIX-8).
--- @param d table a NPC.LiveDrops row
--- @param ctx table (`badgeText`)
--- @return table cell, number|nil key
function NC.DropBadge(d, ctx)
    if d.badgePending then return pendingCell(), nil end
    local badge = d.badge and call(ctx.badgeText, d.badge) or nil
    local look = type(d.badge) == "table" and NS.ItemSearchAuction.Look(d.badge) or nil
    return textCell(badge), LOOK_ORDER[look]
end

--- The Value cell's hover (IR-IS-W4, ruling R8): the vendor price, the auction net "~<net>" (the
--- price after the cut and the deposit, IAU.NetText's form; a loss reads as the dash) when one was
--- compared (the model's, NPC.LiveDrops' `auction`), the chance and the per kill they make (chance x
--- the vendor price, or the net when the verdict's rule says Auction, FU-IS-WORTH). `{ title, rows,
--- hints }`, ISG's cell tip shape.
--- @param d table a NPC.LiveDrops row (`sell`, `auction`, `chance`, `perKill`)
--- @param ctx table (`coin`)
--- @return table
function NC.ValueTip(d, ctx)
    local rows = { { L["Vendor"], coinText(d.sell, ctx) or DASH } }
    local auction = num(d.auction)
    if auction then
        local text = coinText(floor(auction + 0.5), ctx)   -- a loss reads as the dash
        rows[#rows + 1] = { L["Auction"], text and L["~%s"]:format(text) or DASH }
    end
    rows[#rows + 1] = { L["Chance"], NS.ItemSearch.Percent(num(d.chance)) or DASH }
    rows[#rows + 1] = { L["Per kill"], coinText(d.perKill, ctx) or DASH }
    return { title = L["Value"], rows = rows,
        hints = { L["Per kill: the chance times the vendor price, or the auction price after the cut and deposit when the Keep or Sell comparison says Auction."] } }
end

-- A Drops row's cell hovers, built only when hovered (ISG's `cellTips`: a cell key to a tip or to a
-- function of the row answering one), so a creature with hundreds of drops makes no tip at its build.
local DROP_TIPS = { perKill = function(r) return NC.ValueTip(r.drop, r.ctx) end }

-- An item row's Verdict (Skinned into, Rewards; IR-IS-W5): the badge `ctx.badge(id)` answers (the window's
-- NS.NPCSearchBadges.Badge: kept, else worked out now, else pending), as a Drops row's; the dim dash
-- without `ctx.badge`.
local function itemBadge(id, ctx)
    if not (num(id) and type(ctx.badge) == "function") then return textCell(nil), nil end
    local answer, pending = ctx.badge(id)
    return NC.DropBadge({ badge = answer, badgePending = pending == true }, ctx)
end

local function dropRow(d, i, top, byId, nearest, ctx)
    local quest, inLog = dropQuest(d, byId)
    local badgeCell, badgeKey = NC.DropBadge(d, ctx)
    local item = itemCell(d.name, d.quality, d.id)   -- its icon before its name (IR-IS-W4)
    return {
        best = i, id = d.id, itemID = d.id, spot = nearest, questDrop = d.questDrop == true, quality = d.quality,
        worldDrop = d.worldDrop == true,   -- the Drops tab's World drops filter reads it (ItemSearch#13)
        cells = { item = item, chance = chanceCell(d.chance, top),
            quest = textCell(quest and quest.title, inLog and "inLog" or "plain"), badge = badgeCell,
            perKill = textCell(coinText(d.perKill, ctx)) },
        sort = { item = lower(d.name), chance = num(d.chance), quest = lower(quest and quest.title),
            badge = badgeKey, perKill = num(d.perKill),
            quality = num(d.quality), quests = d.questDrop and (inLog and 2 or 1) or 0 },
        tip = { item = d.id },
        cellTips = DROP_TIPS, drop = d, ctx = ctx,
    }
end

-- ── Quests ──────────────────────────────────────────────────────────────────────────────────

-- The model's status as the game's quest mark (NS.ItemSearchTip.QuestMark's keys).
NC.MARK = { log = "log", ready = "ready", done = "done", available = "can", later = "high" }

local STATUS_WORD = { log = L["In your log"], ready = L["Ready to turn in"], done = L["Completed"],
    available = L["Available"], later = L["Too high"] }
local STATUS_TONE = { log = "inLog", ready = "good", done = "muted", later = "red" }

--- A quest's status as the For you column and the quest view's line say it.
--- @param status string|nil NPC.QuestStatus's
--- @return string
function NC.StatusWord(status) return STATUS_WORD[status] or L["Available"] end

local function whyText(q, byItem)
    local rel = q.relation
    if rel == "kill" then return L["Kill it"] end
    if rel == "drop" then
        local it = list(q.items)[1]
        local name = it and byItem[it.id]
        return name and L["Drops %s"]:format(name) or L["Drops an objective"]
    end
    if rel == "gives" then return L["Gives it"] end
    return L["Takes it in"]
end

-- The quest's first named giver and where it stands (its spawn in your zone, else where it mostly stands:
-- ISC.Where, the item Quests tab's giver's), for the Given by column and the row's pin (IR-IS-W5).
local function giverOf(q, me, ctx)
    local info = call(ctx.quest, q.id)
    for _, g in ipairs(type(info) == "table" and list(info.givers) or {}) do
        if type(g) == "table" and g.name then
            local kind = g.kind == "object" and "object" or "npc"
            return g.name, num(g.id) and ISC.Where(call(ctx.spots, kind, g.id), me.mapID, ctx.mapName) or nil
        end
    end
    return nil, nil
end

-- Need's order: what the creature is to the quest (its loot, its kill, it starts it, it ends it).
local NEED_ORDER = { drop = 1, kill = 2, gives = 3, ends = 4 }

-- Need (IR-IS-W5, spec §3.5): the tooltip's words for the quest (NS.NPCSearchTip.QuestNeed), read at call
-- time (the tooltip file loads before this one; a harness without it says the plain relation).
local function needCell(q, why)
    local NT = NS.NPCSearchTip
    if NT and NT.QuestNeed then return textCell(NT.QuestNeed(q)) end
    return textCell(why, "muted")
end

-- The hover row saying why the creature tooltip leaves quest `q` out (ItemSearch#15, IS15-3).
local function hiddenRow(q)
    return { L["Creature tooltip"], q.commonWhy == "always" and L["Hidden: on Always hide these quests"]
        or L["Hidden: a common turn-in"] }
end

-- questRow's tooltip: its rows (level, why, need, for you, then faction, hidden and giver when they
-- apply) and its hints (the giver's pin).
local function questTipRows(q, why, need, status, giver, where)
    local rows = { { L["Level"], num(q.level) and tostring(q.level) or DASH }, { L["Why"], why },
        { L["Need"], need.text }, { L["For you"], status } }
    if q.other then rows[#rows + 1] = { L["Faction"], L["Another faction, race or class"] } end
    if q.common then rows[#rows + 1] = hiddenRow(q) end
    if giver then rows[#rows + 1] = { L["Given by"], ISC.GiverText(giver, where and where.zone) } end
    local hints = {}
    if where and where.spot then hints[1] = L["Click the pin: set a waypoint at the giver"] end
    return rows, hints
end

local function questRow(q, i, me, ctx, byItem)
    local status = q.grouped and q.count > 1 and L["%d repeatables"]:format(q.count) or NC.StatusWord(q.status)
    local title = q.title or L["Quest %d"]:format(q.id)
    local why = whyText(q, byItem)
    local giver, where = giverOf(q, me, ctx)
    local need = needCell(q, why)
    local rows, hints = questTipRows(q, why, need, status, giver, where)
    return {
        best = i, id = q.id, questID = q.id, other = q.other == true, common = q.common == true, state = q.status,
        spot = where and where.spot or nil,
        cells = { quest = { text = title, tone = q.inLog and "inLog" or ISC.LevelTone(q.level, me.level),
                mark = NC.MARK[q.status] or "can" },
            need = need, level = oneLevelCell(q.level, me.level),
            giver = textCell(giver), status = textCell(status, STATUS_TONE[q.status]) },
        sort = { quest = lower(title), level = num(q.level), need = NEED_ORDER[q.relation], giver = lower(giver),
            status = q.status },
        tip = { title = title, rows = rows, hints = hints },
    }
end

-- ── Where, Related, Sells, Trains, Skinned into ─────────────────────────────────────────────

local function whereRow(map, n, i, spots, me, ctx)
    local spot, yards = nearestOn(map, list(spots)[map], ctx)
    local zone = call(ctx.mapName, map) or L["Map %d"]:format(map)
    local near = yards and L["%d yd"]:format(floor(yards + 0.5)) or nil
    return {
        best = i, id = map, spot = spot, here = me.mapID == map,
        cells = { zone = textCell(zone), spawns = textCell(tostring(n)), nearest = textCell(near) },
        sort = { zone = lower(zone), spawns = n, nearest = yards },
        tip = { title = zone, rows = { { L["Spawns"], tostring(n) }, { L["Nearest"], near or DASH } }, hints = {} },
    }
end

local function whereRows(facts, me, ctx)
    local spots = call(ctx.spots, "npc", facts.id)
    local maps = {}
    for map, n in pairs(list(facts.zones)) do
        if num(map) and num(n) then maps[#maps + 1] = { map = map, n = n } end
    end
    table.sort(maps, function(a, b)
        local ha, hb = a.map == me.mapID, b.map == me.mapID
        if ha ~= hb then return ha end
        if a.n ~= b.n then return a.n > b.n end
        return a.map < b.map
    end)
    local out = {}
    for i, m in ipairs(maps) do out[i] = whereRow(m.map, m.n, i, spots, me, ctx) end
    return out
end

local RELATED = { { "questItems", L["Drops your quest items"] }, { "family", L["Same family"] },
    { "sameName", L["Same name"] } }

-- A Related row's spawn, read when the grid first paints its pin (`lazySpot`, IR-IS-W5): the Related tab
-- holds up to some 2,200 rows, so its build reads no creature's spots.
local function relatedSpot(r)
    local where = ISC.Where(call(r.ctx.spots, "npc", r.id), r.me.mapID, r.ctx.mapName)
    return where and where.spot or nil
end

local function relatedRows(related, me, ctx)
    local out = {}
    for g, group in ipairs(RELATED) do
        for _, r in ipairs(list(type(related) == "table" and related[group[1]] or nil)) do
            local detail = textCell(r.itemName and ("%s %s"):format(r.itemName, NS.ItemSearch.Percent(r.chance) or "?") or nil)
            if r.itemName then detail.iconItem = num(r.item) end
            out[#out + 1] = {
                best = #out + 1, id = r.id, npcID = r.id, lazySpot = relatedSpot, ctx = ctx, me = me,
                cells = { why = textCell(group[2], "muted"), creature = ISC.CreatureCell(r.name, r.rank),
                    level = levelCell(r.minLevel, r.maxLevel, me.level), detail = detail },
                sort = { why = g, creature = lower(r.name), level = num(r.minLevel), detail = lower(r.itemName) },
                tip = { title = r.name or L["Creature %d"]:format(r.id), rows = { { L["Why"], group[2] } }, hints = {} },
            }
        end
    end
    return out
end

local TIER_WORD = { L["A recipe you lack"], L["Reagent for your recipes"], L["For your level"] }

-- A limited stock as the Stock column says it: "Limited: 2, back in 60 min".
local function stockText(v)
    if not v.limited then return nil end
    local n = num(v.stock)
    local text = n and L["Limited: %d"]:format(n) or L["Limited"]
    if not num(v.restock) then return text end
    return L["%s, back in %d min"]:format(text, floor(v.restock / 60 + 0.5))
end

local function sellRows(live, ctx)
    local out = {}
    for i, v in ipairs(type(live) == "table" and list(live.rows) or {}) do
        local word = TIER_WORD[v.tier]
        out[i] = {
            best = i, id = v.id, itemID = v.id,
            cells = { item = itemCell(v.name, v.quality, v.id), price = textCell(coinText(v.price, ctx)),
                stack = textCell(num(v.stack) and tostring(v.stack) or nil), stock = textCell(stockText(v)),
                forYou = textCell(word, v.tier == 1 and "good" or "plain") },
            sort = { item = lower(v.name), price = num(v.price), stack = num(v.stack), stock = num(v.stock),
                forYou = v.tier },
            tip = { item = v.id },
        }
    end
    return out
end

-- The player's rank in a spell's skill line, or nil (no line, or a profession they lack).
local function rankOf(s, me)
    if not num(s.skillLine) or type(me.ranks) ~= "table" then return nil end
    return num(me.ranks[s.skillLine])
end

-- What still stands between the player and a spell's skill: a word, or nil when nothing does.
local function skillNeed(s, me)
    if not num(s.skillLine) then return nil end
    local rank = rankOf(s, me)
    if not rank then return L["Not your profession"], 3 end
    if rank < (num(s.skill) or 0) then return L["Skill %d"]:format(s.skill), 2 end
    return nil
end

-- A trainer's spell for the player: its status word, tone and order.
local function spellStatus(s, trains, me)
    if num(s.id) and type(me.knows) == "function" and me.knows(s.id) == true then return L["Known"], "muted", 4 end
    if trains.kind == "class" and num(trains.class) and num(me.class) and trains.class ~= me.class then
        return L["Another class"], "red", 3
    end
    if (num(s.level) or 0) > (num(me.level) or 0) then return L["Level %d"]:format(s.level), "red", 2 end
    local need, order = skillNeed(s, me)
    if need then return need, "red", order end
    return L["Learn now"], "good", 1
end

local function trainRow(s, i, trains, me, ctx)
    local word, tone, order = spellStatus(s, trains, me)
    local rank, skill = rankOf(s, me), num(s.skill)
    local name = s.name or (num(s.id) and L["Spell %d"]:format(s.id)) or DASH
    local makes = num(s.makes)
    local spell = textCell(name)
    -- the spell's icon before its name (IR-IS-W5): a recipe's made item's, else the spell's own
    if makes then spell.iconItem = makes elseif num(s.id) then spell.iconSpell = s.id end
    return {
        best = i, id = s.id, itemID = makes,
        cells = { spell = spell, level = oneLevelCell(s.level, me.level),
            skill = textCell(skill and tostring(skill) or nil, (rank and skill and skill > rank) and "red" or "plain"),
            cost = textCell(coinText(s.cost, ctx)), status = textCell(word, tone) },
        sort = { spell = lower(name), level = num(s.level), skill = skill, cost = num(s.cost), status = order },
        tip = makes and { item = makes } or { title = name, rows = { { L["For you"], word } }, hints = {} },
    }
end

local function trainRows(trains, me, ctx)
    local out = {}
    if type(trains) ~= "table" then return out end
    for i, s in ipairs(list(trains.spells)) do out[i] = trainRow(s, i, trains, me, ctx) end
    return out
end

local function skinRows(facts, ctx)
    local out = {}
    local sk = type(facts.skinning) == "table" and facts.skinning or {}
    local need, yours = num(sk.need), num(sk.yours)
    local text = need and (yours and L["%d (you %d)"]:format(need, yours) or tostring(need)) or nil
    local tone = (need and yours and need > yours) and "red" or "plain"
    local top = topChance(facts.skins)
    for i, s in ipairs(list(facts.skins)) do
        local badge, badgeKey = itemBadge(s.id, ctx)
        out[i] = {
            best = i, id = s.id, itemID = s.id,
            cells = { item = itemCell(s.name, s.quality, s.id), chance = chanceCell(s.chance, top),
                skill = textCell(text, tone), badge = badge },
            sort = { item = lower(s.name), chance = num(s.chance), skill = need, badge = badgeKey },
            tip = { item = s.id },
        }
    end
    return out
end

local function dropRows(facts, me, ctx)
    local byId, out = {}, {}
    for _, q in ipairs(list(facts.quests)) do
        for _, id in ipairs(q.ids or { q.id }) do byId[id] = q end
    end
    local nearest = NC.Nearest(call(ctx.spots, "npc", facts.id), me, ctx)
    local top = topChance(facts.drops)
    for i, d in ipairs(list(facts.drops)) do out[i] = dropRow(d, i, top, byId, nearest, ctx) end
    return out
end

local function questRows(facts, me, ctx)
    local byItem, out = {}, {}
    for _, d in ipairs(list(facts.drops)) do byItem[d.id] = d.name end
    for i, q in ipairs(list(facts.quests)) do out[i] = questRow(q, i, me, ctx, byItem) end
    return out
end

-- Each creature tab's builder: (facts, me, ctx) -> rows in the tab's "best" order.
local CREATURE_TAB = {
    npcDrops = dropRows, npcQuests = questRows, npcWhere = whereRows,
    npcRelated = function(_, me, ctx) return relatedRows(ctx.related, me, ctx) end,
    npcSells = function(facts, _, ctx) return sellRows(facts.vendorLive, ctx) end,
    npcTrains = function(facts, me, ctx) return trainRows(facts.trains, me, ctx) end,
    npcSkins = function(facts, _, ctx) return skinRows(facts, ctx) end,
}

-- The rows a Where build makes: the zone entries that are a map id and a count.
local function whereCount(zones)
    local n = 0
    for map, c in pairs(list(zones)) do
        if num(map) and num(c) then n = n + 1 end
    end
    return n
end

local function relatedCount(related)
    local n = 0
    for _, group in ipairs(RELATED) do n = n + #list(type(related) == "table" and related[group[1]] or nil) end
    return n
end

--- How many rows each creature tab's build would make (IS13-8), from the raw lists' sizes with no row
--- built: `{ [tab key] = n }`, every tab of NS.NPCSearchTabs.ORDER.npc, each the length NC.CreatureTab's
--- answer would have (the tests hold them equal).
--- @param facts table|nil
--- @param ctx table|nil (`related`)
--- @return table
function NC.CreatureCounts(facts, ctx)
    ctx = ctx or {}
    local f = type(facts) == "table" and facts or {}
    local live = type(f.vendorLive) == "table" and f.vendorLive or {}
    local trains = type(f.trains) == "table" and f.trains or {}
    return {
        npcDrops = #list(f.drops), npcQuests = #list(f.quests), npcWhere = whereCount(f.zones),
        npcRelated = type(facts) == "table" and relatedCount(ctx.related) or 0, npcSells = #list(live.rows),
        npcTrains = #list(trains.spells), npcSkins = #list(f.skins),
    }
end

--- One creature tab's rows for `facts` (NS.NPCSearch.Get's, built with every quest kept and marked
--- `other`), in its "best" order; `{}` for no facts or a key that is not a creature tab (IS13-8: the
--- window builds a tab's rows when it is first shown).
--- @param key string a tab of NS.NPCSearchTabs.ORDER.npc
--- @param facts table|nil
--- @param me table|nil
--- @param ctx table|nil
--- @return table
function NC.CreatureTab(key, facts, me, ctx)
    local build = CREATURE_TAB[key]
    if not (build and type(facts) == "table") then return {} end
    return build(facts, me or {}, ctx or {})
end

--- Every creature tab's rows for `facts` at once: `{ npcDrops, npcQuests, npcWhere, npcRelated,
--- npcSells, npcTrains, npcSkins }`, each NC.CreatureTab's.
--- @param facts table|nil
--- @param me table|nil
--- @param ctx table|nil
--- @return table
function NC.Creature(facts, me, ctx)
    local out = {}
    for key in pairs(CREATURE_TAB) do out[key] = NC.CreatureTab(key, facts, me, ctx) end
    return out
end

-- ── the quest view ──────────────────────────────────────────────────────────────────────────

local function personRow(p, role, i, me, ctx)
    local spots = p.kind == "npc" and call(ctx.spots, "npc", p.id) or (p.kind == "object" and call(ctx.spots, "object", p.id))
    local where = ISC.Where(spots or nil, me.mapID, ctx.mapName)
    local name = p.name or (p.kind == "object" and L["Object %d"]:format(p.id) or L["Creature %d"]:format(p.id))
    return {
        best = i, id = p.id, npcID = p.kind == "npc" and p.id or nil, spot = where and where.spot or nil,
        cells = { role = textCell(role, "muted"), name = textCell(name), zone = ISC.ZoneCell(where) },
        sort = { role = role, name = lower(name), zone = lower(where and where.zone) },
        tip = { title = name, rows = { { L["Role"], role } }, hints = {} },
    }
end

local function objectiveRows(obj)
    local out = {}
    local function add(row) row.best = #out + 1; out[#out + 1] = row end
    for _, c in ipairs(list(obj.creatures)) do
        local name = c.name or L["Creature %d"]:format(c.id)
        add({ id = c.id, npcID = c.id, cells = { kind = textCell(L["Kill"]), name = textCell(name),
            dropper = textCell(nil), chance = { pct = DASH, fraction = 0, known = false } },
            sort = { kind = 1, name = lower(name) }, tip = { title = name, rows = { { L["Kind"], L["Kill"] } }, hints = {} } })
    end
    for _, it in ipairs(list(obj.items)) do
        local d = list(it.droppers)
        local first = d[1]
        local top = topChance(d)
        local name = it.name or L["Item %d"]:format(it.id)
        local rows = NC.DropperRows(it)
        if #rows == 0 then rows[1] = { L["Dropped by"], L["No known dropper"] } end
        local nameCell = textCell(name)
        nameCell.iconItem = num(it.id)
        add({ id = it.id, itemID = it.id,
            cells = { kind = textCell(L["Collect"]), name = nameCell,
                dropper = textCell(first and first.name), chance = chanceCell(first and first.chance, top) },
            sort = { kind = 2, name = lower(it.name), dropper = lower(first and first.name), chance = first and num(first.chance) },
            tip = { title = name, rows = rows, hints = { L["Click: show this item"] } } })
    end
    for _, o in ipairs(list(obj.objects)) do
        local name = o.name or L["Object %d"]:format(o.id)
        add({ id = o.id, cells = { kind = textCell(L["Use"]), name = textCell(name), dropper = textCell(nil),
            chance = { pct = DASH, fraction = 0, known = false } },
            sort = { kind = 3, name = lower(name) }, tip = { title = name, rows = { { L["Kind"], L["Use"] } }, hints = {} } })
    end
    return out
end

--- An item objective's droppers as tooltip rows: "<name>: <chance>" each, most likely first.
--- @param it table a quest view objective item (`droppers`)
--- @return table `{ { label, value } }`
function NC.DropperRows(it)
    local out = {}
    for _, d in ipairs(list(type(it) == "table" and it.droppers or nil)) do
        out[#out + 1] = { d.name or L["Creature %d"]:format(d.id), NS.ItemSearch.Percent(d.chance) or L["rate unknown"] }
    end
    return out
end

local function rewardRows(rw, ctx)
    local out = {}
    if type(rw) ~= "table" then return out end
    local function add(kind, cell, order, itemID, tip)
        local badge, badgeKey = textCell(nil), nil
        if itemID then
            cell.iconItem = itemID
            badge, badgeKey = itemBadge(itemID, ctx)
        end
        out[#out + 1] = { best = #out + 1, id = itemID, itemID = itemID,
            cells = { kind = textCell(kind, "muted"), reward = cell, badge = badge },
            sort = { kind = order, reward = lower(cell.text), badge = badgeKey }, tip = tip }
    end
    local money = coinText(rw.money, ctx)
    if money then add(L["Money"], textCell(money), 1, nil, { title = L["Money"], rows = { { L["Reward"], money } }, hints = {} }) end
    if num(rw.xp) and rw.xp > 0 then
        local xp = L["%d experience"]:format(rw.xp)
        add(L["Experience"], textCell(xp), 2, nil, { title = L["Experience"], rows = { { L["Reward"], xp } }, hints = {} })
    end
    for _, it in ipairs(list(rw.choice)) do add(L["You choose"], textCell(it.name or L["Item %d"]:format(it.id)), 3, it.id, { item = it.id }) end
    for _, it in ipairs(list(rw.fixed)) do add(L["You get"], textCell(it.name or L["Item %d"]:format(it.id)), 4, it.id, { item = it.id }) end
    return out
end

local function peopleRows(q, me, ctx)
    local out = {}
    for _, p in ipairs(list(q.givers)) do out[#out + 1] = personRow(p, L["Gives it"], #out + 1, me, ctx) end
    for _, p in ipairs(list(q.enders)) do out[#out + 1] = personRow(p, L["Takes it in"], #out + 1, me, ctx) end
    return out
end

-- Each quest tab's builder: (q, me, ctx) -> rows.
local QUEST_TAB = {
    questPeople = peopleRows,
    questObjectives = function(q) return objectiveRows(type(q.objectives) == "table" and q.objectives or {}) end,
    questRewards = function(q, _, ctx) return rewardRows(q.rewards, ctx) end,
}

--- How many rows each quest tab's build would make (IS13-8), with no row built: `{ [tab key] = n }`.
--- Money counts once it is above 0 and experience once above 0, as rewardRows draws them.
--- @param q table|nil
--- @return table
function NC.QuestCounts(q)
    local f = type(q) == "table" and q or {}
    local obj = type(f.objectives) == "table" and f.objectives or {}
    local rw = type(f.rewards) == "table" and f.rewards or {}
    local extra = ((num(rw.money) or 0) > 0 and 1 or 0) + ((num(rw.xp) or 0) > 0 and 1 or 0)
    return {
        questPeople = #list(f.givers) + #list(f.enders),
        questObjectives = #list(obj.creatures) + #list(obj.items) + #list(obj.objects),
        questRewards = extra + #list(rw.choice) + #list(rw.fixed),
    }
end

--- One quest tab's rows for `q` (NS.NPCSearch.Quest's facts); `{}` for no quest or another key.
--- @param key string a tab of NS.NPCSearchTabs.ORDER.quest
--- @param q table|nil
--- @param me table|nil
--- @param ctx table|nil
--- @return table
function NC.QuestTab(key, q, me, ctx)
    local build = QUEST_TAB[key]
    if not (build and type(q) == "table") then return {} end
    return build(q, me or {}, ctx or {})
end

--- The quest view's tabs' rows for `q` (NS.NPCSearch.Quest's facts) at once: `{ questPeople,
--- questObjectives, questRewards }`, each NC.QuestTab's.
--- @param q table|nil
--- @param me table|nil
--- @param ctx table|nil
--- @return table
function NC.Quest(q, me, ctx)
    local out = {}
    for key in pairs(QUEST_TAB) do out[key] = NC.QuestTab(key, q, me, ctx) end
    return out
end
