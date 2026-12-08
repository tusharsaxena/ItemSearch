local _, NS = ...
-- modules/TestMode.lua — what test mode shows (preview-mode; owner ruling R7): a canned item set,
-- read without ForeverDB, so the Item Search window, its verdict and the tooltip block can be seen
-- (and skinned) on a character with no ForeverDB, no recipe learned and no vendor visited.
--
-- THE CANNED READER (NS.TestMode.Reader) answers the members of LibKa0s-ForeverDB-1.0's reader that
-- Item Search reads (Item, ItemSources, NPC, Object, Quest, QuestsForItem, RewardFrom, StartsQuest,
-- SkinnedFrom, SearchItems, Spots, VendorPriceAt, Meta), in the reader's own shapes, from the small
-- table below. Its items are real item ids (so the client draws their icons and links). Every
-- source's id, level, drop chance and spot, and every quest and price, is INVENTED here, never a
-- ForeverDB row (ForeverDB's data is GPL-3.0); every creature's name is invented too, marked "Sample"
-- (Sample Gnoll Scout, Sample Murk Elder), never a name the game uses, on invented ids (990001 on);
-- not "Test", which IS.IsTestSource drops from every list as the database's dev data.
-- The crafting rows are the shipped recipe table's (LibKa0s-Recipes-1.0, NS.Recipes), as always.
--
-- THE SWITCH. While test mode is on, NS.ItemSearch.Reader() answers this reader and
-- NS.ItemSearch.State() answers "loaded" (modules/ItemSearch.lua), so every view reads the canned
-- facts through its usual path; the per-item cache is emptied on each edge, so no canned fact
-- outlives test mode. Turning it on (core/ItemSearch.lua's NS.ToggleTestMode) opens the window on the
-- first canned item with the canned matches listed, and shows that item's game tooltip beside the
-- window, so the tooltip block is on screen too; turning it off clears the window and hides the
-- tooltip it showed (a stand-down does the same). With the window switched off it does not start
-- (the window's refusal, printed once; review F-008). Nothing is stored.

NS.TestMode = NS.TestMode or {}
local TMODE = NS.TestMode

-- The canned items, in the matches list's order. Real item ids; invented sources (ids and facts).
TMODE.ITEMS = {
    { id = 2589, name = "Linen Cloth", quality = 1, classID = 7, subclassID = 5, level = 5 },
    { id = 2770, name = "Copper Ore", quality = 1, classID = 7, subclassID = 7, level = 10 },
    { id = 2447, name = "Peacebloom", quality = 1, classID = 7, subclassID = 9, level = 5 },
    { id = 2678, name = "Mild Spices", quality = 1, classID = 7, subclassID = 8, level = 5 },
}

-- The first item test mode opens the window on.
TMODE.FIRST = TMODE.ITEMS[1].id

-- How many of each canned item test mode holds (TS-1): the window's verdict panel shows only while
-- you hold the item shown, so a character holding none of them still sees it. Read through
-- TMODE.Held, never the client's count.
TMODE.HELD = {
    [2589] = 12,
}

-- What search text lists every canned item (matched by name, case-insensitive substring).
TMODE.QUERY = ""

local CREATURES = {
    [990001] = { name = "Sample Gnoll Scout", minLevel = 7, maxLevel = 8, faction = nil, rank = 0 },
    [990002] = { name = "Sample Shore Brigand", minLevel = 9, maxLevel = 10, faction = nil, rank = 0 },
    [990003] = { name = "Sample Murk Elder", minLevel = 12, maxLevel = 12, faction = nil, rank = 1 },
    [990011] = { name = "Sample Grocer", minLevel = 30, maxLevel = 30, faction = "AH", subname = "Trade Goods" },
}

local OBJECTS = {
    [990101] = { name = "Copper Vein" },
    [990102] = { name = "Peacebloom" },
}

local QUESTS = {
    [990201] = { id = 990201, title = "Herbs for the Healer", level = 8, minLevel = 5,
        givers = { { kind = "npc", id = 990011 } } },
}

-- [itemID] = the reader's ItemSources shape.
local SOURCES = {
    [2589] = { creatures = { { id = 990001, chance = 0.32 }, { id = 990002, chance = 0.18 },
        { id = 990003, chance = 0.6 } }, objects = {}, items = {}, vendors = {}, worldMinLevel = 5 },
    [2770] = { creatures = {}, objects = { { id = 990101, chance = 1 } }, items = {}, vendors = {} },
    [2447] = { creatures = {}, objects = { { id = 990102, chance = 1 } }, items = {}, vendors = {} },
    [2678] = { creatures = {}, objects = {}, items = {}, vendors = { 990011 } },
}

local QUESTS_FOR = { [2447] = { { id = 990201, title = "Herbs for the Healer", level = 8, minLevel = 5 } } }

local PRICES = { ["990011:2678"] = 10 }

-- One spot per source, on Elwynn Forest (map 1429), so a row carries a waypoint pin.
local SPOT_MAP = 1429

local BY_ID = {}
for _, it in ipairs(TMODE.ITEMS) do BY_ID[it.id] = it end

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
function R.NPC(id) return copy(CREATURES[id]) end
function R.Object(id) return copy(OBJECTS[id]) end
function R.Quest(id) return copy(QUESTS[id]) end
function R.QuestsForItem(id) return copy(QUESTS_FOR[id]) or {} end
function R.RewardFrom() return {} end
function R.StartsQuest() return nil end
function R.SkinnedFrom() return {} end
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
    if (kind == "npc" and CREATURES[id]) or (kind == "object" and OBJECTS[id]) then
        return { [SPOT_MAP] = { { x = 0.42, y = 0.65 } } }
    end
    return nil
end

-- ── the edges ───────────────────────────────────────────────────────────────────────────────

local shownTip = nil     -- the window the sample tooltip was put up for, so turning it off takes it down
local active = false     -- the window shows the canned set, so the end of test mode clears it

-- The sample tooltip block: the first canned item's game tooltip beside the window (the tooltip
-- hook adds Item Search's block to it, from the canned facts).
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

-- A stand-down ends test mode without its message (core/ItemSearch.lua's NS.StandDown): nothing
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
