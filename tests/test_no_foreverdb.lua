-- tests/test_no_foreverdb.lua — Review Focus 1 of the Item Search split plan (DropWatcher#19):
-- ForeverDB absent, or loading late, leaves Search Master quiet and honest. No tooltip block where
-- ForeverDB is what the block would read (an item no shipped recipe uses), the window's empty state
-- says ForeverDB is missing (or loading), nothing loads from a tooltip or the window, and no Lua
-- error on any of it. Every ForeverDB value is the kit fake's invented data
-- (tests/_kit/mock_foreverdb.lua).

local T = _G.IS_TEST
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

local FDB = dofile("tests/_kit/mock_foreverdb.lua")
local TDP = dofile("tests/mock_tooltip_data.lua")
local IDS = FDB.IDS

-- The addon enabled with the fake at `preset`, the tooltip double, past the first ask unless `load`
-- is false. Answers NS, the mock, the double, the fake.
local function enabled(preset, load)
    local tdp, fake
    local NS, _, m = T.enableAddon{ mock = function(mm)
        fake = FDB.install(mm, { preset = preset })
        tdp = TDP.install(mm)
    end }
    if load ~= false then
        m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
        NS.ItemSearch.Ask()   -- the first ask; the scheduler answers on the next frame
        m.advance(0)
    end
    return NS, m, tdp, fake
end

-- The tooltip's lines past the client's own first line (the item's name).
local function block(tdp, tip)
    local out = tdp.texts(tip)
    table.remove(out, 1)
    return out
end

test("no foreverdb: absent, an item tooltip carries no Search Master block and nothing raises", function()
    -- red under: a block built from an absent reader (a nil index), or a label line with nothing under it
    local NS, _, tdp, fake = enabled("missing")
    -- the first ask asked the library, which answered that the addon is not installed
    assertEqual(NS.ItemSearch.State(), "failed"); assertEqual(NS.ItemSearch.FailReason(), "missing")
    local tip = tdp.tooltip("GameTooltip")
    local ok, err = pcall(tdp.show, tip, IDS.blade)
    assertTrue(ok, tostring(err))
    assertEqual(#block(tdp, tip), 0, "no block: " .. table.concat(block(tdp, tip), " / "))
    assertEqual(fake and fake.loads or 0, 0, "nothing loaded ForeverDB")
end)

test("no foreverdb: absent, the window says ForeverDB is missing, and a name search says why it has no match", function()
    local NS, m = enabled("missing")
    local W = NS.ItemSearchWindow
    assertTrue(W.Open(), "the window opens without ForeverDB")
    local f = W.Frame()
    assertEqual(f.foot.left:GetText(), "ForeverDB · not installed", "the footer names the state")
    W.SetQuery("blade")
    m.advance(0.25)
    assertEqual(W.Matches().note, "missing")
    assertEqual(f.matchNote:GetText(), "ForeverDB not installed: drop sources, quests and name search are unavailable")
    -- an item shown by id: the notice under its header says the same, and nothing raises
    local ok, err = pcall(W.ShowItem, IDS.blade)
    assertTrue(ok, tostring(err))
    assertEqual(f.notice:GetText(), "ForeverDB not installed: drop sources, quests and name search are unavailable")
end)

test("no foreverdb: loading late, the first hover shows no block and loads nothing in its post call; after the load, the block", function()
    local NS, m, tdp, fake = enabled("present", false)
    assertEqual(NS.ItemSearch.State(), "loading")
    local tip = tdp.tooltip("GameTooltip")
    tdp.show(tip, IDS.blade)
    -- red under: a hover that loads ForeverDB inside the post call (the load is the next frame's)
    assertEqual(#block(tdp, tip), 0, "no block before ForeverDB is loaded")
    assertEqual(fake.loads, 0, "the post call itself never loads it")
    m.advance(0)
    assertEqual(fake.loads, 1, "the hover's ask, the next frame (clients-§11)")
    tdp.hide(tip)
    tdp.show(tip, IDS.blade)
    assertTrue(#block(tdp, tip) > 0, "the block once ForeverDB is in")
end)

test("no foreverdb: a reshaped or failing ForeverDB says it did not load, and the tooltip stays quiet", function()
    for _, preset in ipairs({ "loadfails", "reshaped" }) do
        local NS, _, tdp = enabled(preset)
        assertEqual(NS.ItemSearch.State(), "failed", preset)
        local tip = tdp.tooltip("GameTooltip")
        local ok, err = pcall(tdp.show, tip, IDS.blade)
        assertTrue(ok, preset .. ": " .. tostring(err))
        assertEqual(#block(tdp, tip), 0, preset .. ": no block")
    end
end)
