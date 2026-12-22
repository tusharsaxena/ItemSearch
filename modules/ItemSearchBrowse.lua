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
-- The left pane shows one group at a time, under the search tabs (Items, NPCs, Quests, each with its
-- count: R6, Ka0sAddonsCommonTasks docs/2026-12-21-IS_REDESIGN_LK140/03_SPEC.md §3.2).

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

-- ── the search tabs (R6, LibKa0s#156) ───────────────────────────────────────────────────────

--- Each search tab's word, under the search box: Items, NPCs, Quests.
B.TAB_TITLE = { items = L["Items"], creatures = L["NPCs"], quests = L["Quests"] }

--- The ForeverDB index each tab's search reads (the library's IndexReady names), for "Indexing...".
B.INDEX = { items = "itemNames", creatures = "npcNames", quests = "questTitles" }

--- A tab's label: its word, and its count once its search ran ("Items 12"); the word alone before.
--- @param group string
--- @param n number|nil
--- @return string
function B.TabLabel(group, n)
    if num(n) then return L["%s %d"]:format(B.TAB_TITLE[group], n) end
    return B.TAB_TITLE[group]
end

--- Which tab a new query opens: the open one while it has rows (or `holding[open]`: its index is still
--- building, so its rows are still to come), else the first in order with rows; the open one again when
--- none has. `counts[group]` is the group's row count, nil while its search has not run (so the answer
--- waits: nil), false for a group switched off. Answers the tab, or nil while the answer must wait.
--- @param open string
--- @param counts table
--- @param holding table|nil
--- @return string|nil
function B.PickTab(open, counts, holding)
    if (num(counts[open]) or 0) > 0 or (holding and holding[open]) then return open end
    for _, group in ipairs(B.GROUPS) do
        local n = counts[group]
        if n == nil then return nil end
        if n and n > 0 then return group end
    end
    return open
end

--- Whether a tab's search is waiting on its ForeverDB index (the library's IndexReady answers
--- `false, "pending"`: a host steps the build and it is not built yet): the list says "Indexing..."
--- and the search runs again once it is ready. A reader without IndexReady (test mode's canned one)
--- never waits.
--- @param db table|nil the reader
--- @param group string
--- @return boolean
function B.Indexing(db, group)
    local fn = type(db) == "table" and db.IndexReady or nil
    if type(fn) ~= "function" then return false end
    local ready, reason = fn(B.INDEX[group])
    return ready == false and reason == "pending"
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

--- A creature or quest tab's note when it lists nothing (ISV.NoteText's words), or nil: "short" (one
--- letter), ForeverDB's state while it is not loaded ("loading", "failed", "missing"), "indexing"
--- (`ctx.indexing`: its index is still building) or "noCreature" / "noQuest". `ctx`: B.Creatures' plus
--- `indexing`; nil while the switch is off or the box is empty.
--- @param group string "creatures" | "quests"
--- @param rows table
--- @param text string|nil
--- @param ctx table
--- @return string|nil
function B.GroupNote(group, rows, text, ctx)
    if ctx.on == false or #rows > 0 then return nil end
    local q = ISV.Classify(text)
    if q.kind == "short" then return "short" end
    if q.kind ~= "name" and q.kind ~= "id" then return nil end
    if ctx.state ~= "loaded" then
        return (ctx.state == "loading" or ctx.state == "failed") and ctx.state or "missing"
    end
    if ctx.indexing then return "indexing" end
    return group == "quests" and "noQuest" or "noCreature"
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

--- The creature pane's line: `Level a–b · rank · Hostile · Worth per kill: X · zone · N spawns · id N`,
--- each part where known (`extra`: `{ reaction, zone, worth }`, the frame edge's reads: NS.NPCSearchCells'
--- Reaction and MainZone, and NS.NPCSearchPane.WorthText's words: the header's one facts line carries
--- the worth since IR-IS-W5, spec §3.5). The worth comes before the zone (IR-IS-REV): the line never
--- wraps, and at the window's 900 px minimum a long zone name ellipsises its tail.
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
    if extra.worth then parts[#parts + 1] = extra.worth end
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
