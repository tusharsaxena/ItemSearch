local _, NS = ...
-- modules/ItemSearchVerdictPanel.lua — the Item Search window's verdict panel (round 4 addendum A1,
-- R4-DW-11): the score and verdict of the item the window shows, explained, at the bottom of the
-- left column under Matches.
--
-- WHEN IT SHOWS (R7, IR-IS-W3; the run's spec §3.3). For every item the window judges, held or not
-- (NS.ItemSearchWindow.VerdictItem): the item shown; on a creature the Drops row clicked, else its top
-- drop (modules/NPCSearchPane.lua, THE SELECTED DROP). Hidden on a quest, on a creature with no drop
-- and with nothing shown, the Matches list then taking the full height again. "You have N" counts the
-- bags and the bank, 0 included: the bank from the client's cached count (NS.Compat.ItemCount,
-- C_Item.GetItemCount with the bank), so it works with the bank closed; what you wear is not held. In
-- test mode a canned item is held in the canned count (NS.TestMode.Held, TS-1).
--
-- WHAT IT SHOWS. A section header ("Verdict", or "Verdict · <item name>" on a creature, where the
-- right pane does not name the item; "You have N"), then the tooltip's badge (the same pill,
-- a (?) beside it whose tooltip explains how the verdict and its score work, R5-DW-07, R6-DW-08:
-- NS.ItemSearchVerdict.ScoringHelp; R5-DW-02, from the one builder: NS.ItemSearchTip.MakeBadge,
-- .Badge, .FillBadge, .PlaceBadge), then two sections under muted gold headers (R6-DW-08, the
-- scoring design). WHY THIS WORD: one line per part of the use value that counted, with its points,
-- in the order it adds them: the quests in your log by quest and the ones you could pick up as one
-- count (R5-DW-03); the known recipes by skill-up color, the recipes you could learn and the other
-- professions, with a cap shown when it was hit; gear; the dampers; the poor-quality cap and the
-- quest item's floor when they apply (no 0..100 clamp since R6-DW-07), each part's points green when
-- it adds and red when it takes away (R5-DW-04); then the line the verdict word comes from, muted
-- ("Use value -26 (Auction, Vendor or Toss under 20)", R5-DW-06), and a Sell's or a Toss's prices.
-- HOW SURE: the score's parts (the use value's place in its band, a disposal's money part with the
-- margin it was judged on, the evidence for the word), "Data known", "Score" and, below a High
-- confidence, the missing input's fix as a plain hint ("Open your profession window to rank
-- recipes"). No confidence tier. Every number is the verdict module's
-- (NS.ItemSearchVerdict.Breakdown, IS.Breakdown): the panel adds nothing up, so it and the
-- tooltip's reasons cannot disagree.
--
-- SPACE. The Matches list above the panel is C.ITEM_SEARCH.PANEL.MIN_ROWS rows tall, and the panel
-- takes the rest of the column (R6-DW-05, the owner: "Resizing the window vertically should resize
-- the verdict panel not the matches panel"), so a taller window shows more of the breakdown and a
-- resize never moves the Matches list. Its lines are in the window's table font and row height
-- (NS.Rows.Metrics); more than fit scroll inside it. In a window too short for both, the panel
-- keeps its header, the badge and one line, and scrolls.
--
-- WHEN IT UPDATES. Every window repaint, from a kept breakdown: it is worked out again only when the
-- item, the count you hold, the verdict memo's generation (NS.ItemSearchVerdict.Generation) or, for
-- gear, your gear's signature (NS.ItemSearchVerdict.GearSignature, the memo's own stale rule, so the
-- panel and the tooltip's badge judge the same gear) moved, so a corner drag re-lays it without
-- working it out. A breakdown still unsettled (the item's info or its gear verdict loading) is worked
-- out again C.ITEM_SEARCH.VERDICT.RETRY seconds on, PANEL.RETRIES times each time the item is shown,
-- and after that on every window repaint. A bag or bank change (BAG_UPDATE_DELAYED,
-- PLAYERBANKSLOTS_CHANGED), a verdict event (a quest, skill, level or recipe change) or your gear
-- moving (GearChanged) while the window is open repaints the panel alone, at most once each
-- C.ITEM_SEARCH.PANEL.THROTTLE seconds. Never on a hover.

NS.ItemSearchVerdictPanel = NS.ItemSearchVerdictPanel or {}
local IVP = NS.ItemSearchVerdictPanel
local IS  = NS.ItemSearch
local IVD = NS.ItemSearchVerdict
local ISG = NS.ItemSearchGrid
local C   = NS.Constants
local L   = NS.L

local Compat = NS.Compat
local WIN = C.ITEM_SEARCH.WINDOW
local P   = C.ITEM_SEARCH.PANEL
local B   = C.ITEM_SEARCH.BADGE
local K   = C.WINDOW

local function IST() return NS.ItemSearchTip end

-- The badge's row under the header, and the lines' top under it.
local BADGE_TOP = ISG.HEADER_H + P.GAP
local LINES_TOP = BADGE_TOP + B.HEIGHT + P.GAP

-- The left column's top part above the Matches list (the title band, the search box, the search tabs,
-- the Matches header, their gaps: modules/ItemSearchWindow.lua's buildTitle, buildSearch and buildLeft,
-- modules/ItemSearchGroups.lua's BuildTabs), and the footer's room below it.
local function columnTop()
    local T = WIN.SEARCH_TABS
    return 1 + K.TITLE_H + 8 + K.CONTROL_H + T.TOP + T.H + T.GAP + ISG.HEADER_H + 2
end

local function columnBottom()
    return NS.FooterMetric("HEIGHT") + 4
end

-- ── building ────────────────────────────────────────────────────────────────────────────────

local function lineText(parent, justify)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    NS.Skin.Font(fs)
    fs:SetJustifyH(justify)
    fs:SetWordWrap(false)
    return fs
end

-- One breakdown line: the part's words on the left, its points on the right, in the table font
-- (`cells`, as NS.Rows.ApplyRowFont reads them).
local function newLine(content)
    local row = CreateFrame("Frame", nil, content)
    local text, points = lineText(row, "LEFT"), lineText(row, "RIGHT")
    text:SetPoint("LEFT", row, "LEFT", 4, 0)
    text:SetPoint("RIGHT", points, "LEFT", -6, 0)
    points:SetPoint("RIGHT", row, "RIGHT", -4, 0)
    row.cells = { text = { text = text }, points = { text = points } }
    -- each line explains itself on hover (R7-DW-02): its rule, read on every hover
    NS.Chrome.AttachTooltip(row, function() return unpack(NS.ItemSearchVerdictTips.Lines(row._tip)) end)
    return row
end

-- The (?) beside the badge (R5-DW-07): LibKa0s' `ph:question` (GLYPH-02, the owner's pick: the filled
-- circle with the ? cut out), its tooltip how the verdict and score work
-- (NS.ItemSearchVerdict.ScoringHelp, read from the scorer's own constants on every hover). As tall
-- as the pill (R6-DW-02: one size, C.ITEM_SEARCH.BADGE.HEIGHT).
local function helpIcon(p)
    local b = CreateFrame("Button", nil, p)
    b:SetSize(B.HEIGHT, B.HEIGHT)
    local t = b:CreateTexture(nil, "ARTWORK")
    t:SetAllPoints(b)
    t:SetTexture(NS.Icon("ph:question"))
    b.icon = t
    NS.SkinPaint(t, function(x) x:SetVertexColor(NS.SkinColor(ISG.MARK_REST)) end)
    NS.Chrome.AttachTooltip(b, function() return unpack(IVD.ScoringHelp()) end)
    return b
end

--- Build the panel on the window `f` (hidden): `f.verdict`, with its `head` (ISG.Header's), `badge`
--- (NS.ItemSearchTip.MakeBadge's regions), `scroll`, `content` and `lines`.
--- @param f table the Item Search window
--- @return table
function IVP.Build(f)
    local p = CreateFrame("Frame", nil, f)
    p:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", K.INSET, columnBottom())
    p:SetWidth(WIN.LEFT_W)
    p:Hide()
    p.head = ISG.Header(p, {})
    p.head:SetPoint("TOPLEFT", p, "TOPLEFT", 0, 0)
    p.head:SetWidth(WIN.LEFT_W)
    p.badge = IST().MakeBadge(p)
    p.help = helpIcon(p)
    p.scroll, p.content = ISG.ScrollArea(p)
    p.scroll:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -LINES_TOP)
    p.scroll:SetPoint("BOTTOMLEFT", p, "BOTTOMLEFT", 0, 0)
    p.scroll:SetWidth(WIN.LEFT_W - K.SCROLL_W)
    p.lines = {}
    f.verdict = p
    return p
end

-- ── the lines ───────────────────────────────────────────────────────────────────────────────

local function signed(points)
    if points > 0 then return "+" .. points end
    return tostring(points)
end

-- A part's points' tone (R5-DW-04): green what adds, red what takes away, muted nothing.
local function pointsTone(points)
    if points > 0 then return "good" end
    if points < 0 then return "red" end
    return "muted"
end

local function money(copper)
    copper = math.floor(math.max(0, copper) + 0.5)
    return Compat.CoinText(copper) or tostring(copper)
end

-- A Sell's or a Toss's prices (R5-DW-15: the panel shows both; a Toss's since R6-DW-08, the facts
-- behind its money part), one price a line as the tooltip's (the owner, 2026-11-28, no commentary:
-- NS.ItemSearchAuction's IAU.PriceLines): "Vendor:" when a vendor buys it (no line for one no
-- vendor buys, R6-DW-06), then "Auction:" with what an auction brings, "~<net>" (Auctionator's
-- own price and the cut and deposit in its tooltip), or, while the comparison is on, that no
-- auction price is known (none for a bound item, which never auctions).
local function priceRows(b, out)
    if (b.sellPrice or 0) > 0 then
        out[#out + 1] = { text = L["Vendor:"], right = money(b.sellPrice), tone = "plain", tip = { key = "vendor" } }
    end
    if b.auctionPrice then
        out[#out + 1] = { text = L["Auction:"], right = NS.ItemSearchAuction.NetText(b.auctionNet or 0),
            tone = "plain", rightTone = b.sellVia == "auction" and "auction" or "plain",
            tip = { key = "net", price = b.auctionPrice } }
    elseif b.auctionOn then
        out[#out + 1] = { text = L["No auction price known (Auctionator)"], tone = "muted", tip = { key = "noPrice" } }
    end
end

-- The lines to draw for a breakdown `b`: `{ text, right, tone, rightTone }` each, in two sections
-- (R6-DW-08, the scoring design), each under a muted gold header, a blank line between them. Why
-- this verdict: the parts (their points green or red, R5-DW-04), the word's line in plain words, muted
-- (R5-DW-06: since R6-DW-08 the use value and its band), then a Sell's or a Toss's prices
-- (priceRows). How sure: the score's lines (`b.sure`: the use value's part, a disposal's money
-- part, the evidence for the word, the data known, and the score, the design's Score line, which
-- R5-DW-05 had left to the badge), then the hint. Built once per breakdown (the panel keeps them).
-- The first section's header reads Why this verdict (R7-DW-03, the owner's rename of Why this word).
-- Every line but the blank one carries a `tip` (R7-DW-02: NS.ItemSearchVerdictTips' key, and a
-- part's points for a cap's "Taken off here").
local function rowsOf(b)
    local out = { { text = L["Why this verdict"], tone = "mutedGold", tip = { key = "whyHead" } } }
    for _, line in ipairs(b.lines) do
        out[#out + 1] = { text = line.text, right = signed(line.points), tone = "plain", rightTone = pointsTone(line.points),
            tip = { key = line.key, points = line.points } }
    end
    out[#out + 1] = { text = b.from, tone = "muted", tip = { key = "from" } }
    if b.verdict == "sell" or b.verdict == "toss" then priceRows(b, out) end
    out[#out + 1] = { text = "", tone = "plain" }
    out[#out + 1] = { text = L["How sure"], tone = "mutedGold", tip = { key = "sureHead" } }
    for _, s in ipairs(b.sure or {}) do
        out[#out + 1] = { text = s.text, right = s.right, tone = "plain", tip = { key = s.key } }
    end
    if b.hint then out[#out + 1] = { text = b.hint, tone = "muted", tip = { key = "hint" } } end
    return out
end

local function paintLines(p, rows, m)
    local w = WIN.LEFT_W - K.SCROLL_W
    for i, r in ipairs(rows) do
        local row = p.lines[i]
        if not row then
            row = newLine(p.content)
            p.lines[i] = row
        end
        NS.Rows.ApplyRowFont(row, m.fontSize, m.font)
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", p.content, "TOPLEFT", 0, -(i - 1) * m.height)
        row:SetSize(w, m.height)
        row.cells.text.text:SetText(r.text)
        row.cells.points.text:SetText(r.right or "")
        NS.Rows.SetTone(row.cells.text.text, r.tone)
        NS.Rows.SetTone(row.cells.points.text, r.rightTone or r.tone)
        row._tone, row._rightTone, row._tip = r.tone, r.rightTone or r.tone, r.tip
        row:Show()
    end
    for i = #rows + 1, #p.lines do p.lines[i]:Hide() end
    p.content:SetSize(w, math.max(1, #rows * m.height))
end

-- ── sizing ──────────────────────────────────────────────────────────────────────────────────

local function windowHeight(f)
    local h = f:GetHeight()
    if type(h) ~= "number" or h <= 0 then h = f._h or WIN.HEIGHT end
    return h
end

--- The panel's height for the window `f` at row height `rowH` (R6-DW-05): the column less the
--- Matches list's C.ITEM_SEARCH.PANEL.MIN_ROWS rows and the gap above the panel, so every pixel a
--- resize adds or takes is the panel's; at least the header, the badge and one line.
--- @param f table
--- @param rowH number
--- @return number
function IVP.Height(f, rowH)
    local least = LINES_TOP + rowH
    local room = windowHeight(f) - columnTop() - columnBottom() - P.MIN_ROWS * rowH - P.GAP
    return math.max(least, room)
end

-- The Matches list ends above the panel while it shows, at the footer otherwise.
local function placeMatches(f, shown)
    local s = f.matchScroll
    s:ClearAllPoints()
    s:SetPoint("TOPLEFT", f.matchHead, "BOTTOMLEFT", 0, -2)
    if shown then
        s:SetPoint("BOTTOMLEFT", f.verdict, "TOPLEFT", 0, P.GAP)
    else
        s:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", K.INSET, columnBottom())
    end
end

-- ── painting ────────────────────────────────────────────────────────────────────────────────

-- What the panel drew last: the item, the count, the verdict generation, the gear signature it was
-- judged under (gear only), the breakdown and its rows, whether it was settled and, while it was not
-- and retries were left, when to work it out again.
local kept = { item = nil, total = nil, gen = nil, gearSig = nil, b = nil, rows = nil, settled = true, retryAt = nil,
    name = nil }
-- The retries spent on the item shown; a new item shown (IVP.Paint) starts them again.
local tries = 0

local function now()
    return type(GetTime) == "function" and GetTime() or 0
end

local function fresh(itemID, total)
    if not (kept.b and kept.item == itemID and kept.total == total and kept.gen == IVD.Generation()) then return false end
    if kept.gearSig ~= nil and IVD.GearSignature() ~= kept.gearSig then return false end
    if kept.settled then return true end
    -- unsettled: kept until its retry is due, and with the retries spent, worked out on each repaint
    return kept.retryAt ~= nil and now() < kept.retryAt
end

-- An unsettled breakdown (the item's info or its gear verdict still loading): ask the client for the
-- item and repaint C.ITEM_SEARCH.VERDICT.RETRY seconds on, at most PANEL.RETRIES times each time the
-- item is shown. A creature's drop is asked for through the badges' once-a-show record (R7).
local repaint
-- The panel's two one-shots, cancelable handles the stand-down cancels (slash-commands-§7, IS-26).
local retryTimer, throttleTimer
local function retryLater(itemID)
    if tries >= P.RETRIES then return nil end
    tries = tries + 1
    -- a creature's drop (R7) is asked for once a window show, with the badges' asks (NS.NPCSearchBadges.Ask)
    local W = NS.ItemSearchWindow
    if W and W.ShownItem() ~= itemID then NS.NPCSearchBadges.Ask(itemID) else Compat.RequestItem(itemID) end
    if retryTimer then retryTimer:Cancel() end
    retryTimer = C_Timer.NewTimer(C.ITEM_SEARCH.VERDICT.RETRY, function() retryTimer = nil; repaint() end)
    return now() + C.ITEM_SEARCH.VERDICT.RETRY
end

-- The facts the breakdown reads: the item shown's IS.Get (its pane built them), a creature's drop the
-- badge's lighter IS.BadgeFacts (the fields the verdict reads, NS-FIX-8), so a creature show never builds
-- every source of a widely dropped drop into IS.Get's cache (IR-IS-REV).
local function factsFor(itemID)
    local W = NS.ItemSearchWindow
    if W and W.ShownItem() ~= itemID then return IS.BadgeFacts(itemID) end
    return IS.Get(itemID)
end

local function breakdownFor(itemID, total)
    if fresh(itemID, total) then return kept.b, kept.rows end
    local facts = factsFor(itemID)
    kept.name = facts and facts.item and facts.item.name or nil
    local b, settled, gearSig = IVD.Breakdown(itemID, facts, IS.Me(facts and facts.ranks))
    kept.item, kept.total, kept.gen, kept.gearSig = itemID, total, IVD.Generation(), gearSig
    kept.b, kept.rows, kept.settled = b, rowsOf(b), settled
    kept.retryAt = (not settled) and retryLater(itemID) or nil
    return kept.b, kept.rows
end

local function paintBadge(p, b)
    local tip = IST()
    local st = p.badge
    if not st then return end
    tip.FillBadge(st, tip.Badge(b))
    -- hung once by its left edge (R5-DW-02): the pill sizes itself from its text, nothing is measured
    if not st._placed then
        tip.PlaceBadge(st, p, "TOPLEFT", 4, -(BADGE_TOP + B.HEIGHT / 2))
        if p.help then p.help:SetPoint("LEFT", st.piece.r, "RIGHT", P.GAP + 2, 0) end
        st._placed = true
    end
    tip.ShowBadge(st, true)
end

local function hide(f)
    local p = f.verdict
    if p:IsShown() then p:Hide() end
    placeMatches(f, false)
    p._item, p._total = nil, nil
    return false
end

-- The header's title: "Verdict" on an item shown, "Verdict · <name>" on a creature's drop (R7).
local function titleFor(itemID)
    local W = NS.ItemSearchWindow
    if W and W.ShownItem() == itemID then return L["Verdict"] end
    return L["Verdict · %s"]:format(kept.name or L["Item %d"]:format(itemID))
end

--- Paint the panel on the window `f` for `itemID` (the item the window judges, NS.ItemSearchWindow
--- .VerdictItem's, or nil) at the row metrics `m` (NS.Rows.Metrics'): shown for any item, held or not
--- (R7), the Matches list above it; hidden for nil, the Matches list to the footer. Answers whether
--- it shows.
--- @param f table the Item Search window (IVP.Build's `f.verdict` on it)
--- @param itemID number|nil
--- @param m table
--- @return boolean
function IVP.Paint(f, itemID, m)
    if not (f and f.verdict) then return false end
    if not itemID then return hide(f) end
    local total = NS.TestMode.Held(itemID)
    if not total then total = select(2, Compat.ItemCount(itemID)) end
    total = math.max(0, total or 0)
    local p = f.verdict
    if p._item ~= itemID then tries = 0 end
    local b, rows = breakdownFor(itemID, total)
    p:SetHeight(IVP.Height(f, m.height))
    ISG.PaintHeader(p.head, { title = titleFor(itemID), note = L["You have %d"]:format(total) })
    paintBadge(p, b)
    paintLines(p, rows, m)
    p._item, p._total, p._breakdown = itemID, total, b
    p:Show()
    placeMatches(f, true)
    return true
end

--- While the window is being sized (R7-DW-01): fit the panel to the new height and hang Matches
--- above it, without working the verdict out or painting a line.
--- @param f table
--- @param rowH number
function IVP.Fit(f, rowH)
    local p = f and f.verdict
    if not (p and p:IsShown()) then return end
    p:SetHeight(IVP.Height(f, rowH))
    placeMatches(f, true)
end

--- The lines a breakdown draws (`{ text, right, tone, rightTone }` each), worked out as the panel does
--- (for the tests).
--- @param b table IS.Breakdown's answer
--- @return table
function IVP.Rows(b)
    return rowsOf(b)
end

--- The panel's lines on screen now, `{ text, right, tone, rightTone }` each in order (for the tests).
--- @param f table
--- @return table
function IVP.Lines(f)
    local out = {}
    local p = f and f.verdict
    if not (p and p:IsShown()) then return out end
    for _, row in ipairs(p.lines) do
        if row:IsShown() then
            out[#out + 1] = { text = row.cells.text.text:GetText(), right = row.cells.points.text:GetText(),
                tone = row._tone, rightTone = row._rightTone }
        end
    end
    return out
end

-- ── events: a bag, bank or verdict change while the window is open ──────────────────────────

local pending = false

function repaint()
    pending, throttleTimer = false, nil
    local W = NS.ItemSearchWindow
    if not (W and W.IsShown()) or W.IsFolded() then return end   -- folded: the expand repaints it
    local f = W.Frame()
    IVP.Paint(f, W.VerdictItem(), NS.Rows.Metrics())
end

--- A bag, bank or verdict event: repaint the panel alone, at most once each
--- C.ITEM_SEARCH.PANEL.THROTTLE seconds, and only while the window judges an item (R7: a creature's drop too).
function NS.addon.OnItemSearchPanelEvent()
    if pending then return end
    local W = NS.ItemSearchWindow
    if not (W and W.IsShown() and W.VerdictItem()) then return end
    pending = true
    throttleTimer = C_Timer.NewTimer(P.THROTTLE, repaint)
end

-- A stand-down cancels the retry and the throttle, and the throttle's pending flag goes with it.
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
    if retryTimer then retryTimer:Cancel(); retryTimer = nil end
    if throttleTimer then throttleTimer:Cancel(); throttleTimer = nil end
    pending = false
end

-- Each event is shared with its other rows through core/ItemSearch.lua's
-- dispatcher (the verdict's own events: modules/ItemSearchVerdict.lua, which bumps the memo first).
-- AUCTION_HOUSE_CLOSED (R6-REV): the verdict reads Auctionator's prices again once the house shuts,
-- and the panel's score and prices with it.
for _, event in ipairs({ "BAG_UPDATE_DELAYED", "PLAYERBANKSLOTS_CHANGED", "QUEST_LOG_UPDATE", "QUEST_TURNED_IN",
    "SKILL_LINES_CHANGED", "TRADE_SKILL_SHOW", "PLAYER_LEVEL_UP", "NEW_RECIPE_LEARNED", "AUCTION_HOUSE_CLOSED" }) do
    NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { event, "OnItemSearchPanelEvent" }
end

-- Your gear moved: GearChanged, sent once the verdict engine's snapshot was rebuilt under its new signature
-- (not PLAYER_EQUIPMENT_CHANGED, which comes before that rebuild). The bus receiver is tracked, so
-- the stand-down takes it down and the stand-up replays it (the bus record, core/Bus.lua); with the
-- window closed the handler answers at once.
local target = NS.NewBusTarget()
if target then
    target:RegisterMessage(NS.MSG.GEAR_CHANGED, function() NS.addon.OnItemSearchPanelEvent() end)
end
