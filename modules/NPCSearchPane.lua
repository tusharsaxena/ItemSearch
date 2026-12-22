local _, NS = ...
-- modules/NPCSearchPane.lua — the creature's and the quest's tabs in the Item Search window, the
-- frame edge (NPC Search, ItemSearch#10, NS-IS-04; the run's spec, Ka0sAddonsCommonTasks
-- docs/2026-12-18-NPC_SEARCH/03_SPEC.md §5, mockup boards NPCWindow and NPCTabs). The pane's header
-- (icon, name, line) is modules/ItemSearchSubject.lua's; this file hangs the rest under it: the
-- Worth per kill figure's words and hover in the header's facts line (IR-IS-W5), the Nearest spawn
-- button at the header's right, then a tab strip, a section header and a table of the window's own kind (modules/ItemSearchGrid.lua), filled from
-- modules/NPCSearchCells.lua's rows and modules/NPCSearchTabs.lua's tabs.
--
-- THE LOOK is the item tabs' (modules/ItemSearchWindow.lua): the skin's tab look with each tab's count,
-- the section header with its title, count, sort note and Filter · Sort · Reset marks, the column
-- labels that sort, the pin column. A tab is present only with rows. Each tab's view state (its sort
-- and filters) lives for the session and is never saved; the tab picked last is kept per subject kind,
-- for the session. A sort, filter, Reset or tab click repaints from the rows already built (VIEW
-- ONLY); any other repaint builds them afresh.
--
-- ONE TAB'S ROWS AT A TIME (IS13-8). A build (a show, or a repaint that is not view only) builds the
-- shown tab's rows alone; another tab's are built the first time it is selected and kept with that
-- build (`built.rows`), so a reselect, a sort or a filter reuses them. Every tab's label counts from
-- the raw lists (NS.NPCSearchCells.CreatureCounts, QuestCounts: the drops, the quests, the related
-- groups' sizes and so on), the same numbers the rows would have, with no row built. The Related tab's
-- "Drops your quest items" (some 1,500 to 2,200 rows on Winterspring's creatures) is the reason.
--
-- WORLD DROPS (ItemSearch#13). The Drops tab's "World drops" filter, off by default (creatures.worldDrops
-- is its default), decides what is BUILT, not only what is shown: while it is off, NP.CreatureFacts asks
-- the model to leave the world drops out (NS.NPCSearch.IsWorldDrop), so they get no row, no badge (the
-- show's first ones, the pass in view and the Badge sort's fill all read the built rows) and no place in
-- the table; only their count reaches the tab's section note. Flipping the filter is a view click, but
-- its repaint finds the kept facts built the other way (NP.Kept answers nil) and builds afresh, once;
-- every view-only repaint after it reuses that build. The tab label counts the rows built.
--
-- ROW CLICKS go through the window's history (NS.ItemSearchWindow.ShowItem, ShowCreature, ShowQuest):
-- a stock, skin, trained recipe, objective or reward item opens that item; a related creature,
-- a quest giver or a creature objective opens that creature; a quest row opens the quest view. A
-- shift-click on an item row links it in chat (the grid's own).
--
-- THE SELECTED DROP (R7, IR-IS-W3; the run's spec §3.3). A creature's Drops row's click selects it (the
-- grid's selected look) and stays on the creature: the window's verdict panel judges that drop
-- (NP.VerdictItem). The selected row's click opens its item. Until a row is clicked the panel judges
-- the top drop, the best chance (the facts' own order). The selection lasts while the pane's last build
-- is that creature's (a sort, a filter, a tab, or a step to the item and back keeps it); a creature or a
-- quest shown in between forgets it. A selected drop the facts no longer hold (the World drops filter) falls back to the top.
--
-- NEAREST SPAWN (spec §5): the button sets the waypoint at the creature's nearest spawn through the
-- window's pin path (ISW.SetPin: TomTom or Item Search's arrow, the `waypoints` setting); its tooltip
-- names the place and how far it is, or that it is on another continent. Hidden while the window's
-- pins are off, no arrow can draw, or ForeverDB knows no spawn.

NS.NPCSearchPane = NS.NPCSearchPane or {}
local NP   = NS.NPCSearchPane
local NT   = NS.NPCSearchTabs
local NC   = NS.NPCSearchCells
local TABS = NS.ItemSearchTabs
local ISG  = NS.ItemSearchGrid
local C    = NS.Constants
local L    = NS.L

local Compat = NS.Compat
local K = C.WINDOW
local WIN = C.ITEM_SEARCH.WINDOW

NP.NEAREST_W = 120   -- the Nearest spawn button's width

local views = {}        -- [tab] = TABS' view state, for the session
local picked = {}       -- [kind] = the tab picked last, for the session
local built = {}        -- { key, kind, facts, src, me, ctx, counts, rows, nearest }: the last build, for a
                        -- view-only repaint; `rows` holds the tabs built so far (IS13-8)
local reuseNext = false -- the next paint may reuse `built` (a sort, filter, Reset or tab click)
local shownTab          -- the tab on screen now
local badgesLeft        -- the badges the Badge sort's fill still has to read (NS-FIX-9), or nil
local relatedTimer      -- the next-frame read of a shown creature's related groups (PL-R-ItemSearch), or nil
local selected = {}     -- { key, id }: the Drops row clicked (THE SELECTED DROP), its creature's build key

local function TM() return NS.TipMarks end
local function ISW() return NS.ItemSearchWindow end
local function WP() return NS.ItemSearchWaypoint end

-- The table's width: the window's (its frame's, else the size it was given) less the left pane, the
-- margins and the scroll bar's gutter, as the item table's (modules/ItemSearchWindow.lua).
local function tableWidth()
    local f = NP.window
    local w = f and f:GetWidth() or 0
    if type(w) ~= "number" or w <= 0 then w = f and f._w or WIN.WIDTH end
    return math.max(1, w - WIN.LEFT_W - 3 * K.INSET - K.SCROLL_W)
end

local function repaintView()
    reuseNext = true
    ISW().Refresh()
end

-- The Drops tab's start order (window.dropsSort, the Creatures page): its setting's word as the tab's
-- sort key ("value" is the Value column, key perKill; "chance" is the tab's "best", the Sort mark's Chance).
NP.DROPS_SORT = { chance = "best", quality = "quality", value = "perKill", quests = "quests" }

--- A tab's start state: TABS' default, the Drops tab in window.dropsSort's order (a column or extra
--- sort in its first direction) and its World drops filter at creatures.worldDrops. Reset puts this
--- state back.
--- @param tab string
--- @return table
function NP.StartState(tab)
    local st = TABS.DefaultState(tab, { worldDrops = NS.GetSetting("creatures.worldDrops") == true })
    if tab ~= "npcDrops" then return st end
    local key = NP.DROPS_SORT[NS.GetSetting("window.dropsSort")]
    if key and key ~= "best" then st.sort = TABS.NextSort(tab, st.sort, key) end
    return st
end

-- Whether `st` is its tab's start state (Reset hides): the start's sort and every filter at its default.
local function atStart(tab, st)
    local start = NP.StartState(tab)
    if st.sort.col ~= start.sort.col or (st.sort.desc == true) ~= (start.sort.desc == true) then return false end
    for key, v in pairs(start.filters) do
        if (st.filters[key] == true) ~= v then return false end
    end
    return true
end

local function stateOf(tab)
    if not views[tab] then views[tab] = NP.StartState(tab) end
    return views[tab]
end

-- ── the view state ──────────────────────────────────────────────────────────────────────────

--- A creature or quest tab's view state now (the default until a click moves it).
--- @param tab string
--- @return table
function NP.ViewState(tab) return stateOf(tab) end

--- Sort tab `tab` by `key` (a column, an extra sort, or "best"); the same column again flips it.
--- @param tab string
--- @param key string
function NP.SortBy(tab, key)
    local st = stateOf(tab)
    st.sort = TABS.NextSort(tab, st.sort, key)
    repaintView()
end

--- Turn one of tab `tab`'s filters on or off (`on` nil flips it). View only, not saved.
--- @param tab string
--- @param key string
--- @param on boolean|nil
function NP.SetFilter(tab, key, on)
    local st = stateOf(tab)
    if on == nil then on = st.filters[key] ~= true end
    st.filters[key] = on == true
    repaintView()
end

--- Reset tab `tab`: its start order (NP.StartState: "best", the Drops tab window.dropsSort's) and every
--- filter at its default.
--- @param tab string
function NP.ResetView(tab)
    views[tab] = nil
    repaintView()
end

--- Whether the Drops tab shows the world drops now (its World drops filter, ItemSearch#13).
--- @return boolean
function NP.WorldShown() return stateOf("npcDrops").filters.world == true end

--- creatures.worldDrops moved: the Drops tab's World drops filter takes the new value and an open window
--- repaints, building the rows the other way.
function NP.WorldDefault()
    if views.npcDrops then views.npcDrops.filters.world = NS.GetSetting("creatures.worldDrops") == true end
    local W = ISW()
    if W and W.IsShown and W.IsShown() then W.Refresh() end
end

--- The Drops tab restarts from the settings: its kept view state is dropped, so it takes its start state
--- (NP.StartState: window.dropsSort's order, creatures.worldDrops's filter) again, and an open window
--- repaints. A change of window.dropsSort and a profile switch, copy or reset (IS13-R2) land here.
function NP.RestartDrops()
    views.npcDrops = nil
    local W = ISW()
    if W and W.IsShown and W.IsShown() then repaintView() end
end

--- Show tab `key` and remember it as the one picked last for its subject kind.
--- @param key string
function NP.SelectTab(key)
    for kind, order in pairs(NT.ORDER) do
        for _, k in ipairs(order) do if k == key then picked[kind] = key end end
    end
    repaintView()
end

--- The tab on screen now, or nil.
--- @return string|nil
function NP.ShownTab() return shownTab end

--- Forget the last build (the window's test-mode clear; the next paint builds afresh).
function NP.Forget() built = {} end

-- ── building ────────────────────────────────────────────────────────────────────────────────

local function selectLook(tab, on)
    if tab.underline then
        NS.Skin.Text(tab.label, on and "accent" or "is.idle")
        tab.underline:SetShown(on)
    else
        NS.Skin.SetTabSelection(tab, on)
    end
end

local function tabTip(key)
    local def = TABS.DEF[key]
    local t = NP.frame and NP.frame.tabs[key]
    return def.title, TM().Row(L["Rows"], tostring(t and t._count or 0)), TM().Hint(L["Click: show this tab"])
end

local function buildTab(strip, key)
    local tab = CreateFrame("Button", nil, strip)
    tab:SetHeight(K.TAB_H)
    tab.key = key
    tab.label = tab:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    tab.label:SetPoint("CENTER", tab, "CENTER", 0, 0)
    if NS.Skin.IsEnabled() then
        NS.Skin.Tab(tab, { text = tab.label, selected = false })
    else
        tab.underline = tab:CreateTexture(nil, "ARTWORK")
        NS.SkinPaint(tab.underline, function(t) t:SetColorTexture(NS.SkinColor("tab.onLine")) end)
        tab.underline:SetHeight(2)
        tab.underline:SetPoint("BOTTOMLEFT", tab, "BOTTOMLEFT", 8, 0)
        tab.underline:SetPoint("BOTTOMRIGHT", tab, "BOTTOMRIGHT", -8, 0)
    end
    tab:SetScript("OnClick", function() NP.SelectTab(key) end)
    NS.Chrome.AttachTooltip(tab, function() return tabTip(key) end, "chrome")
    tab:Hide()
    return tab
end

local function filterRows(tab)
    local rows = {}
    for _, flt in ipairs(TABS.DEF[tab].filters) do
        rows[#rows + 1] = { value = flt.key, label = flt.label, keepOpen = true,
            selected = function() return stateOf(tab).filters[flt.key] == true end,
            onClick = function() NP.SetFilter(tab, flt.key) end }
    end
    return rows
end

local function sortRows(tab)
    local rows = {}
    for _, ch in ipairs(TABS.SortChoices(tab)) do
        rows[#rows + 1] = { value = ch.key, label = ch.label, radio = true,
            selected = function() return stateOf(tab).sort.col == ch.key end,
            onClick = function() if stateOf(tab).sort.col ~= ch.key then NP.SortBy(tab, ch.key) end end }
    end
    return rows
end

-- The world drops the last build left out, on the Drops tab (ItemSearch#13), else 0.
local function worldLeft(key)
    return key == "npcDrops" and built.facts and built.facts.worldHidden or 0
end

--- The Filter mark's tooltip for tab `tab`: what narrows the rows now.
--- @param tab string|nil
function NP.FilterTip(tab)
    if not tab then return end
    local st, on, left = stateOf(tab), {}, worldLeft(tab)
    for _, flt in ipairs(TABS.DEF[tab].filters) do
        -- a `builtOut` filter that left nothing out is not named, as the funnel (TABS.Narrowed, IS13-R2)
        if (st.filters[flt.key] == true) == flt.narrows and not (flt.builtOut and left <= 0) then
            on[#on + 1] = flt.narrows and flt.label or L["no %s"]:format(flt.label:lower())
        end
    end
    local now = #on > 0 and table.concat(on, ", ") or L["everything"]
    if tab ~= "npcDrops" then
        return L["Filter"], TM().Row(L["Showing"], now), TM().Hint(L["Click: choose what to show; not saved"])
    end
    local floor = NS.ItemSearch.Percent(C.ITEM_SEARCH.DROP_FLOOR)
    return L["Filter"], TM().Row(L["Showing"], now),
        TM().Row(L["World drops"], L["chance unknown or under %s; a quest drop always shows"]:format(floor)),
        TM().Hint(L["Click: choose what to show; not saved"])
end

local function sortTip(tab)
    if not tab then return end
    return L["Sort"], TM().Row(L["Now"], TABS.SortLabel(tab, stateOf(tab).sort)),
        TM().Hint(L["Click: pick an order; a column's title sorts too"])
end

local function resetTip()
    return L["Reset"], TM().Row(L["Puts back"], L["the first order, with no filters"]), TM().Hint(L["Click: reset this tab"])
end

-- The worth figure's tooltip (spec §8: the money range shows here).
local function worthTip(p)
    local facts = p._facts
    if not facts then return end
    if facts.partial then
        return L["Reading ForeverDB..."], TM().Hint(L["This creature's drops, stock and skins fill in when it is done"])
    end
    local out = { L["Worth per kill"] }
    for _, r in ipairs(NC.WorthRows(facts, { coin = Compat.CoinText })) do out[#out + 1] = TM().Row(r[1], r[2]) end
    out[#out + 1] = TM().Hint(L["Drops: each drop's chance times the best of its vendor and auction prices"])
    return unpack(out)
end

local function nearestTip(p)
    local n = p._nearest
    if not n then return end
    return L["Nearest spawn"], TM().Row(L["At"], ("%s %.1f, %.1f"):format(n.zone, n.x * 100, n.y * 100)),
        TM().Row(L["Distance"], NC.NearestText(n) or "–"), TM().Row(L["Arrow"], WP().MethodLabel(WP().Method())),
        TM().Hint(L["Click: set a waypoint"])
end

--- Build the pane's parts under the subject pane `p` of window `f` (`p.worth`, `p.nearest`,
--- `p.tabStrip`, `p.tabs`, `p.section`, `p.grid`), hidden until a creature or quest shows.
--- @param f table the window
--- @param p table the subject pane (modules/ItemSearchSubject.lua's)
function NP.Build(f, p)
    NP.frame, NP.window = p, f
    -- the window hiding ends a creature's badge run (NS-FIX-8) and forgets the items it asked for
    -- (NS-FIX-10: once an item a window show)
    f:HookScript("OnHide", function() NS.NPCSearchBadges.Hidden() end)
    p.nearest = NS.Chrome.TextButton(p, NP.NEAREST_W, "ph:map-pin", L["Nearest spawn"], function()
        if p._nearest then ISW().SetPin(p._nearest, p._title) end
    end)
    p.nearest:SetPoint("TOPRIGHT", p, "TOPRIGHT", 0, 0)
    NS.Chrome.AttachTooltip(p.nearest, function() return nearestTip(p) end, "chrome")
    p.nearest:Hide()
    -- the worth is in the header's facts line (IR-IS-W5): the line's hover lists its parts
    p.worthButton = CreateFrame("Button", nil, p)
    p.worthButton:SetAllPoints(p.line)
    NS.Chrome.AttachTooltip(p.worthButton, function() return worthTip(p) end)
    p.tabStrip = CreateFrame("Frame", nil, p)
    p.tabStrip:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -(WIN.ICON + 10))
    p.tabStrip:SetPoint("RIGHT", p, "RIGHT", 0, 0)
    p.tabStrip:SetHeight(K.TAB_H)
    p.tabs = {}
    for _, order in pairs(NT.ORDER) do
        for _, key in ipairs(order) do p.tabs[key] = buildTab(p.tabStrip, key) end
    end
    p.section = ISG.Header(p, {
        { key = "filter", icon = "ph:funnel", glyph = "Y", tip = function() return NP.FilterTip(shownTab) end,
          onClick = function(self) if shownTab then NS.ContextMenu(self, filterRows(shownTab)) end end },
        { key = "sort", icon = "ph:arrows-down-up", glyph = "=", tip = function() return sortTip(shownTab) end,
          onClick = function(self) if shownTab then NS.ContextMenu(self, sortRows(shownTab)) end end },
        { key = "reset", icon = "reset", glyph = "x", tip = resetTip,
          onClick = function() if shownTab then NP.ResetView(shownTab) end end },
    })
    p.section:SetPoint("TOPLEFT", p.tabStrip, "BOTTOMLEFT", 0, -4)
    p.section:SetPoint("RIGHT", p, "RIGHT", 0, 0)
    p.grid = ISG.Table(p)
    p.grid.frame:SetPoint("TOPLEFT", p.section, "BOTTOMLEFT", 0, -2)
    p.grid.frame:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", 0, 0)
    NP.ShowTabs(p, false)
end

--- Show or hide the tab strip, the section header and the table together.
--- @param p table
--- @param on boolean
function NP.ShowTabs(p, on)
    p.tabStrip:SetShown(on)
    p.section:SetShown(on)
    p.grid.frame:SetShown(on)
end

-- ── the build ───────────────────────────────────────────────────────────────────────────────

local function verdictWord(look)
    if look == "keep" then return L["Keep"] end
    if look == "vendor" or look == "auction" then return NS.ItemSearchAuction.Word(look) end
    if look == "toss" then return L["Toss"] end
    return L["Hold"]
end

local function badgeText(v)
    if type(v) ~= "table" then return nil end
    return NS.NPCSearchTip.BadgeGlyph(v) .. verdictWord(NS.ItemSearchAuction.Look(v))
end

--- The player now, for the rows: NS.NPCSearch.Me's (race, class, faction, known spells, quest
--- states) with NS.ItemSearch.Me's zone, continent and spots.
--- @return table
function NP.Me()
    local me = NS.NPCSearch.Me({ badge = false })
    return NS.ItemSearch.Me(nil, me)
end

--- The rows' context (modules/NPCSearchCells.lua's header): ForeverDB's reads only once loaded.
--- @param me table
--- @param related table|nil
--- @return table
function NP.Context(me, related)
    local loaded = NS.ItemSearch.State() == "loaded"
    -- the Skinned into and Rewards tabs' Verdict (IR-IS-W5): their few items' badges, worked out when the
    -- tab is first built, with the window's scratch (`window`: an uncached item is asked for, THE UNCACHED)
    local scratch = { window = true }
    return {
        spots = loaded and me.spots or nil, mapName = Compat.MapName, coin = Compat.CoinText,
        yards = WP().Yards, badgeText = badgeText,
        badge = loaded and function(id) return NS.NPCSearchBadges.Badge(id, scratch) end or nil,
        quest = loaded and NS.NPCSearch.Quest or nil, related = related,
    }
end

-- A new build for `subject`: the player and the rows' context read now and kept for the tabs built
-- later, every tab's count (no row built yet: rowsOf builds a tab's when it is shown, IS13-8).
local function buildFor(subject, facts)
    local me = NP.Me()
    local out = { key = subject.kind .. ":" .. subject.id, kind = subject.kind, id = subject.id, facts = facts,
        me = me, rows = {} }
    if subject.kind == "npc" then
        local loaded = NS.ItemSearch.State() == "loaded"
        -- the related groups (kept per creature for the session): kept ones now; else the tab reads
        -- "Related ..." and NP.ReadRelated reads them on the next frame, never in the show's
        local related = loaded and NS.NPCSearch.RelatedKept(subject.id) or nil
        out.relatedPending = loaded and related == nil or nil
        out.ctx = NP.Context(me, related)
        out.src = facts.npc and facts or nil
        out.counts = NC.CreatureCounts(out.src, out.ctx)
        out.nearest = loaded and NC.Nearest(out.ctx.spots and out.ctx.spots("npc", subject.id), me, out.ctx) or nil
    else
        out.ctx = NP.Context(me, nil)
        out.src = facts.title and facts or nil
        out.counts = NC.QuestCounts(out.src)
    end
    return out
end

local function cancelRelated()
    if relatedTimer then relatedTimer:Cancel(); relatedTimer = nil end
end

local paintTabs, tabsFor

--- The shown creature's related groups, read now (the next frame's handle a show armed): kept per
--- creature, the build's Related count filled and its rows built afresh on their next ask. Only the
--- tab strip repaints while another tab shows; the Related tab shown (pending) repaints the window as a
--- view-only repaint. Nothing when the window shows another subject by now.
--- @param key string the build's key (`npc:<id>`)
function NP.ReadRelated(key)
    relatedTimer = nil
    if built.key ~= key or not built.relatedPending then return end
    local related = NS.NPCSearch.RelatedOf(built.id)
    built.relatedPending = nil
    built.ctx.related = related
    built.counts.npcRelated = NC.CreatureCounts(built.src, built.ctx).npcRelated
    built.rows.npcRelated = nil
    local W, p = ISW(), NP.frame
    if not (W.IsShown() and p and p:IsShown()) then return end
    if shownTab ~= "npcRelated" and shownTab ~= nil then return paintTabs(p, tabsFor(), shownTab) end
    reuseNext = true
    W.Refresh()
end

local function armRelated()
    cancelRelated()
    local key = built.key
    relatedTimer = C_Timer.NewTimer(0, function() NP.ReadRelated(key) end)
end

NS.STAND_DOWN[#NS.STAND_DOWN + 1] = cancelRelated

-- Tab `key`'s rows in the last build, built now on its first ask (IS13-8) and kept with the build.
local function rowsOf(key)
    local rows = built.rows[key]
    if rows then return rows end
    if key == "npcRelated" and built.relatedPending then return {} end   -- read on the next frame
    if built.kind == "npc" then
        rows = NC.CreatureTab(key, built.src, built.me, built.ctx)
    else
        rows = NC.QuestTab(key, built.src, built.me, built.ctx)
    end
    built.rows[key] = rows
    return rows
end

-- Each tab's count for its label: its rows' when built, else the build's count from the raw lists.
local function tabCounts()
    local out = {}
    for key, n in pairs(built.counts or {}) do out[key] = built.rows[key] and #built.rows[key] or n end
    return out
end

--- The creature's facts for the window: every quest kept (the other faction's marked `other`, the
--- Quests tab's filter hides them), the repeatables grouped, the world drops left out unless the Drops
--- tab's filter shows them (NP.WorldShown, ItemSearch#13), every drop kept with its badge or marked
--- `badgePending` (at most C.ITEM_SEARCH.BADGE_STEP.FIRST badges worked out now, within SHOW_BUDGET
--- ms, the kept ones read; NS.NPCSearchBadges' pass works out the rest as their rows come into view,
--- NS-FIX-9). No Still need: the window draws none.
--- @param npcID number
--- @return table|nil
function NP.CreatureFacts(npcID)
    if NS.ItemSearch.State() ~= "loaded" then NS.NPCSearchBadges.Cancel(); return nil end
    local B = C.ITEM_SEARCH.BADGE_STEP
    return NS.NPCSearch.Get(npcID, { otherFaction = true, order = "chance", stillNeed = false,
        worldDrops = NP.WorldShown(), badgeNow = B.FIRST, badgeBudget = B.SHOW_BUDGET })
end

-- The pending drops of the Drops tab's rows `rows` from `first` to `last`, their item ids in order.
local function pendingIn(rows, first, last)
    local drops, out = built.facts and built.facts.drops or {}, {}
    for i = first, last do
        local d = rows[i] and drops[rows[i].best]
        if d and d.badgePending then out[#out + 1] = d.id end
    end
    return out
end

--- The table painted its rows in view (ISG.PaintTable's or a scroll's `onView`, NS-FIX-9): on a
--- creature's Drops tab, the pending badges of the rows on screen (`first` to `last`, ISG.ViewRange's
--- without the buffer: a painted row just off screen waits, NS-FIX-9 review) go to
--- NS.NPCSearchBadges' pass, in the view's order, and every pending one while the tab is sorted by
--- Badge (the sort needs them all); on any other tab the pass wants nothing.
--- @param key string the tab
--- @param t table the grid (`t.rows` the view)
--- @param first number the first row on screen
--- @param last number the last row on screen
function NP.InView(key, t, first, last)
    local NB = NS.NPCSearchBadges
    if not (key == "npcDrops" and built.kind == "npc" and built.facts) then return NB.Want(nil) end
    local fill = stateOf(key).sort.col == "badge" and pendingIn(t.rows, 1, #t.rows) or nil
    NB.Want(built.id, pendingIn(t.rows, first, last), fill)
end

--- Items NS.NPCSearchBadges asked the client for came in (`items`, a set of item ids, a frame's
--- arrivals at once, NS-FIX-10): when the Drops tab of creature `npcID` is on screen, the arrived drops
--- still pending go to the badge pass, which works them out and lands them in place (NP.BadgesLanded:
--- no re-sort, no window repaint), wherever their rows now sit: only rows that were on screen asked,
--- so these are few, and under the Badge sort a pending one sits last, off screen (NS-FIX-10 review).
--- The fill, if any, is left as it is. Answers how many were handed on (0: nothing done).
--- @param npcID number
--- @param items table
--- @return number
function NP.Arrived(npcID, items)
    if not (built.key == "npc:" .. tostring(npcID) and built.facts and shownTab == "npcDrops") then return 0 end
    local ids, seen = {}, {}
    for _, d in ipairs(built.facts.drops or {}) do
        if d.badgePending and items[d.id] and not seen[d.id] then
            seen[d.id] = true
            ids[#ids + 1] = d.id
        end
    end
    if #ids > 0 then NS.NPCSearchBadges.Want(built.id, ids, nil, true) end
    return #ids
end

-- The built Drops rows by item id (made once per build, for the badges' landing; nothing while the Drops
-- tab's rows are not built, IS13-8).
local function dropRowsByItem()
    if built.byItem then return built.byItem end
    local drops = built.rows and built.rows.npcDrops
    if not drops then return {} end
    local out = {}
    for _, row in ipairs(drops) do
        local list = out[row.itemID]
        if not list then list = {}; out[row.itemID] = list end
        list[#list + 1] = row
    end
    built.byItem = out
    return out
end

--- Badges worked out by NS.NPCSearchBadges' pass for creature `npcID` (`{ { id, answer } }`): when the
--- last build is that creature's, each drop takes its badge in place (the cell and the Badge sort
--- key) and the rows in view among them repaint where they stand (nothing is sorted or rebuilt).
--- @param npcID number
--- @param landed table
function NP.BadgesLanded(npcID, landed)
    if not (built.key == "npc:" .. tostring(npcID) and built.rows and built.facts) then return end
    local drops, ctx, byItem, changed = built.facts.drops or {}, { badgeText = badgeText }, dropRowsByItem(), {}
    for _, l in ipairs(landed) do
        for _, row in ipairs(byItem[l.id] or {}) do
            local d = drops[row.best]
            if d and d.badgePending then
                d.badge, d.badgePending = l.answer, nil
                row.cells.badge, row.sort.badge = NC.DropBadge(d, ctx)
                changed[row] = true
            end
        end
    end
    local p = NP.frame
    if p and p.grid and shownTab == "npcDrops" and next(changed) then ISG.RepaintRows(p.grid, changed) end
end

--- The Badge sort's fill ended for creature `npcID` (modules/NPCSearchBadges.lua): the Drops tab sorts
--- once more, view only, now that every badge is in.
--- @param npcID number
function NP.BadgesIn(npcID)
    if built.key == "npc:" .. tostring(npcID) then repaintView() end
end

-- The section header's note for tab `key`: the fill's progress on the Drops tab while it runs, else the
-- sort note; on the Drops tab " · N world drops hidden" after either while the build left any out
-- (ItemSearch#13).
local function noteText(key)
    if key == "npcRelated" and built.relatedPending then return L["Reading ForeverDB..."] end
    local text = (key == "npcDrops" and badgesLeft) and L["Reading badges: %d left"]:format(badgesLeft)
        or L["sorted: %s"]:format(TABS.SortLabel(key, stateOf(key).sort))
    local hidden = worldLeft(key)
    if hidden == 1 then return text .. " · " .. L["1 world drop hidden"] end
    if hidden > 1 then return text .. " · " .. L["%d world drops hidden"]:format(hidden) end
    return text
end

--- The fill's progress on the Drops tab's section header: "Reading badges: n left" in place of the
--- sort note, muted, while `n` is a number; the sort note again for nil. The world drops' count stays.
--- @param n number|nil
function NP.BadgeNote(n)
    badgesLeft = n
    local p = NP.frame
    if not (p and p.section and shownTab == "npcDrops") then return end
    p.section.note:SetText(noteText(shownTab))
end

-- ── painting ────────────────────────────────────────────────────────────────────────────────

paintTabs = function(p, tabs, active)
    for _, tab in pairs(p.tabs) do tab:Hide() end
    local x = 0
    for _, t in ipairs(tabs) do
        local tab = p.tabs[t.key]
        tab._count = t.count
        tab.label:SetText(t.pending and ("%s ..."):format(t.title) or ("%s %d"):format(t.title, t.count))
        local w = math.max(96, math.floor((tab.label:GetStringWidth() or 0) + 28))
        tab:SetWidth(w)
        tab:ClearAllPoints()
        tab:SetPoint("LEFT", p.tabStrip, "LEFT", x, 0)
        x = x + w + K.TAB_GAP
        selectLook(tab, t.key == active)
        tab:Show()
    end
end

-- The last build's tabs with their counts; "Related ..." beside a creature's other tabs while its
-- related groups wait for their read (a creature with none shows no lone pending tab).
tabsFor = function()
    local hidden = built.facts and built.facts.worldHidden or 0
    local tabs = NT.Tabs(tabCounts(), built.kind, { npcDrops = built.kind == "npc" and hidden or 0 })
    if built.relatedPending and #tabs > 0 then NT.PendingTab(tabs, "npcRelated") end
    return tabs
end

-- The drop the verdict panel judges for the last build when it is creature `key`'s: the selected one
-- while the facts still hold it, else the top drop (THE SELECTED DROP); nil without a drop.
local function verdictDrop(key)
    if not (built.key == key and built.kind == "npc" and type(built.facts) == "table") then return nil end
    local drops = built.facts.drops
    if type(drops) ~= "table" or not drops[1] then return nil end
    if selected.key == key and selected.id then
        for _, d in ipairs(drops) do
            if d.id == selected.id then return d.id end
        end
    end
    return drops[1].id
end

--- The item the window's verdict panel judges on creature `subject` (R7): the Drops row clicked, else
--- the top drop; nil for a quest, a creature not built yet or one with no drop.
--- @param subject table|nil `{ kind, id }`
--- @return number|nil
function NP.VerdictItem(subject)
    if not (subject and subject.kind == "npc") then return nil end
    return verdictDrop("npc:" .. tostring(subject.id))
end

--- Select creature drop row `r` (a Drops row's first click, R7): its rows in view repaint with the
--- selected look and the window's verdict panel judges its item; the creature stays shown.
--- @param r table an ISG row's data (`itemID`)
function NP.SelectDrop(r)
    if not (r and r.itemID and built.kind == "npc") then return end
    selected = { key = built.key, id = r.itemID }
    local p, W = NP.frame, ISW()
    if p and p.grid then ISG.RepaintRows(p.grid) end
    if W.IsShown() then NS.ItemSearchVerdictPanel.Paint(W.Frame(), W.VerdictItem(), NS.Rows.Metrics()) end
end

local function isSelected(r)
    return selected.key == built.key and r.itemID == selected.id
end

local function tableOpts(tab, st, m)
    local W, o = ISW(), ISW().Options()
    local drops = tab == "npcDrops" and built.kind == "npc"
    return {
        metrics = m, sort = st.sort, onSort = function(key) NP.SortBy(tab, key) end,
        barColor = function() return W.BarColor(o) end,
        canPin = function(spot) return o.pins and type(spot.map) == "number" and WP().Method() or nil end,
        questMark = function(status) return NS.ItemSearchTip.QuestMark(status, C.ITEM_SEARCH.MARK_SIZE) end,
        onPin = function(spot, title) W.SetPin(spot, title) end,
        onOpen = function(id) W.ShowItem(id) end, onOpenNPC = function(id) W.ShowCreature(id) end,
        onOpenQuest = function(id) W.ShowQuest(id) end,
        onSelect = drops and NP.SelectDrop or nil, isSelected = drops and isSelected or nil,
        empty = L["No rows match these filters."],
        onView = function(t, first, last) NP.InView(tab, t, first, last) end,
    }
end

local function paintTable(p, key, rows, m)
    local st = stateOf(key)
    local view = TABS.View(key, rows, st)
    NS.Timing.Sub("sort")
    local def = TABS.DEF[key]
    ISG.PaintHeader(p.section, {
        title = def.title, count = TABS.CountText(key, #view, #rows), note = noteText(key),
        marks = { filter = { shown = #def.filters > 0, badge = TABS.Narrowed(key, st, worldLeft(key)) }, sort = { shown = true },
            reset = { shown = not atStart(key, st) } },
    })
    NS.Timing.Sub("section")
    local w = tableWidth()
    p.grid._w = w
    ISG.PaintTable(p.grid, key, view, w, tableOpts(key, st, m))
    NS.Timing.Sub("table")
end

--- The worth's words in the creature header's facts line (IR-IS-W5, spec §3.5: "Worth per kill" moves
--- into the one facts line, the buttons alone on the right): "Worth per kill: <money>", "Reading
--- ForeverDB..." while the creature indexes still build (NS-FIX-3's stepper: its drops, stock and skins
--- are not in yet, so a worth from them would be wrong; the stepper's finish repaints with the real
--- figure), nil for nothing to say.
--- @param facts table|nil a creature's facts
--- @return string|nil
function NP.WorthText(facts)
    if type(facts) ~= "table" then return nil end
    if facts.partial then return L["Reading ForeverDB..."] end
    return NC.WorthText(facts.worth, { coin = Compat.CoinText })
end

local function paintHeader(p, b)
    local facts = b.facts or {}
    p._facts, p._nearest = b.kind == "npc" and facts or nil, b.nearest
    p._title = facts.npc and facts.npc.name or nil
    p.worthButton:SetShown(b.kind == "npc" and NP.WorthText(facts) ~= nil)
    local pins = ISW().Options().pins
    p.nearest:SetShown(b.nearest ~= nil and pins and WP().Method() ~= nil)
end

--- Paint the pane's tabs for `subject` (a creature or a quest) from `facts` (what the header drew:
--- NP.CreatureFacts' or NS.NPCSearch.Quest's, or `{ id }` before ForeverDB). `reuse` (the window's
--- view-only repaint) keeps the last build when it is this subject's.
--- @param p table the subject pane
--- @param subject table `{ kind, id }`
--- @param facts table
--- @param m table NS.Rows.Metrics'
--- @param reuse boolean|nil
function NP.Paint(p, subject, facts, m, reuse)
    reuse = reuse or reuseNext
    reuseNext = false
    local key = subject.kind .. ":" .. subject.id
    -- a creature's facts built afresh (the World drops filter flipped: NP.Kept answered nil) build afresh
    local same = subject.kind ~= "npc" or built.facts == facts
    if not (reuse and built.key == key and built.rows and same) then
        if built.key ~= key then selected = {} end   -- another subject: its own top drop (THE SELECTED DROP)
        built = buildFor(subject, facts)
        if built.relatedPending then armRelated() else cancelRelated() end
    end
    local tabs = tabsFor()
    local tab = TABS.Pick(tabs, picked[subject.kind])
    local rows = tab and rowsOf(tab)   -- the shown tab's rows alone (IS13-8)
    NS.Timing.Sub("rows")   -- the window show's paint parts (NS-DBG-2)
    paintHeader(p, built)
    NS.Timing.Sub("header")
    shownTab = tab
    NP.ShowTabs(p, tab ~= nil)
    if not tab then return end
    paintTabs(p, tabs, tab)
    NS.Timing.Sub("tabs")
    paintTable(p, tab, rows, m)
end

--- The facts the last paint drew from (the window's header reuses them on a view-only repaint), when
--- they are `subject`'s and, for a creature, were built with the world drops as the Drops tab's filter
--- now asks (ItemSearch#13: else nil, and the repaint builds afresh).
--- @param subject table
--- @return table|nil
function NP.Kept(subject)
    if built.key ~= subject.kind .. ":" .. subject.id then return nil end
    local f = built.facts
    if subject.kind == "npc" and type(f) == "table" and f.worldShown ~= nil and f.worldShown ~= NP.WorldShown() then
        return nil
    end
    return f
end

--- Whether the next paint reuses the last build (a sort, filter, Reset or tab click).
--- @return boolean
function NP.ReusePending() return reuseNext end

--- While the window is being sized: lay the table's columns across the pane's new width.
--- @param p table|nil
--- @param rowH number
function NP.Relayout(p, rowH)
    if not (p and p.grid and p:IsShown()) then return end
    local w = tableWidth()
    if p.grid._w == w then return end
    p.grid._w = w
    ISG.Relayout(p.grid, w, rowH)
end

--- The table's rows on screen now (ISG rows), for the tests.
--- @return table
function NP.TableRows()
    local p = NP.frame
    if not (p and p.grid) then return {} end
    return ISG.Rows(p.grid)
end
