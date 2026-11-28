-- tests/test_perf.lua — every declared perf bucket is reached by a real bracket (performance).
local T = _G.IS_TEST
local NS = T.NS
local test, assertTrue = T.test, T.assertTrue

test("perf: windowRender is noted while a capture is on, and nothing is noted while off", function()
    -- red under: a Render with no bracket, or a bracket that notes with capture off
    local P = NS.Perf
    local realNote, seen = P.Note, {}
    P.Note = function(key) seen[key] = (seen[key] or 0) + 1 end
    P.on = false
    NS.Window.Show()
    NS.Window.Render()
    local off = seen.windowRender
    P.on = true
    NS.Window.Render()
    P.on = false
    P.Note = realNote
    NS.Window.Hide()
    assertTrue(off == nil, "a bracket noted with capture off")
    assertTrue((seen.windowRender or 0) >= 1, "windowRender was never reached")
end)

test("perf: tooltipBlock, gear.rebuild and evaluate are each reached by a real bracket", function()
    -- red under: a tooltip block, gear rebuild or verdict with no bracket while a capture is on
    local P = NS.Perf
    local realNote, seen = P.Note, {}
    P.Note = function(key) seen[key] = (seen[key] or 0) + 1 end
    P.on = true
    NS.ItemSearchTip.OnTooltip(T.mocks.GameTooltip, { id = 2589 })
    NS.VerdictEngine:RefreshGear("perf", true)
    NS.VerdictEngine:JudgeFacts({ classID = 4, subClassID = 1, equipLoc = "INVTYPE_HEAD", ilvl = 10, quality = 2 })
    P.on = false
    P.Note = realNote
    assertTrue((seen.tooltipBlock or 0) >= 1, "tooltipBlock was never reached")
    assertTrue((seen["gear.rebuild"] or 0) >= 1, "gear.rebuild was never reached")
    assertTrue((seen.evaluate or 0) >= 1, "evaluate was never reached")
end)
