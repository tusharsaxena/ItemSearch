-- tests/test_npc_test_mode.lua — test mode's canned creatures (NPC Search, ItemSearch#10, NS-IS-06; the
-- run's spec §7; preview-mode; modules/TestModeCreatures.lua): with no ForeverDB at all, the canned
-- reader answers the creature lookups in the library's shapes, the window lists the canned creatures and
-- quests and draws the creature mode, and a canned creature's sample tooltip carries the creature block.
-- The canned data covers spec §7's states: in your log, not in your log, a vendor, a trainer, a rare, a
-- skinnable beast and a creature with nothing to say. Every value is invented.

local T = _G.IS_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

local FDB = dofile("tests/_kit/mock_foreverdb.lua")
local TDP = dofile("tests/mock_tooltip_data.lua")

-- The addon enabled with NO ForeverDB, the tooltip double standing in for GameTooltip, test mode on.
local function testMode()
    local tdp, fake
    local NS, _, m = T.enableAddon{ mock = function(mm)
        fake = FDB.install(mm, { preset = "missing" })
        tdp = TDP.install(mm, { fonts = true })
        mm.GetCoinTextureString = function(copper) return ("%dc"):format(copper) end
        local tip = tdp.tooltip("GameTooltip")
        tip.SetHyperlink = function(self, link) tdp.show(self, tonumber(link:match("item:(%d+)"))) end
        mm.GameTooltip = tip
    end }
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    NS.ForeverDB.Available()   -- ForeverDB loaded (the scheduler loads it; a lookup loads in the harness)
    assertTrue(NS.ToggleTestMode(), "test mode on")
    return NS, m, tdp, fake
end

local function plain(s)
    s = tostring(s or ""):gsub("|T[^|]*|t", "#"):gsub("|cff%x%x%x%x%x%x", ""):gsub("|r", "")
    return s
end

local function texts(tdp, tip)
    local out = {}
    for i, s in ipairs(tdp.texts(tip)) do out[i] = plain(s) end
    return table.concat(out, " / ")
end

local function has(s, needle) return s:find(needle, 1, true) ~= nil end

-- ── the canned reader ───────────────────────────────────────────────────────────────────────

test("npc test mode: the canned reader answers the creature lookups in the library's shapes, invented ids only", function()
    local NS = testMode()
    local R, TM = NS.TestMode.Reader, NS.TestMode
    local drops, origin = R.DropsOf(TM.FIRST_NPC)
    -- red under: a reader with no creature members (the block and the creature mode cannot draw)
    assertEqual(origin, "base")
    assertTrue(#drops >= 2 and drops[1].chance >= drops[2].chance, "drops, likeliest first")
    assertEqual(drops[1].id, 4865, "Ruined Pelt, the canned item's own source read the other way")
    for _, id in ipairs(TM.NPC_IDS) do
        local n = R.NPC(id)
        assertTrue(id >= 990001 and n.name:find("^Sample ") ~= nil, "an invented creature: " .. tostring(n.name))
    end
    for _, id in ipairs(TM.QUEST_IDS) do assertTrue(id >= 990201, "an invented quest id") end
    assertTrue(R.Services(990011).vendor and R.Services(990031).trainer, "a vendor and a trainer")
    assertEqual(R.Rare(990004).rank, 4, "a rare")
    assertEqual(R.SkinsInto(990021)[1].id, 2318, "a skinnable beast")
    assertTrue(#R.VendorItems(990011) >= 2 and R.Trains(990031).spells[1].name ~= nil)
    assertTrue(R.QuestInfo(990210).objectives.creatures[1].id == TM.FIRST_NPC, "the quest view's objectives")
    assertEqual(#R.SearchNPCs(""), #TM.NPC_IDS, "an empty query lists every canned creature")
    assertEqual(R.SearchNPCs("trainer")[1].id, 990031)
    assertEqual(#R.SearchQuests("donation"), 2)
    assertTrue(R.PrepareIndexes == nil, "no index to build")
end)

-- ── the window ──────────────────────────────────────────────────────────────────────────────

test("npc test mode: the window lists the canned creatures and quests and draws a canned creature's tabs", function()
    local NS, _, _, fake = testMode()
    local W, TM = NS.ItemSearchWindow, NS.TestMode
    local g = W.Groups()
    -- red under: a test set that lists the canned items alone
    assertEqual(#g.creatures, #TM.NPC_IDS, "every canned creature listed")
    assertEqual(#g.quests, #TM.QUEST_IDS, "every canned quest listed")
    assertEqual(W.ShownItem(), TM.FIRST, "the window still opens on the first canned item")
    W.ShowCreature(TM.FIRST_NPC)
    local f = W.Frame()
    assertTrue(f.subjectPane:IsShown(), "the creature pane")
    local tabs = {}
    for _, key in ipairs({ "npcDrops", "npcQuests", "npcWhere", "npcRelated" }) do
        if f.subjectPane.tabs[key]:IsShown() then tabs[#tabs + 1] = key end
    end
    assertEqual(table.concat(tabs, ","), "npcDrops,npcQuests,npcWhere,npcRelated")
    W.ShowCreature(990031)
    assertTrue(f.subjectPane.tabs.npcTrains:IsShown(), "the trainer's Trains tab")
    W.ShowCreature(990011)
    assertTrue(f.subjectPane.tabs.npcSells:IsShown(), "the vendor's Sells tab")
    W.ShowCreature(990021)
    assertTrue(f.subjectPane.tabs.npcSkins:IsShown(), "the beast's Skinned into tab")
    W.ShowQuest(990210)
    assertTrue(f.subjectPane.tabs.questObjectives:IsShown() and f.subjectPane.tabs.questRewards:IsShown(),
        "the quest view's objectives and rewards")
    assertEqual(fake.loads, 0, "ForeverDB was never asked for")
end)

test("npc test mode: Sample Gnoll Scout drops two world drops besides its own, so the World drops filter has work (ItemSearch#13)", function()
    local NS = testMode()
    local W, NP, TM, NPC = NS.ItemSearchWindow, NS.NPCSearchPane, NS.TestMode, NS.NPCSearch
    local world = {}
    for _, d in ipairs(NPC.Static(TM.FIRST_NPC).drops) do
        if NPC.IsWorldDrop(d) then world[#world + 1] = d.chance == nil and "unknown" or "under" end
    end
    table.sort(world)
    -- red under: a canned creature with no world drop, so the toggle cannot be smoke-tested in test mode
    assertEqual(table.concat(world, ","), "under,unknown", "one under the floor, one with no chance")
    W.ShowCreature(TM.FIRST_NPC)
    NP.SelectTab("npcDrops")
    local p = W.Frame().subjectPane
    assertEqual(p.tabs.npcDrops.label:GetText(), "Drops 2")
    assertTrue(has(p.section.note:GetText(), "2 world drops hidden"), p.section.note:GetText())
    NP.SetFilter("npcDrops", "world", true)
    assertEqual(p.tabs.npcDrops.label:GetText(), "Drops 4")
    NP.ResetView("npcDrops")
end)

-- ── the sample creature tooltip ─────────────────────────────────────────────────────────────

test("npc test mode: a canned creature shown puts up its sample tooltip with the creature block", function()
    local NS, m, tdp = testMode()
    local W, TM = NS.ItemSearchWindow, NS.TestMode
    local tip = m.GameTooltip
    W.ShowCreature(TM.FIRST_NPC)
    local s = texts(tdp, tip)
    -- red under: no sample for a canned creature (no unit to hover, so the block was never seen)
    assertTrue(tip:IsShown(), "the sample tooltip shows")
    assertTrue(has(s, "Sample Gnoll Scout"), "the creature's name: " .. s)
    assertTrue(has(s, "Search Master"), "the block's label: " .. s)
    assertTrue(has(s, NS.L["Test data: these sources are made up"]), "the test-data marker: " .. s)
    -- in your log (a kill and a drop), not in your log, the drops, the worth, the repeatable grouped
    assertTrue(has(s, "In your log") and has(s, "Gnoll Scouting Report"), "a kill quest in your log: " .. s)
    assertTrue(has(s, "for Scraps of Linen (in your log)"), "a drop a quest in your log needs: " .. s)
    assertTrue(has(s, "Pelts for the Furrier"), "a quest not in your log: " .. s)
    assertTrue(has(s, "Top drops") and has(s, "Worth per kill"), s)
    local _, donations = s:gsub("A Donation of Sample Cloth", "")
    assertTrue(donations <= 1, "the repeatable turn-in grouped to one row: " .. s)
end)

test("npc test mode: the vendor, the trainer, the rare and the beast each draw their section", function()
    local NS, m, tdp = testMode()
    local W = NS.ItemSearchWindow
    local tip = m.GameTooltip
    W.ShowCreature(990011)
    assertTrue(has(texts(tdp, tip), "Sells 2"), "a vendor: " .. texts(tdp, tip))
    W.ShowCreature(990031)
    assertTrue(has(texts(tdp, tip), "Trains 3"), "a trainer: " .. texts(tdp, tip))
    W.ShowCreature(990004)
    assertTrue(has(texts(tdp, tip), "· Rare ·"), "a rare: " .. texts(tdp, tip))
    W.ShowCreature(990021)
    assertTrue(has(texts(tdp, tip), "Skinned into"), "a skinnable beast: " .. texts(tdp, tip))
end)

test("npc test mode: a creature with nothing to say gets no block, and no tab in the window", function()
    local NS, m, tdp = testMode()
    local W = NS.ItemSearchWindow
    local tip = m.GameTooltip
    W.ShowCreature(990041)
    local s = texts(tdp, tip)
    -- red under: an empty block (a label line over no section)
    assertTrue(has(s, "Sample Wandering Moth"), s)
    assertFalse(has(s, "Search Master"), "no block: " .. s)
    for key, b in pairs(W.Frame().subjectPane.tabs) do assertFalse(b:IsShown(), key .. " hidden") end
end)

test("npc test mode: an item subject, test mode's end and a stand-down take the creature sample down", function()
    local NS, m = testMode()
    local W, TM = NS.ItemSearchWindow, NS.TestMode
    local tip = m.GameTooltip
    W.ShowCreature(TM.FIRST_NPC)
    assertTrue(tip:IsShown())
    W.ShowItem(TM.FIRST)
    -- red under: a creature sample left up over another subject
    assertFalse(tip:IsShown(), "an item subject")
    W.ShowCreature(TM.FIRST_NPC)
    assertTrue(tip:IsShown())
    NS.ToggleTestMode()
    assertFalse(tip:IsShown(), "test mode off")
    -- outside test mode a creature subject puts nothing up
    assertFalse(TM.OnSubject({ kind = "npc", id = TM.FIRST_NPC }))
end)

test("npc test mode: the creature block's switch still decides the sample", function()
    local NS, m, tdp = testMode()
    NS.SetByPath("creatures.enabled", false)
    NS.ItemSearchWindow.ShowCreature(NS.TestMode.FIRST_NPC)
    -- red under: a sample that draws the block with its switch off
    assertFalse(has(texts(tdp, m.GameTooltip), "Search Master"), texts(tdp, m.GameTooltip))
end)

test("npc test mode: every canned drop's Value and its Verdict badge's Auction or Vendor agree (FU-IS-WORTH, W1)", function()
    local NS = testMode()
    local NPC, IAU, IVD, IS = NS.NPCSearch, NS.ItemSearchAuction, NS.ItemSearchVerdict, NS.ItemSearch
    local function check(label)
        local auction, judged = 0, 0
        for npcID = 990001, 990030 do
            local s = NPC.Static(npcID)
            for _, d in ipairs(s and s.drops or {}) do
                local facts = d.perKill and NS.TestMode.ClientFacts(d.id) and IVD.ClientFacts(d.id, IS.Get(d.id))
                if facts then
                    judged = judged + 1
                    local via = IAU.Via(facts, IAU.Rule())
                    -- red under: a drop counted at its raw auction price the badge calls Vendor
                    assertEqual(NPC.AtAuction(d) and "auction" or "vendor", via, label .. ": creature " .. npcID .. ", item " .. d.id)
                    if via == "auction" then auction = auction + 1 end
                end
            end
        end
        assertTrue(judged > 0, label .. ": canned drops judged")
        return auction
    end
    assertTrue(check("the default rule") > 0, "the potion counts at Auction")
    NS.SchemaRuntime.Set("auction.enabled", false)
    assertEqual(check("the comparison off"), 0, "no drop counts at Auction with the comparison off")
    NS.SchemaRuntime.Set("auction.enabled", true)
    assertTrue(check("back on") > 0)
end)

-- ── the states NPC Search grew after its canned set (docs/test-sim/2026-12-26) ──────────────

-- The kept line of the creature sample whose text holds `needle` (NS.NPCSearchTipCache's lines carry the tone).
local function keptLine(NS, tip, needle)
    for _, line in ipairs(NS.NPCSearchTipCache.Of(tip) or {}) do
        if plain(line.text):find(needle, 1, true) then return line end
    end
    return nil
end

test("npc test mode: [TS-1] In your log draws a kill, a loot and a finished objective under the canned quests, each in its tone", function()
    local NS, m, tdp = testMode()
    local W, TM = NS.ItemSearchWindow, NS.TestMode
    local tip = m.GameTooltip
    W.ShowCreature(TM.FIRST_NPC)
    local s = texts(tdp, tip)
    -- four quests in your log: at the default three rows per section the fourth is "and 1 more" (the
    -- section's overflow), and its finished objective still shows in Top drops' line for Ruined Pelt
    assertTrue(has(s, "and 1 more"), "In your log overflows at three rows: " .. s)
    NS.db.profile.tooltip.rows = 4
    W.ShowItem(TM.FIRST)
    W.ShowCreature(TM.FIRST_NPC)
    s = texts(tdp, tip)
    -- red under: NPC.Objectives answering nil for every canned quest, so no objective sub-line at all
    local kill = keptLine(NS, tip, "4/20 Sample Gnoll Scout slain")
    local loot = keptLine(NS, tip, "0/10 Linen Cloth (32%)")
    local done = keptLine(NS, tip, "8/8 Ruined Pelt (45%)")
    assertTrue(kill ~= nil and loot ~= nil and done ~= nil, "the three sub-lines: " .. s)
    assertEqual(kill.tone, "objProgress")
    assertEqual(loot.tone, "objTodo")
    assertEqual(done.tone, "objDone")
    -- the second objective of The Sample Tanner's Order is not this creature's: no line for it
    assertFalse(has(s, "Broken Fang"), "another creature's objective: " .. s)
    -- Top drops' line for a drop an in-log quest needs takes that objective's tone
    assertEqual(keptLine(NS, tip, "for Scraps of Linen (in your log)").tone, "objTodo")
    assertEqual(keptLine(NS, tip, "for The Sample Tanner's Order (in your log)").tone, "objDone")
    -- outside test mode the canned answer is gone
    NS.ToggleTestMode()
    assertEqual(TM.Objectives(990210), nil)
end)

test("npc test mode: [TS-2] a ready canned quest draws its green mark and its turn in line, first in In your log", function()
    local NS, m, tdp = testMode()
    local W, TM = NS.ItemSearchWindow, NS.TestMode
    local tip = m.GameTooltip
    W.ShowCreature(TM.FIRST_NPC)
    local s = texts(tdp, tip)
    -- red under: no canned quest ready, so no "turn in" line
    local title = keptLine(NS, tip, "Linen for the Sample Grocer")
    assertTrue(title ~= nil, "the ready quest: " .. s)
    assertEqual(title.tone, "good")
    assertEqual(keptLine(NS, tip, "turn in").tone, "objTurnIn")
    local at = s:find("In your log", 1, true)
    local first = at and s:find("Linen for the Sample Grocer", at, true)
    assertTrue(first ~= nil and first < s:find("Scraps of Linen", at, true) and first < s:find("Gnoll Scouting Report", at, true),
        "first in its tier: " .. s)
    assertEqual(TM.QuestState(990215), "ready")
end)

test("npc test mode: [TS-3] the canned donations are common turn-ins: hidden from the tooltip, behind the window's filter, and Never hide brings one back", function()
    local NS, m, tdp = testMode()
    local W, TM, NP, NC, TABS = NS.ItemSearchWindow, NS.TestMode, NS.NPCSearchPane, NS.NPCSearchCells, NS.ItemSearchTabs
    local tip = m.GameTooltip
    assertEqual(TM.Reader.ItemSourceCounts(2589).creatures, 250, "Linen Cloth: a common drop")
    W.ShowCreature(TM.FIRST_NPC)
    local s = texts(tdp, tip)
    -- red under: a canned reader with no counts, so the donations listed
    assertFalse(has(s, "A Donation of Sample Cloth"), "the donations left out: " .. s)
    assertTrue(has(s, "A Sack of Sample Pelts") and has(s, "repeatable (2)"), "the pelt pair grouped to one row: " .. s)
    assertTrue(has(s, "Pelts for the Furrier"), s)
    -- in your log is never hidden, whatever its drop's count
    assertTrue(has(s, "Scraps of Linen") and has(s, "Linen for the Sample Grocer"), s)
    -- the window keeps them, marked, behind the Quests tab's filter
    local f = NP.CreatureFacts(TM.FIRST_NPC)
    local marked = {}
    for _, r in ipairs(f.quests) do if r.common then marked[#marked + 1] = r.id end end
    table.sort(marked)
    assertEqual(table.concat(marked, ","), "990212", "the donations marked common (grouped under the first id)")
    local rows = NC.Creature(f, { level = 10 }, {}).npcQuests
    local st = TABS.DefaultState("npcQuests")
    local before = #TABS.View("npcQuests", rows, st)
    st.filters.common = true
    assertEqual(#TABS.View("npcQuests", rows, st), before + 1, "ticked, the donations show")
    -- Never hide brings one back; Always hide leaves Pelts for the Furrier out
    NS.SetByPath("creatures.questShow", { 990212 })
    NS.SetByPath("creatures.questHide", { 990209 })
    W.ShowItem(TM.FIRST)
    W.ShowCreature(TM.FIRST_NPC)
    s = texts(tdp, tip)
    assertTrue(has(s, "A Donation of Sample Cloth"), "Never hide: " .. s)
    assertFalse(has(s, "Pelts for the Furrier"), "Always hide: " .. s)
end)

test("npc test mode: [TS-4] Sample Shore Brigand's Still need lists the pet and the toy, and the world-drop recipe only with Include world-drop recipes", function()
    local NS, m, tdp = testMode()
    local W, TM = NS.ItemSearchWindow, NS.TestMode
    local tip = m.GameTooltip
    local judged = 0
    local peek = NS.ItemSearchVerdict.PeekJudge
    NS.ItemSearchVerdict.PeekJudge = function(...) judged = judged + 1; return peek(...) end
    W.ShowCreature(990002)
    local s = texts(tdp, tip)
    -- red under: no canned collectible, so no Still need heading
    assertTrue(has(s, "Still need"), "the section: " .. s)
    assertTrue(has(s, "Cat Carrier (Bombay)") and has(s, "Orb of Deception"), "the pet and the toy: " .. s)
    assertFalse(has(s, "Pattern: Red Linen Robe"), "the world-drop recipe left out by default: " .. s)
    assertEqual(judged, 0, "the canned collectibles never reach the verdict engine's judge")
    assertTrue(TM.Reader.IsToy(1973) and not TM.Reader.IsToy(8485), "the toy is the reader's IsToy")
    NS.SetByPath("creatures.stillNeedWorld", true)
    W.ShowItem(TM.FIRST)
    W.ShowCreature(990002)
    s = texts(tdp, tip)
    assertTrue(has(s, "Pattern: Red Linen Robe"), "Include world-drop recipes: " .. s)
    -- the matches list does not move: the collectibles are creature-only items
    assertEqual(#TM.Reader.SearchItems(""), 12)
    assertEqual(TM.Collect(8485), true)
    NS.ToggleTestMode()
    assertEqual(TM.Collect(8485), nil, "outside test mode the client decides")
end)
