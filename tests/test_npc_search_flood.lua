-- tests/test_npc_search_flood.lua — a creature's facts never make the client load an item
-- (FU-IS-FLOOD, proven in game 2026-12-23 with a per-frame probe: the first hover of a creature with
-- some 750 drops fired GET_ITEM_INFO_RECEIVED some 750 times in one frame, because on WoW Forever a
-- GetItemInfo on an item the client has not loaded makes it load the item and fire the event; other
-- addons' handlers of the event made a 300 to 400 ms hitch, Search Master's own work being 17 ms). The
-- cold facts read the client's item info only for an item already loaded (NS.Compat.LoadedItemInfo,
-- C_Item.IsItemDataCachedByID where the client has it); without that API they read ForeverDB's data
-- alone. The creature is built over the kit fake's invented data (tests/_kit/mock_foreverdb.lua):
-- every name and id is invented.

local T = _G.IS_TEST
local test, assertEqual, assertTrue, assertNil =
    T.test, T.assertEqual, T.assertTrue, T.assertNil

local FDB = dofile("tests/_kit/mock_foreverdb.lua")
local TDP = dofile("tests/mock_tooltip_data.lua")

local HOARDER, FIRST_ITEM, DROPS, LOADED = 990960, 9810001, 120, 12
local SELL, IPRICE = 500, 470   -- the client's vendor price and ForeverDB's iprice sell, in copper
local RECIPE = 9                -- every fifth drop a recipe, so Still need asks the collection part

local function item(i) return FIRST_ITEM + i - 1 end

local function hoardData()
    local D = FDB.fixture()
    D.npc[HOARDER] = { "Fixture Flood Hoarder", nil, 30, 31, 0 }
    D.iprice = D.iprice or {}
    for i = 1, DROPS do
        local id = item(i)
        D.item[id] = { ("Invented Flood Hide %d"):format(i), 1, 0, 30, i % 5 == 0 and RECIPE or 7, 0, 0, 9990001 }
        D.drop[id] = { HOARDER, 9000 - i }
        D.iprice[id] = { IPRICE * 4, IPRICE }
    end
    return D
end

-- The addon enabled over the hoard, ForeverDB loaded and the creature indexes built. Drops 1 to
-- LOADED are loaded in the client; the rest are not (a GetItemInfo on one would load it in the
-- client). `api` true gives the client C_Item.IsItemDataCachedByID. `spy.reads` counts GetItemInfo
-- calls, `spy.unloaded` those on an item not loaded, `spy.checks` IsItemDataCachedByID's.
local function enabled(api)
    local tdp
    local spy = { reads = 0, unloaded = 0, checks = 0 }
    local NS, _, m = T.enableAddon{ mock = function(mm)
        FDB.install(mm, { preset = "present", data = hoardData() })
        tdp = TDP.install(mm, { fonts = true })
        mm.GetCoinTextureString = function(copper) return ("%dc"):format(copper) end
        for i = 1, DROPS do
            mm.addItem("item:" .. item(i), { name = ("Invented Flood Hide %d"):format(i), quality = 1, ilvl = 30,
                classID = i % 5 == 0 and RECIPE or 7, subClassID = 0, loadsNeeded = i > LOADED and 99 or nil })
        end
        local function loaded(x)
            local d = mm.items[type(x) == "number" and "item:" .. x or x]
            return d ~= nil and (d.loadsNeeded or 0) == 0
        end
        local info = mm.C_Item.GetItemInfo
        mm.C_Item.GetItemInfo = function(x)
            if type(x) == "number" then x = "item:" .. x end
            spy.reads = spy.reads + 1
            if not loaded(x) then spy.unloaded = spy.unloaded + 1 end
            local r = { info(x) }
            if r[1] then r[11] = SELL end
            return unpack(r, 1, 17)
        end
        if api then
            mm.C_Item.IsItemDataCachedByID = function(id)
                spy.checks = spy.checks + 1
                return loaded(id)
            end
        else
            mm.C_Item.IsItemDataCachedByID = nil
        end
    end }
    NS.db.profile.tooltip.badge = true
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    NS.ForeverDB.Available()   -- ForeverDB loaded (the scheduler loads it; a lookup loads in the harness)
    assertTrue(NS.NPCSearch.Prepare(), "the indexes build")
    m.__now = (m.__now or 0) + 1
    m.__fireTimers()
    function spy.zero() spy.reads, spy.unloaded, spy.checks = 0, 0, 0 end
    spy.zero()
    return NS, m, tdp, spy
end

local function dropOf(static, id)
    for _, d in ipairs(static.drops) do if d.id == id then return d end end
end

local function hover(tdp)
    local tip = tdp.tooltip("GameTooltip")
    tdp.showUnit(tip, ("Creature-0-1234-0-12-%d-0000ABCDEF"):format(HOARDER))
    return tip
end

-- red under: sellOf's ctx.clientItem (NS.Compat.ItemInfoByID) read every one of the 108 unloaded drops
test("npc flood: with IsItemDataCachedByID the cold facts read no unloaded item, and its worth falls back to iprice", function()
    local NS, _, _, spy = enabled(true)
    local static = NS.NPCSearch.Static(HOARDER)
    assertEqual(#static.drops, DROPS, "every drop in the facts")
    assertEqual(spy.unloaded, 0, "no GetItemInfo on an unloaded item")
    assertTrue(spy.reads <= LOADED, "the client read only for the loaded drops: " .. spy.reads)
    local warm = dropOf(static, item(1))
    assertEqual(warm.sell, SELL, "a loaded drop's worth uses the client's sell price")
    assertEqual(warm.sellOrigin, "client")
    local cold = dropOf(static, item(50))
    assertEqual(cold.sell, IPRICE, "an unloaded drop's worth uses ForeverDB's iprice sell")
    assertEqual(cold.sellOrigin, "iprice")
end)

-- red under: Still need's collect (NS.Compat.ItemInfoByID) and the badges' IVD.ClientCached
-- (Compat.ItemCached's GetItemInfo) loading the unloaded drops they asked about
test("npc flood: with IsItemDataCachedByID a first hover's facts, badges and Still need load no item", function()
    local NS, _, tdp, spy = enabled(true)
    local reads = { info = 0 }
    local info = NS.Compat.ItemInfoByID
    NS.Compat.ItemInfoByID = function(...) reads.info = reads.info + 1; return info(...) end
    hover(tdp)
    NS.Compat.ItemInfoByID = info
    assertTrue(NS.NPCSearch.Kept(HOARDER) ~= nil, "the hover built the facts")
    -- the block's paint reads the shown rows' info (its names, links and qualities), as before; nothing
    -- else reads an unloaded item
    assertTrue(spy.unloaded <= reads.info, ("unloaded reads %d, paint reads %d"):format(spy.unloaded, reads.info))
    assertTrue(spy.unloaded <= LOADED, "about a dozen at most, never the creature's drops: " .. spy.unloaded)
end)

-- red under: sellOf read every drop through GetItemInfo (120 reads, 108 of them unloaded)
test("npc flood: without IsItemDataCachedByID the cold facts read the client for no drop and price from iprice", function()
    local NS, _, tdp, spy = enabled(false)
    local static = NS.NPCSearch.Static(HOARDER)
    assertEqual(spy.reads, 0, "no client item read in the cold facts")
    assertEqual(dropOf(static, item(1)).sell, IPRICE, "ForeverDB's sell (the client cannot say without loading)")
    assertEqual(dropOf(static, item(1)).sellOrigin, "iprice")
    -- the hover: the client is read only for the rows the block draws, its badges and Still need's
    -- bounded scan (C.ITEM_SEARCH.STILL_NEED_SCAN), never for every drop
    spy.zero()
    hover(tdp)
    local cap = LOADED + NS.Constants.ITEM_SEARCH.STILL_NEED_SCAN
    assertTrue(spy.reads > 0, "the shown rows are read")
    assertTrue(spy.reads <= 3 * cap, ("bounded: %d reads"):format(spy.reads))
    assertTrue(spy.reads < DROPS, "never every drop: " .. spy.reads)
end)

test("npc flood: Compat's non-loading reads answer only a loaded item, and none without the API", function()
    local NS, _, _, spy = enabled(true)
    local Compat = NS.Compat
    assertEqual(Compat.ItemLoaded(item(1)), true)
    assertEqual(Compat.ItemLoaded(item(50)), false)
    assertTrue(Compat.LoadedItemInfo(item(1)) ~= nil, "a loaded item's info")
    assertEqual(Compat.LoadedItemInfo(item(1)).sellPrice, SELL)
    assertNil(Compat.LoadedItemInfo(item(50)), "an unloaded item: nothing")
    assertEqual(Compat.ItemCached(item(50)), false)
    assertEqual(Compat.ItemCached(item(1)), true)
    assertEqual(spy.unloaded, 0, "no GetItemInfo on the unloaded item")
    local NS2, _, _, spy2 = enabled(false)
    assertNil(NS2.Compat.ItemLoaded(item(1)), "cannot say without the API")
    assertNil(NS2.Compat.LoadedItemInfo(item(1)), "so no client read")
    assertEqual(spy2.reads, 0)
    assertEqual(NS2.Compat.ItemCached(item(1)), true, "ItemCached still reads where it cannot ask")
end)

-- red under: the debug line counted only the paint's reads, so the facts' 750 loads went unseen
test("npc flood: the cold hover's debug line names the facts' client item reads and the unloaded ones", function()
    local NS, _, tdp = enabled(true)
    local lines = {}
    NS.Debug = function(tag, fmt, ...) if tag == "TIMING" then lines[#lines + 1] = fmt:format(...) end end
    NS.State.debug = true
    NS.Timing.Watch(true)
    hover(tdp)
    local line
    for _, s in ipairs(lines) do
        if s:find(("creature hover %d: "):format(HOARDER), 1, true) then line = s end
    end
    assertTrue(line ~= nil, table.concat(lines, "\n"))
    local reads, unloaded, skipped = line:match("cold facts: item info (%d+) reads %((%d+) not loaded%), (%d+) skipped")
    assertTrue(reads ~= nil, line)
    assertEqual(tonumber(unloaded), 0, line)
    assertEqual(tonumber(skipped), DROPS - LOADED, "the unloaded drops skipped: " .. line)
    assertTrue(tonumber(reads) <= LOADED, line)
end)
