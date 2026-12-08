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
    -- red under: a console titled "Ka0s Item Search", or markers that lost the Ka0s brand
    NS.DebugLog:Show()
    local f = NS.DebugLog._frameForTest
    NS.DebugLog:Hide()
    assertTrue(f ~= nil, "the console frame was built")
    assertEqual(f.titleText:sub(1, #"Item Search"), "Item Search")
    assertTrue(not f.titleText:find("Ka0s", 1, true), "the console title has no Ka0s: " .. f.titleText)
    local first = NS.DebugLog:BuildDiagnostics().lines[1]
    assertTrue(tostring(first[2]):find("Ka0s Item Search", 1, true) ~= nil,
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
