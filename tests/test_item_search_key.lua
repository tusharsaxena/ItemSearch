-- tests/test_item_search_key.lua — the Search Master key (DropWatcher#17, Item Search spec §4.6, the
-- owner's rules; modules/ItemSearchKey.lua): a press over a hovered item shows that item (over the
-- item already shown it stays open and repaints nothing), with no hover it toggles the window, and a
-- chat link's pinned ItemRefTooltip is not a hover (Item Search round 3 spec §4.7);
-- and the one-time Ctrl-Alt-S default (owner ruling R11, stored ALT-CTRL-S), set once per character
-- and only on a free key, never over a key that runs something else (Review Focus 3). The binding
-- model is the kit's (tests/_kit/mock_bindings.lua); the item tooltips are tests/mock_tooltip_data.lua's
-- stand-ins. Every ForeverDB value is the kit fake's invented data.

local T = _G.IS_TEST
local test, assertEqual, assertTrue, assertFalse, assertNil =
    T.test, T.assertEqual, T.assertTrue, T.assertFalse, T.assertNil

local FDB = dofile("tests/_kit/mock_foreverdb.lua")
local TDP = dofile("tests/mock_tooltip_data.lua")
local IDS = FDB.IDS


local COMMAND = "CLICK SearchMasterKey:LeftButton"
local KEY = "ALT-CTRL-S"

-- The addon enabled with the ForeverDB fake and the tooltip stand-ins, before the first
-- PLAYER_ENTERING_WORLD unless `world`.
local function enabled(opts)
    opts = opts or {}
    local tdp
    local NS, _, m = T.enableAddon{ mock = function(mm)
        FDB.install(mm, { preset = "present" })
        tdp = TDP.install(mm)
        if opts.setup then opts.setup(mm) end
    end }
    -- AceDB's per-character section (the mock's database has none until a case gives it one).
    NS.db.char = NS.db.char or {}
    if opts.world then
        m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
        NS.ForeverDB.Available()   -- ForeverDB loaded (the scheduler loads it; a lookup loads in the harness)
    end
    return NS, m, tdp
end

local function press(m) m.SearchMasterKey:__fire("OnClick", "LeftButton", true) end

-- ── what a press does (pure) ────────────────────────────────────────────────────────────────

test("item search key: the press's decision follows the owner's table", function()
    local NS = T.newAddon()
    local D = NS.ItemSearchKey.Decide
    assertEqual(D(false, nil, nil), "open", "closed, no tooltip: open empty")
    assertEqual(D(false, nil, 7), "show", "closed, over an item: open on it")
    -- red under: round 2's rule, which closed the window over the item it showed (round 3 spec §4.7)
    assertEqual(D(true, 7, 7), "show", "open, over the item shown: stays on it, never closes")
    assertEqual(D(true, nil, 7), "show", "open empty, over an item: show it")
    assertEqual(D(true, 7, nil), "close", "open, no hover: toggle closed")
    assertEqual(D(true, nil, nil), "close", "open empty, no hover: toggle closed")
    assertEqual(D(true, 7, 8), "show", "open, over another item: switch")
end)

test("item search key: a pinned chat link's tooltip is not a hover; only GameTooltip and its comparisons are read", function()
    local NS = T.newAddon()
    local names = table.concat(NS.ItemSearchKey.TOOLTIPS, ",")
    -- red under: ItemRefTooltip or its comparisons still in the list (round 3 spec §4.7)
    assertEqual(names, "GameTooltip,ShoppingTooltip1,ShoppingTooltip2")
end)

-- ── a press ─────────────────────────────────────────────────────────────────────────────────

test("item search key: with no item tooltip a press opens the window empty, and the next press closes it", function()
    local NS, m = enabled({ world = true })
    local W = NS.ItemSearchWindow
    -- red under: the binding's button wired to nothing
    press(m)
    assertTrue(W.IsShown()); assertNil(W.ShownItem())
    press(m)
    assertFalse(W.IsShown(), "no tooltip while open: close")
end)

test("item search key: over an item tooltip it opens that item; over another it switches, over the same one it stays", function()
    local NS, m, tdp = enabled({ world = true })
    local W = NS.ItemSearchWindow
    local tip = tdp.tooltip("GameTooltip")
    tdp.show(tip, IDS.blade)
    press(m)
    assertTrue(W.IsShown()); assertEqual(W.ShownItem(), IDS.blade, "prefilled and shown")
    tdp.show(tip, IDS.leather)
    press(m)
    -- red under: a press over another item that closes the window
    assertTrue(W.IsShown()); assertEqual(W.ShownItem(), IDS.leather, "switched")
    local tab = W.ShownTab and W.ShownTab()
    local shows = 0
    local real = W.ShowItem
    W.ShowItem = function(...) shows = shows + 1; return real(...) end
    assertEqual(NS.ItemSearchKey.Press(), "show")
    W.ShowItem = real
    -- red under: round 2's close over the item shown, or a repaint of the same item (round 3 spec §4.7)
    assertTrue(W.IsShown(), "over the item shown: stays open")
    assertEqual(W.ShownItem(), IDS.leather)
    assertEqual(shows, 0, "nothing new to paint")
    if W.ShownTab then assertEqual(W.ShownTab(), tab, "keeps its tab") end
    tdp.hide(tip)
    press(m)
    assertFalse(W.IsShown(), "no hover: toggle closed")
end)

test("item search key: a comparison tooltip counts; a hidden one and a pinned chat link's do not", function()
    local NS, m, tdp = enabled({ world = true })
    local W = NS.ItemSearchWindow
    local game = tdp.tooltip("GameTooltip")
    local ref = tdp.tooltip("ItemRefTooltip")
    local refShop = tdp.tooltip("ItemRefShoppingTooltip1")
    local shop = tdp.tooltip("ShoppingTooltip1")
    tdp.show(game, IDS.blade); tdp.hide(game)
    tdp.show(ref, IDS.cloak)
    tdp.show(refShop, IDS.leather)
    press(m)
    -- red under: a pinned ItemRefTooltip (or its comparison) read as a hover, or a hidden
    -- tooltip's stale item (round 3 spec §4.7): no hover, so the key toggles the window open empty
    assertTrue(W.IsShown()); assertNil(W.ShownItem(), "a pinned chat link is no hover: opened empty")
    press(m)
    assertFalse(W.IsShown(), "still no hover: toggle closed")
    tdp.show(shop, IDS.shard)
    press(m)
    assertEqual(W.ShownItem(), IDS.shard, "a comparison tooltip")
end)

test("item search key: with the window open on an item and a chat link pinned, a press with no hover closes it", function()
    local NS, m, tdp = enabled({ world = true })
    local W = NS.ItemSearchWindow
    local game = tdp.tooltip("GameTooltip")
    local ref = tdp.tooltip("ItemRefTooltip")
    tdp.show(game, IDS.blade)
    press(m)
    assertEqual(W.ShownItem(), IDS.blade)
    tdp.hide(game)
    tdp.show(ref, IDS.cloak)
    press(m)
    -- red under: the pinned link's item shown instead of the toggle (round 3 spec §4.7)
    assertFalse(W.IsShown(), "no hover: toggle closed")
end)

test("item search key: stood down, a press refuses with the one line and opens nothing", function()
    local NS, m = enabled({ world = true })
    NS.SetByPath("enabled", false)
    m.prints = {}
    press(m)
    -- red under: a silent press, or one that opens the window while the addon is off (launcher-§6)
    assertFalse(NS.ItemSearchWindow.IsShown())
    assertEqual(#m.prints, 1)
    assertTrue(m.prints[1]:find("disabled", 1, true) ~= nil, m.prints[1])
end)

-- ── the default key ─────────────────────────────────────────────────────────────────────────

test("item search key: Ctrl-Alt-S (ALT-CTRL-S) is bound at the first PLAYER_ENTERING_WORLD on a free key, saved to the set in force", function()
    local NS, m = enabled()
    assertEqual(m.GetBindingKey(COMMAND), nil)
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    -- red under: no default, or a default written into Bindings.xml instead (launcher-§6)
    assertEqual(m.GetBindingKey(COMMAND), KEY)
    assertEqual(m.GetBindingAction(KEY), COMMAND)
    -- every save (this key's, then the Wowhead key's) went to the set in force
    assertTrue(#m.__savedBindingSets >= 1, "saved")
    for _, set in ipairs(m.__savedBindingSets) do assertEqual(set, m.GetCurrentBindingSet()) end
    assertTrue(NS.db.char.keyDefaulted == true, "tried here")
end)

test("item search key: a bound ALT-CTRL-S that is not ours is left alone, and the hint is omitted until a key is bound", function()
    -- Review Focus 3: Ctrl-Alt-S already runs something else
    local NS, m, tdp = enabled({ setup = function(mm) mm.bindKey(KEY, "TOGGLEWORLDMAP") end })
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    NS.ForeverDB.Available()   -- ForeverDB loaded (the scheduler loads it; a lookup loads in the harness)
    -- red under: a default that steals a bound key (ItemTree's rule, the spec)
    assertEqual(m.GetBindingAction(KEY), "TOGGLEWORLDMAP")
    assertEqual(m.GetBindingKey(COMMAND), nil)
    assertTrue(NS.db.char.keyDefaulted == true, "tried: never again on this character")
    assertEqual(NS.ItemSearchKey.TryDefaultKey(), "done")
    -- no key: the tooltip's hint line is left out
    local tip = tdp.tooltip("GameTooltip")
    tdp.show(tip, IDS.blade)
    for _, line in ipairs(tdp.texts(tip)) do
        assertTrue(line:find("open in Search Master", 1, true) == nil, "a hint with no key bound: " .. line)
    end
    -- the player binds one of their own: the hint names it, Ctrl, Alt, Shift order
    m.bindKey("SHIFT-ALT-CTRL-F", COMMAND)
    tdp.hide(tip)
    tdp.show(tip, IDS.blade)
    local texts = tdp.texts(tip)
    -- the key in the library's hint-key color (IR-IS-T5)
    assertEqual((texts[#texts]:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")), "Ctrl-Alt-Shift-F: open in Search Master")
end)

test("item search key: a binding that already has a key keeps it", function()
    local _, m = enabled({ setup = function(mm) mm.bindKey("F9", COMMAND) end })
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    assertEqual(m.GetBindingKey(COMMAND), "F9")
    assertEqual(m.GetBindingAction(KEY), "", "Ctrl-Alt-S left free")
end)

test("item search key: once per character: a key the player clears is not put back", function()
    local NS, m = enabled()
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    assertEqual(m.GetBindingKey(COMMAND), KEY)
    m.SetBinding(KEY, nil)
    m.fireEvent("PLAYER_ENTERING_WORLD", false, false)
    -- red under: a default set again on every login
    assertEqual(m.GetBindingKey(COMMAND), nil)
    assertEqual(NS.ItemSearchKey.TryDefaultKey(), "done")
end)

test("item search key: in combat the default waits for the combat's end", function()
    local _, m = enabled()
    m.inCombat = true
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    -- red under: a SetBinding in combat (#nocombat)
    assertEqual(#m.__bindingRefusals, 0, "no binding call in combat")
    assertEqual(m.GetBindingKey(COMMAND), nil)
    m.inCombat = false
    m.fireEvent("PLAYER_REGEN_ENABLED")
    assertEqual(m.GetBindingKey(COMMAND), KEY)
end)

-- ── keys carried across the rename (2026-12-25, ItemSearch#11) ──────────────────────────────

local OLD_TOGGLE, NEW_TOGGLE = "CLICK ItemSearchToggleWindow:LeftButton", "CLICK SearchMasterToggleWindow:LeftButton"
local OLD_KEY = "CLICK ItemSearchKey:LeftButton"
local OLD_WH, NEW_WH = "CLICK ItemSearchWowheadKey:LeftButton", "CLICK SearchMasterWowheadKey:LeftButton"

local function keysOf(m, command)
    local out = {}
    for i = 1, select("#", m.GetBindingKey(command)) do out[i] = (select(i, m.GetBindingKey(command))) end
    return table.concat(out, ",")
end

test("item search key: every key an old ItemSearch command holds moves to its Search Master command at login, saved once", function()
    local _, m = enabled({ setup = function(mm)
        mm.bindKey("F5", OLD_TOGGLE); mm.bindKey("SHIFT-F5", OLD_TOGGLE)
        mm.bindKey("F6", OLD_KEY);    mm.bindKey("SHIFT-F6", OLD_KEY)
        mm.bindKey("F7", OLD_WH);     mm.bindKey("SHIFT-F7", OLD_WH)
    end })
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    -- red under: no move (the old CLICK commands click nothing since the rename)
    assertEqual(keysOf(m, NEW_TOGGLE), "F5,SHIFT-F5")
    assertEqual(keysOf(m, COMMAND), "F6,SHIFT-F6")
    assertEqual(keysOf(m, NEW_WH), "F7,SHIFT-F7")
    assertEqual(keysOf(m, OLD_TOGGLE) .. keysOf(m, OLD_KEY) .. keysOf(m, OLD_WH), "", "the old commands hold nothing")
    -- one save for the whole move, to the set in force; the defaults then find keys and save nothing
    assertEqual(#m.__savedBindingSets, 1)
    assertEqual(m.__savedBindingSets[1], m.GetCurrentBindingSet())
end)

test("item search key: with no old ItemSearch binding the move writes and saves nothing", function()
    local NS, m = enabled()
    -- red under: a SetBinding or SaveBindings with nothing to move
    assertEqual(NS.ItemSearchKey.MoveOldBindings(), "none")
    assertEqual(#m.__bindingWrites, 0)
    assertEqual(#m.__savedBindingSets, 0)
end)

test("item search key: the move runs before the defaults, so a moved key is kept and Ctrl-Alt-S is not read as busy", function()
    local NS, m = enabled({ setup = function(mm)
        mm.bindKey(KEY, OLD_KEY)          -- the old default, still on the old command
        mm.bindKey("F9", OLD_WH)          -- a key the player picked for the old Wowhead command
    end })
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    -- red under: the defaults first (ALT-CTRL-S "taken" by the old command, the new key left keyless)
    assertEqual(m.GetBindingAction(KEY), COMMAND)
    assertEqual(keysOf(m, COMMAND), KEY)
    -- red under: the defaults first (Ctrl-Alt-W added beside the player's moved F9)
    assertEqual(keysOf(m, NEW_WH), "F9")
    assertTrue(NS.db.char.keyDefaulted == true and NS.db.char.wowheadKeyDefaulted == true)
end)

test("item search key: in combat the move waits for the combat's end", function()
    local _, m = enabled({ setup = function(mm) mm.bindKey("F6", OLD_KEY) end })
    m.inCombat = true
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    -- red under: a SetBinding in combat (#nocombat)
    assertEqual(#m.__bindingRefusals, 0, "no binding call in combat")
    assertEqual(keysOf(m, OLD_KEY), "F6")
    m.inCombat = false
    m.fireEvent("PLAYER_REGEN_ENABLED")
    assertEqual(keysOf(m, COMMAND), "F6")
end)

test("item search key: the bound key's text reads Ctrl, Alt, Shift order, and the window's footer carries no key hint (W2)", function()
    local NS, m = enabled({ world = true })
    -- owner ruling R11: ALT-CTRL-S, stored in the client's order, reads Ctrl-Alt-S
    assertEqual(NS.Compat.BindingKeyText(NS.Constants.ITEM_SEARCH.BINDING), "Ctrl-Alt-S")
    -- the client's own key name stands after the modifiers; every modifier in Ctrl, Alt, Shift order
    assertEqual(NS.Compat.ChordText("SHIFT-ALT-CTRL-NUMPAD1", function(k) return k == "NUMPAD1" and "Num Pad 1" or k end),
        "Ctrl-Alt-Shift-Num Pad 1")
    assertEqual(NS.Compat.ChordText("F8"), "F8")
    assertNil(NS.Compat.ChordText(""))
    NS.ItemSearchWindow.Open()
    -- red under: the "ALT-CTRL-S: open in Search Master" hint the owner asked to remove (feedback spec §5.1)
    assertEqual(NS.ItemSearchWindow.Frame().foot.right:GetText(), "", "bound: still no hint in the footer")
    m.SetBinding(KEY, nil)
    NS.ItemSearchWindow.Refresh()
    assertEqual(NS.ItemSearchWindow.Frame().foot.right:GetText(), "", "unbound: no hint")
end)

-- ── the canonical chord (Item Search feedback spec §1) ──────────────────────────────────────

-- The client writes a chord's modifiers ALT, CTRL, SHIFT, META (the kit's chord builder, BindingUtil's
-- order): a constant in any other order is a key no press ever matches.
local MOD_RANK = { ALT = 1, CTRL = 2, SHIFT = 3, META = 4 }
local function canonical(chord)
    local last = 0
    local parts = {}
    for part in chord:gmatch("[^-]+") do parts[#parts + 1] = part end
    for i = 1, #parts - 1 do
        local rank = MOD_RANK[parts[i]]
        if not rank or rank <= last then return false end
        last = rank
    end
    return #parts >= 1
end

test("item search key: every key constant the addon binds is in the client's canonical modifier order", function()
    local NS = T.newAddon()
    local IS = NS.Constants.ITEM_SEARCH
    -- red under: the first default, "CTRL-ALT-D", which never fired (the owner's report)
    assertFalse(canonical("CTRL-ALT-D"), "the check is falsifiable")
    assertTrue(canonical("ALT-CTRL-SHIFT-F1") and canonical("F8"))
    assertEqual(IS.DEFAULT_KEY, "ALT-CTRL-S")
    local seen = 0
    local function walk(t, depth)
        for k, v in pairs(t) do
            if type(v) == "string" and type(k) == "string" and k:find("_KEY$") then
                seen = seen + 1
                assertTrue(canonical(v), k .. " = " .. v)
            elseif type(v) == "table" and depth < 3 then
                walk(v, depth + 1)
            end
        end
    end
    walk(NS.Constants, 0)
    assertTrue(seen >= 1, "the walk found the default key")
end)
