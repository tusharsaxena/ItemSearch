local _, NS = ...
-- modules/ItemSearchGroups.lua — the window's left pane as search tabs (NPC Search, ItemSearch#10; the
-- tabs are R6 of the Item Search redesign, Ka0sAddonsCommonTasks docs/2026-12-21-IS_REDESIGN_LK140/03_SPEC.md
-- §3.2, LibKa0s#156): the frame edge that lays out the tab strip under the search box and the open
-- tab's matches, over the pure groups of modules/ItemSearchBrowse.lua. modules/ItemSearchWindowSearch.lua
-- owns the search; modules/ItemSearchWindow.lua owns the subject; this file draws.
--
-- THE TABS. `Items n | NPCs n | Quests n` under the search box, each tab's count its search's rows (the
-- word alone until that search ran). A tab with no rows is dimmed and still takes a click. A tab whose
-- search is switched off (window.searchItems, searchNPCs, searchQuests) is not drawn, and the others
-- share the width. The open tab is kept for the session (GR.OpenTab); the search picks it on a new
-- query (NS.ItemSearchBrowse.PickTab).
--
-- THE LIST. The open tab's matches alone, under the window's "Matches · n" header (its Sort mark sorts
-- the open tab). An item row is the grid's match row (ISG.MatchRow, the item's game tooltip, a
-- shift-click links it); a creature or quest row is this file's, in the same look (the stripe, the
-- hover wash, the selected wash and edge on the subject the right pane shows), its icon a paw print or
-- a scroll, its name, and on its right a creature's level range or a quest's level; its tooltip names
-- it, and a click shows it.
--
-- THE SORTS. Each tab's Sort picks Best match, Name or the group's id, for the session. The items'
-- order is the window's (ISW.SortMatches); the creatures' and the quests' are kept here.

NS.ItemSearchGroups = NS.ItemSearchGroups or {}
local GR  = NS.ItemSearchGroups
local B   = NS.ItemSearchBrowse
local ISG = NS.ItemSearchGrid
local ISV = NS.ItemSearchView
local L   = NS.L

GR.ICON = { creatures = "ph:paw-print", quests = "ph:scroll" }
-- A dimmed tab's (no rows) label alpha.
GR.DIM_ALPHA = 0.45

local sorts = { creatures = "best", quests = "best" }
local openTab = "items"

local function TM() return NS.TipMarks end

--- A group's Sort for the session ("best", "name" or "id"); the items' is the window's.
--- @param group string "creatures" | "quests"
--- @return string
function GR.SortOf(group) return sorts[group] or "best" end

--- Set a creature or quest group's Sort.
--- @param group string
--- @param mode string
function GR.SetSort(group, mode)
    if sorts[group] then sorts[group] = ISV.MATCH_SORT_LABEL[mode] and mode or "best" end
end

--- The open search tab ("items", "creatures" or "quests"), kept for the session.
--- @return string
function GR.OpenTab() return openTab end

--- Open a search tab (a click, the search's pick). Answers whether it moved.
--- @param group string
--- @return boolean
function GR.SetOpenTab(group)
    if not B.KIND[group] or group == openTab then return false end
    openTab = group
    return true
end

--- The session's tab state back to its start (test mode's end).
function GR.Reset()
    sorts = { creatures = "best", quests = "best" }
    openTab = "items"
end

-- ── a creature or quest row ─────────────────────────────────────────────────────────────────

local function cellText(parent)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    NS.Skin.Font(fs)
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
    return fs
end

local function paintSelected(row)
    local r, g, b = NS.SelectedColor()
    if r then
        row.selected:SetColorTexture(r, g, b, ISG.SEL_ALPHA)
        row.edge:SetColorTexture(r, g, b)
    end
end

--- A row's tooltip: its name, its level, a creature's title, the click.
--- @param row table
--- @return string title, string... lines
function GR.RowTip(row)
    local r, group = row._r, row.group
    if not r then return end
    local out = { B.NameText(group, r) }
    if type(r.subname) == "string" and r.subname ~= "" then out[#out + 1] = TM().Row(L["Title"], r.subname) end
    local level = B.RightText(group, r)
    if level then out[#out + 1] = TM().Row(L["Level"], level) end
    out[#out + 1] = TM().Row(L["Id"], tostring(r.id))
    out[#out + 1] = TM().Hint(group == "quests" and L["Click: show this quest"] or L["Click: show this creature"])
    return unpack(out)
end

local function newRow(parent)
    local row = CreateFrame("Button", nil, parent)
    row.tipRow = true
    row.stripe = row:CreateTexture(nil, "BACKGROUND")
    row.stripe:SetAllPoints(row)
    NS.SkinPaint(row.stripe, function(t) t:SetColorTexture(NS.SkinColor("list.stripe")) end)
    row.selected = row:CreateTexture(nil, "BACKGROUND")
    row.selected:SetAllPoints(row)
    row.edge = row:CreateTexture(nil, "ARTWORK")
    row.edge:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
    row.edge:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 0)
    row.edge:SetWidth(ISG.SEL_EDGE)
    NS.SkinPaint(row, paintSelected)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetPoint("LEFT", row, "LEFT", 4, 0)
    NS.SkinPaint(row.icon, function(t) t:SetVertexColor(NS.SkinColor("icon.tint")) end)
    row.cells = { name = { text = cellText(row) }, right = { text = cellText(row) } }
    row.cells.right.text:SetJustifyH("RIGHT")
    NS.Chrome.AttachTooltip(row, function() return GR.RowTip(row) end)
    NS.Rows.HoverWash(row)
    row:SetScript("OnClick", function(self)
        if self._open then self._open(B.KIND[self.group], self._r.id) end
    end)
    return row
end

--- Paint a creature or quest row: `r` its match, `i` its place, `selected` the right pane shows it.
function GR.PaintRow(row, group, r, i, width, h, selected, m)
    row.group, row._r, row.subjectID = group, r, r.id
    row.stripe:SetShown(i % 2 == 0)
    row.selected:SetShown(selected)
    row.edge:SetShown(selected)
    row.isSelected = selected
    NS.Rows.ApplyRowFont(row, m.fontSize, m.font)
    local iconSize = math.max(8, h - 4)
    row.icon:SetSize(iconSize, iconSize)
    row.icon:SetTexture(NS.Icon(GR.ICON[group]))
    local rightW = 56
    local name, right = row.cells.name.text, row.cells.right.text
    name:ClearAllPoints()
    name:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
    name:SetSize(math.max(1, width - iconSize - rightW - 18), h)
    name:SetText(B.NameText(group, r))
    NS.Rows.SetTone(name, "plain")
    right:ClearAllPoints()
    right:SetPoint("RIGHT", row, "RIGHT", -4, 0)
    right:SetSize(rightW, h)
    right:SetText(B.RightText(group, r) or "")
    NS.Rows.SetTone(right, "muted")
end

-- ── the tab strip ───────────────────────────────────────────────────────────────────────────

-- Moves on each skin switch, so the strip paints again in the new look.
local looks = 0
if NS.Skin and NS.Skin.OnLooksChanged then NS.Skin.OnLooksChanged(function() looks = looks + 1 end) end

local function selectTab(tab, on)
    if tab.underline then
        NS.Skin.Text(tab.label, on and "accent" or "is.idle")
        tab.underline:SetShown(on)
    else
        NS.Skin.SetTabSelection(tab, on)
    end
end

local function newTab(strip, group, onClick)
    local tab = CreateFrame("Button", nil, strip)
    tab.group = group
    tab.label = tab:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    tab.label:SetPoint("CENTER", tab, "CENTER", 0, 0)
    tab.label:SetWordWrap(false)
    if NS.Skin.IsEnabled() then
        NS.Skin.Tab(tab, { text = tab.label, selected = false })
    else
        tab.underline = tab:CreateTexture(nil, "ARTWORK")
        NS.SkinPaint(tab.underline, function(t) t:SetColorTexture(NS.SkinColor("tab.onLine")) end)
        tab.underline:SetHeight(2)
        tab.underline:SetPoint("BOTTOMLEFT", tab, "BOTTOMLEFT", 4, 0)
        tab.underline:SetPoint("BOTTOMRIGHT", tab, "BOTTOMRIGHT", -4, 0)
    end
    tab:SetScript("OnClick", function() onClick(group) end)
    NS.Chrome.AttachTooltip(tab, function()
        local n = tab._count
        return B.TAB_TITLE[group], TM().Row(L["Matches"], n and tostring(n) or "-"),
            TM().Hint(L["Click: list these matches"])
    end, "chrome")
    return tab
end

--- Build the tab strip (`f.searchTabs`, one tab per group in `f.searchTabs.tabs`) under `anchor`.
--- `onClick(group)`: a tab's click.
--- @param f table the window
--- @param anchor table
--- @param width number
--- @param onClick function
function GR.BuildTabs(f, anchor, width, onClick)
    local T = NS.Constants.ITEM_SEARCH.WINDOW.SEARCH_TABS
    local strip = CreateFrame("Frame", nil, f)
    strip:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -T.TOP)
    strip:SetSize(width, T.H)
    strip.tabs = {}
    for _, group in ipairs(B.GROUPS) do strip.tabs[group] = newTab(strip, group, onClick) end
    f.searchTabs = strip
end

--- Paint the tab strip: `counts[group]` a group's rows (nil before its search ran, false while its
--- search is switched off: no tab), the open tab selected, a tab with no rows dimmed.
--- @param f table the window
--- @param counts table
function GR.PaintTabs(f, counts)
    local strip = f.searchTabs
    if not strip then return end
    -- painted from the same counts, tab, width and skin already: left as it is (a repaint's frame)
    local key = ("%s|%s|%s|%s|%s|%d|%d"):format(openTab, tostring(counts.items), tostring(counts.creatures),
        tostring(counts.quests), tostring(strip:GetWidth()), looks, NS.Skin.IsEnabled() and 1 or 0)
    if strip._stamp == key then return end
    strip._stamp = key
    local shown = {}
    for _, group in ipairs(B.GROUPS) do
        if counts[group] ~= false then shown[#shown + 1] = group end
    end
    local w = math.floor(strip:GetWidth() / math.max(1, #shown))
    for _, tab in pairs(strip.tabs) do tab:Hide() end
    for i, group in ipairs(shown) do
        local tab, n = strip.tabs[group], counts[group]
        tab._count = n
        tab.label:SetText(B.TabLabel(group, n))
        tab.label:SetAlpha(n == 0 and GR.DIM_ALPHA or 1)
        tab:ClearAllPoints()
        tab:SetPoint("TOPLEFT", strip, "TOPLEFT", (i - 1) * w, 0)
        tab:SetSize(w, strip:GetHeight())
        selectTab(tab, group == openTab)
        tab:Show()
    end
end

-- ── the list ────────────────────────────────────────────────────────────────────────────────

--- Lay the open tab's matches out: `lists` `{ items, creatures, quests }`, each already in its Sort.
--- `o`: `{ group, metrics, width, subject = { kind, id } | nil, newItemRow(), open(kind, id) }`
--- (`group` the open tab, GR.OpenTab's by default). Answers how many matches it lists.
--- @param f table the window
--- @param lists table
--- @param o table
--- @return number total
function GR.Paint(f, lists, o)
    f.groupPool = f.groupPool or NS.Pool.New()
    NS.Pool.ReleaseAll(f.matchPool)
    NS.Pool.ReleaseAll(f.groupPool)
    local m, w = o.metrics, o.width
    local h = m.height
    local group = o.group or openTab
    local sub = o.subject or {}
    local rows = lists[group] or {}
    local y = 0
    for i, r in ipairs(rows) do
        local row
        local selected = sub.kind == B.KIND[group] and sub.id == r.id
        if group == "items" then
            row = NS.Pool.Acquire(f.matchPool, o.newItemRow)
            ISG.PaintMatch(row, r, i, w, h, selected, m)
        else
            row = NS.Pool.Acquire(f.groupPool, function() return newRow(f.matchContent) end)
            row._open = o.open
            GR.PaintRow(row, group, r, i, w, h, selected, m)
        end
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", f.matchContent, "TOPLEFT", 0, -y)
        row:SetSize(w, h)
        y = y + h
    end
    f.matchContent:SetSize(w, math.max(1, y))
    return #rows
end

--- The creature and quest rows the list draws now, in order (for the tests).
--- @param f table|nil
--- @return table
function GR.Rows(f)
    local out = {}
    for i, row in ipairs(f and f.groupPool and f.groupPool.active or {}) do out[i] = row end
    return out
end
