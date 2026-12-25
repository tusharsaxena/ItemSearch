-- tests/test_npc_search_tip.lua — NPC Search's block on creature tooltips (ItemSearch#10, NS-IS-02;
-- the run's spec §4, modules/NPCSearchTip.lua and modules/NPCSearchTipCache.lua). The client's
-- TooltipDataProcessor is this addon's double (tests/mock_tooltip_data.lua, its Unit fill); every
-- ForeverDB value is the kit fake's invented data (tests/_kit/mock_foreverdb.lua).

local T = _G.IS_TEST
local test, assertEqual, assertTrue, assertFalse, assertNil =
    T.test, T.assertEqual, T.assertTrue, T.assertFalse, T.assertNil

local FDB = dofile("tests/_kit/mock_foreverdb.lua")
local TDP = dofile("tests/mock_tooltip_data.lua")
local IDS = FDB.IDS

local function guid(id, kind) return ("%s-0-1234-0-12-%d-0000ABCDEF"):format(kind or "Creature", id) end

-- The addon enabled with the ForeverDB fake and the tooltip double. `load` false leaves ForeverDB's
-- first ask to the case; `prepare` false leaves the creature indexes unbuilt; `data` is the database
-- the fake installs (default FDB.fixture()). The badge is off unless
-- `badge` is true. Answers NS, the mock, the double, the fake.
local function enabled(opts)
    opts = opts or {}
    local tdp, fake
    local NS, _, m = T.enableAddon{ mock = function(mm)
        fake = FDB.install(mm, { preset = "present", full = opts.full, data = opts.data })
        tdp = TDP.install(mm, { fonts = true })
        mm.GetCoinTextureString = function(copper) return ("%dc"):format(copper) end
        mm.UnitFactionGroup = function() return "Alliance" end
        if opts.setup then opts.setup(mm) end
    end }
    NS.db.profile.tooltip.badge = opts.badge == true
    if opts.load ~= false then
        m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
        NS.ForeverDB.Available()   -- ForeverDB loaded (the scheduler loads it; a lookup loads in the harness)
        if opts.prepare ~= false then assertTrue(NS.NPCSearch.Prepare(), "the indexes build") end
    end
    return NS, m, tdp, fake
end

local function bare(s) return (s:gsub("^|T[^|]*|t ", "")) end
local function plain(s)
    s = bare(s):gsub("|cff%x%x%x%x%x%x·|r", "·")
    return (s:gsub("|T[^|]*|t", "#"):gsub("|cff%x%x%x%x%x%x", ""):gsub("|r", ""))
end

-- The block's lines on `tip` (the double writes one client line first: the unit's name), plain, every
-- texture escape a "#".
local function block(tdp, tip)
    local out = tdp.texts(tip)
    table.remove(out, 1)
    for i, s in ipairs(out) do out[i] = plain(s) end
    return out
end

local function find(lines, needle)
    for i, s in ipairs(lines) do
        if s:find(needle, 1, true) then return i end
    end
    return nil
end

local function hover(tdp, tip, id, kind)
    tdp.hide(tip)
    tdp.showUnit(tip, guid(id, kind))
    return block(tdp, tip)
end

-- ── the client reads ────────────────────────────────────────────────────────────────────────

test("npc tip compat: a creature's or vehicle's id from its GUID; players, pets, secrets and junk none", function()
    local NS = enabled({ load = false })
    local Compat = NS.Compat
    assertEqual(Compat.CreatureIDFromGUID(guid(IDS.gnoll)), IDS.gnoll)
    assertEqual(Compat.CreatureIDFromGUID(guid(IDS.gnoll, "Vehicle")), IDS.gnoll)
    assertNil(Compat.CreatureIDFromGUID("Player-1234-0ABCDEF0"))
    assertNil(Compat.CreatureIDFromGUID(guid(IDS.gnoll, "Pet")))
    assertNil(Compat.CreatureIDFromGUID(guid(IDS.gnoll, "GameObject")))
    -- red under: string work on a secret GUID
    assertNil(Compat.CreatureIDFromGUID(T.secret(guid(IDS.gnoll))))
    assertNil(Compat.CreatureIDFromGUID(nil)); assertNil(Compat.CreatureIDFromGUID(42))
end)

test("npc tip compat: the unit tooltip's GUID from the post call's data, else GetUnit and UnitGUID", function()
    local NS, m = enabled({ load = false })
    local Compat = NS.Compat
    local tip = { GetUnit = function() return "Unit", "mouseover" end }
    m.UnitGUID = function(unit) return unit == "mouseover" and guid(IDS.kobold) or nil end
    assertEqual(Compat.TooltipUnitGUID(tip, { guid = guid(IDS.gnoll) }), guid(IDS.gnoll))
    assertEqual(Compat.TooltipUnitGUID(tip, {}), guid(IDS.kobold))
    tip.GetUnit = function() return "Unit", T.secret("mouseover") end
    assertNil(Compat.TooltipUnitGUID(tip, {}), "a secret unit token")
    tip.GetUnit = function() error("boom") end
    assertNil(Compat.TooltipUnitGUID(tip, nil))
    assertNil(Compat.TooltipUnitGUID(nil, nil))
end)

test("npc tip compat: the modifier setting's key: always, Shift, Ctrl, Alt", function()
    local NS, m = enabled({ load = false })
    local Compat = NS.Compat
    assertTrue(Compat.ModifierDown("always")); assertTrue(Compat.ModifierDown(nil))
    m.shift, m.ctrl = false, false
    m.IsAltKeyDown = function() return m.alt == true end
    assertFalse(Compat.ModifierDown("shift")); assertFalse(Compat.ModifierDown("ctrl")); assertFalse(Compat.ModifierDown("alt"))
    m.shift, m.ctrl, m.alt = true, true, true
    assertTrue(Compat.ModifierDown("shift")); assertTrue(Compat.ModifierDown("ctrl")); assertTrue(Compat.ModifierDown("alt"))
    m.IsAltKeyDown = nil
    assertFalse(Compat.ModifierDown("alt"), "no API")
end)

-- ── the block ───────────────────────────────────────────────────────────────────────────────

test("npc tip: a rare's hover draws the label with its facts and its sections in the spec's order", function()
    local _, _, tdp = enabled()
    local tip = tdp.tooltip("GameTooltip")
    local b = hover(tdp, tip, IDS.stalker)
    assertEqual(b[1], " ", "the separator's spacer")
    assertEqual(b[2], "Search Master | Level 30-31 · Rare Elite · 4 spawns")
    local drops, skins, worth = find(b, "Top drops"), find(b, "Skinned into"), find(b, "Worth per kill")
    assertTrue(drops and skins and worth, "drops, worth and skins drawn")
    assertTrue(drops < worth and worth < skins, "in the spec's order")
    assertEqual(b[drops], "Top drops | by chance")
    assertTrue(b[drops + 2]:find("Invented Fang | 60%", 1, true) ~= nil, b[drops + 2])
    assertTrue(b[skins + 2]:find("Invented Pelt | 90%", 1, true) ~= nil, b[skins + 2])
    assertTrue(b[skins]:find("Skinning 150", 1, true) ~= nil, "the classic rule from level 30 (x5): " .. b[skins])
    assertEqual(b[worth], "Worth per kill | 905c")
    assertEqual(b[worth + 2], "  in drops | 5c"); assertEqual(b[worth + 3], "  money (average) | 900c")
end)

test("npc tip: worth per kill counts a drop at its auction net when the verdict's rule says Auction (FU-IS-WORTH, C4)", function()
    local price = 2000
    local NS, _, tdp = enabled({ setup = function(mm)
        -- an Auctionator double's id read (invented price): the tonic sells for 8c, an auction 2000c
        mm.Auctionator = { API = { v1 = { GetAuctionPriceByItemID = function(_, id)
            return id == IDS.tonic and price or nil
        end } } }
    end })
    local tip = tdp.tooltip("GameTooltip")
    local b = hover(tdp, tip, IDS.stalker)
    local worth = find(b, "Worth per kill")
    -- red under: the raw 2000c counted (2100c), not 2000 less the 5% cut less the 100c deposit
    assertEqual(b[worth], "Worth per kill | 1980c")
    assertEqual(b[worth + 2], "  in drops (with auction) | 1080c")
    assertEqual(b[worth + 3], "  money (average) | 900c")
    -- the comparison off: the plain vendor figure at once (the Prices tab's change moves the stamp)
    NS.SchemaRuntime.Set("auction.enabled", false)
    b = hover(tdp, tip, IDS.stalker)
    worth = find(b, "Worth per kill")
    assertEqual(b[worth], "Worth per kill | 905c")
    assertEqual(b[worth + 2], "  in drops | 5c")
    -- a price the deposit eats (20c less 5% less 100c): the vendor's, with no "with auction" words
    NS.SchemaRuntime.Set("auction.enabled", true)
    price = 20
    NS.ItemSearchAuction.Touch()
    b = hover(tdp, tip, IDS.stalker)
    worth = find(b, "Worth per kill")
    assertEqual(b[worth], "Worth per kill | 905c"); assertEqual(b[worth + 2], "  in drops | 5c")
end)

test("npc tip: no block for a player, a pet, a secret GUID or a creature with nothing to show", function()
    local _, _, tdp = enabled()
    local tip = tdp.tooltip("GameTooltip")
    tdp.showUnit(tip, "Player-1234-0ABCDEF0")
    assertEqual(#block(tdp, tip), 0, "a player")
    assertEqual(#hover(tdp, tip, IDS.gnoll, "Pet"), 0, "a pet")
    tdp.hide(tip); tdp.showUnit(tip, T.secret(guid(IDS.stalker)))
    assertEqual(#block(tdp, tip), 0, "a secret GUID")
    assertEqual(#hover(tdp, tip, 991999), 0, "a creature ForeverDB does not know")
    assertTrue(#hover(tdp, tip, IDS.stalker) > 0, "the rare")
end)

test("npc tip: the first creature hover loads ForeverDB the next frame; the indexes build the frame after; then the block", function()
    local _, m, tdp, fake = enabled({ load = false })
    local tip = tdp.tooltip("GameTooltip")
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    m.advance(60)
    assertEqual(fake.loads, 0, "login loads nothing")
    -- red under: a block before the load, or a load inside the post call
    assertEqual(#hover(tdp, tip, IDS.stalker), 0); assertEqual(fake.loads, 0)
    m.__fireTimers()   -- one frame
    assertEqual(fake.loads, 1, "the hover asked, the next frame")
    -- red under: an index build inside the post call (the anti-goal), or a step in the load's frame
    assertEqual(#hover(tdp, tip, IDS.stalker), 0, "the indexes are asked for, not built, in the post call")
    for _ = 1, 5 do m.__fireTimers() end   -- the stepper's frames (NS-FIX-3)
    assertTrue(#hover(tdp, tip, IDS.stalker) > 0, "stepped from the frame after the load: the block shows")
end)

test("npc tip: the indexes are never built in combat; the hover after it builds them", function()
    local NS, m, tdp = enabled({ prepare = false })
    local tip = tdp.tooltip("GameTooltip")
    m.inCombat = true
    hover(tdp, tip, IDS.stalker); m.advance(0)
    assertFalse(NS.NPCSearch.Prepared(), "never in combat")
    m.inCombat = false
    -- the stepper waits for combat's end (NS-FIX-3), not for the next hover
    m.fireEvent("PLAYER_REGEN_ENABLED"); m.advance(0)
    assertTrue(NS.NPCSearch.Prepared())
    assertTrue(#hover(tdp, tip, IDS.stalker) > 0)
end)

test("npc tip: a ForeverDB_Full load never rebuilds the creature indexes inside the post call", function()
    local NS, m, tdp = enabled({ full = "present" })
    local tip = tdp.tooltip("GameTooltip")
    local FDBlib = NS.ForeverDB
    assertTrue(#hover(tdp, tip, IDS.stalker) > 0, "built: the block shows")
    assertEqual(FDBlib.IndexStatus().drops.origin, "base")
    -- the window's ask loads Full: the drops index is stale, and the base's still answers (NS-FIX-3)
    NS.ItemSearch.WantFull()
    assertFalse(NS.ItemSearch.FullIn(), "asked, never loaded in the asking call")
    -- Full's frame, then (at the latest) the frame Search Master hears it in; no step has run yet
    for _ = 1, 2 do if not NS.ItemSearch.FullIn() then m.__fireTimers() end end
    assertTrue(NS.ItemSearch.FullIn(), "Full is in, a frame later")
    assertTrue(NS.NPCSearch.Prepared())
    local prepares, inHover = 0, false
    local prep = FDBlib.PrepareIndexes
    FDBlib.PrepareIndexes = function(...)
        if inHover then prepares = prepares + 1 end
        return prep(...)
    end
    inHover = true
    local b = hover(tdp, tip, IDS.stalker)
    inHover = false
    -- red under: a lookup rebuilding the indexes over Full's tables inside the post call
    assertEqual(prepares, 0, "no PrepareIndexes inside the post call")
    assertEqual(FDBlib.IndexStatus().drops.origin, "base", "no index rebuilt inside the post call")
    assertTrue(#b > 0, "the hover draws from the base's indexes while Full's rebuild steps")
    m.advance(0)
    assertEqual(prepares, 0, "stepped, never built in one go")
    assertEqual(FDBlib.IndexStatus().drops.origin, "full")
    assertTrue(#hover(tdp, tip, IDS.stalker) > 0)
    FDBlib.PrepareIndexes = prep
end)

test("npc tip: after a cache clear with the same tables nothing rebuilds and no hover is lost", function()
    local NS, m, tdp = enabled()
    local tip = tdp.tooltip("GameTooltip")
    NS.ItemSearch.Invalidate()
    assertTrue(NS.NPCSearch.Prepared(), "the indexes built stay")
    assertTrue(#hover(tdp, tip, IDS.stalker) > 0, "so no hover is lost")
    local runs = NS.NPCSearch.StepState().runs
    m.advance(0)
    assertEqual(NS.NPCSearch.StepState().runs, runs, "the stepper found nothing to build")
end)

test("npc tip: a quest under a collapsed log header still reads as in your log (IsOnQuest)", function()
    local _, m, tdp = enabled()
    local tip = tdp.tooltip("GameTooltip")
    m.C_QuestLog = {
        IsOnQuest = function(id) return id == IDS.fangs end,
        IsQuestFlaggedCompleted = function() return false end,
    }
    -- the 1.12-style log lists only its collapsed header: the quest under it is not walked
    m.GetNumQuestLogEntries = function() return 1 end
    m.GetQuestLogTitle = function() return "Elwynn Forest", 0, nil, true, true end
    m.fireEvent("QUEST_LOG_UPDATE")
    local b = hover(tdp, tip, IDS.stalker)
    local inLog = find(b, "In your log")
    assertTrue(inLog ~= nil, "an In your log section (ItemSearch#17)")
    -- red under: the log set's miss read as "todo" without asking IsOnQuest
    assertEqual(b[inLog + 2], "  # Fixture Fangs")
    m.GetNumQuestLogEntries, m.GetQuestLogTitle = nil, nil
end)

test("npc tip: the gates: the tooltip switch, the creature switch, the stand-down and the modifier", function()
    local NS, m, tdp = enabled()
    local tip = tdp.tooltip("GameTooltip")
    local p = NS.db.profile
    p.creatures.enabled = false
    assertEqual(#hover(tdp, tip, IDS.stalker), 0, "the creature switch off")
    p.creatures.enabled = true
    p.tooltip.enabled = false
    assertEqual(#hover(tdp, tip, IDS.stalker), 0, "the tooltip block's switch off")
    p.tooltip.enabled = true
    for _, which in ipairs({ "shift", "ctrl", "alt" }) do
        p.creatures.modifier = which
        m.shift, m.ctrl, m.alt = false, false, false
        m.IsAltKeyDown = function() return m.alt == true end
        assertEqual(#hover(tdp, tip, IDS.stalker), 0, which .. " up")
        m[which] = true
        assertTrue(#hover(tdp, tip, IDS.stalker) > 0, which .. " held")
    end
    p.creatures.modifier = "always"
    NS.SchemaRuntime.Set("enabled", false)
    assertEqual(#hover(tdp, tip, IDS.stalker), 0, "stood down")
    NS.SchemaRuntime.Set("enabled", true)
    -- the stand-up empties the caches: the indexes are prepared the next frame, never on the hover
    m.advance(0)
    assertTrue(#hover(tdp, tip, IDS.stalker) > 0, "stood up again")
end)

test("npc tip: never twice: a second post call for the same creature without a clear writes nothing", function()
    local _, _, tdp = enabled()
    local tip = tdp.tooltip("GameTooltip")
    local n = #hover(tdp, tip, IDS.stalker)
    local data = { type = 2, guid = guid(IDS.stalker) }
    for _, fn in ipairs(tdp.postCalls[2]) do fn(tip, data) end
    assertEqual(#block(tdp, tip), n)
end)

test("npc tip: each section switches off; every section off is no block at all", function()
    local NS, _, tdp = enabled()
    local tip = tdp.tooltip("GameTooltip")
    local s = NS.db.profile.creatures.sections
    s.drops = false
    local b = hover(tdp, tip, IDS.stalker)
    assertNil(find(b, "Top drops")); assertTrue(find(b, "Skinned into") ~= nil)
    s.rare = false
    b = hover(tdp, tip, IDS.stalker)
    assertEqual(b[2], "Search Master | Level 30-31 · Rare Elite", "no spawn count")
    for key in pairs(NS.NPCSearchTip.SECTIONS) do s[key] = false end
    -- red under: a label-only block on every creature
    assertEqual(#hover(tdp, tip, IDS.stalker), 0)
end)

-- FU-IS-SECTLIST: the block writes its sections in creatures.sectionOrder's order, and a move refills
-- the same tooltip (the lines cache keys on the order). red under: NT.ORDER read at paint.
test("npc tip: the sections follow creatures.sectionOrder, and a move refills the block", function()
    local NS, _, tdp = enabled()
    local tip = tdp.tooltip("GameTooltip")
    local b = hover(tdp, tip, IDS.stalker)
    assertTrue(find(b, "Top drops") < find(b, "Worth per kill") and find(b, "Worth per kill") < find(b, "Skinned into"))
    assertTrue(NS.SetByPath("creatures.sectionOrder", { "skins", "worth", "drops", "quests", "stillNeed", "vendor", "trainer" }))
    b = hover(tdp, tip, IDS.stalker)
    assertTrue(find(b, "Skinned into") < find(b, "Worth per kill") and find(b, "Worth per kill") < find(b, "Top drops"),
        table.concat(b, "\n"))
    -- a stored order missing a key still writes it, after the stored ones in the default order
    assertTrue(NS.SetByPath("creatures.sectionOrder", { "worth" }))
    b = hover(tdp, tip, IDS.stalker)
    assertTrue(find(b, "Worth per kill") < find(b, "Top drops") and find(b, "Top drops") < find(b, "Skinned into"))
end)

test("npc tip: rows stop at tooltip.rows with \"and N more\"", function()
    local NS, _, tdp = enabled()
    local tip = tdp.tooltip("GameTooltip")
    NS.db.profile.tooltip.rows = 1
    local b = hover(tdp, tip, IDS.stalker)
    local drops = find(b, "Top drops")
    assertTrue(b[drops + 2]:find("Invented Fang", 1, true) ~= nil)
    -- FU-IS-MOREBULLET: no dot, as Quests' (the owner, 2026-12-23)
    assertEqual(b[drops + 3], "  and 1 more")
end)

-- The owner, 2026-12-23: no dot before a Quests or Worth per kill row, nor the Quests "and N more"
-- (every creature section's "and N more" since FU-IS-MOREBULLET, below); P.more draws no dot in the
-- item tooltip either (FU-IS-ITEMMORE).
test("npc tip: Quests and Worth per kill rows, and the Quests \"and N more\", carry no dot", function()
    local NS = enabled()
    local P = NS.ItemSearchTip.Parts
    local out = {}
    P.more(out, 3)
    assertEqual(plain(out[1].text), "  and 3 more")
    assertEqual(P.indent, "  ")
end)

-- The quest log double: `ids` in the log, `ready` among them ready to turn in, `done` flagged complete;
-- `objectives` the GetQuestObjectives answers per quest (none: the API absent).
local function questLog(m, ids, ready, done, objectives)
    local set = {}
    for _, id in ipairs(ids or {}) do set[id] = true end
    m.C_QuestLog = {
        GetNumQuestLogEntries = function() return #(ids or {}) end,
        GetInfo = function(i) return ids[i] and { questID = ids[i] } or nil end,
        IsQuestFlaggedCompleted = function(id) return done == id end,
        ReadyForTurnIn = function(id) return set[id] == true and ready == id end,
        GetQuestObjectives = objectives and function(id) return objectives[id] end or nil,
    }
    m.fireEvent("QUEST_LOG_UPDATE")
end

-- A fresh hover of the stalker: the raw line `needle` stands on, its index among the block's lines, the block.
local function rawLine(tdp, tip, needle)
    local b = hover(tdp, tip, IDS.stalker)
    local i = find(b, needle)
    return i and tdp.texts(tip)[i + 1], i, b
end

-- FU-IS-RACEBIT (the owner, 2026-12-23: a High Order Skyborne character's drop quests missing from a
-- creature's Quests). The fixture's fangs quest with its race mask set to `mask`, the player Alliance
-- Skyborne, race 95.
local function skyborne(mask)
    local data = FDB.fixture()
    data.qx[IDS.fangs][1] = mask
    return { data = data, setup = function(mm) mm.UnitRace = function() return "Skyborne", "Skyborne", 95 end end }
end

test("npc tip: a Skyborne player's race-limited drop quest is listed under Quests (FU-IS-RACEBIT)", function()
    local _, _, tdp = enabled(skyborne(2 ^ 32 + 1))   -- race 1 and Alliance Skyborne (bit 32)
    local tip = tdp.tooltip("GameTooltip")
    local b = hover(tdp, tip, IDS.stalker)
    assertTrue(find(b, "Quests") ~= nil, "a Quests section")
    -- red under: race 95 tested at bit 94, the quest hidden as another race's
    assertTrue(find(b, "Fixture Fangs |") ~= nil, table.concat(b, " / "))
end)

test("npc tip: a quest in your log is listed though its race mask refuses you (FU-IS-RACEBIT)", function()
    local _, m, tdp = enabled(skyborne(2))   -- race 2 only
    local tip = tdp.tooltip("GameTooltip")
    assertNil(find(hover(tdp, tip, IDS.stalker), "Fixture Fangs |"), "not in the log: another race's")
    questLog(m, { IDS.fangs })
    local b = hover(tdp, tip, IDS.stalker)
    local inLog = find(b, "In your log")
    assertTrue(inLog ~= nil, "an In your log section (ItemSearch#17)")
    -- red under: the in-log quest hidden by its mask
    assertEqual(b[inLog + 2], "  # Fixture Fangs")
end)

test("npc tip: a quest in your log is orange with the game's `?` (IR-IS-T1, R1), first, and names its drop", function()
    local NS, m, tdp = enabled()
    local IST = NS.ItemSearchTip
    local tip = tdp.tooltip("GameTooltip")
    questLog(m, { IDS.fangs })
    local b = hover(tdp, tip, IDS.stalker)
    -- In your log, first (ItemSearch#17): no objective read, so the relation alone under the title
    local quests = find(b, "In your log")
    assertTrue(quests ~= nil, "an In your log section")
    assertEqual(b[quests + 2], "  # Fixture Fangs"); assertEqual(b[quests + 3], "#loot")
    local raw = tdp.texts(tip)
    -- red under: the in-log quest marked with the orange `!` (the old inLog mark) rather than the `?`
    assertTrue(raw[3 + quests]:find(IST.QuestMark("log"), 1, true) ~= nil, "the in-log `?`: " .. raw[3 + quests])
    local drops = find(b, "Top drops")
    -- the drop row starts with its item icon's room, no quest mark (IR-IS-T3, R4): its sub-line names the quest
    assertEqual(b[drops + 2], "#Invented Fang | 60%", "the in-log quest's drop first")
    assertNil(raw[3 + drops]:find(IST.QuestMark("log"), 1, true), "no `?` on the drop: " .. raw[3 + drops])
    assertEqual(b[drops + 3], "#for Fixture Fangs (in your log)", "under the name (FU-IS-GAP)")
    local r, g, bl = NS.SkinColor("is.inLog")
    local line = tip.__lines[1 + quests + 2]
    -- red under: the in-log row drawn plain rather than the owner token is.inLog
    assertEqual(table.concat({ line.r, line.g, line.b }, ","), table.concat({ r, g, bl }, ","))
    -- the drop's "for <quest>" line: its objective's progress tone, none read so the in-progress one (IS17-1)
    assertEqual(tip.__lines[1 + drops + 3].r, (NS.SkinColor("is.objProgress")))
end)

-- The stalker's fangs quest in your log, its Invented Fang objective at `have` of `need`.
local function fangsAt(m, have, need, extra)
    local list = { { text = ("Invented Fang: %d/%d"):format(have, need), type = "item", finished = have >= need,
        numFulfilled = have, numRequired = need } }
    for _, o in ipairs(extra or {}) do list[#list + 1] = o end
    questLog(m, { IDS.fangs }, nil, nil, { [IDS.fangs] = list })
end

-- The kept line of the quest row (its right side and tone as the block was given them).
local function keptRow(NS, tip, needle)
    for _, line in ipairs(NS.NPCSearchTipCache.Of(tip) or {}) do
        if tostring(line.text):find(needle, 1, true) then return line end
    end
    return nil
end

test("npc tip: a quest in your log shows its progress from the quest log: \"3/10 Invented Fang\" (IR-IS-T2, R2, R3; IS17-1)", function()
    local NS, m, tdp = enabled()
    local tip = tdp.tooltip("GameTooltip")
    fangsAt(m, 3, 10)
    local _, at, b = rawLine(tdp, tip, "Fixture Fangs")
    -- red under: no progress read (the relation alone) or the old "its drop" word
    assertEqual(b[at], "  # Fixture Fangs"); assertEqual(b[at + 1], "#3/10 Invented Fang (60%)")
    assertEqual(keptRow(NS, tip, "3/10 Invented Fang").tone, "objProgress")
    -- the window's Need column keeps the right side's words (NT.QuestNeed): "<verb> a/b" each in
    -- relation order, a finished one green
    local NT = NS.NPCSearchTip
    local q = { id = 1, title = "Yeti Hunt", level = 30, relation = "kill", relations = { "kill", "drop" },
        status = "log", inLog = true, progress = { { relation = "kill", have = 8, need = 8, finished = true },
            { relation = "drop", have = 3, need = 10, finished = false } } }
    local right, tone = NT.QuestNeed(q)
    -- red under: the finished objective drawn in the row's in-log tone, or one objective alone
    assertEqual(right, NS.ItemSearchTip.Parts.colored("kill 8/8", "good") .. " · loot 3/10")
    assertEqual(tone, "inLog")
end)

test("npc tip: every objective done is green, and the progress moves with the quest log (IR-IS-T2, R2)", function()
    local NS, m, tdp = enabled()
    local tip = tdp.tooltip("GameTooltip")
    fangsAt(m, 3, 10)
    local _, at, b = rawLine(tdp, tip, "Fixture Fangs")
    assertEqual(b[at + 1], "#3/10 Invented Fang (60%)")
    -- red under: the sub-line kept from the build before the quest log update
    fangsAt(m, 10, 10)
    _, at, b = rawLine(tdp, tip, "Fixture Fangs")
    assertEqual(b[at + 1], "#10/10 Invented Fang (60%)")
    assertEqual(keptRow(NS, tip, "10/10 Invented Fang").tone, "objDone", "the objective done: its green (IS17-1)")
    -- no objective of this creature's: the relation alone, muted
    questLog(m, { IDS.fangs }, nil, nil, { [IDS.fangs] = { { text = "Linen Cloth: 1/6", type = "item" } } })
    _, at, b = rawLine(tdp, tip, "Fixture Fangs")
    assertEqual(b[at + 1], "#loot")
end)

test("npc tip: the objectives are read once per quest log generation, not per refill (IR-IS-T2)", function()
    local NS, m, tdp = enabled()
    local tip = tdp.tooltip("GameTooltip")
    fangsAt(m, 3, 10)
    local reads, read = 0, m.C_QuestLog.GetQuestObjectives
    m.C_QuestLog.GetQuestObjectives = function(...) reads = reads + 1; return read(...) end
    hover(tdp, tip, IDS.stalker)
    hover(tdp, tip, IDS.stalker)
    -- red under: the log read on every build of the lines
    assertEqual(reads, 1)
    assertTrue(NS.NPCSearch.Objectives(IDS.fangs) ~= nil); assertEqual(reads, 1, "kept for the generation")
    m.fireEvent("QUEST_LOG_UPDATE")
    NS.NPCSearch.Objectives(IDS.fangs)
    assertEqual(reads, 2, "a quest log update reads again")
end)

test("npc tip: a quest ready to turn in is the green `?` with \"turn in\" (IR-IS-T1, R1)", function()
    local NS, m, tdp = enabled()
    local IST = NS.ItemSearchTip
    local tip = tdp.tooltip("GameTooltip")
    questLog(m, { IDS.fangs }, IDS.fangs)
    local raw, at, b = rawLine(tdp, tip, "Fixture Fangs")
    assertTrue(raw ~= nil, "the quest row")
    -- In your log (ItemSearch#17): the title, then one "turn in" line
    assertEqual(b[at], "  # Fixture Fangs"); assertEqual(b[at + 1], "#turn in")
    assertTrue(raw:find(IST.QuestMark("ready"), 1, true) ~= nil, "the green `?`: " .. raw)
    local kept
    for _, line in ipairs(NS.NPCSearchTipCache.Of(tip)) do
        if not kept and tostring(line.text):find("Fixture Fangs", 1, true) then kept = line end
    end
    -- red under: the title drawn in the in-log tone rather than green
    assertEqual(kept and kept.tone, "good")
    local drops = find(b, "Top drops")
    assertNil(tdp.texts(tip)[2 + drops]:find(IST.QuestMark("ready"), 1, true), "the drop: its icon, no mark (IR-IS-T3)")
end)

test("npc tip: a quest not picked up is the `!`; too low the dim `!` \"from level N\" (IR-IS-T1, R1)", function()
    local NS, m, tdp = enabled()
    local IST = NS.ItemSearchTip
    local tip = tdp.tooltip("GameTooltip")
    questLog(m, {})
    local raw, at, b = rawLine(tdp, tip, "Fixture Fangs |")
    assertEqual(b[at], "  # Fixture Fangs | loot · level 30")
    -- red under: a quest you can pick up marked with the gray `?` (the old "log" mark)
    assertTrue(raw:find(IST.QuestMark("can"), 1, true) ~= nil, "the yellow `!`: " .. raw)
    local drops = find(b, "Top drops")
    assertNil(tdp.texts(tip)[2 + drops]:find(IST.QuestMark("can"), 1, true), "the drop: its icon, no mark (IR-IS-T3)")
    -- too low: the quest's minimum level (25) is above yours
    m.__context.level = 20
    raw, at, b = rawLine(tdp, tip, "Fixture Fangs |")
    assertEqual(b[at], "  # Fixture Fangs | loot · from level 25")
    assertTrue(raw:find(IST.QuestMark("high"), 1, true) ~= nil, "the dim `!`: " .. raw)
end)

test("npc tip: a completed quest is the green check, shown only with Hide completed off (IR-IS-T1, R1)", function()
    local NS, m, tdp = enabled()
    local IST = NS.ItemSearchTip
    local tip = tdp.tooltip("GameTooltip")
    questLog(m, {}, nil, IDS.fangs)
    local _, at = rawLine(tdp, tip, "Fixture Fangs |")
    assertNil(at, "hidden by default (hideCompleted)")
    NS.db.profile.tooltip.hideCompleted = false
    local raw = rawLine(tdp, tip, "Fixture Fangs |")
    assertTrue(raw ~= nil and raw:find(IST.QuestMark("done"), 1, true) ~= nil, "the green check: " .. tostring(raw))
end)

-- ── the item icons on Top drops and Still need (IR-IS-T3, ruling R4) ───────────────────────────

-- The icon slots hung on `tip` and shown now, in order.
local function shownIcons(NS, tip)
    local out = {}
    for _, s in ipairs(NS.ItemSearchTipIcons.Of(tip) or {}) do
        if s.frame:IsShown() then out[#out + 1] = s end
    end
    return out
end

-- No border (FU-IS-NOEDGE, the owner 2026-12-23: "All item icons have a white border, remove this
-- please"): the slot has no edge fill and its art fills the frame to its
-- corners (no inset). red under: FU-IS-EDGE's neutral edge fill, the art one physical pixel in.
local function assertNoBorder(s)
    assertNil(s.edge, "no edge fill")
    local p1, r1, q1, x1, y1 = s.art:GetPoint(1)
    local p2, r2, q2, x2, y2 = s.art:GetPoint(2)
    assertEqual(table.concat({ tostring(p1), tostring(q1), x1, y1 }, ","), "TOPLEFT,TOPLEFT,0,0", "the art to the top left corner")
    assertEqual(table.concat({ tostring(p2), tostring(q2), x2, y2 }, ","), "BOTTOMRIGHT,BOTTOMRIGHT,0,0", "the art to the bottom right corner")
    assertTrue(r1 == s.frame and r2 == s.frame, "anchored to its own frame")
end

test("npc tip: each drop row starts with its item icon, cropped 0.08, with no border whatever the verdict (IR-IS-T3, FU-IS-NOEDGE)", function()
    local NS, m, tdp = enabled({ badge = true })
    m.itemIcons[IDS.tonic] = 135001
    -- each drop's verdict, its look named (the verdict engine's answers are the badge suites')
    local NB, AU = NS.NPCSearchBadges, NS.ItemSearchAuction
    local badge, look = NB.Badge, AU.Look
    local LOOK = { [IDS.fang] = "auction", [IDS.tonic] = "toss" }
    NB.Badge = function(id) return LOOK[id] and { look = LOOK[id] } or nil end
    AU.Look = function(v) return v.look or look(v) end
    local tip = tdp.tooltip("GameTooltip")
    local b = hover(tdp, tip, IDS.stalker)
    local drops = find(b, "Top drops")
    -- red under: the bullet, the verdict glyph and a quest mark before the name (the old row)
    assertEqual(b[drops + 2], "#Invented Fang | 60%", "the icon's room, then the name")
    local icons = shownIcons(NS, tip)
    assertEqual(#icons, 2, "one hung icon a drop row")
    assertEqual(icons[1].icon, 134400); assertEqual(icons[2].icon, 135001)
    -- the art cropped by the library's ICON_CROP, never a hand-written inset (skinning-§11)
    assertEqual(table.concat(icons[2].art.__coords, ","), "0.08,0.92,0.08,0.92")
    -- no border with the badge on and a verdict known (the owner, 2026-12-23: first the verdict-toned
    -- edge, then the neutral one, "All item icons have a white border, remove this please")
    assertNoBorder(icons[1]); assertNoBorder(icons[2])
    NB.Badge, AU.Look = badge, look
    -- hung on its line, INDENT units in from its left font string, the line's height (body + PAD)
    local point, rel, _, x = icons[1].frame:GetPoint(1)
    assertEqual(point, "LEFT"); assertEqual(x, NS.Constants.ITEM_SEARCH.TIP_ICON.INDENT)
    assertTrue(rel ~= nil, "anchored to its line's font string")
    assertEqual(icons[1].size, NS.ItemSearchTipFonts.Sizes().body + NS.Constants.ITEM_SEARCH.TIP_ICON.PAD)
    assertEqual(NS.NPCSearchTip.BadgeGlyph(nil), "", "the window's glyph helper stays")
end)

-- The leading texture escape's height and width in a line's raw text, or nil.
local function leadEscape(s)
    local h, w = (s or ""):match("^|T[^:|]*:(%d+):(%d+)")
    return tonumber(h), tonumber(w)
end

-- The probe the icon room is measured on (FU-IS-GAP2), answering each escape `ratio` of its asked width
-- (the owner's 2026-12-22 screenshot: about 0.88), counting its measures; `ratio` 0 answers nothing.
local function probeAt(NS, tip, ratio)
    local probe = NS.ItemSearchTipIcons.Probe(tip)
    local count = { n = 0 }
    probe.GetStringWidth = function(self)
        count.n = count.n + 1
        local w = tonumber(tostring(self.__text or ""):match("^|T[^:|]*:%d+:(%d+)"))
        return (w or 0) * ratio
    end
    return count
end

test("npc tip: a drop row's name starts GAP past its icon, the \"for <quest>\" line under the name (FU-IS-GAP, F1)", function()
    local NS, m, tdp = enabled()
    local K = NS.Constants.ITEM_SEARCH.TIP_ICON
    local tip = tdp.tooltip("GameTooltip")
    questLog(m, { IDS.fangs })
    -- a client that draws the escape at its asked width: the room asked is the room wanted
    probeAt(NS, tip, 1)
    local b = hover(tdp, tip, IDS.stalker)
    local drops = find(b, "Top drops")
    local raw = tdp.texts(tip)
    local body = NS.ItemSearchTipFonts.Sizes().body
    assertEqual(K.GAP, 4, "the owner's gap (F1)")
    local h, w = leadEscape(raw[3 + drops])
    assertEqual(w, K.INDENT + body + K.PAD + K.GAP, "the name's room: the indent, the icon, the gap")
    -- FU-IS-GAP made the spacer one unit tall, reading the lost gap as the tall escape's; that theory
    -- did not hold (the owner's screenshot, 2026-12-22: the one-unit escape still drawn ~12% narrow,
    -- FU-IS-GAP2 measures it). The spacer stays one unit tall: the hung icon sets the line's height.
    assertTrue(h ~= nil and h <= body, "the spacer no taller than the text: " .. tostring(h))
    local icon = shownIcons(NS, tip)[1]
    local _, _, _, x = icon.frame:GetPoint(1)
    assertEqual(w - (x + icon.size), K.GAP, "the name GAP units past the icon's right edge")
    -- the "for <quest>" sub-line starts where the name does
    local sub = raw[4 + drops]
    assertTrue(sub:find("for Fixture Fangs (in your log)", 1, true) ~= nil, sub)
    local sh, sw = leadEscape(sub)
    -- red under: the sub-line indented by six spaces, which never matched the icon's room
    assertEqual(sw, w, "indented to the name: " .. sub)
    assertEqual(sh, h)
    assertEqual(#shownIcons(NS, tip), 2, "no icon on the sub-line")
end)

test("npc tip: the icon's room is measured in the line's font and asked wider when drawn narrow (FU-IS-GAP2)", function()
    local NS, m, tdp = enabled()
    local K = NS.Constants.ITEM_SEARCH.TIP_ICON
    local ISTI = NS.ItemSearchTipIcons
    local tip = tdp.tooltip("GameTooltip")
    questLog(m, { IDS.fangs })
    -- In your log off: its sub-lines' lead is measured on the same probe (ItemSearch#17, its own suite)
    NS.db.profile.creatures.sections.inLog = false
    local logged, real = {}, NS.Debug
    NS.Debug = function(cat, fmt, ...)
        if cat == "TIP" then logged[#logged + 1] = fmt:format(...) end
        return real(cat, fmt, ...)
    end
    -- the owner's client: the escape drawn 0.88 of its asked width (2026-12-22 screenshot)
    local count = probeAt(NS, tip, 0.88)
    local b = hover(tdp, tip, IDS.stalker)
    local drops = find(b, "Top drops")
    local raw = tdp.texts(tip)
    local size = ISTI.Size(NS.ItemSearchTipFonts.Sizes().body)
    local wanted = K.INDENT + size + K.GAP
    local _, w = leadEscape(raw[3 + drops])
    -- red under: the escape asked at the wanted width, so drawn 0.88 of it and the name on the icon
    assertTrue(w * 0.88 >= wanted, ("the name's room drawn %.1f, wanted %d"):format(w * 0.88, wanted))
    assertEqual(w, math.ceil(wanted * wanted / (wanted * 0.88)), "one corrective step")
    assertEqual(ISTI.Correct(wanted, wanted * 0.88), w)
    local icon = shownIcons(NS, tip)[1]
    local _, _, _, x = icon.frame:GetPoint(1)
    assertTrue(w * 0.88 - (x + icon.size) >= K.GAP, "the name at least GAP past the icon's right edge")
    -- the sub-line on the same corrected spacer
    local _, sw = leadEscape(raw[4 + drops])
    assertEqual(sw, w, "the quest line under the name")
    assertEqual(count.n, 1, "one measure for the font")
    assertEqual(#logged, 1, "one debug line a new room")
    assertTrue(logged[1]:find(("tip icon room: asked %d, drawn %.1f, now asking %d (font "):format(wanted, wanted * 0.88, w),
        1, true) ~= nil, logged[1])
    -- a second paint measures nothing and logs nothing
    hover(tdp, tip, IDS.stalker)
    local _, w2 = leadEscape(tdp.texts(tip)[3 + drops])
    assertEqual(w2, w); assertEqual(count.n, 1, "a warm paint measures nothing"); assertEqual(#logged, 1)
    -- a font change (EllesmereUI's face, or a size) measures again
    local TDPF, face = TDP.LINE_FONT, TDP.LINE_FONT.face
    TDPF.face = "Fonts\\ARIALN.TTF"
    local ok, err = pcall(function()
        hover(tdp, tip, IDS.stalker)
        assertEqual(count.n, 2, "the new face measured")
        assertEqual(#logged, 2)
        assertTrue(logged[2]:find("ARIALN", 1, true) ~= nil, logged[2])
    end)
    TDPF.face = face
    NS.Debug = real
    assert(ok, err)
end)

test("npc tip: the clamps of the icon room's correction and its fallback with no measure (FU-IS-GAP2)", function()
    local NS, _, tdp = enabled()
    local K = NS.Constants.ITEM_SEARCH.TIP_ICON
    local ISTI = NS.ItemSearchTipIcons
    assertEqual(ISTI.Correct(23, 23), 23, "drawn as asked")
    assertEqual(ISTI.Correct(23, 30), 23, "never below the wanted width")
    assertEqual(ISTI.Correct(23, 5), 46, "never above twice the wanted width")
    assertEqual(ISTI.Correct(23, 0), 23); assertEqual(ISTI.Correct(23, nil), 23)
    assertEqual(ISTI.Correct(23, 0 / 0), 23, "NaN")
    -- a client (or a harness) that answers no width: today's room, tried a few paints, then kept
    local tip = tdp.tooltip("GameTooltip")
    local count = probeAt(NS, tip, 0)
    local wanted = K.INDENT + ISTI.Size(NS.ItemSearchTipFonts.Sizes().body) + K.GAP
    for _ = 1, K.PROBE_TRIES + 2 do
        local b = hover(tdp, tip, IDS.stalker)
        local drops = find(b, "Top drops")
        local _, w = leadEscape(tdp.texts(tip)[1 + drops + 2])
        assertEqual(w, wanted, "the wanted width")
    end
    assertEqual(count.n, K.PROBE_TRIES, "tried PROBE_TRIES paints, then no more")
end)

test("npc tip: with the badge off the drop icons stay, with no border (IR-IS-T3, FU-IS-NOEDGE)", function()
    local NS, _, tdp = enabled({ badge = false })
    local tip = tdp.tooltip("GameTooltip")
    hover(tdp, tip, IDS.stalker)
    local icons = shownIcons(NS, tip)
    -- red under: the icon left out, or a border drawn around it
    assertEqual(#icons, 2)
    for _, s in ipairs(icons) do assertNoBorder(s) end
end)

test("npc tip: an item with no icon draws the media fallback, whole; icons are read once per item (IR-IS-T3)", function()
    local NS, m, tdp = enabled()
    local reads, read = 0, m.C_Item.GetItemIconByID
    m.C_Item.GetItemIconByID = function(id)
        reads = reads + 1
        if id == IDS.tonic then return nil end
        return read(id)
    end
    local tip = tdp.tooltip("GameTooltip")
    hover(tdp, tip, IDS.stalker)
    local icons = shownIcons(NS, tip)
    local fallback = NS.Icon(NS.Constants.ITEM_SEARCH.TIP_ICON.FALLBACK)
    assertTrue(fallback ~= nil, "the media fallback resolves")
    assertEqual(icons[2].icon, fallback)
    -- a Ka0s media glyph is never cropped (spec §1.2)
    assertEqual(table.concat(icons[2].art.__coords, ","), "0,1,0,1")
    local after = reads
    NS.NPCSearch.Invalidate()
    hover(tdp, tip, IDS.stalker)
    -- red under: the client asked for the fang's icon on every build of the lines
    assertEqual(reads - after, 1, "only the item with no icon is asked again")
end)

test("npc tip: fewer drop rows hide the icons past them at once; a warm refill sets nothing again (IR-IS-T3)", function()
    local NS, _, tdp = enabled()
    local tip = tdp.tooltip("GameTooltip")
    hover(tdp, tip, IDS.stalker)
    assertEqual(#shownIcons(NS, tip), 2)
    local s = NS.ItemSearchTipIcons.Of(tip)[1]
    local sets, set = 0, s.art.SetTexture
    s.art.SetTexture = function(...) sets = sets + 1; return set(...) end
    local anchors, point = 0, s.art.SetPoint
    s.art.SetPoint = function(...) anchors = anchors + 1; return point(...) end
    hover(tdp, tip, IDS.stalker)
    -- red under: the art set again, or anchored again, on a refill of the same creature
    assertEqual(sets, 0)
    assertEqual(anchors, 0, "the art's anchors set once, when the slot was made")
    NS.db.profile.tooltip.rows = 1
    hover(tdp, tip, IDS.stalker)
    assertEqual(#shownIcons(NS, tip), 1, "the second slot hidden in the paint")
end)

test("npc tip: Still need rows carry the item icon with no border, its name in its quality color, no check mark (IR-IS-T3, FU-IS-NOEDGE)", function()
    local NS, _, tdp = enabled()
    local NT, IST = NS.NPCSearchTip, NS.ItemSearchTip
    local co = NT.Options()
    for k in pairs(co.sections) do co.sections[k] = k == "stillNeed" end
    local facts = { stillNeed = { { id = IDS.tonic, name = "Invented Tonic", quality = 2, chance = 0.0004 },
        { id = IDS.pelt, name = "Invented Pelt", quality = 1 } } }
    local o = IST.Options()
    o.badge = true
    local lines = NT.Lines(facts, o, co, nil, { level = 30 })
    local rows = {}
    for _, l in ipairs(lines) do if l.icon then rows[#rows + 1] = l end end
    assertEqual(#rows, 2, "an icon a row")
    for _, l in ipairs(rows) do
        -- red under: the green check (it read as a completed quest's) before the name
        assertNil(tostring(l.text):find(IST.QuestMark("done"), 1, true), l.text)
        -- red under: a tone asked for the icon's edge (there is no edge)
        assertNil(l.iconTone)
    end
    local r, g, b = NS.QualityColor(2)
    assertTrue(tostring(rows[1].text):find(NS.Colored("Invented Tonic", r, g, b), 1, true) ~= nil, "the name in its quality color")
    local tip = tdp.tooltip("GameTooltip")
    tdp.hide(tip)
    IST.Paint(tip, lines, false, nil)
    local icons = shownIcons(NS, tip)
    assertEqual(#icons, 2)
    assertNoBorder(icons[1]); assertNoBorder(icons[2])
end)

test("npc tip: the lines are kept per tooltip: a refill builds nothing; a quest log update builds again", function()
    local NS, m, tdp = enabled()
    local tip = tdp.tooltip("GameTooltip")
    local NPC = NS.NPCSearch
    local live, builds = NPC.Live, 0
    NPC.Live = function(...) builds = builds + 1; return live(...) end
    local first = hover(tdp, tip, IDS.stalker)
    assertEqual(builds, 1)
    local kept = NS.NPCSearchTipCache.Of(tip)
    local again = hover(tdp, tip, IDS.stalker)
    -- red under: every refill running the live model again
    assertEqual(builds, 1, "the refill paints the kept lines")
    assertTrue(NS.NPCSearchTipCache.Of(tip) == kept)
    assertEqual(table.concat(again, "\n"), table.concat(first, "\n"))
    m.fireEvent("QUEST_LOG_UPDATE")
    hover(tdp, tip, IDS.stalker)
    assertEqual(builds, 2, "the quest log moved")
    NS.db.profile.creatures.order = "quality"
    hover(tdp, tip, IDS.stalker)
    assertEqual(builds, 3, "an option moved")
    NPC.Live = live
end)

test("npc tip: the options read the defaults, and an unknown order or modifier falls back", function()
    local NS = enabled({ load = false })
    local o = NS.NPCSearchTip.Options()
    assertTrue(o.enabled); assertEqual(o.modifier, "always"); assertEqual(o.order, "chance")
    assertFalse(o.hideGray); assertFalse(o.otherFaction); assertTrue(o.groupRepeat)
    for key in pairs(NS.NPCSearchTip.SECTIONS) do assertTrue(o.sections[key], key) end
    NS.db.profile.creatures.order, NS.db.profile.creatures.modifier = "junk", "meta"
    o = NS.NPCSearchTip.Options()
    assertEqual(o.order, "chance"); assertEqual(o.modifier, "always")
end)

test("npc tip: a vendor's stock and a trainer's counts", function()
    local _, m, tdp = enabled()
    local tip = tdp.tooltip("GameTooltip")
    m.UnitLevel = function() return 40 end
    local b = hover(tdp, tip, IDS.vendor)
    local sells = find(b, "Sells ")
    assertTrue(sells ~= nil, table.concat(b, "\n"))
    b = hover(tdp, tip, IDS.artisan)
    local trains = find(b, "Trains ")
    assertTrue(trains ~= nil, table.concat(b, "\n"))
    assertEqual(b[trains + 1], " ", "the gap under the heading (FU-IS-HEADGAP)")
    assertTrue(b[trains + 2]:find("you can learn now", 1, true) ~= nil)
end)

test("npc tip: a stand-down cancels a next-frame prepare still pending (slash-commands-§7, IS-26)", function()
    local NS, m = enabled()
    -- the tables the indexes read changed (ForeverDB_Full came in): the invalidation arms a rebuild
    -- (NS-FIX-9: with the tables unchanged it arms nothing)
    NS.ItemSearch.FullIn = function() return true end
    NS.ItemSearch.Invalidate()
    assertTrue(NS.NPCSearch.StepState().armed, "the stepper is armed")
    local steps = NS.NPCSearch.StepState().steps
    NS.StandDown()
    assertFalse(NS.NPCSearch.StepState().armed)
    m.advance(0)
    -- red under: PrepareSoon's bare C_Timer.After(0), which no stand-down can cancel
    assertEqual(NS.NPCSearch.StepState().steps, steps, "nothing steps while stood down")
    NS.StandUp()
    NS.ForeverDB.Available()   -- ForeverDB loaded (the scheduler loads it; a lookup loads in the harness)
    NS.ItemSearch.Invalidate()
    m.advance(0)
    assertTrue(NS.NPCSearch.StepState().steps > steps, "a stood-up session steps again")
end)

test("npc tip: learning a trainer's spells moves its counts on the next hover (SPELLS_CHANGED)", function()
    local _, m, tdp = enabled()
    local tip = tdp.tooltip("GameTooltip")
    m.UnitLevel = function() return 40 end
    local b = hover(tdp, tip, IDS.artisan)
    local trains = find(b, "Trains ")
    assertTrue(trains ~= nil, table.concat(b, "\n"))
    local before = table.concat(b, "\n")
    m.IsPlayerSpell = function() return true end
    m.fireEvent("SPELLS_CHANGED")
    b = hover(tdp, tip, IDS.artisan)
    -- red under: a lines cache keyed on nothing a learned spell moves
    assertTrue(table.concat(b, "\n") ~= before, "the trainer's counts read the spells known now")
end)

-- FU-IS-MOREBULLET (the owner, 2026-12-23: "remove the bullet point from the 'and 17 more' from top
-- drops"): every creature section's "and N more" reads like Quests', the indent and no dot.
-- red under: Top drops, Still need, Sells and Skinned into writing "  · and N more".
test("npc tip: every section's \"and N more\" carries no dot, as Quests' (FU-IS-MOREBULLET)", function()
    local NS = enabled()
    local NT, IST = NS.NPCSearchTip, NS.ItemSearchTip
    local co = NT.Options()
    for k in pairs(co.sections) do co.sections[k] = true end
    local o = IST.Options()
    o.rows, o.hint = 1, false
    local function two(name) return { { id = IDS.fang, name = name, quality = 1, chance = 0.5 },
        { id = IDS.pelt, name = name .. " 2", quality = 1, chance = 0.2 } } end
    local facts = { npc = { minLevel = 30 },
        quests = { { id = 1, title = "Q1", level = 30, relation = "kill" }, { id = 2, title = "Q2", level = 30, relation = "kill" } },
        drops = two("Drop"), stillNeed = two("Need"), skins = two("Skin"),
        vendorLive = { count = 2, rows = two("Ware") } }
    local mores = 0
    for _, l in ipairs(NT.Lines(facts, o, co, nil, { level = 30 })) do
        local text = plain(tostring(l.text))
        if text:find("and %d+ more$") then
            mores = mores + 1
            assertEqual(text, "  and 1 more")
        end
    end
    assertEqual(mores, 5, "Quests, Top drops, Still need, Sells and Skinned into each capped")
end)

-- ── the library's line roles and section rules (IR-IS-T5, LibKa0s#142, spec §2.5) ─────────────

-- A creature's facts with a row in most sections: a quest in your log, five drops (the second for
-- that quest; two past the cap of three), the worth's two parts and one vendor row.
local function roleFacts()
    return { npc = { minLevel = 30 },
        quests = { { id = 1, title = "Yeti Hunt", level = 30, relation = "kill", status = "log", inLog = true } },
        drops = { { id = IDS.fang, name = "Invented Fang", quality = 1, chance = 0.6 },
            { id = IDS.tonic, name = "Invented Tonic", quality = 2, chance = 0.3, forQuest = { id = 1, title = "Yeti Hunt" } },
            { id = IDS.pelt, name = "Invented Pelt", quality = 1, chance = 0.1 },
            { id = IDS.blade, name = "Fixture Blade", quality = 1, chance = 0.05 },
            { id = IDS.ore, name = "Invented Ore", quality = 1, chance = 0.01 } },
        worth = { total = 120, drops = 100, money = 20 },
        vendorLive = { count = 1, rows = { { id = IDS.blade, name = "Fixture Blade", quality = 1, price = 50 } } } }
end

-- NT.Lines for roleFacts, every section on, three rows a section, the hint on with key `keyText`.
local function roleLines(NS, keyText, header)
    local NT, IST = NS.NPCSearchTip, NS.ItemSearchTip
    local co = NT.Options()
    for k in pairs(co.sections) do co.sections[k] = true end
    local o = IST.Options()
    o.rows, o.hint, o.header = 3, true, header ~= false
    return NT.Lines(roleFacts(), o, co, keyText, { level = 30 })
end

local function lineWith(lines, needle)
    for _, l in ipairs(lines) do
        if tostring(l.text):find(needle, 1, true) then return l end
    end
    return nil
end

test("npc tip roles: each line names its library role; a role's side has no tone, a meaning tone stays (IR-IS-T5, #142)", function()
    local NS = enabled()
    local lines = roleLines(NS, "K")
    for _, h in ipairs({ "In your log", "Top drops", "Worth per kill", "Sells 1" }) do
        local l = lineWith(lines, h)
        assertTrue(l ~= nil, h)
        -- red under: the heading drawn in the addon's own muted gold, no role
        assertEqual(l.role, "heading", h); assertNil(l.tone, h .. ": the heading role's color")
    end
    assertEqual(lineWith(lines, "Top drops").rightTone, "muted", "the order word keeps its dim tone")
    local q = lineWith(lines, "Yeti Hunt")
    assertEqual(q.role, "row"); assertEqual(q.tone, "inLog", "a quest in your log keeps its orange")
    local fang = lineWith(lines, "Invented Fang")
    assertEqual(fang.role, "row"); assertNil(fang.tone); assertNil(fang.rightTone)
    local sub = lineWith(lines, "for Yeti Hunt")
    assertEqual(sub.role, "subrow"); assertEqual(sub.tone, "objProgress", "its objective's progress tone (IS17-1)")
    local part = lineWith(lines, "in drops")
    assertEqual(part.role, "subrow"); assertNil(part.tone); assertNil(part.rightTone)
    local more = lineWith(lines, "and 2 more")
    assertEqual(more.role, "note"); assertNil(more.tone)
    -- the key hint: the key in hint-key's color inside a hint-action line
    local hint = lines[#lines]
    assertEqual(hint.role, "hint-action"); assertNil(hint.tone)
    assertEqual(hint.text, NS.ItemSearchTip.Block:RoleText("hint-key", "K") .. ": open in Search Master")
    -- the label line is no role: the client's own first line is the title, the label stays the addon's
    local label = lineWith(lines, "Search Master")
    assertTrue(label.label); assertNil(label.role); assertEqual(label.tone, "mutedGold")
end)

test("npc tip roles: the painter draws a role's side in the library's role color, a meaning tone in its own (IR-IS-T5)", function()
    local NS, _, tdp = enabled()
    local IST = NS.ItemSearchTip
    local B = IST.Block
    local tip = tdp.tooltip("GameTooltip")
    tdp.hide(tip)
    IST.Paint(tip, roleLines(NS, "K"), false, nil)
    local function drawn(needle)
        for _, l in ipairs(tip.__lines) do
            if tostring(l.text):find(needle, 1, true) then return l end
        end
        error("no line " .. needle)
    end
    local function left(l) return table.concat({ l.r, l.g, l.b }, ",") end
    local function right(l) return table.concat({ l.rr, l.rg, l.rb }, ",") end
    local function role(name, side)
        local r, g, b = B:RoleColor(name, side)
        assertTrue(type(r) == "number", name .. ": the role's color reads")
        return table.concat({ r, g, b }, ",")
    end
    local tone = function(t) return table.concat({ IST.Parts.rgb(t) }, ",") end
    -- red under: the heading in the addon's muted gold (is.tipLabel), not the role's gtip.title
    assertEqual(left(drawn("Top drops")), role("heading"))
    assertEqual(right(drawn("Top drops")), tone("muted"), "the order word: its own dim tone")
    assertEqual(left(drawn("Invented Fang")), role("row")); assertEqual(right(drawn("Invented Fang")), role("row", "right"))
    assertEqual(left(drawn("for Yeti Hunt")), tone("objProgress"), "a meaning tone wins")
    assertEqual(left(drawn("in drops")), role("subrow")); assertEqual(right(drawn("in drops")), role("subrow", "right"))
    assertEqual(left(drawn("and 2 more")), role("note"))
    assertEqual(left(drawn("open in Search Master")), role("hint-action"))
    assertEqual(left(drawn("Yeti Hunt")), tone("inLog"))
    assertEqual(left(tip.__lines[2]), tone("mutedGold"), "the label line keeps its muted gold")
end)

test("npc tip roles: a note and the hint draw one point under the body size, at the role's step (IR-IS-T5)", function()
    local NS = enabled()
    local F = NS.ItemSearchTipFonts
    assertEqual(F.Role({ role = "note" }), "small")
    assertEqual(F.Role({ role = "hint-action" }), "small")
    assertEqual(F.Role({ role = "hint-key" }), "small")
    assertEqual(F.Role({ role = "row" }), "body"); assertEqual(F.Role({ role = "heading", heading = true }), "heading")
    local s = F.Sizes()
    -- red under: no small size, or a small size that is not the body's less the library's step
    assertEqual(s.small, s.body - 1, "TooltipBlock's SIZES.small step")
    NS.db.profile.tooltip.bodySize = NS.Constants.ITEM_SEARCH.TIP_FONT.MIN
    assertEqual(F.Sizes().small, NS.Constants.ITEM_SEARCH.TIP_FONT.MIN, "never under the smallest size")
end)

test("npc tip rules: no rule between the sections, only the separator above the label; the switch takes it (FU-IS-HEADGAP3)", function()
    local NS, _, tdp = enabled()
    local B = NS.ItemSearchTip.Block
    local tip = tdp.tooltip("GameTooltip")
    local HEADS = { "Quests", "Top drops", "Still need", "Worth per kill", "Skinned into" }
    local function heads(b)
        local at = {}
        for i, s in ipairs(b) do
            for _, h in ipairs(HEADS) do
                if s:sub(1, #h) == h then at[#at + 1] = i end
            end
        end
        return at
    end
    local b = hover(tdp, tip, IDS.stalker)
    local at = heads(b)
    assertTrue(#at >= 3, "three sections at least: " .. table.concat(b, "\n"))
    assertEqual(b[1], " ", "the separator's spacer"); assertTrue(B:RuleOf(tip):IsShown(), "the separator stays")
    -- red under: a rule on the spacer between every two sections (IR-IS-T5), the hairlines the owner
    -- asked off (2026-12-23: "make npc tooltips also like item tooltips")
    assertEqual(B:Rules(tip), 0, "no section rule")
    for _, l in ipairs(roleLines(NS, nil, true)) do assertNil(l.sectionRule, "no rule's spacer: " .. tostring(l.text)) end
    -- every blank line in the block but the separator's is a heading's gap, right above or under it
    for i, s in ipairs(b) do
        if i > 1 and s == " " then
            local above, below = b[i - 1] or "", b[i + 1] or ""
            local beside = false
            for _, h in ipairs(HEADS) do beside = beside or above:sub(1, #h) == h or below:sub(1, #h) == h end
            assertTrue(beside, "no spacer line but a heading's gap: " .. table.concat(b, "\n"))
        end
    end
    -- the Separator line setting off: no separator; the gaps stay the same
    NS.db.profile.tooltip.header = false
    local off = hover(tdp, tip, IDS.stalker)
    assertEqual(#off, #b - 1, "the separator's spacer alone goes")
    assertFalse(B:RuleOf(tip):IsShown(), "no separator")
    assertEqual(B:Rules(tip), 0)
end)

-- ── the gap under a section heading (FU-IS-HEADGAP, the owner 2026-12-23) ─────────────────────

-- The block's line `i` (block() and NT.Lines index) is the tooltip's line i + 1: the unit's name first.
local function tipSize(m, i) return select(2, m["GameTooltipTextLeft" .. (i + 1)]:GetFont()) end

test("npc tip gap: every section heading is followed by a gap line in the gap size, then its rows (FU-IS-HEADGAP)", function()
    local NS = enabled()
    local F, C = NS.ItemSearchTipFonts, NS.Constants
    local lines = roleLines(NS, "K")
    local heads = 0
    for i, l in ipairs(lines) do
        if l.heading then
            heads = heads + 1
            local gap = lines[i + 1]
            -- red under: the first row flush under its heading
            assertTrue(gap ~= nil and gap.headGap == true, "a gap line under " .. tostring(l.text))
            assertEqual(gap.text, " ", "an empty line"); assertNil(gap.right); assertNil(gap.icon); assertNil(gap.role)
            assertNil(gap.sectionRule, "never a rule's spacer")
            assertEqual(F.Role(gap), "gap", "drawn in the gap size")
            local row = lines[i + 2]
            assertTrue(row ~= nil and not row.headGap and not row.heading, "the section's rows after the gap")
        end
    end
    assertEqual(heads, 4, "Quests, Top drops, Worth per kill and Sells, each with its gap")
    assertEqual(F.Sizes().gap, C.ITEM_SEARCH.TIP_HEAD_GAP, "the gap's size is the constant")
    assertTrue(C.ITEM_SEARCH.TIP_HEAD_GAP < C.ITEM_SEARCH.TIP_FONT.MIN, "smaller than any text line")
end)

test("npc tip gap: no stray gap: a heading with nothing under it, a section switched off, every section off (FU-IS-HEADGAP)", function()
    local NS = enabled()
    local NT, IST = NS.NPCSearchTip, NS.ItemSearchTip
    local co = NT.Options()
    for k in pairs(co.sections) do co.sections[k] = k == "worth" end
    local o = IST.Options()
    o.header, o.hint = false, false
    -- Worth per kill with no parts: the heading's line alone, no gap under it (the gap above it,
    -- FU-IS-HEADGAP2, is the only one)
    local lines = NT.Lines({ worth = { total = 120 } }, o, co, nil, { level = 30 })
    assertTrue(lines[#lines].heading == true, "the lone heading last, no gap under it")
    assertEqual(#lines, 3, "the label, the gap above, Worth per kill")
    -- one section on: one gap
    for k in pairs(co.sections) do co.sections[k] = k == "vendor" end
    local count = 0
    for _, l in ipairs(NT.Lines(roleFacts(), o, co, nil, { level = 30 })) do
        if l.headGap then count = count + 1 end
    end
    assertEqual(count, 2, "one gap above and one under the one section drawn")
    for k in pairs(co.sections) do co.sections[k] = false end
    assertEqual(#NT.Lines(roleFacts(), o, co, nil, { level = 30 }), 0, "no block, no gap")
end)

test("npc tip gap: painted at TIP_HEAD_GAP points, kept by a size repaint; the hung icons stay on their rows (FU-IS-HEADGAP)", function()
    local NS, m, tdp = enabled({ badge = true })
    local C = NS.Constants
    local tip = tdp.tooltip("GameTooltip")
    local b = hover(tdp, tip, IDS.stalker)
    local drops = find(b, "Top drops")
    assertEqual(b[drops + 1], " ", "the gap line under Top drops")
    assertTrue(b[drops + 2]:find("Invented Fang", 1, true) ~= nil, "the first drop after the gap: " .. b[drops + 2])
    -- red under: the gap left in the client's 12 (a full blank line) or drawn at the body size
    assertEqual(tipSize(m, drops + 1), C.ITEM_SEARCH.TIP_HEAD_GAP, "the gap's size")
    assertEqual(tipSize(m, drops), 12, "the heading's"); assertEqual(tipSize(m, drops + 2), 11, "the row's")
    -- every hung icon beside an item row, never beside a heading or a gap
    local icons = shownIcons(NS, tip)
    assertTrue(#icons >= 1, "the drops carry icons")
    for _, s in ipairs(icons) do
        local _, rel = s.frame:GetPoint(1)
        local on
        for i = 1, #b do
            if rel == m["GameTooltipTextLeft" .. (i + 1)] then on = i end
        end
        assertTrue(on ~= nil, "the icon hangs on a block line")
        assertTrue(b[on]:find("^#Invented") ~= nil or b[on]:find("^#Fixture") ~= nil, "beside an item row: " .. b[on])
    end
    -- a size row's write repaints the shown lines: the rows follow, the gap keeps its size
    NS.SchemaRuntime.Set("tooltip.bodySize", 13)
    assertEqual(tipSize(m, drops + 2), 13, "the row follows the size row")
    assertEqual(tipSize(m, drops + 1), C.ITEM_SEARCH.TIP_HEAD_GAP, "the gap keeps its size")
    -- a warm refill draws the same
    b = hover(tdp, tip, IDS.stalker)
    assertEqual(tipSize(m, find(b, "Top drops") + 1), C.ITEM_SEARCH.TIP_HEAD_GAP)
end)

-- ── the gap above a section heading (FU-IS-HEADGAP2, the owner 2026-12-23) ────────────────────

-- Whether a block line is a spacer in the gap's size (a heading's gap line, above or under it).
local function gapLine(l) return l ~= nil and l.headGap == true end

test("npc tip gap: every section heading has one small gap line above it as well as below, separator on or off (FU-IS-HEADGAP2, FU-IS-HEADGAP3)", function()
    local NS = enabled()
    local F = NS.ItemSearchTipFonts
    for _, header in ipairs({ true, false }) do
        local lines = roleLines(NS, "K", header)
        local heads = 0
        for i, l in ipairs(lines) do
            if l.heading then
                heads = heads + 1
                local above = lines[i - 1]
                -- red under: a heading flush under the line before it (the label, a row, "and N more")
                assertTrue(gapLine(above), "a gap above " .. tostring(l.text))
                assertEqual(F.Role(above), "gap", "drawn in the gap size above " .. tostring(l.text))
                assertFalse(gapLine(lines[i - 2]), "one spacer above " .. tostring(l.text) .. ", never two")
                -- red under (FU-IS-HEADGAP3): a rule's spacer above every heading after the first
                assertNil(above.sectionRule, "a plain gap above " .. tostring(l.text) .. ", no rule")
                assertTrue(gapLine(lines[i + 1]) or i == #lines, "a gap under " .. tostring(l.text))
            end
        end
        assertEqual(heads, 4, "Quests, Top drops, Worth per kill and Sells")
        assertFalse(gapLine(lines[#lines]), "the block never ends on a gap")
    end
    -- the first heading: right under the label line, a gap between them
    local lines = roleLines(NS, "K")
    assertTrue(lines[2].label == true and lines[3].headGap == true and lines[4].heading == true,
        "the label, a gap, the first heading")
end)

test("npc tip gap: no stray gap above: a lone heading closes on itself, a switched-off section leaves none (FU-IS-HEADGAP2)", function()
    local NS = enabled()
    local NT, IST = NS.NPCSearchTip, NS.ItemSearchTip
    local co = NT.Options()
    for k in pairs(co.sections) do co.sections[k] = k == "worth" end
    local o = IST.Options()
    o.header, o.hint = false, false
    local lines = NT.Lines({ worth = { total = 120 } }, o, co, nil, { level = 30 })
    assertEqual(#lines, 3, "the label, the gap above Worth per kill, the heading")
    assertTrue(lines[2].headGap == true and lines[3].heading == true)
    assertFalse(gapLine(lines[#lines]), "never a gap last")
    -- Quests off: Top drops is the first heading, one gap above it; no gap where Quests was
    for k in pairs(co.sections) do co.sections[k] = k ~= "quests" end
    o.header = true
    lines = NT.Lines(roleFacts(), o, co, nil, { level = 30 })
    for i, l in ipairs(lines) do
        if gapLine(l) then
            local beside = (lines[i + 1] and lines[i + 1].heading) or (lines[i - 1] and lines[i - 1].heading)
            assertTrue(beside, "every gap sits right above or right under a heading")
        end
    end
    assertFalse(gapLine(lines[#lines]))
end)

test("npc tip gap: the gap above Top drops is drawn at TIP_HEAD_GAP, no rule on it, never a full blank line (FU-IS-HEADGAP2, FU-IS-HEADGAP3)", function()
    local NS, m, tdp = enabled({ badge = true })
    local C, B = NS.Constants, NS.ItemSearchTip.Block
    local tip = tdp.tooltip("GameTooltip")
    local b = hover(tdp, tip, IDS.stalker)
    local drops = find(b, "Top drops")
    assertTrue(drops ~= nil and b[drops - 1] == " ", "a spacer above Top drops")
    -- red under: the rule's spacer left in the client's 12, the full blank line the owner saw
    assertEqual(tipSize(m, drops - 1), C.ITEM_SEARCH.TIP_HEAD_GAP, "the spacer above at the gap's size")
    assertEqual(tipSize(m, drops + 1), C.ITEM_SEARCH.TIP_HEAD_GAP, "the gap under, the same size")
    -- red under (FU-IS-HEADGAP3): the section rule on the spacer above
    assertNil(B:RuleAt(tip, drops), "no rule on the gap above")
    assertTrue(b[drops - 2] ~= " ", "one spacer, not two")
    -- every heading on the hover: the same size above and under
    for i, s in ipairs(b) do
        for _, h in ipairs({ "Quests", "Top drops", "Still need", "Worth per kill", "Skinned into" }) do
            if s:sub(1, #h) == h then
                assertEqual(tipSize(m, i - 1), C.ITEM_SEARCH.TIP_HEAD_GAP, "above " .. h)
            end
        end
    end
    -- the icons stay on their item rows, and a size write keeps the spacer at the gap's size
    for _, s in ipairs(shownIcons(NS, tip)) do
        local _, rel = s.frame:GetPoint(1)
        local on
        for i = 1, #b do
            if rel == m["GameTooltipTextLeft" .. (i + 1)] then on = i end
        end
        assertTrue(on ~= nil and (b[on]:find("^#Invented") ~= nil or b[on]:find("^#Fixture") ~= nil), "an icon on its row")
    end
    NS.SchemaRuntime.Set("tooltip.bodySize", 13)
    assertEqual(tipSize(m, drops - 1), C.ITEM_SEARCH.TIP_HEAD_GAP, "the spacer keeps its size")
    b = hover(tdp, tip, IDS.stalker)
    assertEqual(tipSize(m, find(b, "Top drops") - 1), C.ITEM_SEARCH.TIP_HEAD_GAP, "a warm refill draws the same")
end)

-- ── the creature block spaced like the item block (FU-IS-HEADGAP3, the owner 2026-12-23) ──────

test("npc tip gap: a creature heading's spacing is the item block's: the same gap lines, roles and sizes around it (FU-IS-HEADGAP3)", function()
    local NS, m, tdp = enabled()
    local IST, F, C = NS.ItemSearchTip, NS.ItemSearchTipFonts, NS.Constants
    -- the shape: the item block's lines around a heading against the creature block's
    local o = IST.Options()
    o.header, o.hint = true, false
    local item = IST.Lines(NS.ItemSearch.Get(IDS.blade), o, nil, NS.ItemSearch.Me())
    local function around(lines)
        local out = {}
        for i, l in ipairs(lines) do
            if l.heading then
                local up, down = lines[i - 1], lines[i + 1]
                out[#out + 1] = table.concat({ tostring(up.text), tostring(up.headGap), tostring(up.sectionRule), F.Role(up),
                    tostring(down.text), tostring(down.headGap), F.Role(down) }, ",")
            end
        end
        return out
    end
    local want = around(item)[1]
    assertEqual(want, " ,true,nil,gap, ,true,gap", "the item block: a gap line above and under")
    for _, got in ipairs(around(roleLines(NS, nil, true))) do
        -- red under: a rule's spacer above the creature headings after the first
        assertEqual(got, want, "a creature heading spaced as an item heading")
    end
    -- painted: every gap line in the creature block at the item block's gap size, no rule hung
    local tip = tdp.tooltip("GameTooltip")
    local b = hover(tdp, tip, IDS.stalker)
    local gaps = 0
    for i = 2, #b do
        if b[i] == " " then gaps = gaps + 1; assertEqual(tipSize(m, i), C.ITEM_SEARCH.TIP_HEAD_GAP, "gap line " .. i) end
    end
    assertTrue(gaps >= 4, "two gaps a heading at least on the stalker")
    assertEqual(IST.Block:Rules(tip), 0, "no section rule")
end)

test("npc tip settings: the Separator line row names the line above the block alone (FU-IS-HEADGAP3)", function()
    local NS = enabled()
    local row = NS.SchemaRuntime.FindRow("tooltip.header")
    assertEqual(row.label, "Separator line")
    -- red under: "and one between the sections of a creature's block"
    assertTrue(row.tooltip:find("between the sections", 1, true) == nil, row.tooltip)
    assertTrue(row.tooltip:find("above Search Master's block", 1, true) ~= nil, row.tooltip)
end)
