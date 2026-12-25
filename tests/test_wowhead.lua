-- tests/test_wowhead.lua — the Wowhead link (modules/Wowhead.lua, the owner's request of 2026-12-19):
-- the address for an item, a creature or a quest; the one small window it shows in (Search Master's own,
-- FU-IS-WHBOX: fixed size, a line, a one-line box, a centered Close button), reused, its box focused and
-- selected; the Wowhead key
-- (Ctrl-Alt-W) over an item, a creature, a quest or a window row, and over nothing; its one-time
-- default, set only on a free key and once per character; the subject header's Wowhead button; and
-- `/sm wowhead [item|npc|quest] <id>`. Every ForeverDB value is the kit fake's invented data
-- (tests/_kit/mock_foreverdb.lua); the tooltips are tests/mock_tooltip_data.lua's stand-ins.

local T = _G.IS_TEST
local test, assertEqual, assertTrue, assertFalse, assertNil =
    T.test, T.assertEqual, T.assertTrue, T.assertFalse, T.assertNil

local FDB = dofile("tests/_kit/mock_foreverdb.lua")
local TDP = dofile("tests/mock_tooltip_data.lua")
local IDS = FDB.IDS

local COMMAND = "CLICK SearchMasterWowheadKey:LeftButton"
local KEY = "ALT-CTRL-W"
local BASE = "https://www.wowhead.com/forever/"
local QUEST_TYPE = 23   -- this suite's Enum.TooltipDataType.Quest (the addon reads it by name)

-- The addon enabled with the ForeverDB fake and the tooltip stand-ins; ForeverDB loaded and the
-- creature indexes built unless `opts.world` is false.
local function enabled(opts)
    opts = opts or {}
    local tdp
    local NS, _, m = T.enableAddon{ mock = function(mm)
        FDB.install(mm, { preset = "present" })
        tdp = TDP.install(mm)
        mm.GetCoinTextureString = function(copper) return ("%dc"):format(copper) end
        -- the link window hangs off UIParent: record its text and points (tests/wow_mock_search.lua)
        mm.__decorateUIParent = true
        -- an edit box records whether it was made multi-line (the stub's catch-all would answer the
        -- frame, truthy, for IsMultiLine)
        local make = mm.CreateFrame
        mm.CreateFrame = function(frameType, ...)
            local f = make(frameType, ...)
            if frameType == "EditBox" then
                f.__multiLine = false
                f.SetMultiLine = function(self, on) self.__multiLine = on and true or false; return self end
                f.IsMultiLine = function(self) return self.__multiLine end
            end
            return f
        end
        if opts.setup then opts.setup(mm) end
    end }
    NS.db.char = NS.db.char or {}
    if opts.world ~= false then
        m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
        NS.ForeverDB.Available()   -- ForeverDB loaded (the scheduler loads it; a lookup loads in the harness)
        NS.NPCSearch.Prepare()
    end
    return NS, m, tdp
end

local function press(m) m.SearchMasterWowheadKey:__fire("OnClick", "LeftButton", true) end

local function creatureGUID(id) return ("Creature-0-1234-0-12-%d-0000ABCDEF"):format(id) end

-- A quest on GameTooltip, as the client's tooltip data names it.
local function showQuestTip(m, tdp, questID)
    m.Enum.TooltipDataType.Quest = QUEST_TYPE
    local tip = tdp.tooltip("GameTooltip")
    tdp.show(tip, IDS.pebble)
    tdp.hide(tip)
    tip:Show()
    tip.GetItem = function() return nil end
    tip.GetTooltipData = function() return { type = QUEST_TYPE, id = questID } end
    return tip
end

-- ── the address ─────────────────────────────────────────────────────────────────────────────

test("wowhead: the address for an item, a creature and a quest, on WoW Forever's Wowhead", function()
    local NS = T.newAddon()
    local WH = NS.Wowhead
    -- red under: no module, or an address off Wowhead's Forever pages
    assertEqual(NS.Constants.ITEM_SEARCH.WOWHEAD.BASE, BASE)
    assertEqual(WH.URL("item", IDS.blade), BASE .. "item=" .. IDS.blade)
    assertEqual(WH.URL("npc", IDS.gnoll), BASE .. "npc=" .. IDS.gnoll)
    assertEqual(WH.URL("quest", IDS.errand), BASE .. "quest=" .. IDS.errand)
    assertNil(WH.URL("spell", 5), "a kind it does not know")
    assertNil(WH.URL("item", 0), "no id")
    assertNil(WH.URL("item", -3))
    assertNil(WH.URL("item", 1.5), "not a whole number")
    assertNil(WH.URL("npc", "abc"))
    -- red under: an id past a 32-bit integer, which "%d" garbles on Lua 5.1 (the review's WH-R)
    assertEqual(WH.URL("item", 2 ^ 31 - 1), BASE .. "item=2147483647", "the largest id")
    assertNil(WH.URL("item", 2 ^ 31), "past the cap")
    assertNil(WH.URL("quest", "99999999999999999999"))
    assertNil(WH.URL("npc", 1e20))
end)

-- ── the window ──────────────────────────────────────────────────────────────────────────────

test("wowhead: the window shows the address selected and focused, with its line and a Close button", function()
    local NS, m = enabled()
    local WH = NS.Wowhead
    local f = WH.Frame()
    local calls = {}
    rawset(f.edit, "SetFocus", function() calls[#calls + 1] = "focus" end)
    rawset(f.edit, "HighlightText", function() calls[#calls + 1] = "highlight" end)
    -- red under: no window, or the box left unfocused or unselected
    assertTrue(WH.Show("item", IDS.blade))
    assertTrue(WH.IsShown())
    assertEqual(WH.Text(), BASE .. "item=" .. IDS.blade)
    assertEqual(table.concat(calls, ","), "focus,highlight", "focused, then the whole address selected")
    assertEqual(f.title:GetText(), "Wowhead Link", "the bare title (window titles)")
    assertEqual(f.hint:GetText(), "Press Ctrl+C to copy, then paste the link into your browser.")
    -- Escape: the frame is a UISpecialFrames entry by its name, and the box's Escape closes it
    local listed = false
    for _, name in ipairs(m.UISpecialFrames) do if name == WH.FRAME_NAME then listed = true end end
    assertTrue(listed, "Escape closes it")
    f.closeBottom:__fire("OnClick", "LeftButton")
    assertFalse(WH.IsShown(), "the Close button closes it")
    WH.Show("npc", IDS.gnoll)
    f.edit:GetScript("OnEscapePressed")(f.edit)
    assertFalse(WH.IsShown(), "Escape in the box closes it")
end)

-- A region's or frame's first recorded point, as { point, relativeTo, relativePoint, x, y }.
local function firstPoint(r) return (rawget(r, "__points") or {})[1] or {} end

test("wowhead: a small fixed window: no grip, no scroll, a one-line box and a centered Close (FU-IS-WHBOX)", function()
    local NS, m = enabled()
    local WH = NS.Wowhead
    assertTrue(WH.Show("quest", IDS.errand))
    local f = WH.Frame()
    -- red under: LibKa0s's CopyWindow (the owner's 2026-12-22 screenshot): resizable from a corner
    -- grip, a scroll frame with its bar, a multi-line box, 460 wide
    assertEqual(WH.WIDTH, 400, "a bit narrower than the copy window's 460")
    assertEqual(f:GetWidth(), WH.WIDTH)
    assertEqual(f:GetHeight(), WH.HEIGHT)
    assertNil(rawget(f, "resizeGrip"), "no resize grip")
    assertFalse(f:IsResizable() == true, "it cannot be resized")
    assertNil(rawget(f, "scroll"), "no scroll frame")
    assertNil(m[WH.FRAME_NAME .. "Scroll"], "no named scroll frame")
    -- the box: a single-line edit box on the window itself, the skin's input look, centered, the
    -- address padded evenly inside
    local box = f.edit
    assertTrue(box:GetParent() == f, "the box sits on the window, not in a scroll frame")
    assertFalse(box:IsMultiLine(), "one line")
    assertEqual(box:GetText(), BASE .. "quest=" .. IDS.errand)
    assertEqual(box:GetWidth(), WH.BOX_W)
    local bp = firstPoint(box)
    assertEqual(bp[1], "TOP"); assertTrue(bp[2] == f); assertEqual(bp[3], "TOP"); assertEqual(bp[4], 0)
    local ins = rawget(box, "__textInsets")
    assertTrue(ins ~= nil and ins[1] == ins[2] and ins[1] > 0, "even padding left and right")
    -- the line: centered over the box
    local hp = firstPoint(f.hint)
    assertEqual(hp[1], "TOP"); assertTrue(hp[2] == f); assertEqual(hp[4], 0)
    assertEqual(f.hint:GetJustifyH(), "CENTER")
    -- Close: on the window's horizontal center, its label on the button's own center (a TextButton
    -- with no mark nudges its label 7 px right otherwise)
    local cp = firstPoint(f.closeBottom)
    assertEqual(cp[1], "BOTTOM"); assertTrue(cp[2] == f); assertEqual(cp[3], "BOTTOM"); assertEqual(cp[4], 0)
    local lp = firstPoint(f.closeBottom.label)
    assertEqual(lp[1], "CENTER"); assertEqual(lp[4], 0, "the label centered on the button")
    -- the parts stack top to bottom inside the window: line, box, Close
    assertTrue(-hp[5] < -bp[5], "the line above the box")
    assertTrue(-bp[5] + WH.BOX_H < WH.HEIGHT - cp[5] - NS.Constants.WINDOW.CONTROL_H, "the box above Close")
end)

test("wowhead: one window, reused: a second link replaces the address in the same frame", function()
    local NS = enabled()
    local WH = NS.Wowhead
    WH.Show("item", IDS.blade)
    local first = WH.Frame()
    -- red under: a new frame per open (frames are never freed) or the old address kept
    assertTrue(WH.Show("quest", IDS.errand))
    assertTrue(WH.Frame() == first, "the same frame")
    assertEqual(WH.Text(), BASE .. "quest=" .. IDS.errand)
    assertFalse(WH.Show("spell", 7), "no address, nothing shown")
    assertEqual(WH.Text(), BASE .. "quest=" .. IDS.errand, "a refused show leaves the address")
end)

test("wowhead: a typed key never changes the address in the box", function()
    local NS = enabled()
    local WH = NS.Wowhead
    WH.Show("item", IDS.blade)
    local edit = WH.Frame().edit
    edit:SetText("something else")
    edit:GetScript("OnTextChanged")(edit, true)
    -- red under: a box the player can type the address away in
    assertEqual(WH.Text(), BASE .. "item=" .. IDS.blade)
end)

test("wowhead: the window opens in combat: the link window is not protected", function()
    local NS, m = enabled()
    m.inCombat = true
    -- red under: a combat gate the copy window does not need (a plain frame, no secure child)
    assertTrue(NS.Wowhead.Show("npc", IDS.gnoll))
    assertTrue(NS.Wowhead.IsShown())
    m.inCombat = false
end)

test("wowhead: stood down, the window closes and the key refuses", function()
    local NS, m = enabled()
    NS.Wowhead.Show("item", IDS.blade)
    NS.SetByPath("enabled", false)
    -- red under: a link window left on screen while the addon is off (slash-commands-§7)
    assertFalse(NS.Wowhead.IsShown())
    m.prints = {}
    press(m)
    assertFalse(NS.Wowhead.IsShown())
    assertEqual(#m.prints, 1)
    assertTrue(m.prints[1]:find("disabled", 1, true) ~= nil, m.prints[1])
end)

-- ── the key ─────────────────────────────────────────────────────────────────────────────────

test("wowhead key: over an item tooltip it shows the item's address", function()
    local NS, m, tdp = enabled()
    tdp.show(tdp.tooltip("GameTooltip"), IDS.blade)
    -- red under: the binding's button wired to nothing
    press(m)
    assertTrue(NS.Wowhead.IsShown())
    assertEqual(NS.Wowhead.Text(), BASE .. "item=" .. IDS.blade)
    assertFalse(NS.ItemSearchWindow.IsShown(), "the Search Master window is not opened")
end)

test("wowhead key: over a creature's unit tooltip it shows the creature's address", function()
    local NS, m, tdp = enabled()
    local tip = tdp.tooltip("GameTooltip")
    tip.__unitToken = "mouseover"
    m.UnitGUID = function(unit) return unit == "mouseover" and creatureGUID(IDS.stalker) or nil end
    tdp.showUnit(tip, creatureGUID(IDS.stalker))
    assertEqual(NS.Wowhead.Press(), "npc")
    assertEqual(NS.Wowhead.Text(), BASE .. "npc=" .. IDS.stalker)
end)

test("wowhead key: over a quest tooltip it shows the quest's address", function()
    local NS, m, tdp = enabled()
    showQuestTip(m, tdp, IDS.errand)
    -- red under: a quest tooltip read as no hover
    assertEqual(NS.Wowhead.Press(), "quest")
    assertEqual(NS.Wowhead.Text(), BASE .. "quest=" .. IDS.errand)
end)

test("wowhead key: over a 1.12-style quest log title it shows that quest's address", function()
    local NS, m = enabled()
    local title = m.CreateFrame("Button", "QuestLogTitle3", m.UIParent)
    title.GetID = function() return 7 end
    title.GetName = function() return "QuestLogTitle3" end
    m.GetQuestLogTitle = function(i)
        if i == 7 then return "Fixture Errand", 10, nil, nil, nil, nil, nil, IDS.errand end
    end
    m.GetMouseFoci = function() return { title } end
    -- red under: a quest-log hover read as no hover
    assertEqual(NS.Wowhead.Press(), "quest")
    assertEqual(NS.Wowhead.Text(), BASE .. "quest=" .. IDS.errand)
end)

test("wowhead key: over a quest log entry that carries its quest id it shows that quest's address", function()
    local NS, m = enabled()
    local entry = m.CreateFrame("Button", nil, m.UIParent)
    entry.questID = IDS.hunt
    local label = m.CreateFrame("Frame", nil, entry)
    m.GetMouseFoci = function() return { label } end
    -- red under: a quest log hover read as no hover (the entry, or its parent, names the quest)
    assertEqual(NS.Wowhead.Press(), "quest")
    assertEqual(NS.Wowhead.Text(), BASE .. "quest=" .. IDS.hunt)
end)

test("wowhead key: over the window's rows it shows the row's item, creature or quest", function()
    local NS, m = enabled()
    local W, NP, WH = NS.ItemSearchWindow, NS.NPCSearchPane, NS.Wowhead
    local focus
    m.GetMouseFoci = function() return { focus } end
    W.ShowCreature(IDS.gnoll)
    NP.SelectTab("npcQuests")
    for _, row in ipairs(NP.TableRows()) do
        if row._row and row._row.questID == IDS.errand then focus = row end
    end
    assertTrue(focus ~= nil, "the creature's Quests tab lists the errand")
    -- red under: a window row read as no hover (its tooltip names no item or unit)
    assertEqual(WH.Press(), "quest")
    assertEqual(WH.Text(), BASE .. "quest=" .. IDS.errand)
    -- the row's pin is a child of the row: the walk climbs to the row
    focus = focus.pin
    assertEqual(WH.Press(), "quest")
    NP.SelectTab("npcDrops")
    focus = nil
    for _, row in ipairs(NP.TableRows()) do
        if row._row and row._row.itemID == IDS.blade then focus = row end
    end
    assertEqual(WH.Press(), "item")
    assertEqual(WH.Text(), BASE .. "item=" .. IDS.blade)
    -- a left pane's creature group row
    local fake = m.CreateFrame("Button", nil, W.Frame())
    fake.tipRow, fake.group, fake.subjectID = true, "creatures", IDS.kobold
    focus = fake
    assertEqual(WH.Press(), "npc")
    assertEqual(WH.Text(), BASE .. "npc=" .. IDS.kobold)
    -- a marked row that is not the window's is not read
    local stranger = m.CreateFrame("Button", nil, m.UIParent)
    stranger.tipRow, stranger._item = true, IDS.leather
    focus = stranger
    WH.Hide()
    assertEqual(WH.Press(), "none")
    assertFalse(WH.IsShown())
end)

test("wowhead key: over a forbidden frame, or one whose name or id cannot be read, it does nothing and raises nothing", function()
    local NS, m = enabled()
    local WH = NS.Wowhead
    local function boom() error("attempt to access forbidden object") end
    -- a forbidden frame: every method but IsForbidden raises, as the client's do
    local forbidden = m.CreateFrame("Button", "QuestLogTitle4", m.UIParent)
    rawset(forbidden, "IsForbidden", function() return true end)
    for _, k in ipairs({ "GetName", "GetID", "GetParent" }) do rawset(forbidden, k, boom) end
    m.GetQuestLogTitle = function() return "Fixture Errand", 10, nil, nil, nil, nil, nil, IDS.errand end
    local focus = forbidden
    m.GetMouseFoci = function() return { focus } end
    m.prints = {}
    -- red under: Ctrl-Alt-W over a forbidden frame raising "attempt to access forbidden object"
    local ok, act = pcall(WH.Press)
    assertTrue(ok, tostring(act))
    assertEqual(act, "none")
    assertFalse(WH.IsShown())
    -- a frame (not forbidden) whose GetName and GetID raise
    local odd = m.CreateFrame("Button", nil, m.UIParent)
    rawset(odd, "GetName", boom)
    rawset(odd, "GetID", boom)
    focus = odd
    ok, act = pcall(WH.Press)
    assertTrue(ok, tostring(act))
    assertEqual(act, "none")
    -- a forbidden frame marked as a row of the window is not read either
    local W = NS.ItemSearchWindow
    W.Open()
    local row = m.CreateFrame("Button", nil, W.Frame())
    row.tipRow, row._item = true, IDS.blade
    rawset(row, "IsForbidden", function() return true end)
    focus = row
    ok, act = pcall(WH.Press)
    assertTrue(ok, tostring(act))
    assertEqual(act, "none")
    assertEqual(#m.prints, 0)
end)

test("wowhead key: over a row of an item's Quests tab it shows that quest's address, and the row stays unclickable", function()
    local NS, m = enabled()
    local W, WH = NS.ItemSearchWindow, NS.Wowhead
    W.ShowItem(IDS.blade)
    W.Frame().tabs.quests:__fire("OnClick", "LeftButton")
    assertEqual(W.ShownTab(), "quests")
    local focus = W.TableRows()[1]
    assertTrue(focus ~= nil, "the blade's Quests tab has the errand")
    m.GetMouseFoci = function() return { focus } end
    -- red under: an item's quest row that carries no quest id, so the key finds nothing
    assertEqual(WH.Press(), "quest")
    assertEqual(WH.Text(), BASE .. "quest=" .. IDS.errand)
    -- the item window opens no quest from a row: no click hint, and a click leaves the item shown
    local tip = table.concat(NS.Chrome.TooltipOf(focus), "\n")
    assertTrue(tip:find("Click: show this quest", 1, true) == nil, tip)
    focus:__fire("OnClick", "LeftButton")
    assertEqual(W.Subject().kind, "item", "a click on the row opens no quest")
    assertEqual(W.Subject().id, IDS.blade)
    assertTrue(rawget(focus, "_openQuest") == nil, "no quest opener on the item window's rows")
end)

test("wowhead key: over nothing it does nothing and says nothing", function()
    local NS, m = enabled()
    m.prints = {}
    -- red under: the Search Master key's toggle copied over, or a chat line on every stray press
    assertEqual(NS.Wowhead.Press(), "none")
    assertFalse(NS.Wowhead.IsShown())
    assertFalse(NS.ItemSearchWindow.IsShown())
    assertEqual(#m.prints, 0)
end)

test("wowhead key: a press writes a [TIMING] line while debug logging is on", function()
    local NS, _, tdp = enabled()
    local lines = {}
    local real = NS.Debug
    NS.Debug = function(tag, fmt, ...) lines[#lines + 1] = tostring(tag) .. " " .. fmt:format(...) end
    NS.State.debug = true
    tdp.show(tdp.tooltip("GameTooltip"), IDS.blade)
    NS.Wowhead.Press()
    NS.State.debug = false
    NS.Debug = real
    local found
    for _, l in ipairs(lines) do if l:find("wowhead key: ", 1, true) then found = l end end
    assertTrue(found ~= nil, table.concat(lines, "\n"))
    assertTrue(found:find("item=" .. IDS.blade, 1, true) ~= nil, found)
end)

-- ── the default key ─────────────────────────────────────────────────────────────────────────

test("wowhead key: Ctrl-Alt-W (ALT-CTRL-W) is bound at the first PLAYER_ENTERING_WORLD on a free key", function()
    local NS, m = enabled({ world = false })
    assertNil(m.GetBindingKey(COMMAND))
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    -- red under: no default for the second key
    assertEqual(m.GetBindingKey(COMMAND), KEY)
    assertEqual(m.GetBindingAction(KEY), COMMAND)
    assertTrue(NS.db.char.wowheadKeyDefaulted == true, "tried here")
    assertEqual(m.GetBindingKey("CLICK SearchMasterKey:LeftButton"), "ALT-CTRL-S", "the Search Master key's own default stands")
end)

test("wowhead key: a bound ALT-CTRL-W that is not ours is left alone, for good", function()
    local NS, m = enabled({ world = false, setup = function(mm) mm.bindKey(KEY, "TOGGLEWORLDMAP") end })
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    -- red under: a default that steals a bound key
    assertEqual(m.GetBindingAction(KEY), "TOGGLEWORLDMAP")
    assertNil(m.GetBindingKey(COMMAND))
    assertEqual(NS.ItemSearchKey.TryWowheadKey(), "done")
end)

test("wowhead key: once per character: a key the player clears is not put back; a key of their own stays", function()
    local NS, m = enabled({ world = false })
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    assertEqual(m.GetBindingKey(COMMAND), KEY)
    m.SetBinding(KEY, nil)
    m.fireEvent("PLAYER_ENTERING_WORLD", false, false)
    -- red under: a default set again on every login
    assertNil(m.GetBindingKey(COMMAND))
    assertEqual(NS.ItemSearchKey.TryWowheadKey(), "done")
    local _, m2 = enabled({ world = false, setup = function(mm) mm.bindKey("F7", COMMAND) end })
    m2.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    assertEqual(m2.GetBindingKey(COMMAND), "F7")
    assertEqual(m2.GetBindingAction(KEY), "", "Ctrl-Alt-W left free")
end)

test("wowhead key: in combat the default waits for the combat's end", function()
    local _, m = enabled({ world = false })
    m.inCombat = true
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    assertNil(m.GetBindingKey(COMMAND))
    m.inCombat = false
    m.fireEvent("PLAYER_REGEN_ENABLED")
    -- red under: a default given up for good when the login lands in combat
    assertEqual(m.GetBindingKey(COMMAND), KEY)
end)

-- ── the header button ───────────────────────────────────────────────────────────────────────

test("wowhead button: the subject header carries it for an item, a creature and a quest", function()
    local NS = enabled()
    local W, WH = NS.ItemSearchWindow, NS.Wowhead
    W.Open()
    local f = W.Frame()
    local b = f.wowheadButton
    assertTrue(b ~= nil, "built with the window")
    -- red under: a button with nothing to link
    assertFalse(b:IsShown(), "an empty window: no button")
    W.ShowItem(IDS.blade)
    assertTrue(b:IsShown(), "an item")
    b:__fire("OnClick", "LeftButton")
    assertEqual(WH.Text(), BASE .. "item=" .. IDS.blade)
    W.ShowCreature(IDS.gnoll)
    assertTrue(b:IsShown(), "a creature")
    b:__fire("OnClick", "LeftButton")
    assertEqual(WH.Text(), BASE .. "npc=" .. IDS.gnoll)
    W.ShowQuest(IDS.errand)
    assertTrue(b:IsShown(), "a quest")
    b:__fire("OnClick", "LeftButton")
    assertEqual(WH.Text(), BASE .. "quest=" .. IDS.errand)
    assertTrue(#NS.Chrome.TooltipOf(b) > 0, "a tooltip")
end)

test("wowhead button: beside Nearest spawn on a creature, in the header's corner otherwise", function()
    local NS = enabled()
    local W = NS.ItemSearchWindow
    W.ShowCreature(IDS.gnoll)
    local f = W.Frame()
    local p, b = f.subjectPane, f.wowheadButton
    local point, rel, relPoint = b:GetPoint(1)
    if p.nearest:IsShown() then
        -- red under: the button drawn over Nearest spawn
        assertEqual(point, "TOPRIGHT"); assertTrue(rel == p.nearest); assertEqual(relPoint, "TOPLEFT")
    else
        assertTrue(rel == p, "Nearest spawn hidden: the corner")
    end
    W.ShowItem(IDS.blade)
    point, rel, relPoint = b:GetPoint(1)
    assertEqual(point, "TOPRIGHT"); assertTrue(rel == p); assertEqual(relPoint, "TOPRIGHT")
    -- the item header's link hint stands left of the button
    local hintPoint = rawget(f.linkHint, "__points")[1]   -- a region's recorded points
    local hintRel = hintPoint and hintPoint[2]
    assertTrue(hintRel == b, "the link hint beside the button")
    -- the item's name stops short of the hint: a long name truncates there, not under it
    local right
    for _, pt in ipairs(rawget(f.name, "__points")) do if pt[1] == "RIGHT" then right = pt end end
    -- red under: a name with only its TOPLEFT anchor, running under the hint and the button
    assertTrue(right ~= nil, "a RIGHT limit on the name")
    assertTrue(right[2] == f.linkHint, "limited by the hint")
    assertEqual(right[3], "LEFT")
    assertTrue(right[4] < 0, "a gap before the hint")
    assertEqual(rawget(f.name, "__points")[1][1], "TOPLEFT", "still placed by its TOPLEFT")
    assertTrue(rawget(f.name, "__wrap") == false, "one line, truncated, as before")
end)

test("wowhead button: the name's hover and Shift-click area is the rendered name, capped at the name's width (IS13-R2)", function()
    local NS, m = enabled()
    m.textCharWidth = 7
    local W = NS.ItemSearchWindow
    W.Open()
    local f = W.Frame()
    rawset(f.name, "__boundWidth", 200)
    f.name:SetWidth(200)   -- the width the name's TOPLEFT and RIGHT points give it
    W.ShowItem(IDS.blade)
    local b, text = f.nameButton, f.name:GetText()
    -- red under: SetAllPoints(f.name), the button over the empty space after a short name
    assertEqual(b:GetWidth(), #text * 7, "a short name: the button is the text's width")
    local point, rel, relPoint = b:GetPoint(1)
    assertEqual(point, "TOPLEFT"); assertTrue(rel == f.name); assertEqual(relPoint, "TOPLEFT")
    f.name:SetText(("Invented Very Long Item Name "):rep(3))
    assertEqual(b:GetWidth(), 200, "a long name: capped at the name's width, where it truncates")
    f.name:SetText("Tiny")
    assertEqual(b:GetWidth(), 28, "set again: sized again")
end)

test("wowhead button: the fold hides it with the body and brings it back", function()
    local NS = enabled()
    local W = NS.ItemSearchWindow
    W.ShowItem(IDS.blade)
    local b = W.Frame().wowheadButton
    assertTrue(b:IsShown())
    W.ToggleFold()
    -- red under: a button left floating under a folded title bar
    assertFalse(b:IsShown(), "folded")
    W.ToggleFold()
    assertTrue(b:IsShown(), "expanded")
end)

-- ── the slash verb ──────────────────────────────────────────────────────────────────────────

test("wowhead slash: a kind and an id, or a bare id for an item", function()
    local NS = enabled()
    local WH = NS.Wowhead
    -- red under: no `wowhead` verb
    NS.Slash:OnSlash("wowhead npc " .. IDS.gnoll)
    assertEqual(WH.Text(), BASE .. "npc=" .. IDS.gnoll)
    NS.Slash:OnSlash("wowhead quest " .. IDS.errand)
    assertEqual(WH.Text(), BASE .. "quest=" .. IDS.errand)
    NS.Slash:OnSlash("wowhead item " .. IDS.leather)
    assertEqual(WH.Text(), BASE .. "item=" .. IDS.leather)
    NS.Slash:OnSlash("wowhead  NPC  " .. IDS.kobold .. " ")
    assertEqual(WH.Text(), BASE .. "npc=" .. IDS.kobold, "case and spaces forgiven")
    NS.Slash:OnSlash("wowhead " .. IDS.blade)
    assertEqual(WH.Text(), BASE .. "item=" .. IDS.blade, "a bare number is an item")
end)

test("wowhead slash: with no argument it links what the window shows; with nothing shown it prints the usage", function()
    local NS, m = enabled()
    local WH, W = NS.Wowhead, NS.ItemSearchWindow
    m.prints = {}
    NS.Slash:OnSlash("wowhead")
    assertFalse(WH.IsShown(), "nothing shown: no window")
    assertEqual(#m.prints, 1)
    assertTrue(m.prints[1]:find("/sm wowhead [item|npc|quest] <id>", 1, true) ~= nil, m.prints[1])
    W.ShowCreature(IDS.stalker)
    NS.Slash:OnSlash("wowhead")
    -- red under: a bare verb that ignores the subject on screen
    assertEqual(WH.Text(), BASE .. "npc=" .. IDS.stalker)
    W.Close()
    WH.Hide()
    m.prints = {}
    NS.Slash:OnSlash("wowhead")
    assertFalse(WH.IsShown(), "the window closed: nothing is shown")
    assertEqual(#m.prints, 1)
end)

test("wowhead slash: bad input prints the usage and opens nothing", function()
    local NS, m = enabled()
    local WH = NS.Wowhead
    for _, rest in ipairs({ "spell 5", "npc", "npc abc", "0", "-4", "1.5", "item 12 13", "foo",
        "99999999999999999999", "item 2147483648", "quest 1e20" }) do
        m.prints = {}
        NS.Slash:OnSlash("wowhead " .. rest)
        -- red under: a link for nonsense, or a silent refusal
        assertFalse(WH.IsShown(), rest)
        assertEqual(#m.prints, 1, rest)
        assertTrue(m.prints[1]:find("/sm wowhead", 1, true) ~= nil, rest .. ": " .. m.prints[1])
    end
end)

test("wowhead slash: /sm help lists the verb", function()
    local NS = enabled()
    local found
    for _, e in ipairs(NS.COMMANDS) do if e[1] == "wowhead" then found = e end end
    assertTrue(found ~= nil, "in NS.COMMANDS")
    assertTrue(found[2]:find("/sm wowhead [item|npc|quest] <id>", 1, true) ~= nil, found[2])
end)

-- ── test mode (docs/test-sim/2026-12-26 TS-5) ───────────────────────────────────────────────

test("wowhead: [TS-5] in test mode a canned creature or quest offers no Wowhead link; a canned item keeps its own", function()
    local NS, m = enabled()
    local W, WH, TM = NS.ItemSearchWindow, NS.Wowhead, NS.TestMode
    assertTrue(NS.ToggleTestMode(), "test mode on")
    m.prints = {}
    -- red under: WH.Show("npc", 990001) opening the window on an address that names an invented creature
    assertFalse(WH.Show("npc", TM.FIRST_NPC), "no link for a canned creature")
    assertFalse(WH.IsShown())
    assertEqual(#m.prints, 1)
    assertTrue(m.prints[1]:find("Sample Gnoll Scout is test data and has no Wowhead page", 1, true) ~= nil, m.prints[1])
    assertFalse(WH.Show("quest", 990210), "no link for a canned quest")
    assertTrue(m.prints[2]:find("Gnoll Scouting Report is test data", 1, true) ~= nil, tostring(m.prints[2]))
    -- the header button hides on a canned creature and a canned quest, and shows on a canned item
    W.ShowCreature(TM.FIRST_NPC)
    local b = W.Frame().wowheadButton
    assertFalse(b:IsShown(), "no button on a canned creature")
    W.ShowQuest(990210)
    assertFalse(b:IsShown(), "no button on a canned quest")
    -- the slash with no argument and the key say the same one line and open nothing
    W.ShowCreature(TM.FIRST_NPC)
    m.prints = {}
    assertFalse(WH.Slash(""))
    local hovered = WH.Hovered
    WH.Hovered = function() return "npc", TM.FIRST_NPC end
    assertEqual(WH.Press(), "none")
    WH.Hovered = hovered
    assertEqual(#m.prints, 2, "one line each")
    assertFalse(WH.IsShown())
    W.ShowItem(TM.FIRST)
    assertTrue(b:IsShown(), "a canned item keeps its button")
    assertTrue(WH.Show("item", TM.FIRST))
    assertEqual(WH.Text(), BASE .. "item=" .. TM.FIRST)
    -- outside test mode the same ids are ordinary ids again
    NS.ToggleTestMode()
    assertTrue(WH.Show("npc", TM.FIRST_NPC))
end)
