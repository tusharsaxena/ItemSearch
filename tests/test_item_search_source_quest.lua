-- tests/test_item_search_source_quest.lua — a quest's source item ties to its quest (NS-FIX-6, the
-- owner's 2026-12-18 smoke: a carried quest item read "Quest item (quest unknown)" and Hold while its
-- quest sat in the log). LibKa0s-ForeverDB-1.0's QuestsSourcingItem answers the quests whose source item
-- (qx position 18) the item is; IS.Static adds them to the item's quests beside QuestsForItem's
-- objectives, once per quest. Every id, title and level below is invented; no ForeverDB row is copied.

local T = _G.IS_TEST
local test, assertEqual, assertTrue, assertFalse, assertNil =
    T.test, T.assertEqual, T.assertTrue, T.assertFalse, T.assertNil

local ITEM = 900301          -- an invented class 12 quest item
local SECRET = 990301        -- the quest it is carried for
local OTHER = 990302         -- a second quest, race 2 only

-- A reader in LibKa0s-ForeverDB-1.0's shape over invented answers. `t` overrides any member's answer:
-- `objectives` (QuestsForItem), `sourced` (QuestsSourcingItem), `starts`, `drops`.
local function reader(t)
    t = t or {}
    local quests = {
        [SECRET] = { id = SECRET, title = "Invented Secret", level = 52, minLevel = 47, givers = {} },
        [OTHER] = { id = OTHER, title = "Invented Other", level = 30, minLevel = 25, givers = {} },
    }
    return {
        ItemSources = function()
            return { creatures = t.drops or {}, objects = {}, items = {}, vendors = {} }
        end,
        QuestsForItem = function() return t.objectives or {} end,
        QuestsSourcingItem = t.noMember and nil or function() return t.sourced or {} end,
        RewardFrom = function() return {} end,
        StartsQuest = function() return t.starts end,
        SkinnedFrom = function() return {} end,
        NPC = function(id) return { name = "Invented Creature " .. id, minLevel = 40, maxLevel = 41 } end,
        Object = function() return nil end,
        Item = function(id)
            return { id = id, name = "Invented Training Blade", quality = 1, classID = 12, subclassID = 0 }
        end,
        Quest = function(id) return quests[id] end,
        VendorPriceAt = function() return nil, nil end,
    }
end

local function secretRow(extra)
    local q = { id = SECRET, title = "Invented Secret", level = 52, minLevel = 47 }
    for k, v in pairs(extra or {}) do q[k] = v end
    return q
end

-- The item's live facts for `state` (the quest's state in the player's log) over reader `t`.
local function factsFor(NS, t, state, ctx)
    local IS = NS.ItemSearch
    local c = { fdb = "loaded", db = reader(t), race = 1, class = 1,
        clientItem = function(id) return { id = id, name = "Invented Training Blade", quality = 1, classID = 12 } end }
    for k, v in pairs(ctx or {}) do c[k] = v end
    local static = IS.Static(ITEM, c)
    local states = type(state) == "table" and state or { [SECRET] = state }
    local function questState(id) return states[id] or "todo" end
    return IS.Live(static, { questState = questState }), questState, static
end

local ME = { level = 52 }

local function verdictOf(NS, f, questState)
    local me = { level = ME.level, questState = questState }
    return NS.ItemSearch.Verdict(f, me, { quality = 1, sellPrice = 0, inDB = true, classID = 12, bindType = 4 })
end

local function plain(s) return (s:gsub("^|T[^|]*|t ", ""):gsub("|cff%x%x%x%x%x%x·|r", "·")) end

local function tipLines(NS, f)
    local IST = NS.ItemSearchTip
    local o = IST.Options()
    o.header, o.hint = false, false
    local out = {}
    for _, l in ipairs(IST.Lines(f, o)) do out[#out + 1] = plain(l.text) end
    return out
end

local function count(lines, needle)
    local n = 0
    for _, s in ipairs(lines) do
        if s:find(needle, 1, true) then n = n + 1 end
    end
    return n
end

local function reasonKeys(v)
    local out = {}
    for _, r in ipairs(v.reasons or {}) do out[#out + 1] = tostring(r.text) end
    return table.concat(out, " | ")
end

test("source quest: a quest item carried for a quest in your log names it and keeps (the owner's 11133 case)", function()
    local NS = T.newAddon()
    local f, questState, static = factsFor(NS, { sourced = { secretRow() } }, "log")
    -- red under: QuestsSourcingItem never read (the item tied to no quest, so "quest unknown" and Hold)
    assertEqual(#static.quests, 1, "the source quest is one of the item's quests")
    assertEqual(f.questLinks[1].id, SECRET)
    assertEqual(f.questLinks[1].relation, "used", "a source item is Used in quest")
    local b = tipLines(NS, f)
    assertEqual(count(b, "Used in quest:|r Invented Secret (52)"), 1, table.concat(b, "\n"))
    assertEqual(count(b, "quest unknown"), 0, "no unknown row")
    local rows = NS.ItemSearchCells.Quests(f, ME, {})
    assertEqual(#rows, 1); assertNil(rows[1].unknown, "the Quests tab names the quest")
    assertEqual(rows[1].id, SECRET); assertEqual(rows[1].role, "used")
    local v = verdictOf(NS, f, questState)
    -- red under: the quest floor (Hold 20) instead of the quest in the log (60, Keep)
    assertEqual(v.verdict, "keep", reasonKeys(v))
    assertEqual(v.use, 60)
end)

test("source quest: once turned in, the carried item no longer keeps, as an objective would not", function()
    local NS = T.newAddon()
    local f, questState = factsFor(NS, { sourced = { secretRow() } }, "done")
    local v = verdictOf(NS, f, questState)
    assertTrue(v.verdict ~= "keep", "turned in: " .. tostring(v.verdict))
    local objective = factsFor(NS, { objectives = { secretRow() } }, "done")
    local o = verdictOf(NS, objective, questState)
    assertEqual(v.verdict, o.verdict, "the same verdict as an objective of a turned-in quest")
    assertEqual(v.use, o.use)
end)

test("source quest: an item with drop rows carried for a quest it is no objective of reads Used in quest", function()
    local NS = T.newAddon()
    local f = factsFor(NS, { sourced = { secretRow() }, drops = { { id = 11, chance = 0.2 } } }, "log")
    -- red under: every quest of an item with drops read as Drop for quest
    assertEqual(f.questLinks[1].relation, "used")
    -- an objective of the same item still reads Drop for quest
    local g = factsFor(NS, { objectives = { secretRow() }, drops = { { id = 11, chance = 0.2 } } }, "log")
    assertEqual(g.questLinks[1].relation, "drop")
end)

test("source quest: an item both objective and source of one quest is one quest, counted once", function()
    local NS = T.newAddon()
    local f, questState, static = factsFor(NS, { objectives = { secretRow() }, sourced = { secretRow() },
        drops = { { id = 11, chance = 0.2 } } }, "log")
    -- red under: the quest listed twice, scored 60 + 60
    assertEqual(#static.quests, 1, "one row per quest")
    assertEqual(#f.questLinks, 1)
    assertEqual(f.questLinks[1].relation, "drop", "the objective's relation stands")
    assertEqual(verdictOf(NS, f, questState).use, 60)
end)

test("source quest: an item that starts and is carried for one quest reads one Starts quest line, counted once", function()
    local NS = T.newAddon()
    local t = { starts = { id = SECRET, title = "Invented Secret", level = 52 }, sourced = { secretRow() } }
    local f, questState = factsFor(NS, t, "todo")
    local b = tipLines(NS, f)
    -- red under: a Starts quest line and a Used in quest line for the one quest
    assertEqual(count(b, "Invented Secret"), 1, table.concat(b, "\n"))
    assertEqual(count(b, "Starts quest:|r Invented Secret"), 1)
    assertEqual(#NS.ItemSearchCells.Quests(f, ME, {}), 1)
    -- not picked up: the start's 50 alone, never 50 + the 35 of a quest you could pick up
    assertEqual(verdictOf(NS, f, questState).use, 50)
    -- in your log: the quest in the log's 60 alone (the start counts only before it is in hand)
    local g, inLog = factsFor(NS, t, "log")
    assertEqual(verdictOf(NS, g, inLog).use, 60)
    assertEqual(verdictOf(NS, g, inLog).verdict, "keep")
end)

test("source quest: a race or class mask filters a source quest like an objective", function()
    local NS = T.newAddon()
    local t = { sourced = { secretRow({ classes = 2 }), { id = OTHER, title = "Invented Other", level = 30, races = 2 } } }
    local _, _, static = factsFor(NS, t, "log")
    -- red under: the class-2 and race-2 quests kept for a race-1, class-1 player
    assertEqual(#static.quests, 0)
    local _, _, both = factsFor(NS, t, "log", { race = 2, class = 2 })
    assertEqual(#both.quests, 2)
    assertEqual(both.quests[1].id, SECRET); assertEqual(both.quests[2].id, OTHER)
end)

test("source quest: a reader without the member (an older library) reads objectives alone, no error", function()
    local NS = T.newAddon()
    local _, _, static = factsFor(NS, { noMember = true, objectives = { secretRow() } }, "log")
    assertEqual(#static.quests, 1)
    assertFalse(static.quests[1].source == true, "an objective is not marked a source")
end)
