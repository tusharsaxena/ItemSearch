local _, NS = ...
-- modules/TestMode.lua — what test mode shows (preview-mode; owner ruling R7): a canned item set,
-- read without ForeverDB, so the Search Master window, its verdict and the tooltip block can be seen
-- (and skinned) on a character with no ForeverDB, no recipe learned and no vendor visited.
--
-- THE CANNED READER (NS.TestMode.Reader) answers the members of LibKa0s-ForeverDB-1.0's reader that
-- Search Master reads (Item, ItemSources, ItemSourceCounts, ItemVendors, IsToy, NPC, Object, Quest, QuestsForItem,
-- QuestsSourcingItem, RewardFrom, StartsQuest, SkinnedFrom, SearchItems, Spots, VendorPriceAt, Meta), in the reader's
-- own shapes, from the small
-- table below. Its items are real item ids (so the client draws their icons and links). Every
-- source's id, level, drop chance and spot, and every quest and price, is INVENTED here, never a
-- ForeverDB row (ForeverDB's data is GPL-3.0); every creature's name is invented too, marked "Sample"
-- (Sample Gnoll Scout, Sample Murk Elder), never a name the game uses, on invented ids (990001 on);
-- not "Test", which IS.IsTestSource drops from every list as the database's dev data.
-- The crafting rows are the shipped recipe table's (LibKa0s-Recipes-1.0, NS.Recipes), as always.
--
-- WHAT IT COVERS (docs/test-sim/2026-12-09, 2026-12-14). Twelve items in four qualities, enough to fill
-- and scroll the Matches list; every drop type (creature, elite, rare, rare elite, boss, object,
-- container) and gathering kind (herb, vein, a deposit above a new miner's skill, fishing); a vendor
-- for each side and one for both; every Quests relation (IS-9: Light Leather starts one quest, is
-- used in two, one in your log and one too high, and is one's reward; Tough Jerky, an objective a
-- creature drops, drops for one and is its reward too, so it reads one line; Tigerseye drops for one
-- and is the reward of one you turned in, hidden under Hide completed quests; Wanted Notice, a quest
-- item tied to no quest, reads "Quest item (quest unknown)") and the Skinned from tab. Tigerseye ties
-- to all six sections, so one hover shows every heading's icon (IS-7). Three answers stand in for the
-- client while test mode is on, for canned ids only: TMODE.Held (the count the verdict panel reads,
-- so it shows), TMODE.QuestState (each canned quest's state, read by NS.ItemSearch's quest-state
-- reader) and TMODE.ClientFacts (the sell price, bind type and auction price the verdict reads,
-- NS.ItemSearchVerdict's IVD.ClientFacts), so five items draw Keep, Hold, Auction, Vendor and Toss on every character.
-- NPC Search's later states (docs/test-sim/2026-12-26): TMODE.Objectives (modules/TestModeCreatures.lua) answers
-- the canned in-log quests' objectives and TMODE.Collect calls the three creature-only collectibles new (TS-1, TS-4),
-- R.ItemSourceCounts makes Linen Cloth a common drop (TS-3) and R.IsToy names the toy (TS-4), and quests 990214 to
-- 990217 add a finished objective, a ready quest and a grouped repeatable pair (TS-1 to TS-3).
--
-- NPC SEARCH (ItemSearch#10). The reader's creature lookups (DropsOf, QuestsOf, VendorItems, Trains,
-- SearchNPCs, QuestInfo, ...) and the creature sample tooltip are modules/TestModeCreatures.lua's, over
-- the creatures and quests below (two creatures and five quests of its own among them).
--
-- THE SWITCH. While test mode is on, NS.ItemSearch.Reader() answers this reader and
-- NS.ItemSearch.State() answers "loaded" (modules/ItemSearch.lua), so every view reads the canned
-- facts through its usual path; the per-item cache is emptied on each edge, so no canned fact
-- outlives test mode. Turning it on (core/SearchMaster.lua's NS.ToggleTestMode) opens a closed window
-- through its fade (LibKa0s-Widgets-1.0's fader, FF-2) on the first canned item with the canned
-- matches listed, under the strip from the fade's first frame, and shows that item's game tooltip
-- beside the window, so the tooltip block is on screen too; turning it off (or combat) clears the
-- canned set and the strip in the same call that starts the fade-out of the window it opened, so
-- nothing canned fades out unmarked, and hides the tooltip it showed (a stand-down does the same).
-- Turned on over a folded window it expands it, a locked one with no grip (R8B-GRIP;
-- docs/test-sim/2026-12-16). With the window switched off it does not start
-- (the window's refusal, printed once; review F-008). Nothing is stored.

NS.TestMode = NS.TestMode or {}
local TMODE = NS.TestMode

-- The canned items, in the matches list's order. Real item ids; invented sources (ids and facts).
-- Twelve, so the list (above the verdict panel in the shortest window, FU-IS-PANE) fills and scrolls,
-- in four qualities, one with a long name (TS-7), the last a quest item (2026-12-14 TS-1). Five of
-- them draw one badge word each, the same on every character (TS-2): Light Leather Keep, Tough
-- Jerky Hold, Greater Shadow Protection Potion Auction, Ruined Pelt Vendor, Broken Fang Toss. No
-- recipe in the shipped table uses any of the five, so no profession moves them; the other seven
-- read whatever word the character gets.
TMODE.ITEMS = {
    { id = 2589, name = "Linen Cloth", quality = 1, classID = 7, subclassID = 5, level = 5 },
    { id = 2770, name = "Copper Ore", quality = 1, classID = 7, subclassID = 7, level = 10 },
    { id = 2447, name = "Peacebloom", quality = 1, classID = 7, subclassID = 9, level = 5 },
    { id = 2678, name = "Mild Spices", quality = 1, classID = 7, subclassID = 8, level = 5 },
    { id = 2318, name = "Light Leather", quality = 1, classID = 7, subclassID = 6, level = 10 },
    { id = 818, name = "Tigerseye", quality = 2, classID = 7, subclassID = 7, level = 15 },
    { id = 10978, name = "Small Glimmering Shard", quality = 3, classID = 7, subclassID = 12, level = 20 },
    { id = 117, name = "Tough Jerky", quality = 1, classID = 0, subclassID = 5, level = 5 },
    { id = 13459, name = "Greater Shadow Protection Potion", quality = 1, classID = 0, subclassID = 1, level = 48 },
    { id = 4865, name = "Ruined Pelt", quality = 0, classID = 15, subclassID = 0, level = 1 },
    { id = 7073, name = "Broken Fang", quality = 0, classID = 15, subclassID = 0, level = 1 },
    { id = 221314, name = "Wanted Notice", quality = 1, classID = 12, subclassID = 0, level = 1 },
}

-- The first item test mode opens the window on.
TMODE.FIRST = TMODE.ITEMS[1].id

-- How many of each canned item test mode holds (TS-1): the window's verdict panel shows only while
-- you hold the item shown, so a character holding none of them still sees it. Read through
-- TMODE.Held, never the client's count.
TMODE.HELD = {
    [2589] = 12, [2770] = 8, [2447] = 5, [2678] = 20, [2318] = 14, [818] = 1, [10978] = 3, [117] = 6,
    [13459] = 2, [4865] = 9, [7073] = 4, [221314] = 1,
}

-- The client's facts the verdict reads for each canned item (TS-2; NS.ItemSearchVerdict's
-- IVD.ClientFacts asks TMODE.ClientFacts first): the sell price (0: no vendor buys it), the bind
-- type, the stack size and an auction price in copper (nil: none), all invented. The quality and
-- classes are the item's row above. Auctionator counts as loaded.
local CLIENT = {
    [2589] = { sellPrice = 13, bindType = 0, stackCount = 20 },
    [2770] = { sellPrice = 5, bindType = 0, stackCount = 20 },
    [2447] = { sellPrice = 10, bindType = 0, stackCount = 20 },
    [2678] = { sellPrice = 2, bindType = 0, stackCount = 20 },
    [2318] = { sellPrice = 15, bindType = 0, stackCount = 20 },
    [818] = { sellPrice = 100, bindType = 0, stackCount = 20 },
    [10978] = { sellPrice = 200, bindType = 0, stackCount = 20 },
    [117] = { sellPrice = 1, bindType = 0, stackCount = 20 },
    [13459] = { sellPrice = 0, bindType = 0, stackCount = 5, auctionPrice = 60000 },
    [4865] = { sellPrice = 5, bindType = 0, stackCount = 10 },
    [7073] = { sellPrice = 0, bindType = 0, stackCount = 10 },
    [221314] = { sellPrice = 0, bindType = 4, stackCount = 1 },
}

-- What search text lists every canned item (matched by name, case-insensitive substring).
TMODE.QUERY = ""

-- Ranks: 1 elite, 2 rare elite, 3 boss, 4 rare (TS-6). Skinned beasts at levels either side of a
-- typical character's Skinning, so the Skill column shows one red (TS-3). Vendors for both sides,
-- the Alliance only and the Horde only, so one is always the other side's (TS-5).
local CREATURES = {
    [990001] = { name = "Sample Gnoll Scout", minLevel = 7, maxLevel = 8, faction = nil, rank = 0 },
    [990002] = { name = "Sample Shore Brigand", minLevel = 9, maxLevel = 10, faction = nil, rank = 0 },
    [990003] = { name = "Sample Murk Elder", minLevel = 12, maxLevel = 12, faction = nil, rank = 1 },
    [990004] = { name = "Sample Ridge Prowler", minLevel = 24, maxLevel = 24, faction = nil, rank = 4 },
    [990005] = { name = "Sample Quarry Overseer", minLevel = 26, maxLevel = 27, faction = nil, rank = 2 },
    [990006] = { name = "Sample Den Mother", minLevel = 18, maxLevel = 18, faction = nil, rank = 3 },
    [990007] = { name = "Sample Forge Sentry", minLevel = 52, maxLevel = 54, faction = nil, rank = 0 },
    [990011] = { name = "Sample Grocer", minLevel = 30, maxLevel = 30, faction = "AH", subname = "Trade Goods" },
    [990012] = { name = "Sample Trade Supplier", minLevel = 30, maxLevel = 30, faction = "A", subname = "Trade Goods" },
    [990013] = { name = "Sample Spice Merchant", minLevel = 30, maxLevel = 30, faction = "H", subname = "Spices" },
    [990021] = { name = "Sample Plains Stalker", minLevel = 11, maxLevel = 12, faction = nil, rank = 0 },
    [990022] = { name = "Sample Ridge Bear", minLevel = 37, maxLevel = 38, faction = nil, rank = 0 },
    [990023] = { name = "Sample Crag Basilisk", minLevel = 30, maxLevel = 31, faction = nil, rank = 0 },
    -- NPC Search's canned creatures (modules/TestModeCreatures.lua): a trainer, and one with nothing to
    -- say (no block, no tabs: not even a spot).
    [990031] = { name = "Sample Leatherworking Trainer", minLevel = 30, maxLevel = 30, faction = "AH",
        subname = "Leatherworking Trainer" },
    [990041] = { name = "Sample Wandering Moth", minLevel = 3, maxLevel = 3, faction = nil, rank = 0, noSpots = true },
}

-- Gathering nodes keep the game's node names (IS.GatherKind files them by name): a herb, a vein at
-- skill 1, a deposit at 175 (red for a new miner) and a fishing node. The crate is invented and
-- stays a drop (TS-6).
local OBJECTS = {
    [990101] = { name = "Copper Vein" },
    [990102] = { name = "Peacebloom" },
    [990103] = { name = "Mithril Deposit" },
    [990104] = { name = "Floating Wreckage" },
    [990105] = { name = "Sample Supply Crate" },
}

-- A container is an item: the canned reader names it (Item) without listing it as a match.
local CONTAINERS = {
    [4632] = { id = 4632, name = "Ornate Bronze Lockbox", quality = 1, classID = 15, subclassID = 0, level = 20 },
}

-- Creature-only items (TS-4 of docs/test-sim/2026-12-26): Sample Shore Brigand's three world drops, named by the
-- reader like the container and never listed as matches, so the twelve-item set does not move. Real item ids, so
-- the client draws them: a companion pet, a toy (ForeverDB 2026.12.25.328 lists 1973 in its `toy` table, the
-- table LibKa0s's ForeverDB.IsToy reads; the bundle's 04_PLAN.md holds the evidence) and a recipe that 25 canned
-- creatures drop, so it is a world-drop recipe. TMODE.Collect calls all three new for you.
local COLLECTIBLES = {
    [8485] = { id = 8485, name = "Cat Carrier (Bombay)", quality = 1, classID = 15, subclassID = 2, level = 20 },
    [1973] = { id = 1973, name = "Orb of Deception", quality = 4, classID = 15, subclassID = 0, level = 59 },
    [2598] = { id = 2598, name = "Pattern: Red Linen Robe", quality = 2, classID = 9, subclassID = 2, level = 10 },
}
local TOYS = { [1973] = true }

local QUESTS = {
    [990201] = { id = 990201, title = "Herbs for the Healer", level = 8, minLevel = 5,
        givers = { { kind = "npc", id = 990011 } } },
    [990202] = { id = 990202, title = "Hides for the Tanner", level = 10, minLevel = 6,
        givers = { { kind = "npc", id = 990012 } } },
    [990203] = { id = 990203, title = "A Tanner's Thanks", level = 12, minLevel = 8,
        givers = { { kind = "npc", id = 990012 } } },
    [990204] = { id = 990204, title = "The Stitched Hide", level = 14, minLevel = 10,
        givers = { { kind = "npc", id = 990013 } } },
    [990205] = { id = 990205, title = "Hides of the Ancients", level = 60, minLevel = 60,
        givers = { { kind = "npc", id = 990013 } } },
    [990206] = { id = 990206, title = "Rations for the Watch", level = 6, minLevel = 1,
        givers = { { kind = "npc", id = 990011 } } },
    [990207] = { id = 990207, title = "Stones for the Mason", level = 18, minLevel = 12,
        givers = { { kind = "npc", id = 990012 } } },
    [990208] = { id = 990208, title = "The Quarry Ledger", level = 16, minLevel = 10,
        givers = { { kind = "npc", id = 990013 } } },
    -- NPC Search's canned quests (modules/TestModeCreatures.lua): the Sample Gnoll Scout's kill and drop
    -- quests, in your log and not, and a repeatable turn-in offered in two places.
    [990209] = { id = 990209, title = "Pelts for the Furrier", level = 9, minLevel = 5,
        givers = { { kind = "npc", id = 990012 } } },
    [990210] = { id = 990210, title = "Gnoll Scouting Report", level = 8, minLevel = 4,
        givers = { { kind = "npc", id = 990011 } } },
    [990211] = { id = 990211, title = "Scraps of Linen", level = 7, minLevel = 3,
        givers = { { kind = "npc", id = 990011 } } },
    [990212] = { id = 990212, title = "A Donation of Sample Cloth", level = 10, minLevel = 8,
        givers = { { kind = "npc", id = 990011 } } },
    [990213] = { id = 990213, title = "A Donation of Sample Cloth", level = 10, minLevel = 8,
        givers = { { kind = "npc", id = 990012 } } },
    -- docs/test-sim/2026-12-26: an in-log quest with one objective finished (TS-1), a ready one (TS-2) and a
    -- repeatable pair on Ruined Pelt that is no common turn-in, so a grouped row stays on screen (TS-3).
    [990214] = { id = 990214, title = "The Sample Tanner's Order", level = 9, minLevel = 5,
        givers = { { kind = "npc", id = 990012 } } },
    [990215] = { id = 990215, title = "Linen for the Sample Grocer", level = 6, minLevel = 2,
        givers = { { kind = "npc", id = 990011 } } },
    [990216] = { id = 990216, title = "A Sack of Sample Pelts", level = 11, minLevel = 8,
        givers = { { kind = "npc", id = 990011 } } },
    [990217] = { id = 990217, title = "A Sack of Sample Pelts", level = 11, minLevel = 8,
        givers = { { kind = "npc", id = 990012 } } },
}

-- Every canned quest's state while test mode is on (TS-2): the live quest log never holds an
-- invented id, so these are what the Quests tab and the verdict read. Hides for the Tanner is in
-- your log (Light Leather's Keep); The Quarry Ledger is turned in (TS-2 of docs/test-sim/2026-12-14: IS-9's
-- Hide completed quests on a Reward from line, and the window's Completed row); The Sample Tanner's Order is in
-- your log and Linen for the Sample Grocer ready to turn in (docs/test-sim/2026-12-26 TS-1, TS-2); the rest you
-- could pick up, or are too high.
local QUEST_STATE = {
    [990201] = "todo", [990202] = "log", [990203] = "todo", [990204] = "todo", [990205] = "todo",
    [990206] = "todo", [990207] = "todo", [990208] = "done",
    [990209] = "todo", [990210] = "log", [990211] = "log", [990212] = "todo", [990213] = "todo",
    [990214] = "log", [990215] = "ready", [990216] = "todo", [990217] = "todo",
}

-- [itemID] = the reader's ItemSources shape.
local SOURCES = {
    [2589] = { creatures = { { id = 990001, chance = 0.32 }, { id = 990002, chance = 0.18 },
        { id = 990003, chance = 0.6 } }, objects = {}, items = {}, vendors = {}, worldMinLevel = 5 },
    [2770] = { creatures = {}, objects = { { id = 990101, chance = 1 } }, items = {}, vendors = {} },
    [2447] = { creatures = {}, objects = { { id = 990102, chance = 1 } }, items = {}, vendors = {} },
    [2678] = { creatures = {}, objects = {}, items = {}, vendors = { 990011, 990012, 990013 } },
    [2318] = { creatures = {}, objects = {}, items = {}, vendors = {} },
    -- Tigerseye ties to all six sections (TS-3 of docs/test-sim/2026-12-14, IS-7: one hover shows every
    -- heading's icon): these drops, the deposit and a vendor here, its quests, the shipped recipe table's
    -- crafting rows, and a skinned beast below.
    [818] = { creatures = { { id = 990004, chance = 0.05 }, { id = 990005, chance = 0.08 } },
        objects = { { id = 990103, chance = 0.03 } }, items = {}, vendors = { 990011 } },
    -- The shard and the potion are Sample Gnoll Scout's two world drops (ItemSearch#13: one under the 0.1%
    -- floor, one with no chance), so its Drops tab hides them by default and its World drops filter shows them.
    [10978] = { creatures = { { id = 990001, chance = 0.0005 } },
        objects = { { id = 990104, chance = 0.1 }, { id = 990105, chance = 0.15 } },
        items = { { id = 4632, chance = 0.25 } }, vendors = {} },
    [117] = { creatures = { { id = 990002, chance = 0.12 } }, objects = {}, items = {}, vendors = {} },
    [13459] = { creatures = { { id = 990006, chance = 0.04 }, { id = 990001 } }, objects = {}, items = {},
        vendors = {} },
    [4865] = { creatures = { { id = 990001, chance = 0.45 }, { id = 990021, chance = 0.3 } }, objects = {},
        items = {}, vendors = {} },
    [7073] = { creatures = { { id = 990006, chance = 0.7 }, { id = 990022, chance = 0.5 } }, objects = {},
        items = {}, vendors = {} },
    -- Wanted Notice (TS-1, docs/test-sim/2026-12-14): one drop and no quest anywhere below, so it reads
    -- IS-9's "Quest item (quest unknown)" (a class 12, bind type 4 item ForeverDB ties to no quest).
    [221314] = { creatures = { { id = 990007, chance = 0.08 } }, objects = {}, items = {}, vendors = {} },
    -- Sample Shore Brigand's world drops (TS-4 of docs/test-sim/2026-12-26): two under the 0.1% floor, one with no
    -- chance, so its Drops tab hides them and the creature block's Still need lists them.
    [8485] = { creatures = { { id = 990002, chance = 0.0004 } }, objects = {}, items = {}, vendors = {} },
    [1973] = { creatures = { { id = 990002 } }, objects = {}, items = {}, vendors = {} },
    [2598] = { creatures = { { id = 990002, chance = 0.0008 } }, objects = {}, items = {}, vendors = {} },
}

-- How many creatures drop an item, where the canned sources do not say it (ItemSourceCounts' `creatures`): Linen
-- Cloth is a common drop, at or over C.ITEM_SEARCH.COMMON_DROPPERS, so the Sample Gnoll Scout's donations are
-- common turn-ins (TS-3), and the pattern is dropped by 20 to 99, a world-drop recipe (TS-4). Every other
-- item counts its canned creatures (under 20).
local DROPPERS = { [2589] = 250, [2598] = 25 }

local QUESTS_FOR = {
    [2447] = { { id = 990201, title = "Herbs for the Healer", level = 8, minLevel = 5 } },
    [2318] = { { id = 990202, title = "Hides for the Tanner", level = 10, minLevel = 6 },
        { id = 990205, title = "Hides of the Ancients", level = 60, minLevel = 60 } },
    [117] = { { id = 990206, title = "Rations for the Watch", level = 6, minLevel = 1 } },
    [818] = { { id = 990207, title = "Stones for the Mason", level = 18, minLevel = 12 } },
}

-- The quests whose source item an item is (QuestsSourcingItem, NS-FIX-6): none canned, so Wanted
-- Notice keeps reading "Quest item (quest unknown)".
local SOURCING_FOR = {}

-- The quests that reward an item, and the quest an item starts (TS-4).
local REWARD_FROM = {
    [2318] = { { id = 990203, title = "A Tanner's Thanks", level = 12 } },
    [818] = { { id = 990208, title = "The Quarry Ledger", level = 16 } },
    -- Tough Jerky drops for Rations for the Watch and is also its reward (TS-4 of docs/test-sim/2026-12-14): IS-9's
    -- precedence draws one Drop for quest line, never a second Reward from. The verdict reads the objectives and
    -- the start, not the reward, so its Hold stands.
    [117] = { { id = 990206, title = "Rations for the Watch", level = 6 } },
}
local STARTS = { [2318] = { id = 990204, title = "The Stitched Hide", level = 14 } }

-- [itemID] = the creatures it is skinned from (TS-3).
local SKINNED = {
    [2318] = { { id = 990021, name = "Sample Plains Stalker", chance = 0.85 },
        { id = 990022, name = "Sample Ridge Bear", chance = 0.6 } },
    [818] = { { id = 990023, name = "Sample Crag Basilisk", chance = 0.2 } },
}

local PRICES = { ["990011:2678"] = 10, ["990012:2678"] = 10, ["990013:2678"] = 12, ["990011:818"] = 400 }

-- One spot per source, on Elwynn Forest (map 1429), so a row carries a waypoint pin.
local SPOT_MAP = 1429

-- Every canned creature's and quest's id, ascending (modules/TestModeCreatures.lua lists and searches them).
TMODE.NPC_IDS, TMODE.QUEST_IDS = {}, {}
for id in pairs(CREATURES) do TMODE.NPC_IDS[#TMODE.NPC_IDS + 1] = id end
for id in pairs(QUESTS) do TMODE.QUEST_IDS[#TMODE.QUEST_IDS + 1] = id end
table.sort(TMODE.NPC_IDS)
table.sort(TMODE.QUEST_IDS)

local BY_ID = {}
for _, it in ipairs(TMODE.ITEMS) do BY_ID[it.id] = it end
for id, it in pairs(CONTAINERS) do BY_ID[id] = it end
for id, it in pairs(COLLECTIBLES) do BY_ID[id] = it end

-- The creature-only items' ids, ascending (modules/TestModeCreatures.lua reads their drops the other way).
TMODE.CREATURE_ITEMS = {}
for id in pairs(COLLECTIBLES) do TMODE.CREATURE_ITEMS[#TMODE.CREATURE_ITEMS + 1] = id end
table.sort(TMODE.CREATURE_ITEMS)

local function copy(t)
    if type(t) ~= "table" then return t end
    local out = {}
    for k, v in pairs(t) do out[k] = copy(v) end
    return out
end

-- The reader. Every member answers a fresh table, as the library's does.
local R = {}
TMODE.Reader = R

function R.Item(id) return copy(BY_ID[id]) end
function R.ItemSources(id) return copy(SOURCES[id]) end
-- ItemSourceCounts' shape: each kind's count and the origin; nil exactly when ItemSources is.
function R.ItemSourceCounts(id)
    local src = SOURCES[id]
    if not src then return nil end
    local n = #src.vendors
    return { creatures = DROPPERS[id] or #src.creatures, objects = #src.objects, items = #src.items, vendors = n,
        vendorInfo = n, worldMinLevel = src.worldMinLevel, origin = "base" }
end
-- IsToy's answer: true or false, never nil.
function R.IsToy(id) return TOYS[id] == true end
-- ItemVendors' shape (NS-FIX-14): the canned sources' vendors alone, nil when it names none.
function R.ItemVendors(id)
    local src = SOURCES[id]
    if not (src and src.vendors and #src.vendors > 0) then return nil end
    return { vendors = copy(src.vendors), vendorInfo = copy(src.vendorInfo or {}), origin = "base" }
end
function R.NPC(id) return copy(CREATURES[id]) end
function R.Object(id) return copy(OBJECTS[id]) end
function R.Quest(id) return copy(QUESTS[id]) end
function R.QuestsForItem(id) return copy(QUESTS_FOR[id]) or {} end
function R.QuestsSourcingItem(id) return copy(SOURCING_FOR[id]) or {} end
function R.RewardFrom(id) return copy(REWARD_FROM[id]) or {} end
function R.StartsQuest(id) return copy(STARTS[id]) end
function R.SkinnedFrom(id) return copy(SKINNED[id]) or {} end
function R.Meta() return { version = "test" } end

function R.VendorPriceAt(npc, item)
    local p = PRICES[tostring(npc) .. ":" .. tostring(item)]
    if p then return p, "vendx" end
    return nil, nil
end

--- How many of `itemID` test mode holds: the canned count while test mode is on and the item is a
--- canned one, else nil (the caller asks the client).
--- @param itemID number
--- @return number|nil
function TMODE.Held(itemID)
    if not NS.IsTestMode() then return nil end
    return TMODE.HELD[itemID]
end

--- A canned quest's state while test mode is on ("log", "todo", ...), else nil (the caller reads
--- the live quest log).
--- @param questID number
--- @return string|nil
function TMODE.QuestState(questID)
    if not NS.IsTestMode() then return nil end
    return QUEST_STATE[questID]
end

--- The client's facts for a canned item while test mode is on (a new table: the item row's quality
--- and classes, then CLIENT's sell price, bind type, stack size and auction price), else nil (the
--- caller reads the client).
--- @param itemID number
--- @return table|nil
function TMODE.ClientFacts(itemID)
    if not NS.IsTestMode() then return nil end
    local it, c = BY_ID[itemID], CLIENT[itemID]
    if not (it and c) then return nil end
    local out = copy(c)
    out.quality, out.classID, out.subclassID = it.quality, it.classID, it.subclassID
    return out
end

--- Whether the verdict's collection part calls a creature-only collectible new for you (TS-4): true for the
--- three while test mode is on, else nil (the caller asks the verdict engine). The creature block's Still need
--- reads it; the window's verdict does not.
--- @param itemID number
--- @return boolean|nil
function TMODE.Collect(itemID)
    if not NS.IsTestMode() then return nil end
    return COLLECTIBLES[itemID] and true or nil
end

function R.SearchItems(text, limit)
    local q = type(text) == "string" and text:lower() or ""
    local out = {}
    for _, it in ipairs(TMODE.ITEMS) do
        if q == "" or it.name:lower():find(q, 1, true) then
            out[#out + 1] = { id = it.id, name = it.name, quality = it.quality }
            if limit and #out >= limit then break end
        end
    end
    return out
end

function R.Spots(kind, id)
    if (kind == "npc" and CREATURES[id] and not CREATURES[id].noSpots) or (kind == "object" and OBJECTS[id]) then
        return { [SPOT_MAP] = { { x = 0.42, y = 0.65 } } }
    end
    return nil
end

-- ── the edges ───────────────────────────────────────────────────────────────────────────────

local shownTip = nil     -- the window the sample tooltip was put up for, so turning it off takes it down
local active = false     -- the window shows the canned set, so the end of test mode clears it

-- The sample tooltip block: the first canned item's game tooltip beside the window (the tooltip
-- hook adds Search Master's block to it, from the canned facts).
local function showSampleTip()
    local W = NS.ItemSearchWindow
    local f = W and W.Frame()
    if not (f and f:IsShown() and GameTooltip) then return end
    GameTooltip:SetOwner(f, "ANCHOR_NONE")
    if not NS.Compat.TooltipHyperlink(GameTooltip, "item:" .. TMODE.FIRST) then return end
    GameTooltip:Show()
    NS.RowTooltip.PlaceItemTip(GameTooltip, f)
    shownTip = f
end

-- Down only while the window still owns it: a tooltip another frame took since stays up.
local function hideSampleTip()
    if not shownTip then return end
    local owner = shownTip
    shownTip = nil
    NS.RowTooltip.HideFor(GameTooltip, owner)
end

--- Test mode moved (`on`): the cache emptied, then on, the window on the canned set and the sample
--- tooltip; off, the window cleared and the tooltip down. Answers whether the window shows the set.
--- @param on boolean
--- @return boolean
function TMODE.OnChanged(on)
    local IS, W = NS.ItemSearch, NS.ItemSearchWindow
    if IS then
        IS.Invalidate()
        IS.ForgetSpots()
    end
    if not W then return false end
    if not on then
        hideSampleTip()
        if active then W.ClearForTest() end
        active = false
        return false
    end
    if not W.IsShown() then return false end
    active = true
    W.ShowTestSet(TMODE.QUERY, TMODE.FIRST)
    showSampleTip()
    return true
end

-- A stand-down ends test mode without its message (core/SearchMaster.lua's NS.StandDown): nothing
-- canned stays behind for the stand-up. The off edge runs every time, not only when the window
-- showed the canned set: a hover with the window switched off cached canned facts too (review
-- F-001), and only the off edge empties the cache.
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
    TMODE.OnChanged(false)
end

TMODE.__ev = NS.NewBusTarget()
if TMODE.__ev then
    TMODE.__ev:RegisterMessage(NS.MSG.TEST_MODE_CHANGED, function(_, on) TMODE.OnChanged(on == true) end)
end
