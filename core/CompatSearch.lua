local _, NS = ...
-- core/CompatSearch.lua — the client reads Search Master makes (DropWatcher#17, Item Search spec §4.2,
-- §4.3): who the player is (race and class ids, for a quest's masks), where a quest stands (in the
-- log, completed), the player's rank in each profession, an item the
-- client has cached, the client's build and the open profession window's recipes and reagents;
-- and the item tooltip's hook and reads (spec §4.4: the post call, the item a post call names, the
-- comparison tooltips, the bound key, Shift, a coin string).
-- modules/ItemSearch.lua, modules/ItemSearchLearn.lua, modules/ItemSearchTip.lua and the window
-- are the callers. Moved from Ka0s Drop Watcher with Item Search (DropWatcher#19).
--
-- THE RULES are core/Compat.lua's: globals read bare at call time, a value that may be secret meets
-- nothing but IsSecret first, a missing API answers its documented absent value and never raises.
--
-- THE CHOICES, from the kit's WoW Forever API set (Ketho's `forever` branch; best-effort, not
-- measured, so each read keeps a second rung where one exists and docs/forever-quirks.md marks them
-- assumed until probed):
--   * a profession's rank: C_SkillInfo's skill list (the set lists it, and not 1.12's
--     GetSkillLineInfo; Skill Master measured its struct on 1.60.1: name, isHeader, rank, skillID,
--     parentSkillLineID), then the professions' ranks (Compat.ProfessionRanks in
--     core/Compat.lua, the one reader of GetProfessions; both clients' sets list it);
--   * a known spell: Compat.SpellKnown (core/Compat.lua, the one reader of the spell
--     namespaces): IsPlayerSpell, then C_SpellBook.IsSpellKnown, then IsSpellKnown;
--   * the profession window: C_TradeSkillUI (WoW Forever draws Retail's ProfessionsFrame), its
--     GetAllRecipeIDs, GetRecipeInfo, GetRecipeSchematic and GetTradeSkillLineForRecipe. A recipe's
--     id is its spell id there, as the shipped table keys it.

NS.Compat = NS.Compat or {}
local Compat = NS.Compat

local function plainString(v)
    if Compat.IsSecret(v) or type(v) ~= "string" then return nil end
    return v
end

local function plainNumber(v)
    if Compat.IsSecret(v) or type(v) ~= "number" or v ~= v then return nil end
    return v
end

-- A positive plain number (an item, quest, spell or skill-line id), or nil.
local function plainId(v)
    v = plainNumber(v)
    return v and v > 0 and v or nil
end

-- A plain table, or nil (a secret or anything else).
local function plainTable(v)
    if Compat.IsSecret(v) or type(v) ~= "table" then return nil end
    return v
end

-- ── who the player is ───────────────────────────────────────────────────────────────────────

--- The player's race and class ids (UnitRace's and Compat.UnitClass's third answers), each nil
--- when the client answers none: the bit positions of a quest's race and class masks. The class is
--- read through Compat.UnitClass, the world read the simulator answers.
--- @return number|nil raceID, number|nil classID
function Compat.PlayerRaceClassIDs()
    local race = type(UnitRace) == "function" and plainId((select(3, UnitRace("player")))) or nil
    local class = plainId((select(3, Compat.UnitClass("player"))))
    return race, class
end

-- The client's playable-race bit (ChrRaces' PlayableRaceBit): the bit of a quest's race mask a race
-- sets. It is the race id - 1 for every playable race but Skyborne's, a WoW Forever client quirk
-- (docs/forever-quirks.md, FU-IS-RACEBIT): High Order Skyborne (95, Alliance) sets bit 32 and its Horde
-- twin (96) bit 33. Evidence, ForeverDB v2026.12.23.306's own qx race masks: of the 1,928 quests whose
-- low bits are Alliance races alone and that carry the qflag A, all 1,928 set bit 32 and none bit 33;
-- of the 1,675 Horde ones (qflag H), all set bit 33 and none bit 32; no mask sets a bit above 33.
local PLAYABLE_RACE_BIT = { [95] = 32, [96] = 33 }

--- The bit (0-based) a race sets in a quest's race mask: Skyborne's own (95 -> 32, 96 -> 33), else
--- the race id - 1; nil for no race id.
--- @param raceID number|nil
--- @return number|nil
function Compat.RaceBit(raceID)
    raceID = plainId(raceID)
    if not raceID then return nil end
    return PLAYABLE_RACE_BIT[raceID] or raceID - 1
end

--- Whether a race or class mask sets `bit` (0-based): true for no mask (nil or 0: any) or no bit.
--- Exact past 2^32 (ForeverDB's race masks reach 2^33): a Lua number is a double, and halving it with
--- floor stays exact up to 2^53.
--- @param mask number|nil
--- @param bit number|nil
--- @return boolean
function Compat.MaskHasBit(mask, bit)
    mask, bit = plainNumber(mask), plainNumber(bit)
    if not mask or mask <= 0 or not bit or bit < 0 then return true end
    return math.floor(mask / 2 ^ bit) % 2 == 1
end

--- The player's side as ForeverDB's `nfac` writes it: "A" (Alliance) or "H" (Horde), from
--- UnitFactionGroup; nil for any other answer (a neutral Pandaren, a secret, no API).
--- @return string|nil
function Compat.PlayerFactionLetter()
    if type(UnitFactionGroup) ~= "function" then return nil end
    local group = plainString((UnitFactionGroup("player")))
    if group == "Alliance" then return "A" end
    if group == "Horde" then return "H" end
    return nil
end

-- ── where the player stands (Item Search feedback spec §3's ranking) ─────────────────────────

-- The client's map types (Enum.UIMapType): Continent 2, Zone 3; a dungeon, micro or orphan map
-- (4 and up) sits under a zone.
local MAP_CONTINENT, MAP_ZONE, MAP_WALK = 2, 3, 8
local continentCache = {}

-- A map's `{ mapType, parentMapID }` (C_Map.GetMapInfo), or nil.
local function mapInfo(mapID)
    local map = C_Map
    if not (plainId(mapID) and type(map) == "table" and type(map.GetMapInfo) == "function") then return nil end
    local info = plainTable(map.GetMapInfo(mapID))
    if not info then return nil end
    return plainNumber(info.mapType), plainId(info.parentMapID)
end

-- Walk up from `mapID` to the first map of type `want` or less; nil when the walk finds none.
local function walkUp(mapID, want)
    for _ = 1, MAP_WALK do
        local mapType, parent = mapInfo(mapID)
        if not mapType then return nil end
        if mapType <= want then return mapType == want and mapID or nil end
        mapID = parent
        if not mapID then return nil end
    end
    return nil
end

--- The continent a map lies on (its first Continent ancestor, or itself), cached per map: maps never
--- move in a session. nil when the client names none.
--- @param mapID number
--- @return number|nil
function Compat.ContinentOf(mapID)
    if not plainId(mapID) then return nil end
    local hit = continentCache[mapID]
    if hit == nil then
        hit = walkUp(mapID, MAP_CONTINENT) or false
        continentCache[mapID] = hit
    end
    return hit or nil
end

--- The player's zone (C_Map.GetBestMapForUnit, a dungeon or micro map walked up to its zone) and
--- that zone's continent; nil for what the client does not answer.
--- @return number|nil zoneMapID, number|nil continentMapID
function Compat.PlayerZone()
    local map = C_Map
    if not (type(map) == "table" and type(map.GetBestMapForUnit) == "function") then return nil, nil end
    local best = plainId(map.GetBestMapForUnit("player"))
    if not best then return nil, nil end
    local zone = walkUp(best, MAP_ZONE) or best
    return zone, Compat.ContinentOf(zone)
end

-- ── quests ──────────────────────────────────────────────────────────────────────────────────

--- Whether a quest is in the player's log: C_QuestLog.GetLogIndexForQuestID answering an index,
--- else C_QuestLog.IsOnQuest; nil for no API or a secret answer.
--- @param questID number
--- @return boolean|nil
function Compat.QuestInLog(questID)
    local ql = C_QuestLog
    if not (plainId(questID) and type(ql) == "table") then return nil end
    if type(ql.GetLogIndexForQuestID) == "function" then
        local index = ql.GetLogIndexForQuestID(questID)
        if Compat.IsSecret(index) then return nil end
        if plainId(index) then return true end
        if type(ql.IsOnQuest) ~= "function" then return false end
    end
    if type(ql.IsOnQuest) == "function" then
        local on = ql.IsOnQuest(questID)
        if Compat.IsSecret(on) then return nil end
        return on == true
    end
    return nil
end

--- Whether the player has completed a quest (C_QuestLog.IsQuestFlaggedCompleted); nil for no API
--- or a secret answer.
--- @param questID number
--- @return boolean|nil
function Compat.QuestDone(questID)
    local ql = C_QuestLog
    if not (plainId(questID) and type(ql) == "table" and type(ql.IsQuestFlaggedCompleted) == "function") then
        return nil
    end
    local done = ql.IsQuestFlaggedCompleted(questID)
    if Compat.IsSecret(done) then return nil end
    return done == true
end

-- One read of a quest-log API, in pcall: its first answer when it is a plain boolean, else nil (no
-- API, an error, a secret or any other shape).
local function plainFlag(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, v = pcall(fn, ...)
    if not ok or Compat.IsSecret(v) or type(v) ~= "boolean" then return nil end
    return v
end

-- The 1.12-style log's complete flag (GetQuestLogIndexByID, then GetQuestLogTitle's sixth answer:
-- 1 complete, -1 failed, nil not yet), where the client has both; nil otherwise.
local function logTitleComplete(questID)
    local indexOf, titleOf = GetQuestLogIndexByID, GetQuestLogTitle
    if type(indexOf) ~= "function" or type(titleOf) ~= "function" then return nil end
    local ok, index = pcall(indexOf, questID)
    if not ok or not plainId(index) then return nil end
    local ok2, _, _, _, _, _, complete = pcall(titleOf, index)
    if not ok2 or Compat.IsSecret(complete) then return nil end
    return complete == 1 or complete == true
end

--- Whether a quest in the player's log is complete and only waits to be turned in (Item Search
--- round 3 spec §4.2, item 13): C_QuestLog.ReadyForTurnIn, then C_QuestLog.IsComplete, then the
--- log entry's complete flag through GetQuestLogIndexByID and GetQuestLogTitle where those exist.
--- The first rung that answers a plain boolean decides; each call is in pcall. Nil for unknown (no
--- API, an error or a secret answer). Which rung answers on WoW Forever is a smoke probe
--- (IS-7's quest probe in docs/smoke-tests.md).
--- @param questID number
--- @return boolean|nil
function Compat.QuestReady(questID)
    if not plainId(questID) then return nil end
    local ql = type(C_QuestLog) == "table" and C_QuestLog or nil
    if ql then
        local ready = plainFlag(ql.ReadyForTurnIn, questID)
        if ready ~= nil then return ready end
        local complete = plainFlag(ql.IsComplete, questID)
        if complete ~= nil then return complete end
    end
    return logTitleComplete(questID)
end

-- The quest ids of C_QuestLog's entries (GetNumQuestLogEntries, GetInfo's `questID` and `isHeader`),
-- into `out`; false when the client has not both.
local function logIDsByInfo(ql, out)
    if type(ql) ~= "table" or type(ql.GetNumQuestLogEntries) ~= "function" or type(ql.GetInfo) ~= "function" then
        return false
    end
    local ok, n = pcall(ql.GetNumQuestLogEntries)
    if not ok or not plainNumber(n) then return false end
    for i = 1, n do
        local ok2, info = pcall(ql.GetInfo, i)
        if ok2 and plainTable(info) and info.isHeader ~= true and plainId(info.questID) then out[info.questID] = true end
    end
    return true
end

-- The same through the 1.12-style log: GetNumQuestLogEntries, then GetQuestLogTitle's eighth answer
-- (the quest id; its fourth, isHeader, skips a header), into `out`; false when the client has not both.
local function logIDsByTitle(out)
    local count, titleOf = GetNumQuestLogEntries, GetQuestLogTitle
    if type(count) ~= "function" or type(titleOf) ~= "function" then return false end
    local ok, n = pcall(count)
    if not ok or not plainNumber(n) then return false end
    for i = 1, n do
        local ok2, _, _, _, header, _, _, _, questID = pcall(titleOf, i)
        if ok2 and header ~= true and header ~= 1 and plainId(questID) then out[questID] = true end
    end
    return true
end

--- The quest ids in the player's log now, a new set `{ [questID] = true }` (NPC Search, ItemSearch#10):
--- C_QuestLog's entries where the client has them, else the 1.12-style log's; headers, secret and
--- non-id answers skipped, each call in pcall. Nil when neither API reads (a caller then asks
--- Compat.QuestInLog per quest).
--- @return table|nil
function Compat.QuestLogIDs()
    local out = {}
    if logIDsByInfo(C_QuestLog, out) or logIDsByTitle(out) then return out end
    return nil
end

-- ── a quest's objectives (IR-IS-T2, ruling R2) ──────────────────────────────────────────────

-- The most objective slots read where the client names no count.
local OBJECTIVES_MAX = 10

-- An objective's text split into its name and counts: "Name: a/b" (the 1.12-style log, "Mangy
-- Wolf slain: 3/10") or "a/b Name" (the modern one); the whole text as the name and no counts else.
local function splitObjective(text)
    local name, have, need = text:match("^(.-):%s*(%d+)%s*/%s*(%d+)%s*$")
    if not name then have, need, name = text:match("^%s*(%d+)%s*/%s*(%d+)%s+(.-)%s*$") end
    if not name or name == "" then return text, nil, nil end
    return name, tonumber(have), tonumber(need)
end

-- One objective, normalized: `{ text, name, type, finished, have, need }` from the rung's plain
-- answers (a secret or a wrong shape is left out), or nil when its text is not a plain string.
local function objective(text, kind, finished, have, need)
    text = plainString(text)
    if not text or text == "" then return nil end
    local name, h, n = splitObjective(text)
    finished = not Compat.IsSecret(finished) and finished or nil
    return { text = text, name = name, type = plainString(kind), finished = finished == true or finished == 1,
        have = plainNumber(have) or h, need = plainNumber(need) or n }
end

-- The first rung: C_QuestLog.GetQuestObjectives' list of `{ text, type, finished, numFulfilled,
-- numRequired }`.
local function objectivesByList(questID)
    local ql = C_QuestLog
    if type(ql) ~= "table" or type(ql.GetQuestObjectives) ~= "function" then return nil end
    local ok, list = pcall(ql.GetQuestObjectives, questID)
    if not ok or not plainTable(list) then return nil end
    local out = {}
    for _, o in ipairs(list) do
        o = plainTable(o)
        local row = o and objective(o.text, o.type, o.finished, o.numFulfilled, o.numRequired)
        if row then out[#out + 1] = row end
    end
    return out
end

-- The second rung: GetQuestObjectiveInfo(questID, i, false) per slot, as many as
-- C_QuestLog.GetNumQuestObjectives names, else until a slot answers no text.
local function objectivesByInfo(questID)
    local info = GetQuestObjectiveInfo
    if type(info) ~= "function" then return nil end
    local ql, n = C_QuestLog, nil
    if type(ql) == "table" and type(ql.GetNumQuestObjectives) == "function" then
        local ok, count = pcall(ql.GetNumQuestObjectives, questID)
        n = ok and plainNumber(count) or nil
    end
    local out = {}
    for i = 1, math.min(n or OBJECTIVES_MAX, OBJECTIVES_MAX) do
        local ok, text, kind, finished, have, need = pcall(info, questID, i, false)
        local row = ok and objective(text, kind, finished, have, need) or nil
        if row then out[#out + 1] = row elseif not n then break end
    end
    return out
end

-- The quest's log index: C_QuestLog.GetLogIndexForQuestID, else GetQuestLogIndexByID; nil else.
local function logIndexOf(questID)
    local ql = C_QuestLog
    local fn = type(ql) == "table" and type(ql.GetLogIndexForQuestID) == "function" and ql.GetLogIndexForQuestID
        or (type(GetQuestLogIndexByID) == "function" and GetQuestLogIndexByID) or nil
    if not fn then return nil end
    local ok, index = pcall(fn, questID)
    return ok and plainId(index) or nil
end

-- The third rung: the 1.12-style leader board, GetNumQuestLeaderBoards(logIndex) and
-- GetQuestLogLeaderBoard(i, logIndex)'s text ("Thick Yeti Fur: 0/10"), type and finished flag.
local function objectivesByBoard(questID)
    local count, board = GetNumQuestLeaderBoards, GetQuestLogLeaderBoard
    if type(count) ~= "function" or type(board) ~= "function" then return nil end
    local index = logIndexOf(questID)
    if not index then return nil end
    local ok, n = pcall(count, index)
    n = ok and plainNumber(n) or nil
    if not n then return nil end
    local out = {}
    for i = 1, math.min(n, OBJECTIVES_MAX) do
        local ok2, text, kind, finished = pcall(board, i, index)
        local row = ok2 and objective(text, kind, finished) or nil
        if row then out[#out + 1] = row end
    end
    return out
end

local OBJECTIVE_RUNGS = {
    { "GetQuestObjectives", objectivesByList },
    { "GetQuestObjectiveInfo", objectivesByInfo },
    { "GetQuestLogLeaderBoard", objectivesByBoard },
}

--- A quest's objectives in the player's log, a new list of `{ text, name, type, finished, have,
--- need }` (`name` the text without its counts; `have`/`need` nil when no rung says), and which rung
--- answered: C_QuestLog.GetQuestObjectives, then GetQuestObjectiveInfo per slot, then the leader
--- board's "Name: a/b" text. The first rung with an objective decides; each call is in pcall and a
--- secret answer is left out. Nil, nil for no quest, no API or no objective anywhere. Which rung
--- answers on WoW Forever is a smoke probe (NS-TIP-15, closing IS-7's open quest probe).
--- @param questID number
--- @return table|nil objectives, string|nil rung
function Compat.QuestObjectives(questID)
    if not plainId(questID) then return nil, nil end
    for _, rung in ipairs(OBJECTIVE_RUNGS) do
        local list = rung[2](questID)
        if list and #list > 0 then return list, rung[1] end
    end
    return nil, nil
end

-- ── what is under the pointer (the Wowhead key, modules/Wowhead.lua) ────────────────────────

--- The frame under the mouse: GetMouseFoci's first (the topmost; both clients' API sets list it, and
--- not the retired GetMouseFocus), or nil when it answers no plain table. The call in pcall.
--- @return table|nil
function Compat.MouseFocus()
    local foci = GetMouseFoci
    if type(foci) ~= "function" then return nil end
    local ok, list = pcall(foci)
    list = ok and plainTable(list) or nil
    return list and plainTable(list[1]) or nil
end

--- The quest a shown tooltip's own data names (GetTooltipData, its type Enum.TooltipDataType.Quest,
--- resolved by name), or nil: a hidden or forbidden tooltip, another data type, no API, a secret.
--- @param tip table|nil
--- @return number|nil
function Compat.TooltipQuestID(tip)
    tip = plainTable(tip)
    if not (tip and type(tip.IsShown) == "function" and type(tip.GetTooltipData) == "function") then return nil end
    if type(tip.IsForbidden) == "function" and tip:IsForbidden() == true then return nil end
    if tip:IsShown() ~= true then return nil end
    local types = plainTable(Enum) and plainTable(Enum.TooltipDataType)
    local questType = types and plainNumber(types.Quest)
    if not questType then return nil end
    local ok, data = pcall(tip.GetTooltipData, tip)
    data = ok and plainTable(data) or nil
    if not (data and plainNumber(data.type) == questType) then return nil end
    return plainId(data.id)
end

-- `f`'s method `name` called in pcall: its first answer, or nil when it has none or raises.
local function ask(f, name)
    local fn = f[name]
    if type(fn) ~= "function" then return nil end
    local ok, v = pcall(fn, f)
    return ok and v or nil
end

--- Whether `f` is a forbidden frame (its IsForbidden answers true): every other method of one raises
--- "attempt to access forbidden object". A plain table with no IsForbidden is not.
--- @param f table
--- @return boolean
function Compat.IsForbiddenFrame(f)
    return type(f) == "table" and ask(f, "IsForbidden") == true
end

-- The 1.12-style quest log's title button `f` (QuestLogTitle<n>, its id the log index): the quest
-- GetQuestLogTitle's eighth answer names, or nil. GetName and GetID in pcall.
local function logTitleQuest(f)
    local name = plainString(ask(f, "GetName"))
    local titleOf = GetQuestLogTitle
    if not (name and name:match("^QuestLogTitle%d+$") and type(titleOf) == "function") then
        return nil
    end
    local index = plainId(ask(f, "GetID"))
    if not index then return nil end
    local ok, _, _, _, header, _, _, _, questID = pcall(titleOf, index)
    if not ok or header == true or header == 1 then return nil end
    return plainId(questID)
end

--- The quest a quest-log entry under the mouse stands for (`f`, Compat.MouseFocus's): a `questID`
--- the entry or its parent carries (Retail's quest log buttons), else the 1.12-style title button's
--- quest; nil for anything else, a forbidden frame among them.
--- @param f table|nil
--- @return number|nil
function Compat.QuestOfFrame(f)
    f = plainTable(f)
    if not f or Compat.IsForbiddenFrame(f) then return nil end
    local id = plainId(rawget(f, "questID"))
    if id then return id end
    local ok, parent = false, nil
    if type(f.GetParent) == "function" then ok, parent = pcall(f.GetParent, f) end
    id = ok and plainTable(parent) and plainId(rawget(parent, "questID")) or nil
    return id or logTitleQuest(f)
end

-- ── spells and professions ──────────────────────────────────────────────────────────────────

-- Keep the higher of `rank` and what `ranks` already has for `line` (nil: no line).
local function keepRank(ranks, line, rank)
    if line and (not ranks[line] or ranks[line] < rank) then ranks[line] = rank end
end

-- One C_SkillInfo line into `ranks`: its skill line and its parent's, the higher rank kept (no
-- table per line: Search Master reads the ranks on every tooltip hover).
local function addSkillLine(ranks, info)
    if not plainTable(info) or info.isHeader == true then return end
    local rank = plainNumber(info.rank or info.skillRank)
    if not rank then return end
    keepRank(ranks, plainId(info.skillID or info.skillLineID), rank)
    keepRank(ranks, plainId(info.parentSkillLineID), rank)
end

local function ranksFromSkillInfo(ns)
    local n = plainNumber(ns.GetNumSkillLines())
    if not n then return nil end
    local ranks = {}
    for i = 1, n do addSkillLine(ranks, ns.GetSkillLineInfo(i)) end
    return ranks
end

--- The player's rank in each skill line: `{ [skillLineID] = rank }`. A WoW Forever child line also
--- answers under its parent (Leatherworking's child line under 165), so the shipped table's
--- vanilla ids find it. From C_SkillInfo's skill list, else the professions' ranks
--- (Compat.ProfessionRanks, core/Compat.lua's GetProfessions reader); nil for neither.
--- @return table|nil
function Compat.SkillLineRanks()
    local ns = C_SkillInfo
    if type(ns) == "table" and type(ns.GetNumSkillLines) == "function" and type(ns.GetSkillLineInfo) == "function" then
        local ranks = ranksFromSkillInfo(ns)
        if ranks then return ranks end
    end
    return Compat.ProfessionRanks()
end

-- ── items and the client ────────────────────────────────────────────────────────────────────

--- An item the client has cached, by id: `{ id, name, link, quality, itemLevel, requiredLevel, icon,
--- classID, subclassID, equipLoc, sellPrice, bindType }` from C_Item.GetItemInfo (returns 1 to 5, 9
--- to 14; `sellPrice` in copper, 0 for an item no vendor buys; `bindType` 4 a quest item; the round 3
--- spec §4.5's verdict reads those two); nil while it is not cached, for a secret answer or no API.
--- @param itemID number
--- @return table|nil
function Compat.ItemInfoByID(itemID)
    local item = C_Item
    if not (plainId(itemID) and type(item) == "table" and type(item.GetItemInfo) == "function") then return nil end
    local name, link, quality, itemLevel, reqLevel, _, _, stackCount, equipLoc, icon, sellPrice, classID,
        subclassID, bindType = item.GetItemInfo(itemID)
    name = plainString(name)
    if not name then return nil end
    return {
        id = itemID, name = name, link = plainString(link), quality = plainNumber(quality),
        itemLevel = plainNumber(itemLevel), requiredLevel = plainNumber(reqLevel),
        icon = plainNumber(icon) or plainString(icon), classID = plainNumber(classID),
        subclassID = plainNumber(subclassID), equipLoc = plainString(equipLoc), sellPrice = plainNumber(sellPrice),
        bindType = plainNumber(bindType), stackCount = plainNumber(stackCount),
    }
end

--- Whether the client has loaded item `itemID`'s data, asked WITHOUT making it load it
--- (C_Item.IsItemDataCachedByID): true or false, or nil where the client has no such API and so
--- cannot say short of a GetItemInfo, which on WoW Forever loads an unloaded item and fires
--- GET_ITEM_INFO_RECEIVED for it (FU-IS-FLOOD: a creature's ~750 drops read that way fired ~750 of
--- them in one frame, and other addons' handlers of the event made a 300 to 400 ms hitch).
--- @param itemID number
--- @return boolean|nil
function Compat.ItemLoaded(itemID)
    local item = C_Item
    if not (plainId(itemID) and type(item) == "table" and type(item.IsItemDataCachedByID) == "function") then
        return nil
    end
    return item.IsItemDataCachedByID(itemID) == true
end

--- Compat.ItemInfoByID's answer for an item the client has ALREADY loaded, never making it load one
--- (FU-IS-FLOOD): nil while Compat.ItemLoaded says not loaded, and nil where it cannot say (no
--- IsItemDataCachedByID): a caller then works from ForeverDB's data. For the per-drop reads of a
--- creature's facts; a caller that wants the item loaded asks for it (Compat.RequestItem).
--- @param itemID number
--- @return table|nil
function Compat.LoadedItemInfo(itemID)
    if Compat.ItemLoaded(itemID) ~= true then return nil end
    return Compat.ItemInfoByID(itemID)
end

--- Whether the client has item `itemID`'s data now: Compat.ItemInfoByID would answer it. No table is
--- built (NS-FIX-10: the window's badges ask this of every drop before working one out). Where the
--- client says without loading (Compat.ItemLoaded), an unloaded item answers false with no
--- GetItemInfo, so the ask never loads it (FU-IS-FLOOD); a caller that wants it asks for it.
--- @param itemID number
--- @return boolean
function Compat.ItemCached(itemID)
    local item = C_Item
    if not (plainId(itemID) and type(item) == "table" and type(item.GetItemInfo) == "function") then return false end
    if Compat.ItemLoaded(itemID) == false then return false end
    return plainString((item.GetItemInfo(itemID))) ~= nil
end

--- The client's version and build as one string (`1.60.1.70938`), from GetBuildInfo; nil without
--- it.
--- @return string|nil
function Compat.ClientBuild()
    if type(GetBuildInfo) ~= "function" then return nil end
    local version, build = GetBuildInfo()
    version, build = plainString(version), plainString(build)
    if not version then return nil end
    if build and build ~= "" then return version .. "." .. build end
    return version
end

-- ── the profession window ───────────────────────────────────────────────────────────────────

-- A recipe's skill line: GetTradeSkillLineForRecipe's parent line (a child line's vanilla id),
-- else its own line.
local function recipeSkillLine(ui, recipeID)
    if type(ui.GetTradeSkillLineForRecipe) ~= "function" then return nil end
    local line, _, parent = ui.GetTradeSkillLineForRecipe(recipeID)
    return plainId(parent) or plainId(line)
end

-- Whether a reagent slot is a basic one (Enum.CraftingReagentType.Basic, where the client has it).
local function basicSlot(slot)
    local enum = Enum and Enum.CraftingReagentType
    local basic = type(enum) == "table" and plainNumber(enum.Basic)
    local kind = plainNumber(slot.reagentType)
    return not (basic and kind and kind ~= basic)
end

-- A schematic's basic reagents as `{ [itemID] = count }`, or nil when it names none.
local function reagentsOf(schematic)
    local out, any = {}, false
    for _, slot in ipairs(plainTable(schematic.reagentSlotSchematics) or {}) do
        local reagents = plainTable(slot) and plainTable(slot.reagents)
        local first = reagents and plainTable(reagents[1])
        local item = first and plainId(first.itemID)
        local count = plainId(slot.quantityRequired)
        if item and count and basicSlot(slot) then out[item], any = (out[item] or 0) + count, true end
    end
    return any and out or nil
end

-- One listed recipe as `{ spell, name, skillLine, made, reagents }`, or nil without reagents.
local function recipeRow(ui, recipeID)
    local schematic = type(ui.GetRecipeSchematic) == "function" and plainTable(ui.GetRecipeSchematic(recipeID, false))
    local reagents = schematic and reagentsOf(schematic)
    if not reagents then return nil end
    local info = type(ui.GetRecipeInfo) == "function" and plainTable(ui.GetRecipeInfo(recipeID))
    return {
        spell = recipeID, reagents = reagents, made = plainId(schematic.outputItemID),
        name = plainString(info and info.name) or plainString(schematic.name),
        skillLine = recipeSkillLine(ui, recipeID),
    }
end

--- The recipes the open profession window lists, each `{ spell, name, skillLine, made, reagents =
--- { [itemID] = count } }` (a recipe with no basic reagent left out); `{}` when no window lists any,
--- nil for no C_TradeSkillUI.
--- @return table|nil
function Compat.TradeSkillRecipes()
    local ui = C_TradeSkillUI
    if not (type(ui) == "table" and type(ui.GetAllRecipeIDs) == "function") then return nil end
    local out = {}
    for _, id in ipairs(plainTable(ui.GetAllRecipeIDs()) or {}) do
        local recipeID = plainId(id)
        local row = recipeID and recipeRow(ui, recipeID)
        if row then out[#out + 1] = row end
    end
    return out
end

-- The modifiers a key chord can carry, in the order the hint writes them (owner ruling R11: Ctrl,
-- Alt, Shift, never the client's GetBindingText order, which reads `ALT-CTRL-S` as `Alt-Ctrl-S`).
local MODIFIERS = {
    { key = "CTRL", word = "Ctrl" }, { key = "ALT", word = "Alt" }, { key = "SHIFT", word = "Shift" },
    { key = "META", word = "Meta" },
}

--- A key chord as the hint writes it (pure): its modifiers in Ctrl, Alt, Shift order, then the key
--- as the client names it for display (`nameOf(key)`, GetBindingText's, else the key itself):
--- `ALT-CTRL-S` reads `Ctrl-Alt-S`. Nil for no chord.
--- @param chord string|nil
--- @param nameOf function|nil
--- @return string|nil
function Compat.ChordText(chord, nameOf)
    if type(chord) ~= "string" or chord == "" then return nil end
    local held, parts, base = {}, {}, chord
    for _ = 1, #MODIFIERS do
        local mod, rest = base:match("^(%u+)%-(.+)$")
        if not mod then break end
        local known = false
        for _, m in ipairs(MODIFIERS) do if m.key == mod then known = true end end
        if not known then break end
        held[mod], base = true, rest
    end
    for _, m in ipairs(MODIFIERS) do
        if held[m.key] then parts[#parts + 1] = m.word end
    end
    local name = type(nameOf) == "function" and nameOf(base) or nil
    parts[#parts + 1] = (type(name) == "string" and name ~= "") and name or base
    return table.concat(parts, "-")
end

--- The first key bound to a binding command as the hint writes it (Compat.ChordText: `ALT-CTRL-S`
--- reads `Ctrl-Alt-S`); nil when nothing is bound.
--- @param command string
--- @return string|nil
function Compat.BindingKeyText(command)
    if type(GetBindingKey) ~= "function" then return nil end
    local key = plainString((GetBindingKey(command)))
    if not key or key == "" then return nil end
    local function nameOf(base)
        return type(GetBindingText) == "function" and plainString(GetBindingText(base)) or nil
    end
    return Compat.ChordText(key, nameOf)
end

--- Whether Shift is held (IsShiftKeyDown); false without it.
--- @return boolean
function Compat.ShiftDown()
    return type(IsShiftKeyDown) == "function" and IsShiftKeyDown() == true
end

--- Whether the modifier a "show it with" setting names is held: "always" (or any unknown word)
--- always is; "shift", "ctrl" and "alt" read the client's key state (false without the API).
--- @param which string|nil
--- @return boolean
function Compat.ModifierDown(which)
    if which == "shift" then return Compat.ShiftDown() end
    if which == "ctrl" then return type(IsControlKeyDown) == "function" and IsControlKeyDown() == true end
    if which == "alt" then return type(IsAltKeyDown) == "function" and IsAltKeyDown() == true end
    return true
end

-- The coins drawn by hand (R5-DW-11): the client's MoneyFrame icons, which both clients ship, each
-- after its count, an empty denomination left out and nothing at all read as 0 copper.
local COIN = "|TInterface\\MoneyFrame\\UI-%sIcon:0:0:2:0|t"
local COINS = { { 10000, COIN:format("Gold") }, { 100, COIN:format("Silver") }, { 1, COIN:format("Copper") } }

local function handCoins(copper)
    copper = math.floor(copper)
    local out
    for _, c in ipairs(COINS) do
        local n = math.floor(copper / c[1])
        copper = copper - n * c[1]
        if n > 0 then out = (out and (out .. " ") or "") .. n .. c[2] end
    end
    return out or ("0" .. COINS[3][2])
end

-- The client's own coin string: C_CurrencyInfo's, else a bare global where one exists. Neither
-- client has the bare GetCoinTextureString (BankLedger's probe P9), which is why "Sells for 30"
-- read as a bare number before R5-DW-11.
local function clientCoins(copper)
    local ci = C_CurrencyInfo
    local fn = type(ci) == "table" and ci.GetCoinTextureString or nil
    if type(fn) ~= "function" and type(GetCoinTextureString) == "function" then fn = GetCoinTextureString end
    if type(fn) ~= "function" then return nil end
    local ok, text = pcall(fn, copper)
    text = ok and plainString(text) or nil
    return text ~= "" and text or nil
end

--- An amount of copper with gold, silver and copper coins (R5-DW-11): the client's coin string when
--- it has one, else the coins drawn by hand from the MoneyFrame icons (`1<silver> 20<copper>`).
--- Part of a copper is dropped, a debt keeps its sign in front (`-5<copper>`, R5-REV), and an
--- empty client string falls back to the drawn coins. Nil only for no amount.
--- @param copper number
--- @return string|nil
function Compat.CoinText(copper)
    copper = plainNumber(copper)
    if not copper then return nil end
    if copper < 0 then return "-" .. Compat.CoinText(-copper) end
    copper = math.floor(copper)
    return clientCoins(copper) or handCoins(copper)
end

--- A day as the Sold by tab writes it (`2026-11-26`), from the client's date(); nil for no time or
--- no API.
--- @param t number|nil time()
--- @return string|nil
function Compat.DateText(t)
    t = plainNumber(t)
    if not t or type(date) ~= "function" then return nil end
    local ok, text = pcall(date, "%Y-%m-%d", t)
    return ok and plainString(text) or nil
end

-- ── the Search Master window and its key (spec §4.5, §4.6) ────────────────────────────────────

--- A map's name (C_Map.GetMapInfo(mapID).name); nil for no API, no such map or a secret answer.
--- @param mapID number
--- @return string|nil
function Compat.MapName(mapID)
    local map = C_Map
    if not (plainId(mapID) and type(map) == "table" and type(map.GetMapInfo) == "function") then return nil end
    local info = plainTable(map.GetMapInfo(mapID))
    return info and plainString(info.name) or nil
end

-- TomTom (TomTomLoaded, AddTomTomWaypoint) is LibKa0s-WaypointArrow-1.0's since LibKa0s#141: TomTom told
-- by its folder name, its AddWaypoint under pcall (modules/ItemSearchWaypoint.lua reads them).

--- Ask the client to load an item's data (C_Item.RequestLoadItemDataByID). True when asked.
--- @param itemID number
--- @return boolean
function Compat.RequestItem(itemID)
    local item = C_Item
    if not (plainId(itemID) and type(item) == "table" and type(item.RequestLoadItemDataByID) == "function") then
        return false
    end
    item.RequestLoadItemDataByID(itemID)
    return true
end

--- An item class's and subclass's names (C_Item.GetItemClassInfo / GetItemSubClassInfo), each nil
--- where the client names none.
--- @param classID number|nil
--- @param subclassID number|nil
--- @return string|nil className, string|nil subclassName
function Compat.ItemClassNames(classID, subclassID)
    local item = C_Item
    classID, subclassID = plainNumber(classID), plainNumber(subclassID)
    if not (classID and type(item) == "table") then return nil, nil end
    local class = type(item.GetItemClassInfo) == "function" and plainString(item.GetItemClassInfo(classID)) or nil
    local sub = subclassID and type(item.GetItemSubClassInfo) == "function"
        and plainString(item.GetItemSubClassInfo(classID, subclassID)) or nil
    return class, sub
end

--- An item quality's name (the client's ITEM_QUALITY<n>_DESC global), or nil.
--- @param quality number|nil
--- @return string|nil
function Compat.QualityName(quality)
    quality = plainNumber(quality)
    if not quality then return nil end
    return plainString(_G["ITEM_QUALITY" .. quality .. "_DESC"])
end

-- ── the key binding's one-time default (spec §4.6) ──────────────────────────────────────────

--- The command bound to `key` now (GetBindingAction), "" for a free key; nil without the API.
--- @param key string
--- @return string|nil
function Compat.BindingAction(key)
    if type(GetBindingAction) ~= "function" or type(key) ~= "string" then return nil end
    local action = GetBindingAction(key)
    if Compat.IsSecret(action) then return nil end
    return type(action) == "string" and action or ""
end

--- Whether `command` has any key bound (GetBindingKey); nil without the API.
--- @param command string
--- @return boolean|nil
function Compat.HasBinding(command)
    if type(GetBindingKey) ~= "function" then return nil end
    local key = plainString((GetBindingKey(command)))
    return key ~= nil and key ~= ""
end

--- Bind `key` to `command` and save the set in force (SetBinding, then
--- SaveBindings(GetCurrentBindingSet())). True when both ran; out of combat only (the caller asks).
--- @param key string
--- @param command string
--- @return boolean
function Compat.BindKey(key, command)
    if not (type(SetBinding) == "function" and type(SaveBindings) == "function"
        and type(GetCurrentBindingSet) == "function") then
        return false
    end
    if not SetBinding(key, command) then return false end
    SaveBindings(GetCurrentBindingSet())
    return true
end

--- Every key bound to `command` (GetBindingKey answers up to two), {} for none; nil without the API.
--- @param command string
--- @return string[]|nil
function Compat.BindingKeys(command)
    if type(GetBindingKey) ~= "function" then return nil end
    local out = {}
    for _, answer in ipairs({ GetBindingKey(command) }) do
        local key = plainString(answer)
        if key and key ~= "" then out[#out + 1] = key end
    end
    return out
end

--- Bind `key` to `command` without saving (SetBinding); the caller saves once with SaveBindingSet.
--- True when it ran; out of combat only (the caller asks).
--- @param key string
--- @param command string
--- @return boolean
function Compat.SetKey(key, command)
    if type(SetBinding) ~= "function" then return false end
    return SetBinding(key, command) and true or false
end

--- Save the binding set in force (SaveBindings(GetCurrentBindingSet())). True when it ran.
--- @return boolean
function Compat.SaveBindingSet()
    if not (type(SaveBindings) == "function" and type(GetCurrentBindingSet) == "function") then return false end
    SaveBindings(GetCurrentBindingSet())
    return true
end

-- ── the merchant window (round 3 spec §4.4: the prices Search Master records) ───────────────

-- One call in pcall: its answers, or nothing on an error or without the function.
local function tryCall(fn, ...)
    if type(fn) ~= "function" then return false end
    return pcall(fn, ...)
end

--- The npc id of the merchant the player has open: the creature id in Compat.UnitGUID("npc")
--- ("Creature-0-<server>-<instance>-<zone>-<npcID>-<spawn>", and "Vehicle-" alike). Nil for no
--- merchant, a GUID of another kind (a player, an object), a secret, an error or no API: such a visit
--- is not recorded.
--- @return number|nil
function Compat.MerchantNpcID()
    local ok, guid = pcall(Compat.UnitGUID, "npc")
    if not ok then return nil end
    return Compat.CreatureIDFromGUID(guid)
end

-- One merchant slot's price, quantity and whether it costs something else than copper: from
-- C_MerchantFrame.GetItemInfo's table where the client has it, else GetMerchantItemInfo's answers.
local function slotInfo(i)
    local mf = C_MerchantFrame
    if type(mf) == "table" and type(mf.GetItemInfo) == "function" then
        local ok, info = pcall(mf.GetItemInfo, i)
        info = ok and plainTable(info) or nil
        if not info then return nil end
        return plainNumber(info.price), plainNumber(info.stackCount), info.hasExtendedCost == true
    end
    local ok, _, _, price, quantity, _, _, _, extended = tryCall(GetMerchantItemInfo, i)
    if not ok then return nil end
    return plainNumber(price), plainNumber(quantity), extended == true
end

--- What the open merchant sells for copper: `{ { item, price, quantity } }`, price in copper for
--- `quantity` (the stack the slot sells). A slot with an extended cost and no copper price (a token
--- vendor's) is left out, as is one the client does not answer plainly. `{}` with no merchant open.
--- @return table
function Compat.MerchantItems()
    local out = {}
    local ok, n = tryCall(GetMerchantNumItems)
    n = ok and plainNumber(n) or nil
    for i = 1, n or 0 do
        local okID, item = tryCall(GetMerchantItemID, i)
        item = okID and plainId(item) or nil
        local price, quantity, extended = slotInfo(i)
        if item and price and price >= 0 and not (extended and price == 0) then
            out[#out + 1] = { item = item, price = price, quantity = (quantity and quantity > 0) and quantity or 1 }
        end
    end
    return out
end

-- ── Auctionator's prices (R5-DW-13) ─────────────────────────────────────────────────────────

-- Auctionator's public API table (Auctionator.API.v1, its Source/API/v1/), or nil while the addon
-- is not loaded. Optional (`## OptionalDeps`): nothing else of Auctionator is read.
local function auctionatorAPI()
    local a = Auctionator
    if Compat.IsSecret(a) or type(a) ~= "table" then return nil end
    local api = type(a.API) == "table" and a.API.v1 or nil
    return type(api) == "table" and api or nil
end

--- Whether Auctionator is loaded with the price reads Search Master asks (its public API v1's
--- GetAuctionPriceByItemLink or GetAuctionPriceByItemID).
--- @return boolean
function Compat.AuctionatorLoaded()
    local api = auctionatorAPI()
    return api ~= nil and (type(api.GetAuctionPriceByItemLink) == "function"
        or type(api.GetAuctionPriceByItemID) == "function")
end

-- A positive plain price from one of the API's reads under pcall, or nil.
local function askPrice(fn, key)
    if type(fn) ~= "function" or key == nil then return nil end
    local ok, v = pcall(fn, NS.Constants.ITEM_SEARCH.AUCTION.CALLER, key)
    v = ok and plainNumber(v) or nil
    return v and v > 0 and v or nil
end

--- The item link a tooltip post call's data carries (`data.hyperlink`), the hovered variant with its
--- item level, suffix and bonuses, or nil for a missing, non-string or secret one (IS-39: the badge
--- judges and prices this link, not the base item rebuilt from the id). Reads that one field alone.
--- @param data table|nil
--- @return string|nil
function Compat.PlainLink(data)
    if type(data) ~= "table" or Compat.IsSecret(data) then return nil end
    local link = plainString(data.hyperlink)
    return link and link:find("item:", 1, true) and link or nil
end

--- The price a unit of the item last sold for on the auction house as Auctionator scanned it, in
--- copper: Auctionator.API.v1.GetAuctionPriceByItemLink on `link` (it tells item levels and suffixes
--- apart), else GetAuctionPriceByItemID on `itemID`. Nil without Auctionator, before its database
--- loads, with no scan of the item, or on an error (both reads run under pcall, as everywhere).
--- @param link string|nil
--- @param itemID number|nil
--- @return number|nil
function Compat.AuctionPrice(link, itemID)
    local api = auctionatorAPI()
    if not api then return nil end
    return askPrice(api.GetAuctionPriceByItemLink, plainString(link))
        or askPrice(api.GetAuctionPriceByItemID, plainId(itemID))
end
