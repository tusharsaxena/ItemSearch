-- tests/test_perf.lua — every declared perf bucket is reached by a real bracket (performance).
local T = _G.IS_TEST
local NS = T.NS
local test, assertTrue, assertEqual = T.test, T.assertTrue, T.assertEqual

test("perf: the perf window's title is the short brand", function()
    -- red under: a perf window titled "Ka0s Search Master"
    assertEqual(NS.Perf.title, "Search Master")
end)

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
    -- the capture's every move calls the descriptor's onChange (LibKa0s-Perf publishState), which
    -- the verdict host's plain `on` follows; a case that flips `on` by hand calls it too
    P.on = true; P.descriptor.onChange()
    NS.ItemSearchTip.OnTooltip(T.mocks.GameTooltip, { id = 2589 })
    NS.VerdictEngine:RefreshGear("perf", true)
    NS.VerdictEngine:JudgeFacts({ classID = 4, subClassID = 1, equipLoc = "INVTYPE_HEAD", ilvl = 10, quality = 2 })
    P.on = false; P.descriptor.onChange()
    P.Note = realNote
    assertTrue((seen.tooltipBlock or 0) >= 1, "tooltipBlock was never reached")
    assertTrue((seen["gear.rebuild"] or 0) >= 1, "gear.rebuild was never reached")
    assertTrue((seen.evaluate or 0) >= 1, "evaluate was never reached")
end)

-- The verdict's buckets run inside the hover's bracket (a cold verdict memo, the lazy first gear
-- read) and at top level (a gear event), so each note names the bracket it ran inside or `false`
-- (performance-§3; review F-001). On a fresh addon with the ForeverDB fake and the tooltip double.
test("perf: the verdict's buckets name the bracket they ran in, tooltipBlock on a hover and false on a gear event", function()
    -- red under: a verdict host Note that drops the parent (core/VerdictSetup.lua), or a Shape A
    -- bracket that leaves its key set after its exit
    local FDB = dofile("tests/_kit/mock_foreverdb.lua")
    local TDP = dofile("tests/mock_tooltip_data.lua")
    local tdp
    local NS2, _, m = T.enableAddon{ mock = function(mm)
        FDB.install(mm, { preset = "present" })
        tdp = TDP.install(mm)
    end }
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    NS2.ForeverDB.Available()   -- ForeverDB loaded (the scheduler loads it; a lookup loads in the harness)
    -- the blade as cached gear (an invented one-hander), so the hover asks the verdict engine
    local realInfo = m.C_Item.GetItemInfo
    m.C_Item.GetItemInfo = function(id)
        if id == FDB.IDS.blade then
            return "Fixture Blade", "item:990101", 2, 15, 10, "", "", 1, "INVTYPE_WEAPON", 7, 250, 2, 0, 0
        end
        return realInfo(id)
    end
    local P = NS2.Perf
    local realNote, seen = P.Note, {}
    local function capture(on)
        P.on = on
        P.descriptor.onChange()   -- as the library's publishState does on every move of `on`
    end
    P.Note = function(key, _, parent)
        seen[key] = seen[key] or {}
        seen[key][#seen[key] + 1] = parent == nil and "unstated" or tostring(parent)
    end
    capture(true)
    NS2.ItemSearchVerdict.Bump()   -- a cold verdict memo
    local tip = tdp.tooltip("GameTooltip")
    tdp.hide(tip); tdp.show(tip, FDB.IDS.blade)
    local hover = {}
    for _, key in ipairs({ "gear.rebuild", "evaluate" }) do
        for _, parent in ipairs(seen[key] or {}) do hover[#hover + 1] = key .. "<" .. parent end
    end
    seen["gear.rebuild"] = nil
    NS2.VerdictEngine:RefreshGear("perf", true)
    local event = seen["gear.rebuild"] or {}
    capture(false)
    P.Note = realNote
    local within = 0
    for _, s in ipairs(hover) do if s:find("<tooltipBlock$") then within = within + 1 end end
    assertTrue((seen.tooltipBlock or {})[1] ~= nil, "the hover reached tooltipBlock")
    assertTrue(within >= 1 and within == #hover,
        "the hover's verdict notes name tooltipBlock: " .. table.concat(hover, ", "))
    assertTrue(#event >= 1 and event[1] == "false",
        "a gear event's rebuild names top level: " .. table.concat(event, ", "))
end)

-- A bracket puts back the parent it found, on its exit and on an error, so a bracket opened inside
-- another (a scan tooltip's post call inside the window's verdict, Pawn's PawnPrivateTooltip1) leaves
-- the outer one's key, and a paint that raises leaves no key behind (performance-§3; review T10, F2).
test("perf: a bracket puts back the parent it found, inside another and on an error", function()
    -- red under: a bracket that sets its key to false on exit, or a window Refresh with no pcall
    local P, PP = NS.Perf, NS.PerfParent
    local realNote = P.Note
    P.Note = function() end
    P.on = true
    PP.key = "windowRender"   -- the window's bracket is open: a scan tooltip's post call runs inside it
    NS.ItemSearchTip.OnTooltip(T.mocks.GameTooltip, { id = 2589 })
    local nested = PP.key
    PP.key = false
    NS.ItemSearchWindow.Open()
    local VPanel = NS.ItemSearchVerdictPanel
    local realPaint = VPanel.Paint
    VPanel.Paint = function() error("paint failed", 0) end
    local ok, err = pcall(NS.ItemSearchWindow.Refresh)
    VPanel.Paint = realPaint
    local after = PP.key
    P.on = false
    P.Note = realNote
    PP.key = false
    NS.ItemSearchWindow.Close()
    assertTrue(nested == "windowRender", "the inner bracket put back the outer key: " .. tostring(nested))
    assertTrue(not ok and err == "paint failed", "the paint's error is raised again: " .. tostring(err))
    assertTrue(after == false, "a paint that raised left no key behind: " .. tostring(after))
end)

-- The tooltip block's own note names the bracket that was open when the hover began (PF-IS-01;
-- TooltipBlock 3's third Note argument): false for a hover at top level, windowRender for a scan
-- tooltip's post call inside the window's verdict. A static perfParent would claim one of the two
-- for both (the 2026-12-10 capture, docs/perf-analysis/20261210-122253/ANALYSIS.md).
test("perf: tooltipBlock names the bracket the hover ran in, false at top level and windowRender inside the window", function()
    -- red under: a block whose Guard notes a fixed parent (the library's default false), or none
    local P, PP = NS.Perf, NS.PerfParent
    local realNote, seen = P.Note, {}
    P.Note = function(key, _, parent)
        if key == "tooltipBlock" then seen[#seen + 1] = parent == nil and "unstated" or tostring(parent) end
    end
    P.on = true
    PP.key = false
    NS.ItemSearchTip.OnTooltip(T.mocks.GameTooltip, { id = 2589 })
    PP.key = "windowRender"
    NS.ItemSearchTip.OnTooltip(T.mocks.GameTooltip, { id = 2589 })
    local after = PP.key
    PP.key = false
    P.on = false
    P.Note = realNote
    assertEqual(table.concat(seen, ","), "false,windowRender")
    assertTrue(after == "windowRender", "the hover put back the window's key: " .. tostring(after))
end)

-- The creature block (NPC Search, ItemSearch#10) shares the item block's guard and bucket: a unit hover
-- and test mode's creature sample each note tooltipBlock while a capture is on, and name their parent.
test("perf: the creature block's hover and its sample each reach tooltipBlock", function()
    -- red under: a creature post call or sample that runs outside the block's Guard (no note)
    local P, PP = NS.Perf, NS.PerfParent
    local realNote, seen = P.Note, {}
    P.Note = function(key, _, parent)
        if key == "tooltipBlock" then seen[#seen + 1] = parent == nil and "unstated" or tostring(parent) end
    end
    P.on = true
    PP.key = false
    NS.NPCSearchTip.OnTooltip(T.mocks.GameTooltip, { guid = "Creature-0-1-0-1-990001-0000000000" })
    NS.NPCSearchTip.Sample(T.mocks.GameTooltip, 990001)
    P.on = false
    P.Note = realNote
    assertEqual(table.concat(seen, ","), "false,false")
    assertTrue(PP.key == false, "the key put back")
end)
