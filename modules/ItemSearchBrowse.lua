local _, NS = ...
-- modules/ItemSearchBrowse.lua — the window's search over creatures and quests, the pure half (NPC
-- Search, ItemSearch#10; the run's spec, Ka0sAddonsCommonTasks docs/2026-12-18-NPC_SEARCH/03_SPEC.md §5,
-- mockup boards NPCWindow and NPCTabs). The item search is modules/ItemSearchView.lua's and does not
-- change; this file adds the two other groups the one search box finds, and the words the left pane's
-- group headers and the creature and quest panes show. No client call and no setting read here:
-- every input arrives in `ctx`, so a case drives it with invented values.
--
-- THE GROUPS. The box's text finds items (ISV.Matches), creatures (the reader's SearchNPCs) and quests
-- (SearchQuests), each switchable (window.searchNPCs, window.searchQuests; on by default). A creature
-- or quest search runs only while ForeverDB is loaded (a read never loads it) and only for a name of
-- two characters or more or an id (SearchNPCs' and SearchQuests' own rules: digits alone match that
-- id first). A reader without the members (test mode's canned one, an older payload) answers none.
-- The left pane shows group headers only while a creature or quest group has rows, so a search that
-- finds items alone looks as it always did ("Matches · n").

NS.ItemSearchBrowse = NS.ItemSearchBrowse or {}
local B   = NS.ItemSearchBrowse
local ISV = NS.ItemSearchView
local L   = NS.L

local function num(v)
    if type(v) == "number" and v == v then return v end
    return nil
end

local function list(v)
    if type(v) == "table" then return v end
    return {}
end

--- The left pane's groups, in order, and the subject kind each one opens.
B.GROUPS = { "items", "creatures", "quests" }
B.KIND = { items = "item", creatures = "npc", quests = "quest" }
B.TITLE = { items = L["Items"], creatures = L["Creatures"], quests = L["Quests"] }

--- Each group's Sort words: Best match, Name, and the group's own id.
B.SORT_LABEL = {
    items = ISV.MATCH_SORT_LABEL,
    creatures = { best = L["Best match"], name = L["Name"], id = L["Creature id"] },
    quests = { best = L["Best match"], name = L["Name"], id = L["Quest id"] },
}

-- The reader's member `name`, called with the query and the limit; {} when it has none.
local function search(db, name, text, limit)
    local fn = type(db) == "table" and db[name] or nil
    if type(fn) ~= "function" then return {} end
    return list(fn(text, limit))
end

local function creatureRow(r)
    return { id = r.id, name = r.name, subname = r.subname, minLevel = num(r.minLevel), maxLevel = num(r.maxLevel),
        rank = num(r.rank) }
end

local function questRow(r)
    return { id = r.id, name = r.title, level = num(r.level), minLevel = num(r.minLevel) }
end

local function wanted(ctx, q)
    return ctx.state == "loaded" and type(ctx.db) == "table" and (q.kind == "id" or q.kind == "name")
end

--- The creatures the box's text finds: `{ { id, name, subname, minLevel, maxLevel, rank } }`, a new
--- array in SearchNPCs' order. `ctx`: `{ state, db, limit, on }` (`on` false: the switch is off).
--- @param text string|nil
--- @param ctx table
--- @return table
function B.Creatures(text, ctx)
    ctx = ctx or {}
    local q = ISV.Classify(text)
    local out = {}
    if ctx.on == false or not wanted(ctx, q) then return out end
    for _, r in ipairs(search(ctx.db, "SearchNPCs", q.kind == "id" and tostring(q.id) or q.query, ctx.limit)) do
        if type(r) == "table" and num(r.id) then out[#out + 1] = creatureRow(r) end
    end
    return out
end

--- The quests the box's text finds: `{ { id, name, level, minLevel } }` (`name` the quest's title), a
--- new array in SearchQuests' order. `ctx` as B.Creatures'.
--- @param text string|nil
--- @param ctx table
--- @return table
function B.Quests(text, ctx)
    ctx = ctx or {}
    local q = ISV.Classify(text)
    local out = {}
    if ctx.on == false or not wanted(ctx, q) then return out end
    for _, r in ipairs(search(ctx.db, "SearchQuests", q.kind == "id" and tostring(q.id) or q.query, ctx.limit)) do
        if type(r) == "table" and num(r.id) then out[#out + 1] = questRow(r) end
    end
    return out
end

--- Every creature and every quest a reader lists for an empty query, as B.Creatures' and B.Quests'
--- rows: test mode's canned reader answers its whole set (the window's test set lists it, as it lists
--- every canned item); ForeverDB's own reader answers none for a query under two characters.
--- @param db table|nil the reader
--- @param limit number|nil
--- @return table creatures, table quests
function B.Everything(db, limit)
    local creatures, quests = {}, {}
    for _, r in ipairs(search(db, "SearchNPCs", "", limit)) do
        if type(r) == "table" and num(r.id) then creatures[#creatures + 1] = creatureRow(r) end
    end
    for _, r in ipairs(search(db, "SearchQuests", "", limit)) do
        if type(r) == "table" and num(r.id) then quests[#quests + 1] = questRow(r) end
    end
    return creatures, quests
end

--- Whether the left pane groups its matches: a creature or a quest group has rows.
--- @param lists table `{ items, creatures, quests }`
--- @return boolean
function B.Grouped(lists)
    return #list(lists.creatures) > 0 or #list(lists.quests) > 0
end

--- The text at a match row's right: a creature's level range, a quest's level, nil for an item.
--- @param group string
--- @param r table
--- @return string|nil
function B.RightText(group, r)
    if group == "creatures" then return ISV.LevelText(r.minLevel, r.maxLevel) end
    if group == "quests" and num(r.level) and r.level > 0 then return tostring(r.level) end
    return nil
end

--- A creature or quest row's name, or its stand-in ("Creature 12", "Quest 34").
--- @param group string
--- @param r table
--- @return string
function B.NameText(group, r)
    if type(r.name) == "string" and r.name ~= "" then return r.name end
    if group == "quests" then return L["Quest %d"]:format(r.id) end
    return L["Creature %d"]:format(r.id)
end

-- ── the creature and quest panes' words ─────────────────────────────────────────────────────

--- The creature pane's line: `Level a–b · rank · Hostile · zone · N spawns · id N`, each part where
--- known (`extra`: `{ reaction, zone }`, the frame edge's reads: NS.NPCSearchCells' Reaction and
--- MainZone).
--- @param facts table NS.NPCSearch's facts (`id`, `npc`, `rankWord`, `spawns`)
--- @param extra table|nil
--- @return string
function B.CreatureLine(facts, extra)
    local parts = {}
    local n = type(facts.npc) == "table" and facts.npc or {}
    extra = extra or {}
    local level = ISV.LevelText(n.minLevel, n.maxLevel)
    if level then parts[#parts + 1] = L["Level %s"]:format(level) end
    if n.name and facts.rankWord then parts[#parts + 1] = facts.rankWord end
    if n.name and extra.reaction then parts[#parts + 1] = extra.reaction end
    if extra.zone then parts[#parts + 1] = extra.zone end
    local spawns = num(facts.spawns) or 0
    if spawns > 0 then parts[#parts + 1] = L["%d spawns"]:format(spawns) end
    parts[#parts + 1] = L["id %d"]:format(facts.id)
    return table.concat(parts, " · ")
end

local FACTION_ONLY = { A = L["Alliance only"], H = L["Horde only"] }
local STATUS_WORD = { log = L["In your log"], ready = L["Ready to turn in"], done = L["Completed"],
    available = L["Available"], later = L["Too high"] }

--- The quest pane's line: `Level N · Requires level M · Alliance only · In your log · id N`, each part
--- where known: the level, the minimum level, the one faction that takes it, the player's status
--- (NS.NPCSearch.QuestStatus's word; "In your log" for a quest marked `inLog` with no status) and the id.
--- @param q table NS.NPCSearch.Quest's answer, or `{ id }` for a quest it does not know
--- @return string
function B.QuestLine(q)
    local parts = {}
    if num(q.level) and q.level > 0 then parts[#parts + 1] = L["Level %s"]:format(tostring(q.level)) end
    if num(q.minLevel) and q.minLevel > 0 then parts[#parts + 1] = L["Requires level %d"]:format(q.minLevel) end
    if FACTION_ONLY[q.faction] then parts[#parts + 1] = FACTION_ONLY[q.faction] end
    local status = STATUS_WORD[q.status] or (q.inLog and L["In your log"]) or nil
    if status then parts[#parts + 1] = status end
    parts[#parts + 1] = L["id %d"]:format(q.id)
    return table.concat(parts, " · ")
end
