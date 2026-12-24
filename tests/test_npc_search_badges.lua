-- tests/test_npc_search_badges.lua — a creature's drop badges (NS-FIX-8, the owner's [TIMING] log of
-- 2026-12-19: Ctrl-Alt-S over a creature with 540 drops froze the game 11.7 s, 11.2 s of it a verdict
-- badge per drop in the window's frame; modules/NPCSearchBadges.lua). The window's show works out a
-- few badges; after it only the rows in view get theirs (NS-FIX-9, tests/test_npc_search_view.lua has
-- the scroll and the Badge sort's fill); a reopen works nothing out; the badge pass never fills the
-- verdict engine's item-facts cache; a hover's Still need asks a bounded, kept number of collection
-- judges; a stand-down, a hide or another subject cancels the pass. The
-- creature with hundreds of drops is built here over the kit fake's invented data
-- (tests/_kit/mock_foreverdb.lua): every name and id is invented. A "frame" is one pass of the mock's
-- timer queue (m.__fireTimers); the mock's clock never moves, so a step ends on its badge count.

local T = _G.IS_TEST
local test, assertEqual, assertTrue, assertFalse =
    T.test, T.assertEqual, T.assertTrue, T.assertFalse

local FDB = dofile("tests/_kit/mock_foreverdb.lua")

local HOARDER, FIRST_ITEM, DROPS = 990950, 9800001, 620

-- The kit fixture plus an invented creature dropping DROPS invented items, the first most likely.
local function hoardData()
    local D = FDB.fixture()
    D.npc[HOARDER] = { "Fixture Hoarder", nil, 30, 31, 0 }
    for i = 1, DROPS do
        local id = FIRST_ITEM + i - 1
        -- class 15 subclass 2 (a companion pet): a drop the collection part may call new (Still need asks
        -- it, ItemSearch#16, IS16-1)
        D.item[id] = { ("Invented Trinket %d"):format(i), 2, 0, 30, 15, 2, 0, 9990001 }
        D.drop[id] = { HOARDER, 9000 - i }
    end
    return D
end

-- The addon enabled over the hoard, ForeverDB loaded and the creature indexes built, every invented
-- drop cached in the client (so the verdict engine judges it). Work counters (`spy`): verdicts worked
-- out (IVD.For), item facts read (IS.Get, IS.BadgeFacts), the engine's judges (JudgeFacts, which its
-- Judge calls too) and window repaints.
local function enabled(opts)
    opts = opts or {}
    local NS, _, m = T.enableAddon{ mock = function(mm)
        FDB.install(mm, { preset = "present", data = hoardData() })
        mm.GetCoinTextureString = function(copper) return ("%dc"):format(copper) end
        for i = 1, DROPS do
            local id = FIRST_ITEM + i - 1
            mm.addItem("item:" .. id, { name = ("Invented Trinket %d"):format(i), quality = 2, ilvl = 30,
                classID = 15, subClassID = 0 })
        end
        local info = mm.C_Item.GetItemInfo
        mm.C_Item.GetItemInfo = function(x)
            if type(x) == "number" then x = "item:" .. x end
            return info(x)
        end
    end }
    NS.db.char = NS.db.char or {}
    NS.db.profile.tooltip.badge = opts.tipBadge == true
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    NS.ForeverDB.Available()   -- ForeverDB loaded (the scheduler loads it; a lookup loads in the harness)
    assertTrue(NS.NPCSearch.Prepare(), "the indexes build")
    m.__now = (m.__now or 0) + 1   -- a later frame: the load's frame is over (IS.LoadedThisFrame)
    m.__fireTimers()
    local spy = { verdicts = 0, facts = 0, judges = 0, refresh = 0 }
    local IVD, IS, W, v = NS.ItemSearchVerdict, NS.ItemSearch, NS.ItemSearchWindow, NS.VerdictEngine
    local vFor, get, badgeFacts, judge, refresh = IVD.For, IS.Get, IS.BadgeFacts, v.JudgeFacts, W.Refresh
    IVD.For = function(...) spy.verdicts = spy.verdicts + 1; return vFor(...) end
    IS.Get = function(...) spy.facts = spy.facts + 1; return get(...) end
    if badgeFacts then IS.BadgeFacts = function(...) spy.facts = spy.facts + 1; return badgeFacts(...) end end
    v.JudgeFacts = function(...) spy.judges = spy.judges + 1; return judge(...) end
    W.Refresh = function(...) spy.refresh = spy.refresh + 1; return refresh(...) end
    function spy.zero() spy.verdicts, spy.facts, spy.judges, spy.refresh = 0, 0, 0, 0 end
    return NS, m, spy
end

local function stepper(NS) return NS.NPCSearchBadges and NS.NPCSearchBadges.State() or { armed = false } end

-- Frames until the badge pass has nothing armed (at most `cap`). Answers the frames and the most
-- verdicts any one frame worked out.
local function runOut(NS, m, spy, cap)
    local frames, most = 0, 0
    while stepper(NS).armed and frames < (cap or 200) do
        frames = frames + 1
        local before = spy.verdicts
        m.__fireTimers()
        most = math.max(most, spy.verdicts - before)
    end
    return frames, most
end

-- The Drops rows on screen (ISG.ViewRange's, without the buffer: NS-FIX-9 review), the rows the
-- badge pass works out.
local function onScreen(NS)
    local g = NS.NPCSearchPane.frame.grid
    local _, _, first, last = NS.ItemSearchGrid.ViewRange(g, #g.rows, g.h)
    return last - first + 1
end

local function pendingCells(NS)
    local NP = NS.NPCSearchPane
    NP.SelectTab("npcDrops")
    local n = 0
    for _, r in ipairs(NP.TableRows()) do
        if r._row and r._row.cells.badge.text == "..." then n = n + 1 end
    end
    return n
end

test("npc badges: the window's show works out a fixed few badges in its own frame, the rest marked pending", function()
    local NS, _, spy = enabled()
    local K = NS.Constants.ITEM_SEARCH.BADGE_STEP
    assertTrue(NS.ItemSearchWindow.ShowCreature(HOARDER))
    -- red under: a badge for every one of the 620 drops in the show's frame (the owner's 11.2 s)
    assertTrue(spy.verdicts <= K.FIRST, ("%d verdicts in the show's frame"):format(spy.verdicts))
    assertTrue(spy.verdicts > 0, "the first rows have theirs")
    local facts = NS.NPCSearchPane.Kept({ kind = "npc", id = HOARDER })
    assertEqual(#facts.drops, DROPS)
    local pending = 0
    for _, d in ipairs(facts.drops) do if d.badgePending then pending = pending + 1 end end
    assertEqual(pending, DROPS - K.FIRST, "the rest wait for the stepper")
    assertTrue(facts.drops[1].badge ~= nil and not facts.drops[1].badgePending, "the most likely first")
    assertTrue(stepper(NS).armed, "the pass is armed for the next frame")
    assertEqual(spy.refresh, 1, "the show's one paint")
end)

-- NS-FIX-9: NS-FIX-8's stepper worked out every drop's badge, at least one a frame, until all 620 were
-- in (the owner's 19 ms a frame for seconds). red under: a pass that goes on past the rows in view.
test("npc badges: after the show, the pass works out the rows in view only, a few a frame, lands them in place and stops", function()
    local NS, m, spy = enabled()
    local K = NS.Constants.ITEM_SEARCH.BADGE_STEP
    NS.ItemSearchWindow.ShowCreature(HOARDER)
    local inView = onScreen(NS)
    spy.zero()
    local frames, most = runOut(NS, m, spy)
    assertTrue(most <= K.VIEW.MOST, ("a frame worked out %d"):format(most))
    assertEqual(spy.verdicts, inView - K.FIRST, "each pending badge in view once, none off screen")
    assertTrue(frames >= math.ceil((inView - K.FIRST) / K.VIEW.MOST), "over several frames: " .. frames)
    assertEqual(spy.refresh, 0, "landed in place: no repaint of the window")
    assertEqual(pendingCells(NS), NS.ItemSearchGrid.BUFFER, "only the buffer's rows read the placeholder")
    local facts = NS.NPCSearchPane.Kept({ kind = "npc", id = HOARDER })
    local pending = 0
    for _, d in ipairs(facts.drops) do if d.badgePending then pending = pending + 1 end end
    assertEqual(pending, DROPS - inView, "the rows off screen keep waiting")
    assertFalse(stepper(NS).armed, "nothing left to do")
    local last = stepper(NS).last
    assertEqual(last.badges, inView - K.FIRST); assertEqual(last.frames, frames)
end)

test("npc badges: a pending badge reads a muted placeholder and the Badge sort puts it last", function()
    local NS = enabled()
    NS.ItemSearchWindow.ShowCreature(HOARDER)
    local facts = NS.NPCSearchPane.Kept({ kind = "npc", id = HOARDER })
    local NP, NC = NS.NPCSearchPane, NS.NPCSearchCells
    local me = NP.Me()
    local rows = NC.Creature(facts, me, NP.Context(me, nil)).npcDrops
    local pending
    for _, r in ipairs(rows) do if facts.drops[r.best].badgePending then pending = r; break end end
    assertTrue(pending ~= nil)
    assertEqual(pending.cells.badge.text, "..."); assertEqual(pending.cells.badge.tone, "muted")
    assertTrue(pending.sort.badge == nil, "no sort key while pending")
    local TABS = NS.ItemSearchTabs
    local view = TABS.View("npcDrops", rows, { sort = { col = "badge" }, filters = {} })
    assertTrue(view[1].sort.badge ~= nil, "a badged row first")
    assertTrue(view[#view].sort.badge == nil, "pending rows last")
end)

test("npc badges: a reopen of the same creature works no badge out and reads no item facts", function()
    local NS, m, spy = enabled()
    local W = NS.ItemSearchWindow
    W.ShowCreature(HOARDER)
    runOut(NS, m, spy)
    W.Close(); m.__fireTimers()
    spy.zero()
    W.ShowCreature(HOARDER)
    -- red under: every drop's verdict and item facts read again (the owner's 336.8 ms reopen)
    assertEqual(spy.verdicts, 0, "no verdict worked out")
    assertEqual(spy.facts, 0, "no item facts read")
    assertFalse(stepper(NS).armed, "nothing in view to work out")
    -- a repaint of the same creature (another sort) works nothing out either
    NS.NPCSearchPane.SortBy("npcDrops", "vendor")
    assertEqual(spy.verdicts, 0)
    -- the verdict's generation moving past the quest log (a skill change) makes them stale: worked
    -- out again (NS-FIX-12: a quest log update alone leaves these quest-free drops kept)
    m.fireEvent("SKILL_LINES_CHANGED")
    W.ShowCreature(FDB.IDS.kobold)
    spy.zero()
    W.ShowCreature(HOARDER)
    assertTrue(spy.verdicts <= NS.Constants.ITEM_SEARCH.BADGE_STEP.FIRST, "the show's few")
    assertTrue(stepper(NS).armed, "the rows in view worked out again")
end)

test("npc badges: the badge pass leaves the verdict engine's item-facts cache as it was", function()
    local NS, m, spy = enabled()
    local v = NS.VerdictEngine
    local before = v:FactsCounts()
    NS.ItemSearchWindow.ShowCreature(HOARDER)
    runOut(NS, m, spy)
    assertTrue(spy.judges > 0, "the engine judged the drops")
    -- red under: every drop judged through Judge, which caches its facts (the owner's "cache full at
    -- 512, 128 least recently used dropped" on every paint)
    -- no verdict panel on a creature (FU-IS-PANE, F3; R7 judged its top drop, one entry), the badge pass's none
    assertEqual(v:FactsCounts(), before, "no entry added")
end)

test("npc badges: a creature hover's Still need asks a bounded number of judges, kept until the verdict's generation moves", function()
    local NS, m, spy = enabled()
    local NPC = NS.NPCSearch
    local scan = NS.Constants.ITEM_SEARCH.STILL_NEED_SCAN
    local opts = { rows = 3, badge = false }
    NPC.Get(HOARDER, opts)
    -- red under: a judge for every collectible drop past the top rows (59 judges, 65 ms on a hover)
    assertTrue(spy.judges <= scan, ("%d judges"):format(spy.judges))
    assertTrue(spy.judges > 0)
    spy.zero()
    NPC.Get(HOARDER, opts)
    assertEqual(spy.judges, 0, "kept: the lines' rebuild judges nothing again")
    m.fireEvent("QUEST_LOG_UPDATE")
    NPC.Get(HOARDER, opts)
    assertTrue(spy.judges > 0 and spy.judges <= scan, "judged again once the generation moved")
    -- the window draws no Still need: it asks no collection judge
    spy.zero()
    NS.NPCSearchPane.CreatureFacts(HOARDER)
    local facts = NS.NPCSearchPane.CreatureFacts(HOARDER)
    assertEqual(#facts.stillNeed, 0)
end)

test("npc badges: a stand-down, a hide and another subject cancel the run; combat pauses it", function()
    local NS, m, spy = enabled()
    local W = NS.ItemSearchWindow
    W.ShowCreature(HOARDER)
    m.__fireTimers()
    assertTrue(stepper(NS).armed, "mid-run")
    NS.StandDown()
    assertFalse(stepper(NS).armed, "the stand-down canceled it")
    spy.zero()
    for _ = 1, 5 do m.__fireTimers() end
    -- red under: a stepper that outlives the stand-down (slash-commands-§7)
    assertEqual(spy.verdicts, 0, "nothing worked out while stood down")
    NS.StandUp()
    W.ShowCreature(HOARDER)
    assertTrue(stepper(NS).armed)
    W.Close()
    spy.zero()
    m.__fireTimers()
    -- the window fades out: its next frame finds it hidden and ends the pass, working nothing out
    assertFalse(stepper(NS).armed, "the hide canceled it")
    assertEqual(spy.verdicts, 0)
    W.ShowCreature(HOARDER)
    assertTrue(stepper(NS).armed)
    W.ShowItem(FDB.IDS.blade)
    assertFalse(stepper(NS).armed, "another subject canceled it")
    W.ShowCreature(HOARDER)
    m.inCombat = true
    spy.zero()
    m.__fireTimers()
    assertTrue(stepper(NS).waitingForCombat, "it waits for combat's end")
    for _ = 1, 3 do m.__fireTimers() end
    assertEqual(spy.verdicts, 0, "no badge in combat")
    m.inCombat = false
    m.fireEvent("PLAYER_REGEN_ENABLED")
    runOut(NS, m, spy)
    assertEqual(stepper(NS).left, 0, "finished after combat")
    assertTrue(spy.verdicts > 0, "the rows in view worked out")
end)

test("npc badges: the window show's [TIMING] line counts its own frame's badges; the pass's end writes its line with the parts", function()
    local NS, m, spy = enabled()
    local K = NS.Constants.ITEM_SEARCH.BADGE_STEP
    local lines = {}
    NS.Debug = function(tag, fmt, ...)
        if tag == "TIMING" then lines[#lines + 1] = fmt:format(...) end
    end
    NS.State.debug = true
    NS.ItemSearchWindow.ShowCreature(HOARDER)
    local show
    for _, s in ipairs(lines) do if s:find(("window show npc %d: "):format(HOARDER), 1, true) then show = s end end
    assertTrue(show ~= nil and show:find(("badge %dx"):format(K.FIRST), 1, true) ~= nil, tostring(show))
    local inView = onScreen(NS)
    local frames = runOut(NS, m, spy)
    local done
    for _, s in ipairs(lines) do if s:find("badges in view: ", 1, true) then done = s end end
    -- red under: a pass whose work, and where its time went, the console never shows
    assertEqual(done:match("^badges in view: creature (%d+)"), tostring(HOARDER))
    assertTrue(done:find(("%d badges in %d frames"):format(inView - K.FIRST, frames), 1, true) ~= nil, done)
    for _, part in ipairs({ "facts ", "read ", "judge ", "rest ", "largest frame " }) do
        assertTrue(done:find(part, 1, true) ~= nil, part .. " in " .. done)
    end
end)

test("npc badges: the badge's lighter facts give the verdict the full facts give, for every fixture item", function()
    local NS = enabled()
    local IS, IVD = NS.ItemSearch, NS.ItemSearchVerdict
    local me = IS.Me()
    local I = FDB.IDS
    local checked = 0
    for _, id in ipairs({ I.blade, I.pebble, I.coffer, I.leather, I.hide, I.shard, I.cloak, I.letter, I.relic,
        I.ore, I.fang, I.pelt, I.tonic, I.pattern, FIRST_ITEM }) do
        local light, full = IS.BadgeFacts(id), IS.Get(id)
        local item = IVD.ClientFacts(id, full)
        local a, b = IS.Verdict(light, me, item), IS.Verdict(full, me, item)
        -- red under: a lighter path that drops a part the verdict reads (quests, the start, vendors, crafting)
        assertEqual(a.verdict, b.verdict, "verdict of " .. id); assertEqual(a.score, b.score, "score of " .. id)
        assertEqual(a.use, b.use, "use of " .. id); assertEqual(a.confidence, b.confidence, "confidence of " .. id)
        assertEqual(table.concat(a.reasons, "|"), table.concat(b.reasons, "|"), "reasons of " .. id)
        assertEqual(#light.drops + #light.skinnedFrom + #light.rewardFrom, 0, "no source rows read")
        checked = checked + 1
    end
    assertEqual(checked, 15)
    -- IS.Get's cache keeps an item: the badge reads its facts, no second copy
    assertTrue(IS.BadgeFacts(I.blade).badgeOnly == nil, "IS.Get's facts once kept")
end)

-- NS-FIX-14 (LibKa0s#151): a badge's facts read the item's vendors from ItemVendors, never ItemSources,
-- whose drop rows it built and sorted only for the vendors (303 ms of a cold 308 ms over 577 drops).
-- The vendors and the verdict are the ones the full facts (ItemSources') give, for a sold item and a
-- drop no vendor sells. red under: BadgeStatic reading db.ItemSources for its vendors.
test("npc badges: the badge's facts read the vendors alone, never ItemSources, and answer as before", function()
    local NS = enabled()
    local IS, IVD, I = NS.ItemSearch, NS.ItemSearchVerdict, FDB.IDS
    local me = IS.Me()
    local lib = NS.ForeverDB
    local orig, calls = lib.ItemSources, 0
    lib.ItemSources = function(...) calls = calls + 1; return orig(...) end
    local light = { [I.blade] = IS.BadgeFacts(I.blade), [FIRST_ITEM] = IS.BadgeFacts(FIRST_ITEM) }
    lib.ItemSources = orig
    assertEqual(calls, 0, "BadgeFacts asked ItemSources")
    for id, want in pairs({ [I.blade] = true, [FIRST_ITEM] = false }) do
        local full = IS.Get(id)
        local ids = function(rows)
            local out = {}
            for i, v in ipairs(rows) do out[i] = v.id .. "=" .. tostring(v.price) end
            return table.concat(out, ",")
        end
        assertEqual(#light[id].vendors > 0, want, "vendors of " .. id)
        assertEqual(ids(light[id].vendors), ids(full.vendors), "the same vendors and prices for " .. id)
        local item = IVD.ClientFacts(id, full)
        local a, b = IS.Verdict(light[id], me, item), IS.Verdict(full, me, item)
        assertEqual(a.verdict, b.verdict, "verdict of " .. id)
        assertEqual(table.concat(a.reasons, "|"), table.concat(b.reasons, "|"), "reasons of " .. id)
    end
end)

-- NS-FIX-8 review: a memo hit in IVD.For answered the answer alone, so a badge saved off IVD's memo
-- kept no retry time and no gear signature and was never worked out again (a pending gear score, a
-- new piece of gear) until the verdict's generation moved. red under: `return e.answer` on the hit.
test("npc badges: a verdict memo hit answers the entry's retry time and gear signature too", function()
    local NS = enabled()
    local IS, IVD, I = NS.ItemSearch, NS.ItemSearchVerdict, FDB.IDS
    local me = IS.Me()
    local found = 0
    for _, id in ipairs({ I.blade, I.cloak, I.relic, I.pebble, FIRST_ITEM }) do
        local facts = IS.BadgeFacts(id)
        local a1, r1, g1 = IVD.ForBadge(id, facts, me)
        local a2, r2, g2 = IVD.ForBadge(id, facts, me)
        assertTrue(a1 == a2, "the kept answer of " .. id)
        assertEqual(r2, r1, "retry time of " .. id); assertEqual(g2, g1, "gear signature of " .. id)
        if r1 ~= nil or g1 ~= nil then found = found + 1 end
    end
    assertTrue(found > 0, "at least one fixture item carries a stale rule, or the case proves nothing")
end)

-- NS-FIX-12 (the owner, 2026-12-19: badges should survive quest log updates that cannot change them).
-- QUEST_LOG_UPDATE fires constantly, and every one emptied the badge memo, so a reopen worked every
-- badge in view out again. A badge whose verdict reads no quest state (no quest row, no quest it
-- starts) is kept across a quest-only bump; one that reads it is worked out again; any other bump
-- empties both. red under: the memo emptied on every IVD.Generation move.
local function seedFixture(m, ids)
    for _, id in ipairs(ids) do
        m.addItem("item:" .. id, { name = ("Fixture item %d"):format(id), quality = 1, ilvl = 10, classID = 7,
            subClassID = 0 })
    end
end

test("npc badges: a quest-free drop's badge is not worked out again after a quest log update; a reopen reads it", function()
    local NS, m, spy = enabled()
    local W = NS.ItemSearchWindow
    W.ShowCreature(HOARDER)
    runOut(NS, m, spy)
    W.Close(); m.__fireTimers()
    m.fireEvent("QUEST_LOG_UPDATE")
    m.fireEvent("QUEST_TURNED_IN", 1)
    W.ShowCreature(FDB.IDS.kobold)
    spy.zero()
    W.ShowCreature(HOARDER)
    assertEqual(spy.verdicts, 0, "no badge worked out again")
    assertFalse(stepper(NS).armed, "nothing in view to work out")
end)

test("npc badges: a quest-linked badge is worked out again after a quest log update; a quest-free one is kept", function()
    local NS, m, spy = enabled()
    local NB, IS, I = NS.NPCSearchBadges, NS.ItemSearch, FDB.IDS
    seedFixture(m, { I.leather, I.letter })
    assertTrue(#IS.BadgeFacts(I.leather).quests > 0, "the leather is a quest objective")
    assertTrue(IS.BadgeFacts(I.letter).startsQuest ~= nil, "the letter starts a quest")
    assertEqual(#IS.BadgeFacts(FIRST_ITEM).quests, 0, "the trinket reads no quest")
    local me = {}
    for _, id in ipairs({ I.leather, I.letter, FIRST_ITEM }) do NB.Badge(id, me) end
    assertEqual(spy.verdicts, 3)
    m.fireEvent("QUEST_LOG_UPDATE")
    local _, keptTrinket = NB.Peek(FIRST_ITEM)
    local _, keptLeather = NB.Peek(I.leather)
    local _, keptLetter = NB.Peek(I.letter)
    assertTrue(keptTrinket, "the quest-free badge kept")
    assertFalse(keptLeather, "an objective's badge stale")
    assertFalse(keptLetter, "a quest starter's badge stale")
    spy.zero()
    for _, id in ipairs({ I.leather, I.letter, FIRST_ITEM }) do NB.Badge(id, me) end
    assertEqual(spy.verdicts, 2, "the two quest-linked worked out again, the trinket read")
end)

test("npc badges: a bump past the quest log (a skill change) empties quest-free and quest-linked badges alike", function()
    local NS, m, spy = enabled()
    local NB, I = NS.NPCSearchBadges, FDB.IDS
    seedFixture(m, { I.leather })
    local me = {}
    NB.Badge(I.leather, me); NB.Badge(FIRST_ITEM, me)
    m.fireEvent("SKILL_LINES_CHANGED")
    local _, keptTrinket = NB.Peek(FIRST_ITEM)
    local _, keptLeather = NB.Peek(I.leather)
    assertFalse(keptTrinket, "the quest-free badge stale")
    assertFalse(keptLeather, "the quest-linked badge stale")
    -- and IS.Invalidate (a recipe learned, ForeverDB's state) too
    spy.zero()
    NB.Badge(FIRST_ITEM, me)
    assertEqual(spy.verdicts, 1)
    NS.ItemSearch.Invalidate()
    local _, kept = NB.Peek(FIRST_ITEM)
    assertFalse(kept, "an invalidation empties it")
end)
