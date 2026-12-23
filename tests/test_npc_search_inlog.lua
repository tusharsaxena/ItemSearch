-- tests/test_npc_search_inlog.lua — the creature tooltip's "In your log" section (ItemSearch#17, the
-- owner's rulings of 2026-12-24, docs/superpowers/specs/2026-12-24-is-15-16-17-design.md #17). Every quest
-- in your log (ready to turn in too) leaves Quests for a section of its own, first in the block: a title
-- line (the mark and the title, nothing on the right), then one objective sub-line per objective this
-- creature answers ("3/10 Okra (48%)", "4/20 Harvest Golem slain"), each in its progress tone, starting
-- under the title's first letter; a ready quest one "turn in" sub-line; a quest it only gives or takes in
-- one muted relation sub-line. Its cap and "and N more" count quests. Every name and id is invented over
-- the kit fake (tests/_kit/mock_foreverdb.lua); no ForeverDB row is copied.

local T = _G.IS_TEST
local test, assertEqual, assertTrue, assertNil = T.test, T.assertEqual, T.assertTrue, T.assertNil

local FDB = dofile("tests/_kit/mock_foreverdb.lua")
local TDP = dofile("tests/mock_tooltip_data.lua")
local IDS = FDB.IDS

local function guid(id) return ("Creature-0-1234-0-12-%d-0000ABCDEF"):format(id) end

-- The addon enabled with the ForeverDB fake and the tooltip double, the creature indexes built.
local function enabled()
    local tdp
    local NS, _, m = T.enableAddon{ mock = function(mm)
        FDB.install(mm, { preset = "present" })
        tdp = TDP.install(mm, { fonts = true })
        mm.GetCoinTextureString = function(copper) return ("%dc"):format(copper) end
        mm.UnitFactionGroup = function() return "Alliance" end
    end }
    NS.db.profile.tooltip.badge = false
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    NS.ForeverDB.Available()
    assertTrue(NS.NPCSearch.Prepare(), "the indexes build")
    return NS, m, tdp
end

local function plain(s)
    s = tostring(s):gsub("|cff%x%x%x%x%x%x", ""):gsub("|r", "")
    return (s:gsub("|T[^|]*|t", "#"))
end

local function block(tdp, tip)
    local out = tdp.texts(tip)
    table.remove(out, 1)
    for i, s in ipairs(out) do out[i] = plain(s) end
    return out
end

local function find(lines, needle)
    for i, s in ipairs(lines) do
        if tostring(s):find(needle, 1, true) then return i end
    end
    return nil
end

local function hover(tdp, tip, id)
    tdp.hide(tip)
    tdp.showUnit(tip, guid(id))
    return block(tdp, tip)
end

-- The quest log double: `ids` in the log, `ready` among them ready to turn in; `objectives` the
-- GetQuestObjectives answers per quest.
local function questLog(m, ids, ready, objectives)
    local set = {}
    for _, id in ipairs(ids) do set[id] = true end
    m.C_QuestLog = {
        GetNumQuestLogEntries = function() return #ids end,
        GetInfo = function(i) return ids[i] and { questID = ids[i] } or nil end,
        IsQuestFlaggedCompleted = function() return false end,
        ReadyForTurnIn = function(id) return set[id] == true and ready == id end,
        GetQuestObjectives = objectives and function(id) return objectives[id] end or nil,
    }
    m.fireEvent("QUEST_LOG_UPDATE")
end

local function fangsAt(m, have, need)
    questLog(m, { IDS.fangs }, nil, { [IDS.fangs] = { { text = ("Invented Fang: %d/%d"):format(have, need),
        type = "item", finished = have >= need, numFulfilled = have, numRequired = need } } })
end

-- NT.Lines over hand-made facts: only `on` sections switched on (all when nil), `rows` a section.
local function lines(NS, facts, on, rows)
    local NT, IST = NS.NPCSearchTip, NS.ItemSearchTip
    local co = NT.Options()
    for k in pairs(co.sections) do co.sections[k] = on == nil or on[k] == true end
    local o = IST.Options()
    o.rows, o.hint = rows or 3, false
    return NT.Lines(facts, o, co, nil, { level = 30 })
end

local function lineWith(out, needle)
    for _, l in ipairs(out) do
        if plain(l.text):find(needle, 1, true) then return l end
    end
    return nil
end

local function texts(out)
    local t = {}
    for i, l in ipairs(out) do t[i] = plain(l.text) end
    return t
end

local INLOG = { inLog = true }

-- ── the model: what a sub-line needs ────────────────────────────────────────────────────────

test("npc inlog: a quest's progress names the item a loot objective is for and the objective's own text (IS17-1)", function()
    local NPC = T.newAddon().NPCSearch
    local names = { creature = "Harvest Golem", items = { [9] = "Okra", [8] = "Golem Oil" } }
    local objectives = {
        { name = "Okra", type = "item", have = 3, need = 10 },
        { name = "Harvest Golem slain", type = "monster", have = 4, need = 20 },
    }
    local p = NPC.QuestProgress({ relations = { "kill", "drop" }, items = { { id = 8 }, { id = 9 } } }, objectives, names)
    assertEqual(#p, 2)
    -- red under: the progress carried no item id (the drop chance cannot be read) and no objective text
    assertEqual(p[1].relation, "kill"); assertNil(p[1].itemID); assertEqual(p[1].name, "Harvest Golem slain")
    assertEqual(p[2].relation, "drop"); assertEqual(p[2].itemID, 9); assertEqual(p[2].name, "Okra")
end)

-- ── the section ─────────────────────────────────────────────────────────────────────────────

test("npc inlog: In your log is a section of its own, first in the default order and on by default (IS17-1)", function()
    local NS = enabled()
    local NT = NS.NPCSearchTip
    -- red under: no inLog section, or one after Quests
    assertEqual(NT.ORDER[1], "inLog"); assertEqual(NT.ORDER[2], "quests")
    assertTrue(NT.SECTIONS.inLog)
    assertEqual(NS.defaults.profile.creatures.sections.inLog, true)
    assertEqual(table.concat(NS.defaults.profile.creatures.sectionOrder, ","), table.concat(NT.ORDER, ","))
    assertEqual(NT.Options().sectionOrder[1], "inLog")
    assertTrue(NT.Options().sections.inLog)
end)

test("npc inlog: a quest in your log leaves Quests for In your log: its title, then \"have/need item (chance)\" (IS17-1)", function()
    local NS, m, tdp = enabled()
    local IST = NS.ItemSearchTip
    local tip = tdp.tooltip("GameTooltip")
    fangsAt(m, 3, 10)
    local b = hover(tdp, tip, IDS.stalker)
    local at = find(b, "In your log")
    assertTrue(at ~= nil, "an In your log section: " .. table.concat(b, " / "))
    assertTrue(at < find(b, "Top drops"), "before Top drops")
    -- red under: the quest drawn in Quests with its progress on the right ("loot 3/10")
    assertTrue(at < find(b, "Quests"), "first, before Quests")
    assertNil(find(b, "Fixture Fangs |"), "not in Quests too")
    assertTrue(find(b, "Fixture Hunt | kill · level 14") ~= nil, "Quests keeps the quest to pick up")
    assertEqual(b[at + 2], "  # Fixture Fangs", "the title line: no level, nothing on the right")
    assertEqual(b[at + 3], "#3/10 Invented Fang (60%)", "the loot objective with the creature's drop chance")
    local raw = tdp.texts(tip)
    assertTrue(raw[3 + at]:find(IST.QuestMark("log"), 1, true) ~= nil, "the in-log `?`: " .. raw[3 + at])
    local title = lineWith(NS.NPCSearchTipCache.Of(tip), "Fixture Fangs")
    assertEqual(title.tone, "inLog"); assertNil(title.right)
    local sub = lineWith(NS.NPCSearchTipCache.Of(tip), "3/10 Invented Fang")
    assertEqual(sub.role, "subrow"); assertEqual(sub.tone, "objProgress")
end)

test("npc inlog: a kill objective reads \"have/need <the objective's text>\" with no chance (IS17-1)", function()
    local NS = enabled()
    local facts = { npc = { minLevel = 12 }, quests = { { id = 1, title = "Golem Trouble", level = 12, relation = "kill",
        relations = { "kill" }, status = "log", inLog = true,
        progress = { { relation = "kill", name = "Harvest Golem slain", have = 4, need = 20 } } } } }
    local t = texts(lines(NS, facts, INLOG))
    assertEqual(t[#t - 1], "  # Golem Trouble")
    -- red under: the relation verb ("kill 4/20") or a chance after the text
    assertEqual(t[#t], "4/20 Harvest Golem slain")
end)

test("npc inlog: each objective line's tone says how far along it is: 0/Y, X/Y, Y/Y, unknown (IS17-1, option A)", function()
    local NS = enabled()
    local function obj(have, need, finished, name)
        return { relation = "kill", name = name, have = have, need = need, finished = finished }
    end
    local facts = { npc = {}, quests = { { id = 1, title = "Four Ways", level = 12, relation = "kill", relations = { "kill" },
        status = "log", inLog = true, progress = { obj(0, 5, false, "Zero slain"), obj(2, 5, false, "Some slain"),
            obj(5, 5, true, "All slain"), obj(nil, nil, false, "Who knows slain") } } } }
    local out = lines(NS, facts, INLOG)
    -- red under: every sub-line in its title's in-log tone
    assertEqual(lineWith(out, "0/5 Zero slain").tone, "objTodo")
    assertEqual(lineWith(out, "2/5 Some slain").tone, "objProgress")
    assertEqual(lineWith(out, "5/5 All slain").tone, "objDone")
    assertEqual(lineWith(out, "Who knows slain").tone, "objProgress", "no have or need: the in-progress tone")
    -- the four tones are named, skin-changeable owner tokens, Ka0s Default's values the mockup's
    local C = NS.Constants
    local want = { objTodo = { "is.objTodo", "ff8080" }, objProgress = { "is.objProgress", "ffe680" },
        objDone = { "is.objDone", "7dff7d" }, objTurnIn = { "is.objTurnIn", "80d8ff" } }
    for key, w in pairs(want) do
        assertEqual(C.TONE_TOKEN[key], w[1], key)
        local d = NS.SKIN_TOKENS[w[1]].default
        assertEqual(("%02x%02x%02x"):format(math.floor(d[1] * 255 + 0.5), math.floor(d[2] * 255 + 0.5),
            math.floor(d[3] * 255 + 0.5)), w[2], key)
        assertTrue(type(C.TONE[key].r) == "number", key .. " filled from the skin")
    end
end)

test("npc inlog: a quest ready to turn in is the green `?` in the good tone with one \"turn in\" line (IS17-1)", function()
    local NS, m, tdp = enabled()
    local IST = NS.ItemSearchTip
    local tip = tdp.tooltip("GameTooltip")
    questLog(m, { IDS.fangs }, IDS.fangs)
    local b = hover(tdp, tip, IDS.stalker)
    local at = find(b, "In your log")
    assertTrue(at ~= nil, "ready to turn in belongs in In your log")
    assertEqual(b[at + 2], "  # Fixture Fangs")
    -- red under: the quest's objectives (or nothing) under a ready title
    assertEqual(b[at + 3], "#turn in")
    assertTrue(tdp.texts(tip)[3 + at]:find(IST.QuestMark("ready"), 1, true) ~= nil, "the green `?`")
    local kept = NS.NPCSearchTipCache.Of(tip)
    assertEqual(lineWith(kept, "Fixture Fangs").tone, "good")
    assertEqual(lineWith(kept, "turn in").tone, "objTurnIn")
end)

test("npc inlog: a quest it only gives or takes in has one muted relation line (IS17-1)", function()
    local NS = enabled()
    local facts = { npc = {}, quests = {
        { id = 1, title = "Report In", level = 10, relation = "ends", relations = { "ends" }, status = "log", inLog = true },
        { id = 2, title = "Go Forth", level = 10, relation = "gives", relations = { "gives" }, status = "log", inLog = true },
    } }
    local out = lines(NS, facts, INLOG)
    -- red under: no sub-line, or the relation in the in-log tone
    assertEqual(lineWith(out, "ends here").tone, "muted"); assertEqual(lineWith(out, "ends here").role, "subrow")
    assertEqual(lineWith(out, "starts here").tone, "muted")
end)

test("npc inlog: the cap and \"and N more\" count quests, not lines (IS17-1)", function()
    local NS = enabled()
    local function q(id)
        return { id = id, title = "Quest " .. id, level = 10, relation = "kill", relations = { "kill" }, status = "log",
            inLog = true, progress = { { relation = "kill", name = "A slain", have = 1, need = 3 },
                { relation = "kill", name = "B slain", have = 0, need = 3 } } }
    end
    local t = texts(lines(NS, { npc = {}, quests = { q(1), q(2), q(3) } }, INLOG, 2))
    -- the separator and the label, the gap above the heading, the heading and its gap, then two quests of
    -- three lines each, then "and 1 more"
    -- red under: the cap counting lines (one quest and a half), or "and N more" counting lines
    assertEqual(#t, 2 + 3 + 2 * 3 + 1, table.concat(t, " / "))
    assertEqual(t[#t], "  and 1 more")
    assertTrue(find(t, "Quest 2") ~= nil); assertNil(find(t, "Quest 3"))
end)

test("npc inlog: an empty section draws no heading; switched off, Quests still keeps only the rest (IS17-1)", function()
    local NS, m, tdp = enabled()
    local tip = tdp.tooltip("GameTooltip")
    questLog(m, {})
    local b = hover(tdp, tip, IDS.stalker)
    -- red under: an In your log heading with nothing under it
    assertNil(find(b, "In your log"), table.concat(b, " / "))
    assertTrue(find(b, "Fixture Fangs |") ~= nil, "the quest to pick up stays in Quests")
    fangsAt(m, 3, 10)
    NS.db.profile.creatures.sections.inLog = false
    b = hover(tdp, tip, IDS.stalker)
    assertNil(find(b, "In your log"), "switched off")
    assertNil(find(b, "Fixture Fangs |"), "Quests keeps every other row: not the in-log one")
end)

test("npc inlog: a stored order without inLog writes it just before Quests (IS17-1)", function()
    local NS, m, tdp = enabled()
    local NT = NS.NPCSearchTip
    assertTrue(NS.SetByPath("creatures.sectionOrder", { "drops", "quests", "stillNeed", "worth", "vendor", "trainer", "skins" }))
    -- red under: the missing section after every stored one (Quests' rows would come before it)
    assertEqual(table.concat(NT.Options().sectionOrder, ","), "drops,inLog,quests,stillNeed,worth,vendor,trainer,skins")
    local tip = tdp.tooltip("GameTooltip")
    fangsAt(m, 3, 10)
    local b = hover(tdp, tip, IDS.stalker)
    assertTrue(find(b, "Top drops") < find(b, "In your log"), table.concat(b, " / "))
    assertTrue(NS.SetByPath("creatures.sectionOrder", { "worth" }))
    assertEqual(table.concat(NT.Options().sectionOrder, ","), "worth,inLog,quests,drops,stillNeed,vendor,trainer,skins")
end)

-- ── the sub-line's start: under the title's first letter, measured (the owner, 2026-12-24) ───

-- The probe the room is measured on, answering a texture escape `ratio` of its asked width and a
-- visible character `charW`; it counts its measures.
local function probeAt(NS, tip, ratio, charW)
    local probe = NS.ItemSearchTipIcons.Probe(tip)
    local count = { n = 0 }
    probe.GetStringWidth = function(self)
        count.n = count.n + 1
        local text, w = tostring(self.__text or ""), 0
        text = text:gsub("|T[^:|]*:%d+:(%d+)[^|]*|t", function(x) w = w + tonumber(x) * ratio; return "" end)
        text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
        return w + #text * charW
    end
    return count
end

local function leadEscape(s)
    return tonumber((s or ""):match("^|T[^:|]*:%d+:(%d+)"))
end

test("npc inlog: an objective line starts under the title's first letter, the mark's room measured at paint (IS17-1)", function()
    local NS, m, tdp = enabled()
    local K = NS.Constants.ITEM_SEARCH
    local tip = tdp.tooltip("GameTooltip")
    fangsAt(m, 3, 10)
    -- the title's lead: "  " (two characters), the 14 px mark drawn 0.75 of it, " " (one character), at
    -- 3 units a character: 9 + 10.5 = 19.5 drawn; a blank asked at 20 drawn 15, so 27 is asked
    local count = probeAt(NS, tip, 0.75, 3)
    local b = hover(tdp, tip, IDS.stalker)
    local at = find(b, "In your log")
    local raw = tdp.texts(tip)
    assertEqual(K.MARK_SIZE, 14)
    -- red under: a fixed indent, or the icon room Top drops' sub-line asks
    assertEqual(leadEscape(raw[1 + at + 3]), NS.ItemSearchTipIcons.Correct(20, 15), raw[1 + at + 3])
    assertEqual(leadEscape(raw[1 + at + 3]), 27)
    local measured = count.n
    assertTrue(measured >= 2, "the lead and the blank measured")
    -- a warm paint measures nothing again and asks the same room
    raw = (function() hover(tdp, tip, IDS.stalker); return tdp.texts(tip) end)()
    assertEqual(count.n, measured, "kept per tooltip and font")
    assertEqual(leadEscape(raw[1 + at + 3]), 27)
end)

-- ── Top drops' "for <quest> (in your log)" line: its words kept, its color the objective's ──

test("npc inlog: Top drops' \"for <quest>\" line keeps its words, in its objective's progress tone (IS17-1)", function()
    local NS, m, tdp = enabled()
    local tip = tdp.tooltip("GameTooltip")
    local function forLine()
        hover(tdp, tip, IDS.stalker)
        return lineWith(NS.NPCSearchTipCache.Of(tip), "for Fixture Fangs (in your log)")
    end
    fangsAt(m, 0, 10)
    -- red under: the line in the in-log orange whatever the progress
    assertEqual(forLine().tone, "objTodo")
    fangsAt(m, 3, 10)
    assertEqual(forLine().tone, "objProgress")
    fangsAt(m, 10, 10)
    assertEqual(forLine().tone, "objDone")
    -- no objective for the item: the in-progress tone
    questLog(m, { IDS.fangs }, nil, { [IDS.fangs] = { { text = "Linen Cloth: 1/6", type = "item" } } })
    assertEqual(forLine().tone, "objProgress")
end)
