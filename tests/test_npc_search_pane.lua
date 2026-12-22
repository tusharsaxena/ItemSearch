-- tests/test_npc_search_pane.lua — the creature's tabs and the quest view (NPC Search, ItemSearch#10,
-- NS-IS-04; the run's spec §5): the extra sorts, the conditional columns and the tab definitions
-- (modules/ItemSearchTabs.lua, modules/NPCSearchTabs.lua), the rows and header words
-- (modules/NPCSearchCells.lua), and the window's pane (modules/NPCSearchPane.lua,
-- modules/ItemSearchSubject.lua): tabs present only with rows, sorts and filters, the Auction column,
-- the header's worth and Nearest spawn, row clicks through the history. Every ForeverDB value is the
-- kit fake's invented data (tests/_kit/mock_foreverdb.lua) or invented here.

local T = _G.IS_TEST
local test, assertEqual, assertTrue, assertFalse, assertNil =
    T.test, T.assertEqual, T.assertTrue, T.assertFalse, T.assertNil

local FDB = dofile("tests/_kit/mock_foreverdb.lua")
local IDS = FDB.IDS

local function enabled(opts)
    opts = opts or {}
    local NS, _, m = T.enableAddon{ mock = function(mm)
        FDB.install(mm, { preset = opts.preset or "present" })
        mm.GetCoinTextureString = function(copper) return ("%dc"):format(copper) end
        if opts.setup then opts.setup(mm) end
    end }
    NS.db.char = NS.db.char or {}
    if opts.load ~= false then
        m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
        NS.ForeverDB.Available()   -- ForeverDB loaded (the scheduler loads it; a lookup loads in the harness)
        -- the creature indexes built, as the stepper builds them a frame at a time (NS-FIX-3)
        NS.NPCSearch.Prepare()
    end
    return NS, m
end

local function keys(tabs)
    local out = {}
    for i, t in ipairs(tabs) do out[i] = t.key end
    return table.concat(out, ",")
end

local function shownTabs(p)
    local out = {}
    for _, key in ipairs({ "npcDrops", "npcQuests", "npcWhere", "npcRelated", "npcSells", "npcTrains", "npcSkins",
        "questPeople", "questObjectives", "questRewards" }) do
        if p.tabs[key]:IsShown() then out[#out + 1] = key end
    end
    return table.concat(out, ",")
end

local function rowWith(rows, field, id)
    for _, r in ipairs(rows) do if r._row and r._row[field] == id then return r end end
end

-- ── the tab definitions (pure) ──────────────────────────────────────────────────────────────

test("npc tabs: extra sorts, a tab's own best label; Drops is Item, Chance, Quest, Verdict, Value, pin (R8)", function()
    local NS = T.newAddon()
    local TABS, NT = NS.ItemSearchTabs, NS.NPCSearchTabs
    local cols, by = {}, {}
    for _, c in ipairs(TABS.Columns("npcDrops")) do cols[#cols + 1] = c.key; by[c.key] = c end
    -- red under: the pin first, or the Vendor and Auction columns still drawn (IR-IS-W4, spec §3.4)
    assertEqual(table.concat(cols, ","), "item,chance,quest,badge,perKill,pin")
    assertNil(NT.auction, "no Auction column, so no switch for it")
    assertEqual(by.item.weight, 3); assertEqual(by.quest.weight, 2)
    assertEqual(by.chance.w, 120); assertEqual(by.badge.w, 76); assertEqual(by.perKill.w, 84); assertEqual(by.pin.w, 28)
    assertEqual(by.badge.title, "Verdict"); assertEqual(by.perKill.title, "Value")
    -- red under: R7's "click it to judge it in the Verdict box" (FU-IS-PANE, F3: the left pane's verdict no
    -- longer follows a drop row; a click shows the item)
    assertEqual(by.item.tip, "the item; hover it for the item, click it to show the item")
    for _, c in ipairs(TABS.Columns("npcDrops")) do assertNil(c.when, c.key .. ": shown on every client") end
    assertTrue(TABS.Columns("drops") == TABS.DEF.drops.columns, "an item tab's columns are its own table")
    local choices = {}
    for _, ch in ipairs(TABS.SortChoices("npcDrops")) do choices[#choices + 1] = ch.label end
    assertEqual(table.concat(choices, ","), "Chance,Item,Chance,Quest,Verdict,Value,Quality,Quests first")
    assertEqual(TABS.SortLabel("npcDrops", { col = "best" }), "Chance", "the default order's word")
    assertEqual(TABS.SortLabel("drops", { col = "best" }), "Best for you", "the item tabs keep theirs")
    -- red under: an extra sort that starts low to high
    assertTrue(TABS.NextSort("npcDrops", { col = "best" }, "quality").desc, "Quality starts high to low")
    assertEqual(TABS.SortLabel("npcDrops", { col = "quests", desc = true }), "Quests first, high to low")
    local tabs = NT.Tabs({ npcSkins = { {} }, npcDrops = { {}, {} }, npcSells = {} }, "npc")
    assertEqual(keys(tabs), "npcDrops,npcSkins", "a tab only with rows, in the creature's order")
    assertEqual(tabs[1].count, 2)
    assertEqual(keys(NT.Tabs({ questRewards = { {} }, questPeople = { {} } }, "quest")), "questPeople,questRewards")
end)

test("npc tabs: every creature and quest tab reads the one column grammar, name first and the pin last (R9, IR-IS-W5)", function()
    local NS = T.newAddon()
    local TABS = NS.ItemSearchTabs
    local function cols(tab)
        local out = {}
        for _, c in ipairs(TABS.DEF[tab].columns) do out[#out + 1] = c.key end
        return table.concat(out, ",")
    end
    -- red under: the mark and Why this creature columns, no pin (R9: Need in the tooltip's words, the pin to
    -- the giver's spawn)
    assertEqual(cols("npcQuests"), "quest,need,level,giver,status,pin")
    assertEqual(cols("npcWhere"), "zone,spawns,nearest,pin")
    -- red under: Why first, or no pin
    assertEqual(cols("npcRelated"), "creature,level,why,detail,pin")
    assertEqual(cols("npcSells"), "item,price,stack,stock,forYou")
    assertEqual(cols("npcTrains"), "spell,level,skill,cost,status")
    -- red under: no Verdict, Chance before Skill
    assertEqual(cols("npcSkins"), "item,skill,chance,badge")
    -- red under: Role or Kind before the name
    assertEqual(cols("questPeople"), "name,role,zone,pin")
    assertEqual(cols("questObjectives"), "name,kind,dropper,chance")
    assertEqual(cols("questRewards"), "reward,kind,badge")
    assertEqual(TABS.Column("npcTrains", "status").title, "For you")
    assertEqual(TABS.Column("npcQuests", "need").title, "Need")
end)

-- ── the header words (pure) ─────────────────────────────────────────────────────────────────

test("npc cells: the nearest spawn by distance, else your zone's, else the busiest map, another continent named", function()
    local NS = T.newAddon()
    local NC = NS.NPCSearchCells
    local spots = { [1] = { { x = 0.1, y = 0.1 }, { x = 0.5, y = 0.5 } }, [2] = { { x = 0.2, y = 0.2 } },
        [3] = { { x = 0.3, y = 0.3 }, { x = 0.4, y = 0.4 }, { x = 0.6, y = 0.6 } } }
    local names = { [1] = "Vale", [2] = "Wood", [3] = "Fen" }
    local ctx = { mapName = function(map) return names[map] end,
        yards = function(map, x) if map == 1 then return x * 1000 end return nil end }
    local n = NC.Nearest(spots, { mapID = 2 }, ctx)
    -- red under: the first spot of the busiest map while a nearer one is measured
    assertEqual(n.map, 1); assertEqual(n.x, 0.1); assertEqual(n.yards, 100); assertEqual(NC.NearestText(n), "100 yd")
    n = NC.Nearest(spots, { mapID = 2 }, { mapName = ctx.mapName })
    assertEqual(n.map, 2, "nothing measured: your zone's spot"); assertNil(n.yards)
    n = NC.Nearest(spots, { mapID = 9, continentID = 7, continentOf = function() return 8 end }, { mapName = ctx.mapName })
    assertEqual(n.map, 3, "else the busiest map"); assertTrue(n.far)
    assertEqual(NC.NearestText(n), "Fen (another continent)")
    assertNil(NC.Nearest({}, {}, {})); assertNil(NC.NearestText(nil))
    assertEqual(NC.MainZone({ [1] = 2, [3] = 5 }, { mapID = 1 }, ctx.mapName), "Vale", "your zone first")
    assertEqual(NC.MainZone({ [1] = 2, [3] = 5 }, {}, ctx.mapName), "Fen")
    assertNil(NC.MainZone({}, {}, ctx.mapName))
    assertEqual(NC.Reaction({ faction = "AH" }, { faction = "H" }), "Friendly")
    assertEqual(NC.Reaction({ faction = "A" }, { faction = "H" }), "Hostile")
    assertEqual(NC.Reaction({}, { faction = "A" }), "Hostile", "nfac names no faction: a hostile creature")
    local coin = { coin = function(c) return c .. "c" end }
    assertEqual(NC.WorthText({ total = 175 }, coin), "Worth per kill: 175c")
    assertNil(NC.WorthText({ total = 0 }, coin), "nothing to say")
    local rows = NC.WorthRows({ worth = { drops = 25, money = 150 }, money = { smallest = 20, largest = 400, kills = 30 } }, coin)
    -- red under: the money's range left out of the hover (spec §8)
    assertEqual(rows[3][1], "Money range"); assertEqual(rows[3][2], "20c to 400c")
    assertEqual(rows[4][2], "30")
    assertEqual(rows[1][1], "Drops (vendor)"); assertEqual(rows[2][1], "Money")
    -- an auction net counted (FU-IS-WORTH): the vendor-only sum, then with the auction nets, then the money
    rows = NC.WorthRows({ worth = { drops = 40, vendor = 25, money = 150, best = true }, money = {} }, coin)
    assertEqual(rows[1][1], "Drops (vendor)"); assertEqual(rows[1][2], "25c")
    assertEqual(rows[2][1], "Drops (with auction)"); assertEqual(rows[2][2], "40c")
    assertEqual(rows[3][1], "Money"); assertEqual(#rows, 3)
end)

-- ── the creature's rows (pure) ──────────────────────────────────────────────────────────────

local function invented()
    local facts = {
        id = 7, npc = { name = "Wolf", minLevel = 10, maxLevel = 12 }, zones = { [1] = 2, [2] = 5 },
        drops = {
            { id = 101, name = "Pelt", quality = 1, chance = 0.5, sell = 20, auction = 70, perKill = 10, questIDs = { 301 },
              questDrop = true, forQuest = { id = 301, title = "Pelts" }, badge = { verdict = "keep" } },
            { id = 102, name = "Scrap", quality = 0, chance = 0.25, sell = 4, perKill = 1, questIDs = {} },
        },
        quests = {
            { id = 301, title = "Pelts", level = 11, status = "log", inLog = true, relation = "drop",
              items = { { id = 101 } } },
            { id = 302, title = "Cull", level = 30, status = "later", relation = "kill", other = true },
            { id = 303, title = "Silk", level = 10, status = "available", relation = "gives", grouped = true, count = 3,
              ids = { 303, 304, 305 } },
        },
        vendorLive = { rows = { { id = 201, name = "Pattern", quality = 2, price = 900, tier = 1, limited = true,
            stock = 2, restock = 3600 }, { id = 202, name = "Bread", price = 25, stack = 5, tier = 3 } } },
        trains = { kind = "professions", spells = {
            { id = 401, name = "Brew", level = 10, skillLine = 9, skill = 50, cost = 500, makes = 501 },
            { id = 402, name = "Mix", level = 10, skillLine = 9, skill = 150, cost = 900 },
            { id = 403, name = "Old", level = 5, cost = 1 } } },
        skins = { { id = 601, name = "Hide", chance = 0.8 } }, skinning = { need = 100, yours = 75 },
    }
    local me = { level = 20, mapID = 2, ranks = { [9] = 75 }, knows = function(id) return id == 403 end }
    local ctx = { coin = function(c) return c .. "c" end, mapName = function(m) return "Map" .. m end,
        spots = function(kind, id) if kind == "npc" and id == 7 then return { [2] = { { x = 0.5, y = 0.5 } } } end end,
        badgeText = function(b) return "*" .. b.verdict end,
        quest = function(id) if id == 301 then return { givers = { { kind = "npc", id = 7, name = "Ann" } } } end end,
        badge = function(id) if id == 601 then return { verdict = "toss" } end end,
        related = { questItems = { { id = 8, name = "Fox", minLevel = 9, rank = 4, item = 101, itemName = "Pelt", chance = 0.3 } },
            family = { { id = 9, name = "Wolf Pup" } }, sameName = {} },
    }
    return facts, me, ctx
end

test("npc cells: the creature's rows, each tab in its order with its cells and sort keys", function()
    local NS = T.newAddon()
    local NC = NS.NPCSearchCells
    local facts, me, ctx = invented()
    local b = NC.Creature(facts, me, ctx)
    local d = b.npcDrops[1]
    assertEqual(d.itemID, 101); assertEqual(d.cells.item.text, "Pelt"); assertEqual(d.cells.item.quality, 1)
    -- red under: a drop for a quest in your log drawn like any other
    assertEqual(d.cells.quest.text, "Pelts"); assertEqual(d.cells.quest.tone, "inLog")
    assertEqual(d.cells.badge.text, "*keep"); assertEqual(d.cells.perKill.text, "10c")
    assertNil(d.cells.vendor); assertNil(d.cells.auction, "no Vendor or Auction cell (R8)")
    assertEqual(d.sort.perKill, 10, "the Value sort: per kill at the counted price")
    assertEqual(d.cells.item.iconItem, 101, "the item's own icon before its name")
    assertEqual(d.cells.chance.pct, "50%"); assertEqual(d.sort.quests, 2, "a drop for your log sorts first")
    assertEqual(d.spot.map, 2, "the pin: the creature's nearest spawn")
    assertEqual(b.npcDrops[2].cells.quest.text, "–"); assertEqual(b.npcDrops[2].sort.quests, 0)
    -- the Value hover: vendor, the auction net "~" (when compared, FU-IS-WORTH), chance and per kill (R8)
    local tip = d.cellTips and d.cellTips.perKill and d.cellTips.perKill(d)
    assertTrue(tip ~= nil, "a hover on the Value cell")
    assertEqual(tip.title, "Value")
    local rows = {}
    for _, r in ipairs(tip.rows) do rows[#rows + 1] = r[1] .. "=" .. r[2] end
    assertEqual(table.concat(rows, ","), "Vendor=20c,Auction=~70c,Chance=50%,Per kill=10c")
    local scrap = b.npcDrops[2].cellTips.perKill(b.npcDrops[2])
    rows = {}
    for _, r in ipairs(scrap.rows) do rows[#rows + 1] = r[1] .. "=" .. r[2] end
    assertEqual(table.concat(rows, ","), "Vendor=4c,Chance=25%,Per kill=1c", "no auction price known: no Auction row")
    local q = b.npcQuests
    -- red under: a mark column and a "Why this creature" column (R9: the mark in the Quest cell; Need says
    -- what the creature is to the quest in the tooltip's words)
    assertEqual(q[1].questID, 301); assertEqual(q[1].cells.quest.mark, "log"); assertNil(q[1].cells.mark)
    assertNil(q[1].cells.why)
    assertEqual(q[1].cells.need.text, "loot · in your log"); assertEqual(q[1].cells.need.tone, "inLog")
    assertEqual(q[1].cells.giver.text, "Ann"); assertEqual(q[1].cells.status.text, "In your log")
    -- red under: no pin on a quest row (R9: the pin to the giver's spawn)
    assertEqual(q[1].spot.map, 2, "the pin: the giver's spawn")
    assertEqual(q[1].cells.level.text, "11"); assertEqual(q[1].cells.level.tone, "skillGray", "its level in its difficulty color (gray from 13 at 20)")
    assertEqual(q[2].cells.quest.mark, "high"); assertTrue(q[2].other); assertEqual(q[2].cells.need.text, "kill · level 30")
    assertNil(q[2].spot, "no giver known: no place")
    assertEqual(q[3].cells.status.text, "3 repeatables", "the grouped turn-ins say how many")
    assertEqual(q[3].cells.need.text, "repeatable (3)")
    local w = b.npcWhere
    -- red under: your zone after a busier one
    assertEqual(w[1].id, 2); assertEqual(w[1].cells.spawns.text, "5"); assertEqual(w[2].id, 1)
    assertEqual(#b.npcRelated, 2); assertEqual(b.npcRelated[1].npcID, 8); assertEqual(b.npcRelated[1].cells.detail.text, "Pelt 30%")
    assertEqual(b.npcRelated[2].cells.why.text, "Same family")
    -- the Related rows' grammar (R9): the creature's rank as its tag, the item's icon in Detail, the pin
    -- read when it is first painted, never at the build
    local rel = b.npcRelated[1]
    assertEqual(rel.cells.creature.tag.text, "Rare"); assertEqual(rel.cells.detail.iconItem, 101)
    assertNil(rel.spot, "no spawn read at the build")
    assertEqual(NS.ItemSearchGrid.SpotOf(b.npcRelated[2]), nil, "no spawn known: no place")
    assertTrue(b.npcRelated[2].spot == false, "kept: read once")
    local s = b.npcSells
    assertEqual(s[1].cells.forYou.text, "A recipe you lack"); assertEqual(s[1].cells.stock.text, "Limited: 2, back in 60 min")
    assertEqual(s[2].cells.stack.text, "5"); assertEqual(s[2].cells.forYou.text, "For your level")
    assertEqual(s[1].cells.item.iconItem, 201, "the item's icon before its name")
    local t = b.npcTrains
    assertEqual(t[1].cells.status.text, "Learn now"); assertEqual(t[1].itemID, 501, "a recipe opens its made item")
    -- red under: a spell whose skill is above yours called learnable
    assertEqual(t[2].cells.status.text, "Skill 150", "a skill above yours"); assertEqual(t[2].cells.skill.tone, "red")
    assertEqual(t[3].cells.status.text, "Known")
    -- the spell's icon: a recipe's made item's, else the spell's own (R9)
    assertEqual(t[1].cells.spell.iconItem, 501); assertEqual(t[2].cells.spell.iconSpell, 402)
    assertEqual(t[1].cells.level.tone, "skillGray", "its level in its difficulty color")
    me.ranks[9] = nil
    assertEqual(NC.Creature(facts, me, ctx).npcTrains[1].cells.status.text, "Not your profession")
    local k = b.npcSkins[1]
    assertEqual(k.itemID, 601); assertEqual(k.cells.skill.text, "100 (you 75)"); assertEqual(k.cells.skill.tone, "red")
    -- red under: no Verdict on Skinned into (R9)
    assertEqual(k.cells.badge.text, "*toss"); assertEqual(k.cells.item.iconItem, 601)
    ctx.badge = function() return nil, true end
    assertEqual(NC.Creature(facts, me, ctx).npcSkins[1].cells.badge.text, "...", "pending: the placeholder")
    ctx.badge = nil
    assertEqual(NC.Creature(facts, me, ctx).npcSkins[1].cells.badge.text, "–", "no badge reader: the dash")
    local none = NC.Creature(nil, me, ctx)
    assertEqual(#none.npcDrops + #none.npcQuests + #none.npcWhere + #none.npcSells, 0, "no facts: no rows")
end)

test("npc cells: the quest view's rows, who gives and takes it, its objectives and rewards", function()
    local NS = T.newAddon()
    local NC = NS.NPCSearchCells
    local q = {
        id = 30, givers = { { kind = "npc", id = 7, name = "Ann" }, { kind = "object", id = 8 } },
        enders = { { kind = "npc", id = 9, name = "Bob" } },
        objectives = { creatures = { { id = 5, name = "Wolf" } }, objects = { { id = 6, name = "Altar" } },
            items = { { id = 101, name = "Pelt", droppers = { { id = 5, name = "Wolf", chance = 0.4 }, { id = 4, name = "Fox" } } },
                { id = 102, name = "Fang", droppers = {} } } },
        rewards = { money = 500, xp = 1200, choice = { { id = 201, name = "Blade" } }, fixed = { { id = 202 } } },
    }
    local ctx = { coin = function(c) return c .. "c" end,
        spots = function(kind, id) if kind == "npc" and id == 7 then return { [3] = { { x = 0.1, y = 0.2 } } } end end,
        mapName = function() return "Vale" end, badgeText = function(v) return "*" .. v.verdict end,
        badge = function(id) return { verdict = id == 201 and "keep" or "toss" } end }
    local b = NC.Quest(q, { mapID = 3 }, ctx)
    local p = b.questPeople
    assertEqual(#p, 3)
    assertEqual(p[1].cells.role.text, "Gives it"); assertEqual(p[1].npcID, 7); assertEqual(p[1].spot.map, 3)
    assertEqual(p[1].cells.zone.text, "Vale")
    -- red under: an object giver that opens a creature
    assertNil(p[2].npcID); assertEqual(p[2].cells.name.text, "Object 8")
    assertEqual(p[3].cells.role.text, "Takes it in")
    local o = b.questObjectives
    assertEqual(o[1].cells.kind.text, "Kill"); assertEqual(o[1].npcID, 5)
    assertEqual(o[2].cells.kind.text, "Collect"); assertEqual(o[2].itemID, 101); assertEqual(o[2].cells.dropper.text, "Wolf")
    assertEqual(o[2].cells.chance.pct, "40%")
    -- red under: an item objective's droppers missing from its hover
    assertEqual(o[2].tip.rows[2][1], "Fox"); assertEqual(o[2].tip.rows[2][2], "rate unknown")
    assertEqual(o[3].tip.rows[1][2], "No known dropper")
    assertEqual(o[4].cells.kind.text, "Use")
    local r = b.questRewards
    assertEqual(r[1].cells.reward.text, "500c"); assertEqual(r[2].cells.reward.text, "1200 experience")
    assertEqual(r[3].cells.kind.text, "You choose"); assertEqual(r[3].itemID, 201)
    assertEqual(r[4].cells.kind.text, "You get"); assertEqual(r[4].cells.reward.text, "Item 202")
    -- the Rewards grammar (R9): an item reward's icon and its Verdict; money and experience have neither
    assertEqual(r[3].cells.reward.iconItem, 201); assertEqual(r[3].cells.badge.text, "*keep")
    assertEqual(r[4].cells.badge.text, "*toss"); assertNil(r[1].cells.reward.iconItem)
    assertEqual(r[1].cells.badge.text, "–")
    assertEqual(o[2].cells.name.iconItem, 101, "an item objective's icon")
    assertEqual(#NC.Quest(nil).questPeople, 0)
end)

test("npc words: the creature's line with its reaction and zone, the quest's with faction and status", function()
    local NS = T.newAddon()
    local B = NS.ItemSearchBrowse
    local facts = { id = 7, npc = { name = "Wolf", minLevel = 5, maxLevel = 6 }, rankWord = "Elite", spawns = 3 }
    assertEqual(B.CreatureLine(facts, { reaction = "Hostile", zone = "Vale" }), "Level 5–6 · Elite · Hostile · Vale · 3 spawns · id 7")
    -- red under: the worth beside the buttons (R9: one facts line, the buttons alone on the right)
    -- the worth ahead of the zone and the spawns (IR-IS-REV): at the 900 px minimum a long zone ellipsises
    -- the line's tail, and the worth has no other place on screen (the zone is in Nearest spawn's hover)
    assertEqual(B.CreatureLine(facts, { reaction = "Hostile", zone = "Vale", worth = "Worth per kill: 9c" }),
        "Level 5–6 · Elite · Hostile · Worth per kill: 9c · Vale · 3 spawns · id 7")
    assertEqual(B.QuestLine({ id = 8, level = 12, faction = "A", status = "available" }),
        "Level 12 · Alliance only · Available · id 8")
    assertEqual(B.QuestLine({ id = 8, status = "later" }), "Too high · id 8")
end)

-- ── the window ──────────────────────────────────────────────────────────────────────────────

test("npc pane: a creature's tabs, each only with rows; the Drops tab in chance order with its sorts and filters", function()
    local NS = enabled()
    local W, NP = NS.ItemSearchWindow, NS.NPCSearchPane
    assertTrue(W.ShowCreature(IDS.gnoll))
    local p = W.Frame().subjectPane
    -- red under: a creature pane with no tabs (the NS-IS-03 placeholder)
    assertEqual(shownTabs(p), "npcDrops,npcQuests,npcWhere,npcRelated,npcSkins")
    assertTrue(p.grid.frame:IsShown())
    assertEqual(NP.ShownTab(), "npcDrops")
    local names = {}
    for i, r in ipairs(NP.TableRows()) do names[i] = r._row.cells.item.text end
    assertEqual(table.concat(names, ","), "Invented Fang,Fixture Blade,Invented Ore", "most likely first")
    assertEqual(p.section.note:GetText(), "sorted: Chance")
    NP.SortBy("npcDrops", "quality")
    assertEqual(NP.TableRows()[1]._row.cells.item.text, "Fixture Blade", "Quality: the best quality first")
    NP.SetFilter("npcDrops", "questOnly", true)
    -- red under: a filter that changes nothing
    assertEqual(#NP.TableRows(), 1); assertEqual(NP.TableRows()[1]._row.itemID, IDS.fang)
    assertTrue(p.section.marks.reset == nil or p.section.marks.reset:IsShown() ~= false)
    NP.ResetView("npcDrops")
    assertEqual(#NP.TableRows(), 3)
    NP.SelectTab("npcSkins")
    assertEqual(NP.ShownTab(), "npcSkins")
    assertEqual(NP.TableRows()[1]._row.itemID, IDS.leather)
    W.ShowCreature(IDS.kobold)
    assertEqual(NP.ShownTab(), "npcSkins", "the tab picked last, kept for the next creature that has it")
end)

-- the Value cell's hover overlay on a pooled row, or nil
local function valueHover(row)
    for _, h in ipairs(row.hovers or {}) do if h:IsShown() and h.key == "perKill" then return h end end
end

test("npc pane: one Value column, the same with or without Auctionator; its hover names both prices (R8)", function()
    local NS, m = enabled()
    local W, NP = NS.ItemSearchWindow, NS.NPCSearchPane
    W.ShowCreature(IDS.gnoll)
    local function labels()
        local out = {}
        for _, b in ipairs(W.Frame().subjectPane.grid.labels) do if b:IsShown() then out[#out + 1] = b.text:GetText() end end
        return table.concat(out, ",")
    end
    -- red under: the Vendor, Auction and Per kill columns (IR-IS-W4, spec §3.4)
    assertEqual(labels(), "Item,Chance,Quest,Verdict,Value")
    local row = rowWith(NP.TableRows(), "itemID", IDS.blade)
    assertTrue(row.cells[1].icon ~= nil and row.cells[1].icon:IsShown(), "the item's icon before its name")
    local hover = valueHover(row)
    assertTrue(hover ~= nil, "the Value cell has a hover")
    local tip = table.concat(NS.Chrome.TooltipOf(hover), "\n")
    assertTrue(tip:find("Vendor", 1, true) ~= nil and tip:find("Per kill", 1, true) ~= nil, tip)
    assertTrue(tip:find("~", 1, true) == nil, "no auction price known: no Auction line: " .. tip)
    NS.Compat.AuctionatorLoaded = function() return true end
    NS.Compat.AuctionPrice = function(_, id) if id == IDS.blade then return 4321 end end
    m.fireEvent("AUCTION_HOUSE_CLOSED")   -- the kept facts priced again (R5, IR-IS-T4)
    W.ShowCreature(IDS.kobold)
    W.ShowCreature(IDS.gnoll)
    assertEqual(labels(), "Item,Chance,Quest,Verdict,Value", "no Auction column with Auctionator either")
    row = rowWith(NP.TableRows(), "itemID", IDS.blade)
    tip = table.concat(NS.Chrome.TooltipOf(valueHover(row)), "\n")
    -- red under: the raw price (4321c) on the hover; the net is 4321 less 5% less the 100c deposit
    assertTrue(tip:find("~4005c", 1, true) ~= nil, "the auction net on the Value hover: " .. tip)
    assertTrue(tip:find("4321c", 1, true) == nil, "not the raw price: " .. tip)
    assertTrue(tip:find("cut and deposit", 1, true) ~= nil, "the hint names the rule: " .. tip)
    -- the hover's click is the row's: it opens the drop (FU-IS-PANE)
    m.shift = false
    valueHover(row):__fire("OnClick", "LeftButton")
    assertEqual(W.Subject().kind, "item", "a click on the Value cell opens its row's item")
    assertEqual(W.ShownItem(), IDS.blade)
end)

test("npc pane: row clicks open items, creatures and quests through the history", function()
    local NS, m = enabled()
    local W, NP = NS.ItemSearchWindow, NS.NPCSearchPane
    W.ShowCreature(IDS.gnoll)
    local drop = rowWith(NP.TableRows(), "itemID", IDS.blade)
    m.shift = true
    drop:__fire("OnClick", "LeftButton")
    assertEqual(W.Subject().kind, "npc", "a shift-click links, it does not open")
    m.shift = false
    drop:__fire("OnClick", "LeftButton")
    -- red under: R7's first click selecting the drop and staying on the creature (FU-IS-PANE: a click opens it)
    assertEqual(W.Subject().kind, "item", "a click opens the drop")
    assertEqual(W.ShownItem(), IDS.blade)
    W.Back()
    NP.SelectTab("npcQuests")
    local quest = rowWith(NP.TableRows(), "questID", IDS.errand)
    assertTrue(table.concat(NS.Chrome.TooltipOf(quest), "\n"):find("Click: show this quest", 1, true) ~= nil)
    quest:__fire("OnClick", "LeftButton")
    assertEqual(W.Subject().kind, "quest"); assertEqual(W.Subject().id, IDS.errand)
    local p = W.Frame().subjectPane
    assertEqual(shownTabs(p), "questPeople,questObjectives,questRewards")
    local giver = rowWith(NP.TableRows(), "npcID", IDS.vendor)
    assertEqual(giver._row.cells.role.text, "Takes it in")
    giver:__fire("OnClick", "LeftButton")
    assertEqual(W.Subject().id, IDS.vendor, "a quest's ender opens that creature")
    m.__fireTimers()   -- the Related groups, read on the frame after the show (PL-R-ItemSearch)
    assertEqual(shownTabs(p), "npcQuests,npcSells")
    W.Back()
    NP.SelectTab("questRewards")
    rowWith(NP.TableRows(), "itemID", IDS.cloak):__fire("OnClick", "LeftButton")
    assertEqual(W.ShownItem(), IDS.cloak, "a reward opens that item")
    assertEqual(W.History().count, 3, "each step back then a new subject drops the forward")
end)

test("npc pane: the quest view's header and objectives; a trainer's tab opens a recipe's made item", function()
    local NS, m = enabled()
    local W, NP = NS.ItemSearchWindow, NS.NPCSearchPane
    W.ShowQuest(IDS.errand)
    local p = W.Frame().subjectPane
    assertEqual(p.line:GetText(), "Level 12 · Requires level 8 · Available · id " .. IDS.errand)
    NP.SelectTab("questObjectives")
    local rows = NP.TableRows()
    assertEqual(#rows, 2, "the leather and the hide")
    assertEqual(rows[1]._row.cells.kind.text, "Collect")
    assertEqual(rows[1]._row.cells.dropper.text, "–", "skinned, not dropped")
    W.ShowCreature(IDS.artisan)
    m.__fireTimers()   -- the Related groups, read on the frame after the show (PL-R-ItemSearch)
    assertEqual(shownTabs(p), "npcTrains")
    local brew = rowWith(NP.TableRows(), "id", IDS.brew)
    assertEqual(brew._row.itemID, IDS.tonic)
    brew:__fire("OnClick", "LeftButton")
    assertEqual(W.ShownItem(), IDS.tonic)
end)

test("npc pane: the header's worth with its money range, the Nearest spawn button, the con color", function()
    local NS = enabled()
    local W = NS.ItemSearchWindow
    W.ShowCreature(IDS.gnoll)
    local p = W.Frame().subjectPane
    assertTrue(p.line:GetText():find("Hostile", 1, true) ~= nil, "the gnoll's nfac names the Horde only")
    -- red under: the worth in a text of its own under the buttons (R9: in the one facts line)
    assertNil(p.worth)
    assertTrue(p.line:GetText():find(" · Worth per kill: ", 1, true) ~= nil, p.line:GetText())
    assertTrue(p.worthButton:IsShown(), "the line's hover lists the worth's parts")
    local tip = table.concat(NS.Chrome.TooltipOf(p.worthButton), "\n")
    -- red under: the gold row's smallest and largest piles left out
    assertTrue(tip:find("20c to 400c", 1, true) ~= nil, tip)
    assertTrue(tip:find("its auction price after the cut and deposit when the Keep or Sell comparison says Auction", 1, true) ~= nil,
        "the drops' rule (FU-IS-WORTH): " .. tip)
    assertTrue(p.nearest:IsShown(), "the gnoll has spots")
    local set
    NS.ItemSearchWaypoint.Set = function(spot, title) set = { spot = spot, title = title }; return "arrow" end
    p.nearest:__fire("OnClick", "LeftButton")
    assertEqual(set.spot.map, IDS.mapA); assertEqual(set.title, "Fixture Gnoll")
    assertTrue(table.concat(NS.Chrome.TooltipOf(p.nearest), "\n"):find("Nearest spawn", 1, true) ~= nil)
    -- the gnoll is level 10-12 and the player 80: gray
    local r, g, b = p.name:GetTextColor()
    local gray = NS.Constants.TONE.skillGray
    assertEqual(("%.2f %.2f %.2f"):format(r, g, b), ("%.2f %.2f %.2f"):format(gray.r, gray.g, gray.b))
    NS.db.profile.window.pins = false
    W.Refresh()
    assertFalse(p.nearest:IsShown(), "no pins: no button")
    W.ShowCreature(IDS.mentor)
    assertFalse(p.worthButton:IsShown(), "nothing to say for a creature worth nothing")
    assertNil(p.line:GetText():find("Worth per kill", 1, true))
end)

test("npc pane: while the creature indexes still build, the header says ForeverDB is being read", function()
    local NS = enabled({ load = false })
    local W = NS.ItemSearchWindow
    NS.ForeverDB.Available()   -- ForeverDB loaded (the scheduler loads it; a lookup loads in the harness)
    -- no NPC.Prepare: the stepper has not finished, so every index-backed lookup answers "cannot say now"
    W.ShowCreature(IDS.gnoll)
    local p = W.Frame().subjectPane
    -- red under: an empty creature (no tabs, no worth) with nothing to say data is still coming (NS-REV2)
    assertTrue(p.worthButton:IsShown(), "a note in the worth's place while the build runs")
    assertTrue(p.line:GetText():find("Reading ForeverDB...", 1, true) ~= nil, p.line:GetText())
    assertTrue(table.concat(NS.Chrome.TooltipOf(p.worthButton), "\n"):find("fill in when it is done", 1, true) ~= nil)
    NS.NPCSearch.Prepare()
    NS.NPCSearch.Invalidate()
    NS.NPCSearch.Prepare()
    W.ShowCreature(IDS.gnoll)
    assertTrue(p.line:GetText():find("Worth per kill: ", 1, true) ~= nil, "the build done: the worth itself")
end)

test("npc pane: without ForeverDB a creature and a quest show no tabs, and no error", function()
    local NS = enabled({ preset = "missing" })
    local W = NS.ItemSearchWindow
    assertTrue(W.ShowCreature(IDS.gnoll))
    local p = W.Frame().subjectPane
    -- red under: tabs built from a reader that never loaded
    assertEqual(shownTabs(p), ""); assertFalse(p.grid.frame:IsShown()); assertFalse(p.nearest:IsShown())
    assertTrue(W.ShowQuest(IDS.errand))
    assertEqual(shownTabs(p), "")
end)

test("npc pane: a quest's title and a creature of unknown level name a skin token that exists (no error)", function()
    local NS, m = enabled()
    local W = NS.ItemSearchWindow
    local handled, handler = {}, m.geterrorhandler
    m.geterrorhandler = function() return function(e) handled[#handled + 1] = tostring(e) end end
    m.UnitLevel = function() return nil end
    W.ShowQuest(IDS.errand)
    W.ShowCreature(IDS.artisan)
    m.geterrorhandler = handler
    -- red under: "text.title", which no library or owner token names (in-game report, 2026-12-18)
    assertEqual(table.concat(handled, "\n"), "", "no skin token refused")
end)
