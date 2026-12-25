-- tests/test_item_search_prices.lua — Item Search round 3's Sold by and ForeverDB_Full work (spec
-- §4.4, §4.6, items 8 and 10): the merchant window's prices recorded (modules/ItemSearchPrices.lua)
-- and preferred over ForeverDB's, "Horde only" / "Alliance only", "No known spawn", and when
-- ForeverDB_Full loads (modules/ItemSearch.lua's policy, the top-level `fullDB` setting). Every
-- ForeverDB value is the kit fake's invented data (tests/_kit/mock_foreverdb.lua) or invented below.

local T = _G.IS_TEST
local test, assertEqual, assertTrue, assertFalse, assertNil =
    T.test, T.assertEqual, T.assertTrue, T.assertFalse, T.assertNil

local FDB = dofile("tests/_kit/mock_foreverdb.lua")

-- A block line's text with the rows' bullet ("·" in muted gold, the owner's 2026-11-28 bullet for every
-- section) written plain, so a case reads "  · <row>".
-- A heading's icon (IS-7, NS.ItemSearchHeadIcons) is dropped too, so a case reads the heading's words;
-- tests/test_item_search_head_icons.lua pins the icon itself.
local function plain(s) return (s:gsub("^|T[^|]*|t ", ""):gsub("|cff%x%x%x%x%x%x·|r", "·")) end
local TDP = dofile("tests/mock_tooltip_data.lua")
local IDS = FDB.IDS


local GUID = "Creature-0-1234-0-12-%d-0000ABCDEF"

-- The addon enabled with the ForeverDB fake (opts.full: the ForeverDB_Full fake's preset;
-- opts.fullLoaded: another addon loaded Full before the case starts) and a merchant window that
-- sells `opts.slots` (`{ item, price, quantity, extended }`).
local function enabled(opts)
    opts = opts or {}
    local fake, tdp
    local NS, _, m = T.enableAddon{ mock = function(mm)
        fake = FDB.install(mm, { preset = opts.preset or "present", full = opts.full, fullLoaded = opts.fullLoaded })
        tdp = TDP.install(mm)
        mm.GetCoinTextureString = function(copper) return ("%dc"):format(copper) end
        mm.issecretvalue = function(v) return T.isSecret(v) end
        mm.merchantNpc = IDS.vendor
        mm.merchantSlots = opts.slots or { { item = IDS.blade, price = 900, quantity = 1 } }
        mm.UnitGUID = function(unit)
            if unit == "npc" and mm.merchantNpc then return GUID:format(mm.merchantNpc) end
            return nil
        end
        mm.GetMerchantNumItems = function() return #mm.merchantSlots end
        mm.GetMerchantItemID = function(i) return mm.merchantSlots[i] and mm.merchantSlots[i].item end
        mm.C_MerchantFrame = { GetItemInfo = function(i)
            local s = mm.merchantSlots[i]
            return s and { price = s.price, stackCount = s.quantity, hasExtendedCost = s.extended == true } or nil
        end }
        if opts.setup then opts.setup(mm) end
    end }
    if opts.load ~= false then
        m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
        NS.ForeverDB.Available()   -- ForeverDB loaded (the scheduler loads it; a lookup loads in the harness)
    end
    return NS, m, fake, tdp
end

local function prices(NS) return NS.db.global.prices end

-- ── the client reads ────────────────────────────────────────────────────────────────────────

test("item search prices: the merchant's npc id is the creature id in UnitGUID(\"npc\"); anything else is none", function()
    local NS, m = enabled({ load = false })
    local Compat = NS.Compat
    assertEqual(Compat.MerchantNpcID(), IDS.vendor)
    m.UnitGUID = function() return "Player-1234-0ABCDEF0" end
    assertNil(Compat.MerchantNpcID(), "a player")
    m.UnitGUID = function() return "GameObject-0-1234-0-12-990301-0000ABCDEF" end
    assertNil(Compat.MerchantNpcID(), "an object")
    m.UnitGUID = function() return T.secret(GUID:format(IDS.vendor)) end
    assertNil(Compat.MerchantNpcID(), "a secret GUID")
    m.UnitGUID = function() error("boom") end
    assertNil(Compat.MerchantNpcID(), "an error")
end)

test("item search prices: the merchant's slots, a token slot left out, the legacy API as the second rung", function()
    local NS, m = enabled({ load = false, slots = {
        { item = 101, price = 250, quantity = 5 }, { item = 102, price = 0, quantity = 1, extended = true },
        { item = 103, price = 40, quantity = 1, extended = true }, { item = 104, price = 10 } } })
    local got = {}
    for i, s in ipairs(NS.Compat.MerchantItems()) do got[i] = ("%d=%d/%d"):format(s.item, s.price, s.quantity) end
    -- red under: a token vendor's slot (an extended cost, no copper) recorded at 0
    assertEqual(table.concat(got, ","), "101=250/5,103=40/1,104=10/1")
    m.C_MerchantFrame = nil
    m.GetMerchantItemInfo = function(i) local s = m.merchantSlots[i]; return "x", 1, s.price, s.quantity, -1, true, true, s.extended end
    got = {}
    for i, s in ipairs(NS.Compat.MerchantItems()) do got[i] = s.item end
    assertEqual(table.concat(got, ","), "101,103,104", "GetMerchantItemInfo's answers")
    m.GetMerchantNumItems = nil
    assertEqual(#NS.Compat.MerchantItems(), 0, "no API")
end)

-- ── recording ───────────────────────────────────────────────────────────────────────────────

test("item search prices: MERCHANT_SHOW records each slot's price, quantity and time, account-wide", function()
    local NS, m = enabled({ slots = { { item = IDS.blade, price = 900, quantity = 1 }, { item = 101, price = 250, quantity = 5 } } })
    m.fireEvent("MERCHANT_SHOW")
    local p = prices(NS)
    -- red under: no recorder, or a per-character store
    assertEqual(p[IDS.vendor][IDS.blade].p, 900); assertEqual(p[IDS.vendor][101].q, 5)
    assertEqual(p[IDS.vendor][IDS.blade].t, m.time())
    -- the next read prefers it (the cache was emptied by the visit)
    local f = NS.ItemSearch.Get(IDS.blade)
    assertEqual(f.vendors[1].price .. "/" .. f.vendors[1].priceOrigin, "900/seen", "seen beats vendx's 1400")
    assertEqual(f.vendors[2].priceOrigin, "vp", "the trainer, never visited: ForeverDB's")
end)

test("item search prices: MERCHANT_UPDATE is debounced while open; a nil GUID, the setting off or a close records nothing", function()
    local NS, m = enabled()
    m.merchantNpc = nil
    m.fireEvent("MERCHANT_SHOW")
    assertTrue(prices(NS) == nil or next(prices(NS)) == nil, "no npc id: the visit is skipped")
    m.merchantNpc = IDS.vendor
    m.fireEvent("MERCHANT_UPDATE"); m.fireEvent("MERCHANT_UPDATE")
    assertTrue(prices(NS) == nil or prices(NS)[IDS.vendor] == nil, "not before the debounce")
    m.advance(0.5)
    assertEqual(prices(NS)[IDS.vendor][IDS.blade].p, 900, "one read after the last update")
    m.merchantSlots[1].price = 950
    m.fireEvent("MERCHANT_CLOSED")
    m.fireEvent("MERCHANT_UPDATE"); m.advance(1)
    assertEqual(prices(NS)[IDS.vendor][IDS.blade].p, 900, "closed: nothing read")
    NS.SchemaRuntime.Set("recordPrices", false)
    m.fireEvent("MERCHANT_SHOW")
    assertEqual(prices(NS)[IDS.vendor][IDS.blade].p, 900, "Record vendor prices off")
    NS.SchemaRuntime.Set("recordPrices", true)
    m.fireEvent("MERCHANT_SHOW")
    assertEqual(prices(NS)[IDS.vendor][IDS.blade].p, 950, "a later visit overwrites")
end)

test("item search prices: a merchant opened in combat records at combat's end, if still open", function()
    local NS, m = enabled()
    m.InCombatLockdown = function() return true end
    m.fireEvent("MERCHANT_SHOW")
    -- red under: a visit (a count of every entry, a sort past the cap) run mid-fight
    assertTrue(prices(NS) == nil or prices(NS)[IDS.vendor] == nil, "in combat: nothing recorded")
    m.fireEvent("MERCHANT_UPDATE"); m.advance(0.5)
    assertTrue(prices(NS) == nil or prices(NS)[IDS.vendor] == nil, "the debounced update in combat: nothing")
    m.InCombatLockdown = function() return false end
    m.fireEvent("PLAYER_REGEN_ENABLED")
    assertEqual(prices(NS)[IDS.vendor][IDS.blade].p, 900, "combat over, still open: recorded")
    m.merchantSlots[1].price = 950
    m.fireEvent("PLAYER_REGEN_ENABLED")
    assertEqual(prices(NS)[IDS.vendor][IDS.blade].p, 900, "nothing waited: a later combat end reads nothing")
    m.InCombatLockdown = function() return true end
    m.fireEvent("MERCHANT_SHOW")
    m.fireEvent("MERCHANT_CLOSED")
    m.InCombatLockdown = function() return false end
    m.fireEvent("PLAYER_REGEN_ENABLED")
    assertEqual(prices(NS)[IDS.vendor][IDS.blade].p, 900, "closed before combat ended: nothing read")
end)

test("item search prices: past the cap the oldest tenth goes, and an emptied vendor with it", function()
    local P = T.newAddon().ItemSearchPrices
    local store = {}
    for npc = 1, 4 do
        store[npc] = {}
        for item = 1, 5 do store[npc][item] = { p = 1, q = 1, t = npc * 10 + item } end
    end
    assertEqual(P.Count(store), 20)
    assertEqual(P.Prune(store, 20), 0, "at the cap: nothing")
    -- red under: no prune (the saved variables grow without end), or the newest pruned
    assertEqual(P.Prune(store, 19), 2, "a tenth of 20")
    assertNil(store[1][1]); assertNil(store[1][2]); assertTrue(store[1][3] ~= nil)
    store[9] = { [1] = { p = 1, t = 0 } }
    P.Prune(store, 10)
    assertNil(store[9], "a vendor left with no entry goes")
    assertEqual(P.Record(store, 7, { { item = 3, price = 5, quantity = 2 } }, 100), 1)
    assertEqual(P.Record(store, 7, { { item = 3, price = 5, quantity = 2 } }, 200), 0, "the same price: nothing new")
    assertEqual(store[7][3].t, 200, "but the time moves")
end)

-- ── what the rows show ──────────────────────────────────────────────────────────────────────

test("item search prices: a row's price: seen, else vendx, else vp, else the dash, each with its note", function()
    local NS = T.newAddon()
    local C = NS.ItemSearchCells
    local facts = { vendors = {
        { id = 1, name = "Seen", price = 500, priceOrigin = "seen", seen = { p = 500, q = 5, t = 100 } },
        { id = 2, name = "Vendx", price = 300, priceOrigin = "vendx" },
        { id = 3, name = "None" },
    } }
    local rows = C.Vendors(facts, {}, { coin = function(c) return c .. "c" end, dateText = function(t) return "day" .. t end })
    local by = {}
    for _, r in ipairs(rows) do by[r.cells.vendor.text] = r end
    -- the stack's price shown; the ranking compares one item's (500 / 5 = 100 before 300)
    assertEqual(by.Seen.cells.price.text, "500c"); assertEqual(by.Seen.sort.price, 100)
    assertEqual(rows[1].cells.vendor.text, "Seen", "per unit, the cheaper first")
    local function hasHint(r, want)
        for _, h in ipairs(r.tip.hints) do if h == want then return true end end
        return false
    end
    assertTrue(hasHint(by.Seen, "Seen here day100, for 5"))
    assertTrue(hasHint(by.Vendx, "Recorded by ForeverDB"))
    assertTrue(hasHint(by.None, "No price recorded yet: open this vendor and Search Master remembers it"))
    assertEqual(by.None.cells.price.text, "–")
    assertEqual(NS.ItemSearch.UnitPrice({ price = 500, seen = { p = 500, q = 5 } }), 100)
    assertNil(NS.ItemSearch.UnitPrice({}))
end)

test("item search prices: the tooltip's vendor rows carry each one's price, and the other side's in red", function()
    local NS = T.newAddon()
    local IST = NS.ItemSearchTip
    local facts = { drops = {}, gathered = {}, quests = {}, crafting = {}, skinnedFrom = {}, rewardFrom = {},
        vendors = { { id = 1, name = "Invented Smith", faction = "A", price = 100 },
            { id = 2, name = "Invented Grocer", faction = "AH", price = 40 }, { id = 3, name = "Invented Peddler" } } }
    local o = { order = IST.ORDER, sections = IST.SECTIONS, rows = 5, header = false }
    local out = IST.Lines(facts, o, nil, { faction = "H" })
    local by = {}
    for _, l in ipairs(out) do by[plain(l.text)] = l end
    -- red under: "can't buy" (round 3 item 8: the side that can is named), or one cheapest price alone
    assertEqual(by["  · Invented Smith"].right, "Alliance only"); assertEqual(by["  · Invented Smith"].rightTone, "red")
    assertNil(by["  · Invented Peddler"].right, "no price: nothing at the right")
    assertEqual(NS.ItemSearchCells.SideOnly({ faction = "H" }, { faction = "A" }), "Horde only")
    assertNil(NS.ItemSearchCells.SideOnly({ faction = "AH" }, { faction = "A" }))
end)

test("item search prices: hiding the other faction's vendors: counted on one dim line, the unknown side kept (R4-DW-08)", function()
    local NS = T.newAddon()
    local IST = NS.ItemSearchTip
    local function lines(vendors, me, hide, rows)
        local facts = { drops = {}, gathered = {}, quests = {}, crafting = {}, skinnedFrom = {}, rewardFrom = {},
            vendors = vendors }
        local o = { order = IST.ORDER, sections = IST.SECTIONS, rows = rows or 5, header = false, hideOtherFaction = hide }
        return IST.Lines(facts, o, nil, me)
    end
    local function texts(out)
        local t = {}
        for i, l in ipairs(out) do t[i] = plain(l.text) end
        return table.concat(t, "|")
    end
    local mixed = { { id = 1, name = "Invented Smith", faction = "A", price = 100 },
        { id = 2, name = "Invented Grocer", faction = "AH", price = 40 }, { id = 3, name = "Invented Peddler" },
        { id = 4, name = "Invented Clerk", faction = "A" } }
    -- red under: the other side's vendors listed in red (the owner: "filter out other faction vendors
    -- by default"), or the vendor ForeverDB names no side for dropped with them
    local out = lines(mixed, { faction = "H" }, true)
    assertEqual(texts(out), "Search Master| |Sold by| |  · Invented Grocer|  · Invented Peddler|  · +2 other-faction vendors")
    assertEqual(out[#out].tone, "muted", "the count is dim")
    assertNil(out[#out].right)
    -- one of them: the singular
    out = lines({ mixed[1], mixed[2] }, { faction = "H" }, true)
    assertEqual(plain(out[#out].text), "  · +1 other-faction vendor")
    -- every vendor the other side's: the heading and the count alone (the lead's call)
    out = lines({ mixed[1], mixed[4] }, { faction = "H" }, true)
    assertEqual(texts(out), "Search Master| |Sold by| |  · +2 other-faction vendors")
    -- the setting off: every vendor, the other side's in red, no count
    out = lines(mixed, { faction = "H" }, false)
    assertTrue(texts(out):find("other-faction", 1, true) == nil, texts(out))
    assertTrue(texts(out):find("Invented Smith", 1, true) ~= nil, "the other side shown")
    -- no side read for the player: nothing is the other side's
    out = lines(mixed, {}, true)
    assertTrue(texts(out):find("other-faction", 1, true) == nil, "no player side: nothing hidden")
    -- a cap of 1: "and 1 more" counts only the side shown, then the other side's count
    out = lines(mixed, { faction = "H" }, true, 1)
    assertEqual(texts(out), "Search Master| |Sold by| |  · Invented Grocer|  and 1 more|  · +2 other-faction vendors")
end)

test("item search prices: a source with no spot anywhere says No known spawn on its row tooltip", function()
    local NS = T.newAddon()
    local rows = NS.ItemSearchCells.Drops({ drops = {
        { kind = "npc", id = 1, name = "Invented Wanderer", named = true, chance = 0.1 } } }, {}, {})
    local zone
    for _, r in ipairs(rows[1].tip.rows) do if r[1] == "Zone" then zone = r[2] end end
    -- red under: a bare dash (the owner's item 10)
    assertEqual(zone, "No known spawn")
    assertEqual(rows[1].cells.zone.text, "–", "the cell keeps its dash")
end)

-- ── ForeverDB_Full ──────────────────────────────────────────────────────────────────────────

test("item search prices: the window's first open loads ForeverDB_Full once, on a later frame, empties the caches and the footer says Full", function()
    local NS, m, fake = enabled({ full = "present" })
    local IS = NS.ItemSearch
    local forgot, statics = 0, 0
    local forget, static = IS.ForgetSpots, IS.Static
    IS.ForgetSpots = function() forgot = forgot + 1; return forget() end
    IS.Static = function(...) statics = statics + 1; return static(...) end
    IS.Get(IDS.blade)
    assertEqual(statics, 1)
    -- red under: Full loaded at login, or from the tooltip (its perf ceilings)
    assertEqual(fake.fullLoads, 0, "nothing loads Full before the window opens")
    NS.ItemSearchWindow.Open()
    -- red under: Full's 80 MB load stacked in the open's own frame (performance-§14)
    assertEqual(fake.fullLoads, 0, "never in the open's frame")
    m.advance(0)
    assertEqual(fake.fullLoads, 1, "the window's first open, the scheduler's next frame")
    assertTrue(forgot >= 1, "the spot memo emptied")
    IS.Get(IDS.blade)
    assertTrue(statics >= 2, "the static facts read again")
    -- the vendor has no spm row: Full's spz gives it one
    local spots = NS.ForeverDB.Spots("npc", IDS.vendor)
    assertTrue(spots ~= nil and spots[IDS.mapA] ~= nil, "Full's spot")
    NS.ItemSearchWindow.Close(); NS.ItemSearchWindow.Open()
    m.advance(0)
    assertEqual(fake.fullLoads, 1, "once a session")
    assertTrue(NS.ItemSearchView.FooterText("loaded", "1.2", true):find("· Full", 1, true) ~= nil)
    assertEqual(NS.ItemSearchView.FooterText("loaded", "1.2", false), "ForeverDB 1.2 · loaded")
    assertTrue(IS.FullState().ok)
    IS.ForgetSpots, IS.Static = forget, static
end)

test("item search prices: in combat the load waits for combat's end; Never and a missing Full load nothing", function()
    local NS, m, fake = enabled({ full = "present" })
    m.InCombatLockdown = function() return true end
    NS.ItemSearchWindow.Open()
    m.advance(0)
    assertEqual(fake.fullLoads, 0, "not in combat")
    assertTrue(NS.ItemSearch.FullState().waitingForCombat)
    m.InCombatLockdown = function() return false end
    m.fireLoadEvent("PLAYER_REGEN_ENABLED")
    assertEqual(fake.fullLoads, 0, "never in the regen frame")
    m.advance(0)
    assertEqual(fake.fullLoads, 1, "combat over: it loads on a later frame")

    local NS2, _, fake2 = enabled({ full = "present" })
    NS2.SchemaRuntime.Set("fullDB", "never")
    NS2.ItemSearchWindow.Open()
    m.advance(0)
    -- red under: no setting (the owner's "make it a setting")
    assertEqual(fake2.fullLoads, 0, "Never")

    local NS3 = enabled({ full = "missing" })
    NS3.ItemSearchWindow.Open()
    assertFalse(NS3.ItemSearch.FullState().ok)
    assertTrue(NS3.SchemaRuntime.FindRow("fullDB").disabledIf(), "the row is disabled without Full")
end)

test("item search prices: an open before the idle moment asks for the base, then Full, each on a frame of its own", function()
    local NS, m, fake = enabled({ full = "present", load = false })
    local loadsAt, fullAt = {}, {}
    local loadAddOn = m.C_AddOns.LoadAddOn
    m.C_AddOns.LoadAddOn = function(name)
        if name == "ForeverDB" then loadsAt[#loadsAt + 1] = m.GetTime() end
        if name == "ForeverDB_Full" then fullAt[#fullAt + 1] = m.GetTime() end
        return loadAddOn(name)
    end
    NS.ItemSearchWindow.Open()
    -- red under: the base's 12 MB load (or Full's) in the open's own frame
    assertEqual(fake.loads, 0, "not in the open's frame"); assertEqual(fake.fullLoads, 0)
    assertEqual(NS.ItemSearchWindow.Frame().notice:GetText(), NS.L["ForeverDB: loading…"], "the partial state meanwhile")
    m.advance(0)
    assertEqual(fake.loads, 1, "the scheduler's next frame"); assertEqual(fake.fullLoads, 1, "then Full")
    -- red under: Full in the base's frame (LoadFull before the base, or the two stacked)
    assertTrue(fullAt[1] > loadsAt[1], "Full on a later frame than the base")
    assertFalse(NS.ItemSearchWindow.Frame().notice:IsShown(), "loaded: the notice goes")
end)

test("item search prices: the diagnostics name ForeverDB_Full's state and its cost", function()
    local NS, m = enabled({ full = "present" })
    NS.ItemSearchWindow.Open()
    m.advance(0)
    local lines = {}
    local out = { add = function(_, _, fmt, ...)
        local args = { ... }
        for i = 1, select("#", ...) do args[i] = tostring(args[i]) end
        lines[#lines + 1] = fmt:format(unpack(args))
    end, joined = function() end, list = function() end, nonDefaults = function() end }
    for _, s in ipairs(NS.Diagnostics.Sections()) do if s[1] == "search" then s[2](out) end end
    local line
    for _, l in ipairs(lines) do if l:find("foreverDB: full=", 1, true) then line = l end end
    assertTrue(line ~= nil, "a ForeverDB_Full line")
    assertTrue(line:find("full=loaded", 1, true) ~= nil, line)
    assertTrue(line:find("fullDB=window", 1, true) ~= nil, line)
end)

-- LibKa0s#155 (ForeverDB 9.2.2): after a failed LoadFull, FullStatus() answers "failed" for the session.
-- Search Master reads it as "Full will not load": no ask, the row disabled, the footer and diagnostics say so.
test("item search prices: Full failed to load (FullStatus failed): no ask, the row and the footer say so (IR-IS-ADOPT, #155)", function()
    local NS, m, fake = enabled({ full = "loadfails" })
    local IS = NS.ItemSearch
    -- another addon's LoadFull failed first: the status is kept for the session
    NS.ForeverDB.LoadFull()
    assertEqual(NS.ForeverDB.FullStatus(), "failed")
    local loads = fake.fullLoads
    NS.ItemSearchWindow.Open()
    m.advance(0)
    -- red under: a TryFull that reads only "available" and leaves the ask hanging, never done
    assertEqual(fake.fullLoads, loads, "no second try")
    local st = IS.FullState()
    assertTrue(st.done, "the ask is settled"); assertFalse(st.ok); assertEqual(st.reason, "failed")
    assertTrue(NS.SchemaRuntime.FindRow("fullDB").disabledIf(), "the row is disabled: Full will not load")
    assertEqual(NS.ItemSearchView.FooterText("loaded", "1.2", "failed"), "ForeverDB 1.2 · loaded · Full did not load")
    local lines = {}
    local out = { add = function(_, _, fmt, ...)
        local args = { ... }
        for i = 1, select("#", ...) do args[i] = tostring(args[i]) end
        lines[#lines + 1] = fmt:format(unpack(args))
    end, joined = function() end, list = function() end, nonDefaults = function() end }
    for _, sec in ipairs(NS.Diagnostics.Sections()) do if sec[1] == "search" then sec[2](out) end end
    local line
    for _, l in ipairs(lines) do if l:find("foreverDB: full=", 1, true) then line = l end end
    assertTrue(line:find("full=failed", 1, true) ~= nil, line)
    assertTrue(line:find("fullReason=failed", 1, true) ~= nil, "the reason Search Master stopped asking: " .. line)
end)

test("item search prices: a stand-down withdraws the window's pending Full ask; the stand-up asks again (IR-IS-ADOPT, #155)", function()
    local NS, m, fake = enabled({ full = "present" })
    NS.ItemSearchWindow.Open()
    assertEqual(fake.fullLoads, 0, "armed for the next frame")
    NS.SchemaRuntime.Set("enabled", false)
    m.advance(0)
    -- red under: no WithdrawLoad (the armed 80 MB load lands for a stood-down Search Master)
    assertEqual(fake.fullLoads, 0, "withdrawn: Full did not load")
    NS.SchemaRuntime.Set("enabled", true)
    NS.ItemSearchWindow.Open()
    m.advance(0)
    assertEqual(fake.fullLoads, 1, "the next open asks again and it loads")
    assertTrue(NS.ItemSearch.FullState().ok)
end)

test("item search prices: the diagnostics count the price store against its cap and the learned recipes, reading only (IS-44)", function()
    local NS = enabled()
    NS.db.global.prices = { [IDS.vendor] = { [IDS.blade] = { 900, 1, 0 }, [IDS.blade + 1] = { 5, 1, 0 } } }
    NS.db.global.learnedRecipes = { [111] = {}, [222] = {}, [333] = {} }
    local lines = {}
    local out = { add = function(_, _, fmt, ...)
        local args = { ... }
        for i = 1, select("#", ...) do args[i] = tostring(args[i]) end
        lines[#lines + 1] = fmt:format(unpack(args))
    end, joined = function() end, list = function() end, nonDefaults = function() end }
    local function search()
        for k in pairs(lines) do lines[k] = nil end
        for _, s in ipairs(NS.Diagnostics.Sections()) do if s[1] == "search" then s[2](out) end end
        return table.concat(lines, "\n")
    end
    local text = search()
    -- red under: no prices line, or no learned line, in the search section
    assertTrue(text:find(("prices: entries=2 cap=%d"):format(NS.Constants.ITEM_SEARCH.PRICE_CAP), 1, true) ~= nil, text)
    assertTrue(text:find("learned: recipes=3", 1, true) ~= nil, text)
    NS.db.global.prices, NS.db.global.learnedRecipes = nil, nil
    text = search()
    assertTrue(text:find("prices: entries=0", 1, true) ~= nil, text)
    assertTrue(text:find("learned: recipes=0", 1, true) ~= nil, text)
    -- red under: a read that creates the stores (IP's store accessor, IS.Learned) instead of counting them
    assertEqual(NS.db.global.prices, nil, "the dump creates no price store")
    assertEqual(NS.db.global.learnedRecipes, nil, "the dump creates no learned store")
end)

test("item search prices: a window opened for test mode and closed asks for no Full; a later hover loads only the base (IS-27, clients-§11)", function()
    local NS, m, fake, tdp = enabled({ full = "present", load = false })
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    NS.ToggleTestMode()   -- opens the window for test mode: the open's IS.WantFull, no load
    assertTrue(NS.ItemSearchWindow.IsShown(), "test mode opened the window")
    NS.ToggleTestMode()   -- and closes it again
    assertFalse(NS.ItemSearchWindow.IsShown())
    assertFalse(NS.ItemSearch.FullState().asked, "a closed window no longer asks for Full")
    local tip = tdp.tooltip("GameTooltip")
    tdp.show(tip, IDS.blade)
    m.__fireTimers(); m.__fireTimers()
    assertEqual(fake.loads, 1, "the hover's ask loads the base")
    -- red under: the window's close leaving full.asked set (no IS.UnwantFull) while modules/ItemSearch.lua's
    -- the after-load work asks TryFull with no window open (a tooltip hover then loads ForeverDB_Full)
    assertEqual(fake.fullLoads, 0, "a tooltip hover never loads Full")
    NS.ItemSearchWindow.Open()
    m.advance(0)
    assertEqual(fake.fullLoads, 1, "the window's open does")
end)

test("item search prices: ForeverDB_Full loaded by another addon is noticed at once, even with fullDB=never (IS-38)", function()
    local NS, m, fake = enabled({ full = "present" })
    local IS = NS.ItemSearch
    NS.SchemaRuntime.Set("fullDB", "never")
    IS.Get(IDS.blade)
    assertTrue(IS.Kept(IDS.blade) ~= nil, "precondition: the item's facts are kept")
    local gen = IS.SpotsGeneration()
    m.C_AddOns.LoadAddOn("ForeverDB_Full")   -- another addon (TradeCraft's Recipe tree) loads it
    m.fireEvent("ADDON_LOADED", "ForeverDB_Full")
    -- red under: the reset (and its repaint) run inside the other addon's load frame
    assertTrue(IS.Kept(IDS.blade) ~= nil, "not in the load's frame")
    m.advance(0)
    -- red under: no ADDON_LOADED row in modules/ItemSearch.lua (TryFull returns on fullDB=never, or
    -- on no window ask, before it can see FullStatus() == "loaded")
    assertNil(IS.Kept(IDS.blade), "the per-item cache emptied")
    assertTrue(IS.SpotsGeneration() ~= gen, "the spot memo emptied")
    assertTrue(IS.FullState().ok, "Full counts as in")
    assertEqual(fake.fullLoads, 1, "the other addon's load alone: Search Master loads nothing")
    m.fireEvent("ADDON_LOADED", "ForeverDB_Full")
    assertEqual(fake.fullLoads, 1)
end)

test("item search prices: Search Master's own ForeverDB_Full load is logged as its own, with its cost (PL-R-ItemSearch review)", function()
    local NS, m, fake = enabled({ full = "present" })
    local loadAddOn = m.C_AddOns.LoadAddOn
    -- the client fires ADDON_LOADED inside LoadAddOn, before the scheduler's own tell timer
    m.C_AddOns.LoadAddOn = function(name)
        local ok, reason = loadAddOn(name)
        if ok then m.fireEvent("ADDON_LOADED", name) end
        return ok, reason
    end
    local lines, real = {}, NS.Debug
    NS.Debug = function(cat, fmt, ...)
        if cat == "SEARCH" then lines[#lines + 1] = fmt:format(...) end
        return real(cat, fmt, ...)
    end
    NS.ItemSearchWindow.Open()
    for _ = 1, 10 do m.__fireTimers() end
    NS.Debug = real
    assertEqual(fake.fullLoads, 1, "precondition: Full loaded")
    local text = table.concat(lines, "\n")
    -- red under: the ADDON_LOADED("ForeverDB_Full") handler's NoticeFull running before fullLanded
    -- (onFull(false): "already loaded by another addon", no cost line)
    assertTrue(text:find("already loaded by another addon", 1, true) == nil, text)
    assertTrue(text:find("ForeverDB_Full loaded:", 1, true) ~= nil, text)
end)

test("item search prices: Full already loaded before the base's first load is noticed by that load, no window needed (IS-38)", function()
    local NS, m, fake = enabled({ full = "present", fullLoaded = true, load = false })
    local IS = NS.ItemSearch
    assertFalse(IS.FullState().ok)
    IS.Ask()
    m.advance(0)
    -- red under: the after-load work not reading FullStatus() after the base's load (only the window's ask did)
    assertTrue(IS.FullState().ok, "the base's load noticed Full")
    assertEqual(fake.fullLoads, 0, "and loaded nothing itself")
end)
