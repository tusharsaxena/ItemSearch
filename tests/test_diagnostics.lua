-- tests/test_diagnostics.lua — this addon's sections of the diagnostics report (debug-logging-§14).
-- The dispatcher contract is the kit's test_diagnostics_contract.
local T = _G.IS_TEST
local NS = T.NS
local test, assertTrue, assertEqual = T.test, T.assertTrue, T.assertEqual

-- Each report line is { tag, text }.
local function flat(report)
    local out = {}
    for i, line in ipairs(report.lines) do out[i] = tostring(line[1]) .. " " .. tostring(line[2]) end
    return table.concat(out, "\n")
end

test("diagnostics: the console's title is the short brand, the report's markers the full one", function()
    -- red under: a console titled "Ka0s Search Master", or markers that lost the Ka0s brand
    NS.DebugLog:Show()
    local f = NS.DebugLog._frameForTest
    NS.DebugLog:Hide()
    assertTrue(f ~= nil, "the console frame was built")
    assertEqual(f.titleText:sub(1, #"Search Master"), "Search Master")
    assertTrue(not f.titleText:find("Ka0s", 1, true), "the console title has no Ka0s: " .. f.titleText)
    local first = NS.DebugLog:BuildDiagnostics().lines[1]
    assertTrue(tostring(first[2]):find("Ka0s Search Master", 1, true) ~= nil,
        "the opening marker carries the full brand: " .. tostring(first[2]))
end)

test("diagnostics: the report carries this addon's sections and raises in none", function()
    local text = flat(NS.DebugLog:BuildDiagnostics())
    for _, needle in ipairs({ "schema stored=", "profile=", "enabled=", "window shown=", "skin engine=",
                              "rejected events" }) do
        assertTrue(text:find(needle, 1, true) ~= nil, "missing '" .. needle .. "' in:\n" .. text)
    end
    assertTrue(not text:find("raised", 1, true), "a section raised:\n" .. text)
end)

test("diagnostics: stood down, the state section says so and reads nothing else", function()
    NS.SetByPath("enabled", false)
    local text = flat(NS.DebugLog:BuildDiagnostics())
    NS.SetByPath("enabled", true)
    assertTrue(text:find("stood down: runtime state released", 1, true) ~= nil, text)
    assertTrue(text:find("window shown=", 1, true) == nil, "the state section read the window while stood down")
end)

test("diagnostics: the search section reads ForeverDB's state without moving it (review F-007)", function()
    local FDB = dofile("tests/_kit/mock_foreverdb.lua")
    local NS2 = T.enableAddon{ mock = function(mm) FDB.install(mm, { preset = "present" }) end }
    local IS = NS2.ItemSearch
    assertTrue(IS.State() == "loading", "precondition: wanted, not loaded yet")
    -- the state moves with nothing reading it yet: both switches off, written under the seam
    local p = NS2.db.profile
    p.tooltip.enabled, p.window.enabled = false, false
    local emptied, real = 0, IS.Invalidate
    IS.Invalidate = function() emptied = emptied + 1; real() end
    local text = flat(NS2.DebugLog:BuildDiagnostics())
    assertTrue(text:find("foreverDB: state=off", 1, true) ~= nil, "the state now:\n" .. text)
    -- red under: a report that empties the per-item cache because the state moved since the last read
    assertTrue(emptied == 0, "the report emptied the cache " .. emptied .. " time(s)")
    IS.State()
    assertTrue(emptied == 1, "the acting read still keeps the books")
    IS.Invalidate = real
end)

test("diagnostics: the recipes line names the library's build and count (ItemSearch#8)", function()
    local text = flat(NS.DebugLog:BuildDiagnostics())
    local want = ("recipes: build=%s count=%d"):format(NS.Recipes.Build(), NS.Recipes.Count())
    -- red under: the old table's `.build` alone, with no count
    assertTrue(text:find(want, 1, true) ~= nil, "missing '" .. want .. "' in:\n" .. text)
end)

test("diagnostics: the search section's lines, word for word, with every store present and with none (RG, CCN split)", function()
    local lines = {}
    local out = { add = function(_, _, fmt, ...)
        local args = { ... }
        for i = 1, select("#", ...) do args[i] = tostring(args[i]) end
        lines[#lines + 1] = fmt:format(unpack(args))
    end, joined = function() end, list = function() end, nonDefaults = function() end }
    local function search()
        for k in pairs(lines) do lines[k] = nil end
        for _, s in ipairs(NS.Diagnostics.Sections()) do if s[1] == "search" then s[2](out) end end
        return lines
    end
    local FDB, Compat, g, savedChar = NS.ForeverDB, NS.Compat, NS.db.global, NS.db.char
    local c = savedChar or {}
    NS.db.char = c
    local saved = { FDB.FullCost, Compat.BindingKeyText, g.prices, g.learnedRecipes, c.keyDefaulted, c.wowheadKeyDefaulted }
    local cap = NS.Constants.ITEM_SEARCH.PRICE_CAP
    -- every store present: a measured Full load (2560 KB, 12.6 ms), a bound key, two prices, two recipes
    FDB.FullCost = function() return { kb = 2560, ms = 12.6 } end
    -- each command its own key, so a line that reads the wrong command's key is caught
    local IS = NS.Constants.ITEM_SEARCH
    local keys = { [IS.BINDING] = "CTRL-F", [IS.WOWHEAD.BINDING] = "ALT-CTRL-W" }
    Compat.BindingKeyText = function(command) return keys[command] end
    g.prices, g.learnedRecipes, c.keyDefaulted = nil, { [1] = {}, [2] = {} }, true
    c.wowheadKeyDefaulted = true
    local got = search()
    -- red under: a split that reorders, drops or reformats a line, or rounds the cost differently
    assertEqual(#got, 6, table.concat(got, "\n"))
    assertTrue(got[1]:find("^foreverDB: state=%S+ reason=%S+ pending=%S+ waitingForCombat=%S+$") ~= nil, got[1])
    assertTrue(got[2]:find(" fullMB=2.5 fullMs=13 fullReason=%-$") ~= nil, got[2])
    assertTrue(got[3]:find("^recipes: build=%S+ count=%d+$") ~= nil, got[3])
    assertEqual(got[4], ("prices: entries=0 cap=%d"):format(cap))
    assertEqual(got[5], "learned: recipes=2")
    -- the Wowhead key's binding and its default's flag (the owner's request of 2026-12-19)
    assertEqual(got[6], "key: bound=CTRL-F defaulted=true wowhead=ALT-CTRL-W wowheadDefaulted=true")
    -- none: FullCost raises, no cost table, no key reader, no stores at all
    FDB.FullCost = function() error("boom") end
    Compat.BindingKeyText = nil
    g.prices, g.learnedRecipes, c.keyDefaulted, c.wowheadKeyDefaulted = nil, nil, nil, nil
    got = search()
    assertEqual(#got, 6, table.concat(got, "\n"))
    assertTrue(got[2]:find(" fullMB=nil fullMs=nil fullReason=%-$") ~= nil, got[2])
    assertEqual(got[4], ("prices: entries=0 cap=%d"):format(cap))
    assertEqual(got[5], "learned: recipes=0")
    assertEqual(got[6], "key: bound=unavailable defaulted=false wowhead=unavailable wowheadDefaulted=false")
    FDB.FullCost, Compat.BindingKeyText, g.prices, g.learnedRecipes, c.keyDefaulted, c.wowheadKeyDefaulted =
        saved[1], saved[2], saved[3], saved[4], saved[5], saved[6]
    NS.db.char = savedChar
end)

test("diagnostics: the report names the large load's time and memory and the moment that asked (performance-§14)", function()
    local FDB = dofile("tests/_kit/mock_foreverdb.lua")
    local NS2, _, m = T.enableAddon{ mock = function(mm) FDB.install(mm, { preset = "present" }) end }
    local before = flat(NS2.DebugLog:BuildDiagnostics())
    -- red under: no ScheduleLoad wish (Search Master outside the scheduler)
    assertTrue(before:find("ForeverDB load: moment=idle (1 host); base not loaded", 1, true) ~= nil, before)
    NS2.ItemSearch.Ask()
    m.advance(0)
    local after = flat(NS2.DebugLog:BuildDiagnostics())
    -- red under: a load of Search Master's own (no cost recorded by the scheduler, via "use")
    assertTrue(after:find("ForeverDB load: moment=idle %(1 host%); base [%d]+ ms %+[%d.]+ MB %(use%)") ~= nil, after)
end)

test("diagnostics: the creatures section names the index builds and their costs, and builds nothing (NPC Search)", function()
    local FDB = dofile("tests/_kit/mock_foreverdb.lua")
    local NS2, _, m = T.enableAddon{ mock = function(mm) FDB.install(mm, { preset = "present" }) end }
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    NS2.ForeverDB.Available()   -- ForeverDB loaded (the scheduler loads it; a lookup loads in the harness)
    local before = flat(NS2.DebugLog:BuildDiagnostics())
    -- red under: a report with no creatures section, or one that builds the indexes to report them
    assertTrue(before:find("creatures: prepared=false kept=0 related=0 quests=0", 1, true) ~= nil, before)
    assertTrue(before:find("creature index drops: built=false ms=nil kb=nil rows=nil origin=nil", 1, true) ~= nil, before)
    -- the stepper (NS-FIX-3): nothing armed, nothing stepped, the library opted in at the stand-up
    assertTrue(before:find("creature stepper: armed=false waitingForCombat=false steps=0 runs=0 pending=true", 1, true) ~= nil, before)
    assertTrue(not NS2.NPCSearch.Prepared(), "the report built nothing")
    assertTrue(NS2.NPCSearch.Prepare(), "the indexes build")
    NS2.NPCSearch.Get(FDB.IDS.gnoll)
    local after = flat(NS2.DebugLog:BuildDiagnostics())
    assertTrue(after:find("creatures: prepared=true kept=1", 1, true) ~= nil, after)
    for _, name in ipairs({ "drops", "npcNames", "questTitles", "quests", "skins", "vendors" }) do
        assertTrue(after:find("creature index " .. name .. ": built=true ms=%S+ kb=%d+ rows=%d+ origin=base") ~= nil,
            name .. " in:\n" .. after)
    end
    assertTrue(not after:find("raised", 1, true), "a section raised:\n" .. after)
end)
