-- tests/test_item_search_panel.lua — the Search Master window's verdict panel (round 4 addendum A1,
-- R4-DW-11; modules/ItemSearchVerdictPanel.lua): shown under Matches for an item shown on the Items search
-- tab, held or not ("You have N" from the bags and the bank through the client's cached count, 0
-- included; R7, IR-IS-W3), hidden on a creature, a quest, another search tab or with nothing shown, the
-- Matches list then back at the footer (FU-IS-PANE, owner note F3); the tooltip's badge from the one
-- builder; the score's breakdown (NS.ItemSearchVerdict.Breakdown's lines, a total, the word's line) drawn
-- as the verdict module gives it; a bag change repainting it, throttled; and the column under the search
-- tabs split 60% Matches, 40% panel (FU-IS-PANE, F2). Every ForeverDB value is the kit fake's invented
-- data (tests/_kit/mock_foreverdb.lua); every count below is invented.

local T = _G.IS_TEST
local test, assertEqual, assertTrue, assertFalse =
    T.test, T.assertEqual, T.assertTrue, T.assertFalse

local FDB = dofile("tests/_kit/mock_foreverdb.lua")
local IDS = FDB.IDS


-- The addon enabled with the ForeverDB fake loaded; `held[id] = { bags, bank, worn }` is what
-- C_Item.GetItemCount answers as the client does: the bags and what you wear, the bank only when
-- asked for. Each worn one is in a slot of `m.inventoryIDs.player` too (GetInventoryItemID's).
local function enabled()
    local held = {}
    local NS, _, m = T.enableAddon{ mock = function(mm)
        FDB.install(mm, { preset = "present" })
        mm.GetCoinTextureString = function(copper) return ("%dc"):format(copper) end
        mm.C_Item.GetItemCount = function(id, bank)
            local h = held[id]
            if not h then return 0 end
            return h[1] + (h[3] or 0) + (bank and h[2] or 0)
        end
    end }
    m.fireEvent("PLAYER_ENTERING_WORLD", true, false)
    NS.ForeverDB.Available()   -- ForeverDB loaded (the scheduler loads it; a lookup loads in the harness)
    return NS, m, held
end

-- The point `name` of `region` last set, as { point, relativeTo, relativePoint, x, y }, or nil.
local function pointOf(region, name)
    local found, i = nil, 1
    while true do
        local p = { region:GetPoint(i) }
        if p[1] == nil then return found end
        if p[1] == name then found = p end
        i = i + 1
    end
end

local function lineTexts(lines)
    local out = {}
    for i, line in ipairs(lines) do out[i] = line.text end
    return out
end

test("verdict panel: shown under Matches while you hold the item in your bags, with the tooltip's badge", function()
    local NS, _, held = enabled()
    local W, P = NS.ItemSearchWindow, NS.ItemSearchVerdictPanel
    held[IDS.blade] = { 2, 0 }
    W.ShowItem(IDS.blade)
    local f = W.Frame()
    -- red under: no panel (the window before A1)
    assertTrue(f.verdict ~= nil and f.verdict:IsShown(), "the panel shows")
    assertEqual(f.verdict.head.title:GetText(), "Verdict")
    assertEqual(f.verdict.head.note:GetText(), "You have 2")
    local b = f.verdict._breakdown
    local badge = NS.ItemSearchTip.Badge(b)
    -- the same pill as the tooltip's (R5-DW-02): IST.Badge's parts, drawn by IST.FillBadge on IST.MakeBadge's
    -- regions, hung by its left edge (nothing measured)
    local st = f.verdict.badge
    assertEqual(st.text:GetText(), badge.text)
    assertEqual(badge.text, badge.word .. " " .. tostring(b.score))
    assertTrue(st.text:IsShown() and st.piece.c:IsShown() and st.piece.tl:IsShown(), "the pill shown")
    local B = NS.Constants.ITEM_SEARCH.BADGE
    local p = st.icon.__points[1]
    assertTrue(p[1] == "LEFT" and p[2] == f.verdict and p[3] == "TOPLEFT" and p[4] == 4 + B.PAD, "hung by its left edge: " .. table.concat({ tostring(p[1]), tostring(p[2] == f.verdict), tostring(p[3]), tostring(p[4]) }, ","))
    local bottom = pointOf(f.matchScroll, "BOTTOMLEFT")
    assertTrue(bottom[2] == f.verdict, "the Matches list ends above the panel")
    assertTrue(#P.Lines(f) >= 2, "the breakdown's lines")
end)

test("verdict panel: shown when the item is only in your bank (the client's cached count, bank closed)", function()
    local NS, _, held = enabled()
    local W = NS.ItemSearchWindow
    held[IDS.blade] = { 0, 3 }
    W.ShowItem(IDS.blade)
    local f = W.Frame()
    -- red under: the bags alone counted
    assertTrue(f.verdict:IsShown(), "held in the bank: shown")
    assertEqual(f.verdict.head.note:GetText(), "You have 3")
end)

test("verdict panel: shown when you hold none, You have 0 (R7, IR-IS-W3); hidden with no item and on a quest", function()
    local NS = enabled()
    local W, P = NS.ItemSearchWindow, NS.ItemSearchVerdictPanel
    W.ShowItem(IDS.blade)
    local f = W.Frame()
    -- red under: the panel gated on holding the item (hidden for one you hold none of)
    assertTrue(f.verdict:IsShown(), "not held: shown all the same")
    assertEqual(f.verdict.head.title:GetText(), "Verdict", "item mode: the plain title")
    assertEqual(f.verdict.head.note:GetText(), "You have 0")
    assertTrue(#P.Lines(f) >= 2, "the breakdown's lines")
    assertTrue(pointOf(f.matchScroll, "BOTTOMLEFT")[2] == f.verdict, "the Matches list ends above the panel")
    -- a quest shown: no item to judge, the panel hides and the Matches list takes the full height
    W.ShowQuest(IDS.errand)
    assertFalse(f.verdict:IsShown(), "quest mode: hidden")
    assertEqual(#P.Lines(f), 0)
    local bottom = pointOf(f.matchScroll, "BOTTOMLEFT")
    assertTrue(bottom[2] == f, "the Matches list takes the full height")
    assertEqual(bottom[5], NS.FooterMetric("HEIGHT") + 4)
    W.Open()
    W.Clear()
    assertFalse(f.verdict:IsShown(), "no item shown: hidden")
end)

-- FU-IS-PANE (owner notes F2, F3): the verdict shows only for an item, on the Items search tab. On a
-- creature (R7 judged its top drop, or the Drops row clicked) it hides and the Matches list spans the
-- whole column; a Drops row's click opens its item at once, as it did before R7.
test("verdict panel: hidden on a creature, the Matches list to the footer; a Drops row's click opens its item (FU-IS-PANE, F3)", function()
    local NS, m = enabled()
    local W, NP = NS.ItemSearchWindow, NS.NPCSearchPane
    NS.NPCSearch.Prepare()
    W.ShowCreature(IDS.gnoll)
    local f = W.Frame()
    -- red under: R7's panel on the creature's top drop, "Verdict · <name>"
    assertEqual(W.VerdictItem(), nil, "a creature: no item judged")
    assertFalse(f.verdict:IsShown(), "a creature: hidden")
    local bottom = pointOf(f.matchScroll, "BOTTOMLEFT")
    assertTrue(bottom[2] == f, "the Matches list takes the full height")
    assertEqual(bottom[5], NS.FooterMetric("HEIGHT") + 4)
    local function row(id)
        for _, r in ipairs(NP.TableRows()) do if r._row and r._row.itemID == id then return r end end
    end
    -- a shift-click links, it does not open
    m.shift = true
    row(IDS.ore):__fire("OnClick", "LeftButton")
    m.shift = false
    assertEqual(W.Subject().kind, "npc", "a shift-click stays on the creature")
    -- red under: R7's first click selecting the row and staying on the creature
    row(IDS.blade):__fire("OnClick", "LeftButton")
    assertEqual(W.Subject().kind, "item", "the first click opens the drop")
    assertEqual(W.ShownItem(), IDS.blade)
    assertTrue(f.verdict:IsShown(), "its item on the Items tab: shown")
    assertEqual(f.verdict.head.title:GetText(), "Verdict")
    W.Back()
    assertFalse(f.verdict:IsShown(), "back on the creature: hidden")
    -- a creature with no drops: hidden too
    W.ShowCreature(IDS.mentor)
    assertEqual(W.VerdictItem(), nil)
    assertFalse(f.verdict:IsShown(), "no drop: hidden")
end)

test("verdict panel: shown on the Items search tab alone; another tab hides it, the Matches list the whole column (FU-IS-PANE, F3)", function()
    local NS = enabled()
    local W, WS, GR = NS.ItemSearchWindow, NS.ItemSearchWindowSearch, NS.ItemSearchGroups
    W.ShowItem(IDS.blade)
    local f = W.Frame()
    assertEqual(GR.OpenTab(), "items")
    assertTrue(f.verdict:IsShown(), "an item on the Items tab: shown")
    assertEqual(W.VerdictItem(), IDS.blade)
    for _, group in ipairs({ "creatures", "quests" }) do
        WS.OpenTab(group)
        -- red under: the panel shown on every search tab while an item is shown
        assertEqual(W.VerdictItem(), nil, group .. ": no item judged")
        assertFalse(f.verdict:IsShown(), group .. ": hidden")
        local bottom = pointOf(f.matchScroll, "BOTTOMLEFT")
        assertTrue(bottom[2] == f, group .. ": the Matches list takes the full height")
        assertEqual(bottom[5], NS.FooterMetric("HEIGHT") + 4)
    end
    WS.OpenTab("items")
    assertTrue(f.verdict:IsShown(), "back on the Items tab: shown again")
    assertTrue(pointOf(f.matchScroll, "BOTTOMLEFT")[2] == f.verdict, "the Matches list ends above the panel")
end)

test("verdict panel: its lines are the verdict module's breakdown, in order, adding up to the score", function()
    local NS, _, held = enabled()
    local W, P, IS = NS.ItemSearchWindow, NS.ItemSearchVerdictPanel, NS.ItemSearch
    held[IDS.blade] = { 1, 0 }
    W.ShowItem(IDS.blade)
    local f = W.Frame()
    local facts = IS.Get(IDS.blade)
    local b = NS.ItemSearchVerdict.Breakdown(IDS.blade, facts, IS.Me(facts.ranks))
    local lines = P.Lines(f)
    local n = #b.lines
    local sum = 0
    -- red under (R6-DW-08): no sections; the parts under "Why this verdict", a gold header
    assertEqual(lines[1].text, "Why this verdict"); assertEqual(lines[1].tone, "mutedGold")
    table.remove(lines, 1)
    for i, part in ipairs(b.lines) do
        -- red under: a panel that words or adds up the parts itself
        assertEqual(lines[i].text, part.text)
        assertEqual(tonumber(lines[i].right), part.points)
        -- red under (R5-DW-04): every number in one tone
        assertEqual(lines[i].rightTone, part.points > 0 and "good" or "red", "+ green, - red: " .. part.text)
        sum = sum + part.points
    end
    assertEqual(sum, b.use, "the parts add up to the use value (R6-DW-07)")
    assertEqual(lines[n + 1].text, b.from, "the line the verdict word comes from, right after the parts")
    assertEqual(lines[n + 1].tone, "muted"); assertEqual(lines[n + 1].right, "")
    assertTrue(b.from:find("^Use value %-?%d+ %(") ~= nil, "the use value and its band: " .. b.from)
    -- then "How sure": the score's parts, the data known and the score (the design's Score line)
    local at
    for i, line in ipairs(lines) do if line.text == "How sure" then at = i end end
    assertTrue(at ~= nil and lines[at].tone == "mutedGold", "a How sure header")
    for i, s in ipairs(b.sure) do
        assertEqual(lines[at + i].text, s.text); assertEqual(lines[at + i].right, s.right)
    end
    assertEqual(lines[at + #b.sure].text, "Score"); assertEqual(lines[at + #b.sure].right, tostring(b.score))
    if b.hint then assertEqual(lines[at + #b.sure + 1].text, b.hint, "the missing input as a plain hint, last") end
    for _, text in ipairs(lineTexts(lines)) do
        assertTrue(not text:find("Low") and not text:find("Medium") and not text:find("High"), "no tier: " .. text)
    end
end)

test("verdict panel: + points green, - points red, the word's line in plain words, then How sure (R5-DW-04..06, R6-DW-08)", function()
    local NS = enabled()
    local rows = NS.ItemSearchVerdictPanel.Rows({ score = 15, use = 15, from = "Invented word line",
        lines = { { kind = "quest", text = "Invented gain", points = 35 }, { kind = "damper", text = "Invented loss", points = -20 } },
        sure = { { text = "Invented evidence", right = "50%" }, { text = "Score", right = "15" } }, hint = "Invented hint" })
    assertEqual(#rows, 9, "two headers, the two parts, the word's line, a spacer, two sure lines and the hint")
    assertEqual(rows[1].text, "Why this verdict"); assertEqual(rows[1].tone, "mutedGold")
    assertEqual(rows[2].right, "+35"); assertEqual(rows[2].rightTone, "good")
    assertEqual(rows[3].right, "-20"); assertEqual(rows[3].rightTone, "red")
    assertEqual(rows[4].text, "Invented word line"); assertEqual(rows[4].tone, "muted")
    assertTrue(rows[4].right == nil, "no number on the word's line")
    assertEqual(rows[5].text, "", "a blank line between the sections")
    assertEqual(rows[6].text, "How sure"); assertEqual(rows[6].tone, "mutedGold")
    assertEqual(rows[7].text, "Invented evidence"); assertEqual(rows[7].right, "50%")
    assertEqual(rows[8].text, "Score"); assertEqual(rows[8].right, "15")
    assertEqual(rows[9].text, "Invented hint"); assertEqual(rows[9].tone, "muted")
end)

test("verdict panel: a (?) beside the badge explains the score from the scorer's own numbers (R5-DW-07)", function()
    local NS, _, held = enabled()
    local W, V = NS.ItemSearchWindow, NS.Constants.ITEM_SEARCH.VERDICT
    held[IDS.blade] = { 1, 0 }
    W.ShowItem(IDS.blade)
    local f = W.Frame()
    local help = f.verdict.help
    -- red under: no (?) (the owner: "Add a (?) icon next to the score")
    assertTrue(help ~= nil, "a (?) on the panel")
    -- red under (GLYPH-02, the owner's pick): Open Iconic's `help`; the help mark is ph:question,
    -- the filled circle with the ? cut out
    assertEqual(help.icon.__texture, NS.Icon("ph:question"))
    assertTrue(help.icon.__texture:find("phosphor\\question", 1, true) ~= nil, "LibKa0s' ph:question: " .. help.icon.__texture)
    local p = help.__points[1]
    assertTrue(p[1] == "LEFT" and p[2] == f.verdict.badge.piece.r and p[3] == "RIGHT", "right after the pill")
    local lines = NS.Chrome.TooltipOf(help)
    assertEqual(lines[1], "How the verdict and score work")
    local text = table.concat(lines, "\n")
    for _, want in ipairs({ ("+%d each"):format(V.QUEST_LOG), ("+%d each"):format(V.QUEST_CAN),
        ("orange +%d, yellow +%d, green +%d"):format(V.CRAFT.orange, V.CRAFT.yellow, V.CRAFT.green),
        ("an upgrade +%d"):format(V.UPGRADE), (": %d"):format(V.REBUY), (": %d"):format(V.TRIVIAL),
        ("Keep: a use value of %d or more. Hold: %d to %d."):format(V.KEEP, V.HOLD, V.KEEP - 1),
        ("A use value under %d: Auction or Vendor"):format(V.HOLD),
        ("Under %d%%"):format(V.HIGH), ("under %d%%"):format(V.MEDIUM),
        -- the score (R6-DW-08): how sure, from the evidence and the data known
        "Score = evidence for the word x data known", ("A Hold only because too little is known: %d%%"):format(V.SURE.FALLBACK * 100) }) do
        assertTrue(text:find(want, 1, true) ~= nil, "names " .. want)
    end
    -- read from the constants, never copied: a moved bar moves the help
    local keep = V.KEEP
    V.KEEP = 61
    assertTrue(table.concat(NS.Chrome.TooltipOf(help), "\n"):find("Keep: a use value of 61 or more. Hold: 20 to 60.", 1, true) ~= nil)
    V.KEEP = keep
end)

test("verdict panel: the tooltip's pill, the panel's pill and its (?) are one size, within a tooltip line (R6-DW-02)", function()
    local NS, m, held = enabled()
    local W, B = NS.ItemSearchWindow, NS.Constants.ITEM_SEARCH.BADGE
    held[IDS.blade] = { 1, 0 }
    -- every button's size recorded (the kit's frames record no geometry)
    local make = m.CreateFrame
    m.CreateFrame = function(kind, ...)
        local fr = make(kind, ...)
        if kind == "Button" then rawset(fr, "SetSize", function(self, w, h) self._w, self._h = w, h end) end
        return fr
    end
    W.ShowItem(IDS.blade)
    m.CreateFrame = make
    local f = W.Frame()
    -- red under: a 16 px pill on a 14 px tooltip line (it ran into the reason line under it, the
    -- owner's "overlaps the text below it sometimes") with a separate, larger (?) beside it
    assertTrue(B.HEIGHT <= B.LINE, ("the pill (%s) fits a tooltip line's pitch (%s)"):format(tostring(B.HEIGHT), tostring(B.LINE)))
    assertTrue(B.ICON < B.HEIGHT and NS.defaults.profile.tooltip.badgeSize <= B.ICON, "the icon and the text inside the pill")
    assertTrue(B.HELP == nil, "no size of the (?) apart from the pill's")
    local help = f.verdict.help
    assertEqual(help._w, B.HEIGHT, "the (?) as wide as the pill is tall")
    assertEqual(help._h, B.HEIGHT, "the (?) as tall as the pill")
    local tl = f.verdict.badge.piece.tl.__points[1]
    assertEqual(tl[5], B.HEIGHT / 2, "the panel's pill is HEIGHT tall")
end)

test("verdict panel: a bag change for the item repaints it, throttled, down to You have 0", function()
    local NS, m, held = enabled()
    local W = NS.ItemSearchWindow
    held[IDS.blade] = { 2, 0 }
    W.ShowItem(IDS.blade)
    local f = W.Frame()
    assertTrue(f.verdict:IsShown())
    held[IDS.blade] = { 5, 0 }
    m.__fire("BAG_UPDATE_DELAYED")
    m.__fire("BAG_UPDATE_DELAYED")
    -- throttled: nothing moves before C.ITEM_SEARCH.PANEL.THROTTLE
    assertEqual(f.verdict.head.note:GetText(), "You have 2", "not repainted at once")
    m.advance(NS.Constants.ITEM_SEARCH.PANEL.THROTTLE + 0.01)
    -- red under: a panel painted once, at ShowItem, and never again
    assertEqual(f.verdict.head.note:GetText(), "You have 5", "repainted after the throttle")
    held[IDS.blade] = nil
    m.__fire("BAG_UPDATE_DELAYED")
    m.advance(NS.Constants.ITEM_SEARCH.PANEL.THROTTLE + 0.01)
    assertTrue(f.verdict:IsShown(), "sold: still shown (R7)")
    assertEqual(f.verdict.head.note:GetText(), "You have 0", "sold: You have 0")
    assertTrue(pointOf(f.matchScroll, "BOTTOMLEFT")[2] == f.verdict, "the Matches list still ends above it")
    -- the bank alone: PLAYERBANKSLOTS_CHANGED repaints it
    held[IDS.blade] = { 0, 1 }
    m.__fire("PLAYERBANKSLOTS_CHANGED")
    m.advance(NS.Constants.ITEM_SEARCH.PANEL.THROTTLE + 0.01)
    assertEqual(f.verdict.head.note:GetText(), "You have 1", "banked: repainted")
    W.Close()
    held[IDS.blade] = nil
    m.__fire("BAG_UPDATE_DELAYED")
    m.advance(NS.Constants.ITEM_SEARCH.PANEL.THROTTLE + 0.01)
    assertEqual(f.verdict.head.note:GetText(), "You have 1", "a closed window is not repainted")
end)

test("verdict panel: the column under the search tabs splits 60% Matches, 40% verdict, again on every resize (FU-IS-PANE, F2)", function()
    local NS, _, held = enabled()
    local W, P = NS.ItemSearchWindow, NS.ItemSearchVerdictPanel
    local K, ISG, PANEL = NS.Constants.WINDOW, NS.ItemSearchGrid, NS.Constants.ITEM_SEARCH.PANEL
    held[IDS.blade] = { 1, 0 }
    W.ShowItem(IDS.blade)
    local f = W.Frame()
    local rowH = NS.Rows.Metrics().height
    local top = ISG.HEADER_H + PANEL.GAP + NS.Constants.ITEM_SEARCH.BADGE.HEIGHT + PANEL.GAP
    -- the left column under the search tabs: the Matches header's top down to the footer
    local function column(height)
        local ST = NS.Constants.ITEM_SEARCH.WINDOW.SEARCH_TABS
        return height - (1 + K.TITLE_H + 8 + K.CONTROL_H + ST.TOP + ST.H + ST.GAP) - (NS.FooterMetric("HEIGHT") + 4)
    end
    -- red under (R6-DW-05): the Matches list held at MIN_ROWS rows and the panel taking the rest
    T.assertNil(PANEL.MIN_ROWS, "no row count holds the Matches list")
    assertEqual(PANEL.SPLIT, 0.4)
    for _, height in ipairs({ 680, 800, 520 }) do
        f:SetSize(1180, height)
        W.Refresh()
        local c = column(height)
        local h = P.Height(f, rowH)
        assertEqual(h, math.floor(c * PANEL.SPLIT + 0.5), height .. ": the panel 40% of the column")
        assertEqual(f.verdict:GetHeight(), h, height .. ": a repaint lays the panel out at it")
        local matches = c - h - PANEL.GAP   -- the Matches header and its list, above the gap
        assertTrue(math.abs(matches / c - 0.6) < 0.02, ("%d: the Matches part %d of %d"):format(height, matches, c))
        assertTrue(pointOf(f.matchScroll, "BOTTOMLEFT")[2] == f.verdict, height .. ": the Matches list ends above it")
    end
    -- a corner drag lays the split out again on each step, without a full repaint
    f.resizeGrip:__fire("OnMouseDown", "LeftButton")
    f:SetSize(1180, 760)
    f:__fire("OnSizeChanged", 1180, 760)
    assertEqual(f.verdict:GetHeight(), math.floor(column(760) * PANEL.SPLIT + 0.5), "a drag step fits the split")
    f.resizeGrip:__fire("OnMouseUp", "LeftButton")
    -- rows so tall the 40% cannot hold one: the panel keeps its header, the badge and one line
    f:SetSize(900, 520)
    assertEqual(P.Height(f, 200), top + 200)
end)

test("verdict panel: a corner drag re-lays it without working the breakdown out again", function()
    local NS, _, held = enabled()
    local W = NS.ItemSearchWindow
    held[IDS.blade] = { 1, 0 }
    W.ShowItem(IDS.blade)
    local f = W.Frame()
    local IVD = NS.ItemSearchVerdict
    local real, calls = IVD.Breakdown, 0
    IVD.Breakdown = function(...) calls = calls + 1; return real(...) end
    f.resizeGrip:__fire("OnMouseDown", "LeftButton")
    f:SetSize(1200, 700)
    f.resizeGrip:__fire("OnMouseUp", "LeftButton")
    W.Refresh()
    -- red under: the breakdown worked out on every repaint
    assertEqual(calls, 0, "kept while the item, the count and the verdict memo stand")
    IVD.Bump()
    W.Refresh()
    assertEqual(calls, 1, "the verdict memo moved: worked out again")
    IVD.Breakdown = real
end)

test("verdict panel: while the item's info is still loading it is worked out again on its own, four times at most", function()
    local NS, m, held = enabled()
    local W, IVD = NS.ItemSearchWindow, NS.ItemSearchVerdict
    held[IDS.blade] = { 1, 0 }
    local real, calls = IVD.Breakdown, 0
    IVD.Breakdown = function(...) calls = calls + 1; return real(...) end
    -- the double caches no item info for the blade: an unsettled breakdown, its fix the plain hint
    W.ShowItem(IDS.blade)
    local f = W.Frame()
    assertEqual(calls, 1)
    assertEqual(f.verdict._breakdown.hint, "Item info is still loading")
    m.advance(NS.Constants.ITEM_SEARCH.VERDICT.RETRY + 0.01)
    -- red under: a panel kept on "still loading" until some other event
    assertEqual(calls, 2, "worked out again RETRY seconds on")
    m.advance(10)
    assertEqual(calls, 1 + NS.Constants.ITEM_SEARCH.PANEL.RETRIES, "and no more than RETRIES times")
    IVD.Breakdown = real
end)

test("verdict panel: an item you only wear is not held; one worn, one in the bags and two banked reads You have 3", function()
    local NS, m, held = enabled()
    local W = NS.ItemSearchWindow
    local MH = NS.Verdict.C.SLOT.MAINHAND
    m.inventoryIDs.player = { [MH] = IDS.blade }
    held[IDS.blade] = { 0, 0, 1 }
    -- red under: C_Item.GetItemCount's count taken whole, the worn one with it
    assertEqual(select(2, NS.Compat.ItemCount(IDS.blade)), 0, "worn alone: none held")
    W.ShowItem(IDS.blade)
    local f = W.Frame()
    assertEqual(f.verdict.head.note:GetText(), "You have 0", "worn alone: none held")
    held[IDS.blade] = { 1, 2, 1 }
    local bags, total = NS.Compat.ItemCount(IDS.blade)
    assertEqual(bags, 1); assertEqual(total, 3)
    W.ShowItem(IDS.blade)
    assertTrue(f.verdict:IsShown())
    assertEqual(f.verdict.head.note:GetText(), "You have 3", "the bags and the bank, not the worn one")
end)

-- The blade as cached gear (an invented one-hander) judged `verdict.gear` by a stubbed verdict engine
-- (its Judge), under a stubbed gear snapshot whose signature is `verdict.sig`. Answers the undo.
local function gearBlade(NS, m, verdict)
    local realInfo = m.C_Item.GetItemInfo
    m.C_Item.GetItemInfo = function(id)
        if id == IDS.blade then
            return "Fixture Blade", "item:990101", 2, 15, 10, "", "", 1, "INVTYPE_WEAPON", 7, 250, 2, 0, 0
        end
        return realInfo(id)
    end
    local v = NS.VerdictEngine
    local judge, sig = v.Judge, v.Signature
    v.Judge = function() return { verdict = verdict.gear, reasons = {} }, false end
    v.Signature = function() return verdict.sig end
    return function()
        m.C_Item.GetItemInfo, v.Judge, v.Signature = realInfo, judge, sig
    end
end

test("verdict panel: a gear change works the breakdown out again, so it and the tooltip's badge agree", function()
    local NS, m, held = enabled()
    local W, IVD, IS = NS.ItemSearchWindow, NS.ItemSearchVerdict, NS.ItemSearch
    local verdict = { gear = "upgrade", sig = "worn-1" }
    local undo = gearBlade(NS, m, verdict)
    held[IDS.blade] = { 1, 0 }
    W.ShowItem(IDS.blade)
    local f = W.Frame()
    local facts = IS.Get(IDS.blade)
    -- the use value (R6-DW-07: the parts' sum; the score shown is how sure) and the score, both compared
    local function tooltipUse() return IVD.For(IDS.blade, facts, IS.Me(facts.ranks)).use end
    local function tooltipScore() return IVD.For(IDS.blade, facts, IS.Me(facts.ranks)).score end
    local before = f.verdict._breakdown.use
    assertEqual(before, tooltipUse()); assertEqual(f.verdict._breakdown.score, tooltipScore())
    -- you equip something better: the gear snapshot moves, and the engine's GearChanged says so
    verdict.gear, verdict.sig = "downgrade", "worn-2"
    NS.bus:SendMessage(NS.MSG.GEAR_CHANGED)
    m.advance(NS.Constants.ITEM_SEARCH.PANEL.THROTTLE + 0.01)
    -- red under: the panel keeping "Upgrade for you +70" while the tooltip works out the new verdict
    assertEqual(f.verdict._breakdown.use, tooltipUse(), "the panel and the tooltip agree")
    assertEqual(f.verdict._breakdown.score, tooltipScore())
    assertEqual(f.verdict._breakdown.use, before - NS.Constants.ITEM_SEARCH.VERDICT.UPGRADE, "the upgrade gone")
    -- a window repaint after a gear move with no event yet: worked out again too, as the tooltip's memo is
    verdict.gear, verdict.sig = "upgrade", "worn-3"
    W.Refresh()
    assertEqual(f.verdict._breakdown.score, tooltipScore())
    assertEqual(f.verdict._breakdown.use, before)
    undo()
end)

test("verdict panel: still loading after its retries, a repaint or coming back to the item works it out again", function()
    local NS, m, held = enabled()
    local W, IVD = NS.ItemSearchWindow, NS.ItemSearchVerdict
    local RETRIES = NS.Constants.ITEM_SEARCH.PANEL.RETRIES
    held[IDS.blade] = { 1, 0 }
    held[IDS.leather] = { 1, 0 }
    local real, calls = IVD.Breakdown, 0
    IVD.Breakdown = function(...) calls = calls + 1; return real(...) end
    -- the double caches no item info for the blade: never settled
    W.ShowItem(IDS.blade)
    m.advance(10)
    assertEqual(calls, 1 + RETRIES, "the retries spent")
    W.Refresh()
    -- red under: "Item info is still loading" kept until the count or the verdict memo moves
    assertEqual(calls, 2 + RETRIES, "a window repaint works an unsettled breakdown out again")
    m.advance(10)
    assertEqual(calls, 2 + RETRIES, "and starts no timer of its own")
    W.ShowItem(IDS.leather)
    local away = calls
    W.ShowItem(IDS.blade)
    assertEqual(calls, away + 1)
    m.advance(NS.Constants.ITEM_SEARCH.VERDICT.RETRY + 0.01)
    -- red under: no retries for an item that spent them once
    assertEqual(calls, away + 2, "back on the blade: its retries again")
    IVD.Breakdown = real
end)

test("verdict panel: the auction house closing repaints it, as the verdict reads Auctionator's prices again (R6-REV)", function()
    local NS, m, held = enabled()
    local W, IVD = NS.ItemSearchWindow, NS.ItemSearchVerdict
    held[IDS.blade] = { 1, 0 }
    W.ShowItem(IDS.blade)
    m.advance(10)   -- the item info's retries spent: nothing else repaints it
    local real, calls = IVD.Breakdown, 0
    IVD.Breakdown = function(...) calls = calls + 1; return real(...) end
    m.__fire("AUCTION_HOUSE_CLOSED")
    m.advance(NS.Constants.ITEM_SEARCH.PANEL.THROTTLE + 0.01)
    IVD.Breakdown = real
    -- red under: the memo re-judged at the close but the panel kept the old score and prices
    assertEqual(calls, 1, "worked out again once the house shuts")
end)
