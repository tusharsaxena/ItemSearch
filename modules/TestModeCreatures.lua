local _, NS = ...
-- modules/TestModeCreatures.lua — test mode's canned creatures (NPC Search, ItemSearch#10; the run's spec,
-- Ka0sAddonsCommonTasks docs/2026-12-18-NPC_SEARCH/03_SPEC.md §7; preview-mode): the members of
-- LibKa0s-ForeverDB-1.0's creature lookups (ForeverDBCreatures 1) that NPC Search reads, answered on
-- test mode's canned reader (NS.TestMode.Reader, modules/TestMode.lua) in the library's own shapes, so the
-- creature block and the window's creature and quest views draw with no ForeverDB at all.
--
-- EVERY VALUE IS INVENTED HERE (ForeverDB's data is GPL-3.0): the creatures, quests, chances, prices,
-- money, trainer spells and spawn counts are made up, the creatures and quests on invented ids and
-- named "Sample ...", or with titles the game does not use. The drops and skins are the canned items'
-- own sources (modules/TestMode.lua's ItemSources and SkinnedFrom) read the other way, so an item and
-- the creature that drops it always agree. The reader builds no index (no PrepareIndexes), so the
-- creature block needs no build before it draws.
--
-- WHAT IT COVERS (spec §7's states): Sample Gnoll Scout (990001) has a kill quest and a drop quest in
-- your log (the orange rows), a drop quest not in your log, a repeatable turn-in offered in two places
-- (grouped to one row), money per kill, two drops of its own and two world drops (ItemSearch#13: Small
-- Glimmering Shard under the 0.1% floor, Greater Shadow Protection Potion with no chance, hidden until the
-- Drops tab's World drops filter or Show world drops shows them); Sample Grocer (990011) is a vendor and quest
-- giver, one item in limited stock; Sample Leatherworking Trainer (990031) trains three spells; Sample
-- Ridge Prowler (990004) is a rare with its spawns and Sample Quarry Overseer (990005) a rare elite;
-- Sample Plains Stalker (990021), Sample Ridge Bear (990022) and Sample Crag Basilisk (990023) skin into
-- Light Leather and Tigerseye; Sample Wandering Moth (990041) has nothing at all (no block, no tabs).
-- docs/test-sim/2026-12-26 added the states NPC Search grew since: In your log's objective sub-lines in each
-- progress tone (TMODE.Objectives: a kill under way, a loot not started, a finished loot on The Sample Tanner's
-- Order, TS-1), a ready quest with its "turn in" line (Linen for the Sample Grocer, TS-2), the common turn-ins
-- (Linen Cloth is a common drop, so the donations are hidden and a repeatable pair on Ruined Pelt is the grouped
-- row, TS-3), and Sample Shore Brigand's Still need (a pet, a toy, and a world-drop recipe behind Include
-- world-drop recipes, TS-4).
--
-- THE SAMPLE TOOLTIP. Test mode's sample tooltip is an item's (modules/TestMode.lua). A canned creature
-- has no unit to hover, so while test mode is on, the window showing a canned creature (a click on a
-- creature row, a drop's source, back or forward: NS.ItemSearchWindow's show calls TMODE.OnSubject)
-- puts up that creature's tooltip beside the window, its name and level and then Search Master's creature
-- block (NS.NPCSearchTip.Sample); any other subject, test mode's end and a stand-down take it down.

local TMODE = NS.TestMode
local R     = TMODE.Reader
local L     = NS.L

-- The first canned creature: the one every section of the block has a row for.
TMODE.FIRST_NPC = 990001

local function copy(t)
    if type(t) ~= "table" then return t end
    local out = {}
    for k, v in pairs(t) do out[k] = copy(v) end
    return out
end

-- [npcID] = nsvc's letters (v vendor, q quest giver, t trainer).
local SERVICES = { [990011] = "vq", [990012] = "vq", [990013] = "vq", [990031] = "t" }

-- [npcID] = rarenpc's row in the library's shape (rank 4 rare, 2 rare elite).
local RARE = {
    [990004] = { rank = 4, minLevel = 24, maxLevel = 24, zones = { [1429] = 3 }, spawns = 3, sightings = 5,
        gap = 7200, items = { 818 } },
    [990005] = { rank = 2, minLevel = 26, maxLevel = 27, zones = { [1429] = 2 }, spawns = 2, sightings = 3,
        gap = 10800, items = { 818 } },
}

-- [npcID] = gold's row: { average, smallest, largest, kills } in copper.
local MONEY = {
    [990001] = { average = 37, smallest = 12, largest = 81, kills = 64 },
    [990002] = { average = 52, smallest = 20, largest = 110, kills = 41 },
    [990004] = { average = 420, smallest = 150, largest = 900, kills = 12 },
    [990021] = { average = 18, smallest = 5, largest = 40, kills = 30 },
}

-- ["npc:item"] = vlim's { count, restock seconds }.
local LIMITED = { ["990011:818"] = { 2, 3600 } }

-- [npcID] = trainer's row in the library's shape.
local TRAINS = {
    [990031] = { kind = "professions", origin = "trainer", spells = {
        { id = 990301, cost = 100, skillLine = 165, skill = 1, level = 5, name = "Sample Stitching" },
        { id = 990302, cost = 500, skillLine = 165, skill = 50, level = 10, name = "Sample Tanning" },
        { id = 990303, cost = 2000, skillLine = 165, skill = 150, level = 25, name = "Sample Hardened Hide" },
    } },
}

-- [npcID] = its quests: { questID, relation, { { itemID, chance } } for a drop }.
local NPC_QUESTS = {
    [990001] = { { 990209, "drop", { { 4865, 0.45 } } }, { 990210, "kill" }, { 990211, "drop", { { 2589, 0.32 } } },
        { 990212, "drop", { { 2589, 0.32 } } }, { 990213, "drop", { { 2589, 0.32 } } },
        { 990214, "drop", { { 4865, 0.45 } } }, { 990215, "drop", { { 2589, 0.32 } } },
        { 990216, "drop", { { 4865, 0.45 } } }, { 990217, "drop", { { 4865, 0.45 } } } },
    [990011] = { { 990201, "gives" }, { 990206, "gives" }, { 990210, "gives" }, { 990210, "ends" }, { 990211, "gives" },
        { 990212, "gives" }, { 990215, "gives" }, { 990215, "ends" }, { 990216, "gives" } },
    [990012] = { { 990202, "gives" }, { 990203, "gives" }, { 990207, "gives" }, { 990209, "gives" }, { 990213, "gives" },
        { 990214, "gives" }, { 990217, "gives" } },
    [990013] = { { 990204, "gives" }, { 990205, "gives" }, { 990208, "gives" } },
}

-- qflag's letters per quest (p repeatable).
local FLAG_LETTERS = { [990212] = "p", [990213] = "p", [990216] = "p", [990217] = "p" }
local FLAG = { b = "breadcrumb", x = "exclusive", u = "unobtainable", n = "noKnownStart", e = "eventOnly",
    c = "classOnly", A = "allianceOnly", H = "hordeOnly", p = "repeatable" }

-- The quest view's extras: who takes it in, its objectives (qx 8, 9, 10) and its rewards (qrw).
local ENDERS = { [990210] = { { kind = "npc", id = 990011 } }, [990211] = { { kind = "npc", id = 990011 } },
    [990215] = { { kind = "npc", id = 990011 } } }
local OBJECTIVES = {
    [990209] = { items = { 4865 } }, [990210] = { creatures = { 990001 } }, [990211] = { items = { 2589 } },
    [990212] = { items = { 2589 } }, [990213] = { items = { 2589 } }, [990214] = { items = { 4865, 7073 } },
    [990215] = { items = { 2589 } }, [990216] = { items = { 4865 } }, [990217] = { items = { 4865 } },
}

-- The canned in-log quests' objectives as the quest log would answer them (NS.Compat.QuestObjectives' shape;
-- TS-1 of docs/test-sim/2026-12-26): a kill under way, a loot not started, and a finished loot beside one that is
-- another creature's (Broken Fang, so The Sample Tanner's Order is not ready and draws no line for it here).
-- Linen for the Sample Grocer is ready: its line is "turn in", read from its state, not from these.
local LOG_OBJECTIVES = {
    [990210] = { { text = "Sample Gnoll Scout slain: 4/20", name = "Sample Gnoll Scout slain", type = "monster",
        finished = false, have = 4, need = 20 } },
    [990211] = { { text = "Linen Cloth: 0/10", name = "Linen Cloth", type = "item", finished = false, have = 0,
        need = 10 } },
    [990214] = { { text = "Ruined Pelt: 8/8", name = "Ruined Pelt", type = "item", finished = true, have = 8, need = 8 },
        { text = "Broken Fang: 2/6", name = "Broken Fang", type = "item", finished = false, have = 2, need = 6 } },
    [990215] = { { text = "Linen Cloth: 10/10", name = "Linen Cloth", type = "item", finished = true, have = 10,
        need = 10 } },
}
local REWARDS = {
    [990210] = { money = 150, xp = 420, choice = { 117, 2589 }, fixed = {} },
    [990211] = { money = 75, xp = 300, choice = {}, fixed = { 2318 } },
}

-- ── the reversed tables, built once at load from the canned items' sources ──────────────────────

local function byChance(a, b)
    if (a.chance or -1) ~= (b.chance or -1) then return (a.chance or -1) > (b.chance or -1) end
    return a.id < b.id
end

local DROPS, SKINS, STOCK = {}, {}, {}
local function readBack(it)
    local src = R.ItemSources(it.id) or {}
    for _, c in ipairs(src.creatures or {}) do
        DROPS[c.id] = DROPS[c.id] or {}
        table.insert(DROPS[c.id], { id = it.id, chance = c.chance, name = it.name, quality = it.quality })
    end
    for _, v in ipairs(src.vendors or {}) do
        STOCK[v] = STOCK[v] or {}
        table.insert(STOCK[v], it.id)
    end
    for _, c in ipairs(R.SkinnedFrom(it.id) or {}) do
        SKINS[c.id] = SKINS[c.id] or {}
        table.insert(SKINS[c.id], { id = it.id, chance = c.chance, name = it.name, quality = it.quality })
    end
end
for _, it in ipairs(TMODE.ITEMS) do readBack(it) end
for _, id in ipairs(TMODE.CREATURE_ITEMS) do readBack(R.Item(id)) end
for _, rows in pairs(DROPS) do table.sort(rows, byChance) end
for _, rows in pairs(SKINS) do table.sort(rows, byChance) end
for _, ids in pairs(STOCK) do table.sort(ids) end

-- ── the reader's creature members ───────────────────────────────────────────────────────────

--- A canned quest's objectives in the log while test mode is on (a new list in NS.Compat.QuestObjectives'
--- shape), else nil (the caller reads the quest log). NS.NPCSearch's NPC.Objectives asks it first.
--- @param questID number
--- @return table|nil
function TMODE.Objectives(questID)
    if not (NS.IsTestMode and NS.IsTestMode()) then return nil end
    return copy(LOG_OBJECTIVES[questID])
end

local function flagsOf(questID)
    local s = FLAG_LETTERS[questID] or ""
    local out = { letters = s, gone = false }
    for _, key in pairs(FLAG) do out[key] = false end
    for ch in s:gmatch(".") do if FLAG[ch] then out[FLAG[ch]] = true end end
    return out
end

local function questRow(questID, relation, items)
    local q = R.Quest(questID) or {}
    local list = {}
    for i, it in ipairs(items or {}) do list[i] = { id = it[1], chance = it[2] } end
    return { id = questID, title = q.title, level = q.level, minLevel = q.minLevel, races = nil, classes = nil,
        preQuests = {}, flags = flagsOf(questID), relation = relation, items = list }
end

function R.DropsOf(id) return copy(DROPS[id]) or {}, "base" end
function R.SkinsInto(id) return copy(SKINS[id]) or {}, "base" end
function R.Services(id)
    local s = SERVICES[id]
    if not s then return nil end
    local out = { letters = s, vendor = false, repair = false, innkeeper = false, trainer = false, banker = false,
        auctioneer = false, stable = false, flight = false, questgiver = false }
    local word = { v = "vendor", q = "questgiver", t = "trainer" }
    for ch in s:gmatch(".") do if word[ch] then out[word[ch]] = true end end
    return out
end
function R.Rare(id) return copy(RARE[id]) end
function R.Money(id) return copy(MONEY[id]) end
function R.Trains(id) return copy(TRAINS[id]) end

function R.ItemPrice(id)
    local c = TMODE.ClientFacts(id)
    if not (c and c.sellPrice) then return nil end
    return { buy = c.sellPrice * 4, sell = c.sellPrice }
end

function R.VendorItems(id)
    local out = {}
    for i, itemID in ipairs(STOCK[id] or {}) do
        local it = R.Item(itemID) or {}
        local price = R.VendorPriceAt(id, itemID)
        local lim = LIMITED[tostring(id) .. ":" .. tostring(itemID)]
        out[i] = { id = itemID, name = it.name, quality = it.quality, price = price, priceOrigin = price and "vendx",
            stack = 1, limited = lim ~= nil, stock = lim and lim[1], restock = lim and lim[2] }
    end
    return out, "base"
end

function R.QuestsOf(id)
    local out = {}
    for i, q in ipairs(NPC_QUESTS[id] or {}) do out[i] = questRow(q[1], q[2], q[3]) end
    return out
end

local function named(ids, nameOf)
    local out = {}
    for i, n in ipairs(ids or {}) do out[i] = { id = n, name = nameOf(n) } end
    return out
end

local function npcName(id) return (R.NPC(id) or {}).name end
local function itemName(id) return (R.Item(id) or {}).name end

function R.QuestInfo(questID)
    local q = R.Quest(questID)
    if not q then return nil end
    q.enders = copy(ENDERS[questID]) or {}
    q.races, q.classes, q.preQuests, q.flags = nil, nil, {}, flagsOf(questID)
    local o = OBJECTIVES[questID] or {}
    q.objectives = { creatures = named(o.creatures, npcName), objects = {}, items = named(o.items, itemName) }
    local rw = REWARDS[questID]
    q.rewards = rw and { money = rw.money, xp = rw.xp, choice = named(rw.choice, itemName),
        fixed = named(rw.fixed, itemName) } or nil
    return q
end

-- A name search over `ids`: every one for an empty query, else a case-insensitive substring (or the id).
local function searchOver(ids, text, limit, rowOf)
    local q = type(text) == "string" and text:lower():match("^%s*(.-)%s*$") or ""
    local out = {}
    for _, id in ipairs(ids) do
        local row = rowOf(id)
        if row and (q == "" or tostring(id) == q or (row.name or row.title or ""):lower():find(q, 1, true)) then
            out[#out + 1] = row
            if limit and #out >= limit then break end
        end
    end
    return out
end

function R.SearchNPCs(text, limit)
    return searchOver(TMODE.NPC_IDS, text, limit, function(id)
        local n = R.NPC(id)
        return n and { id = id, name = n.name, subname = n.subname, minLevel = n.minLevel, maxLevel = n.maxLevel,
            rank = n.rank }
    end)
end

function R.SearchQuests(text, limit)
    return searchOver(TMODE.QUEST_IDS, text, limit, function(id)
        local q = R.Quest(id)
        return q and { id = id, title = q.title, level = q.level, minLevel = q.minLevel }
    end)
end

-- ── the sample creature tooltip ─────────────────────────────────────────────────────────────

local shownFor = nil   -- the window the creature sample was put up for

local function hideCreatureTip()
    if not shownFor then return end
    local owner = shownFor
    shownFor = nil
    NS.RowTooltip.HideFor(GameTooltip, owner)
end

local function showCreatureTip(npcID)
    local W = NS.ItemSearchWindow
    local f = W and W.Frame()
    local n = R.NPC(npcID)
    if not (f and n and GameTooltip) then return false end
    GameTooltip:SetOwner(f, "ANCHOR_NONE")
    GameTooltip:ClearLines()
    GameTooltip:AddLine(n.name)
    if n.subname then GameTooltip:AddLine("<" .. n.subname .. ">") end
    GameTooltip:AddLine(L["Level %s"]:format(NS.ItemSearchView.LevelText(n.minLevel, n.maxLevel) or "?"))
    NS.NPCSearchTip.Sample(GameTooltip, npcID)
    GameTooltip:Show()
    NS.RowTooltip.PlaceItemTip(GameTooltip, f)
    shownFor = f
    return true
end

--- The window's subject moved (`s`: `{ kind, id }`): while test mode is on, a canned creature puts up
--- its sample tooltip beside the window and any other subject takes it down. Answers whether it shows.
--- @param s table
--- @return boolean
function TMODE.OnSubject(s)
    if not (NS.IsTestMode and NS.IsTestMode()) then return false end
    if type(s) == "table" and s.kind == "npc" and R.NPC(s.id) then return showCreatureTip(s.id) end
    hideCreatureTip()
    return false
end

-- Test mode's end and a stand-down take the creature sample down too (modules/TestMode.lua takes its own).
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = hideCreatureTip

TMODE.__creatureEv = NS.NewBusTarget()
if TMODE.__creatureEv then
    TMODE.__creatureEv:RegisterMessage(NS.MSG.TEST_MODE_CHANGED, function(_, on)
        if on ~= true then hideCreatureTip() end
    end)
end
