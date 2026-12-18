local _, NS = ...
-- modules/ItemSearchGroups.lua — the window's left pane as groups (NPC Search, ItemSearch#10; the run's
-- spec, Ka0sAddonsCommonTasks docs/2026-12-18-NPC_SEARCH/03_SPEC.md §5, mockup board NPCWindow): the
-- frame edge that lays the matches out under "Items · n", "Creatures · n" and "Quests · n", over the
-- pure groups of modules/ItemSearchBrowse.lua. modules/ItemSearchWindow.lua owns the search, the
-- subject and the items' Sort; this file draws.
--
-- THE LIST. While a creature or quest group has rows (NS.ItemSearchBrowse.Grouped), each group with
-- rows gets a section header in the list, the grid's own (ISG.Header: the band, the title, the count,
-- the sort in force at the right and the Sort mark), with a caret before the title: a click on the
-- title folds the group's rows away and back (for the session, never saved). Without one, the list is
-- the item matches alone, under the window's "Matches · n" header, as it always was. An item row is
-- the grid's match row (ISG.MatchRow, the item's game tooltip, a shift-click links it); a creature or
-- quest row is this file's, in the same look (the stripe, the hover wash, the selected wash and
-- edge on the subject the right pane shows), its icon a paw print or a scroll, its name, and on its
-- right a creature's level range or a quest's level; its tooltip names it, and a click shows it.
--
-- THE SORTS. Each group's Sort mark picks Best match, Name or the group's id, for the session. The
-- items' order is the window's (ISW.SortMatches, the "Matches" header's mark too); the creatures' and
-- the quests' are kept here.

NS.ItemSearchGroups = NS.ItemSearchGroups or {}
local GR  = NS.ItemSearchGroups
local B   = NS.ItemSearchBrowse
local ISG = NS.ItemSearchGrid
local ISV = NS.ItemSearchView
local L   = NS.L

GR.ICON = { creatures = "ph:paw-print", quests = "ph:scroll" }
GR.CARET = { open = "ph:caret-down", folded = "ph:caret-right" }
GR.CARET_SIZE = 10

local sorts = { creatures = "best", quests = "best" }
local folded = {}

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

--- Whether a group's rows are folded away.
--- @param group string
--- @return boolean
function GR.IsFolded(group) return folded[group] == true end

--- Fold a group's rows away, or back (`on` nil flips it).
--- @param group string
--- @param on boolean|nil
function GR.SetFolded(group, on)
    if on == nil then on = not folded[group] end
    folded[group] = on == true
end

--- The session's group state back to its start (test mode's end).
function GR.Reset()
    sorts = { creatures = "best", quests = "best" }
    folded = {}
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

-- ── a group's header ────────────────────────────────────────────────────────────────────────

local function sortRows(f, group)
    local o = f.groupOpts or {}
    local rows = {}
    for _, key in ipairs(ISV.MATCH_SORTS) do
        rows[#rows + 1] = { value = key, label = B.SORT_LABEL[group][key], radio = true,
            selected = function() return (o.sortOf and o.sortOf(group)) == key end,
            onClick = function() if o.onSort then o.onSort(group, key) end end }
    end
    return rows
end

local function head(f, group)
    f.groupHeads = f.groupHeads or {}
    local h = f.groupHeads[group]
    if h then return h end
    h = ISG.Header(f.matchContent, {
        { key = "sort", icon = "ph:arrows-down-up", glyph = "=",
          onClick = function(self) NS.ContextMenu(self, sortRows(f, group)) end,
          tip = function()
              local o = f.groupOpts or {}
              local now = o.sortOf and B.SORT_LABEL[group][o.sortOf(group)] or ""
              return L["Sort the matches"], TM().Row(L["Now"], now), TM().Hint(L["Click: pick an order"])
          end },
    })
    h.group = group
    h.caret = h:CreateTexture(nil, "OVERLAY")
    h.caret:SetSize(GR.CARET_SIZE, GR.CARET_SIZE)
    h.caret:SetPoint("LEFT", h, "LEFT", 4, 0)
    NS.SkinPaint(h.caret, function(t) t:SetVertexColor(NS.SkinColor(ISG.HEADER_TEXT)) end)
    h.title:ClearAllPoints()
    h.title:SetPoint("LEFT", h.caret, "RIGHT", 3, 0)
    h.foldButton = CreateFrame("Button", nil, h)
    h.foldButton:SetPoint("TOPLEFT", h, "TOPLEFT", 0, 0)
    h.foldButton:SetPoint("BOTTOMRIGHT", h.count, "BOTTOMRIGHT", 4, -4)
    h.foldButton:SetScript("OnClick", function()
        GR.SetFolded(group)
        local o = f.groupOpts
        if o and o.onChange then o.onChange() end
    end)
    NS.Chrome.AttachTooltip(h.foldButton, function()
        return B.TITLE[group], TM().Hint(GR.IsFolded(group) and L["Click: show these matches"]
            or L["Click: fold these matches away"])
    end, "chrome")
    f.groupHeads[group] = h
    return h
end

local function paintHead(h, group, n, sortLabel, width, y)
    h:ClearAllPoints()
    h:SetPoint("TOPLEFT", h:GetParent(), "TOPLEFT", 0, -y)
    h:SetWidth(width)
    h.caret:SetTexture(NS.Icon(GR.IsFolded(group) and GR.CARET.folded or GR.CARET.open))
    ISG.PaintHeader(h, { title = B.TITLE[group], count = tostring(n), note = n > 1 and sortLabel or nil,
        marks = { sort = { shown = n > 1 } } })
    h:Show()
end

-- ── the list ────────────────────────────────────────────────────────────────────────────────

--- Lay the left pane's list out: `lists` `{ items, creatures, quests }`, each already in its Sort.
--- `o`: `{ metrics, width, subject = { kind, id } | nil, newItemRow(), open(kind, id),
--- sortOf(group), onSort(group, mode), onChange() }`. Answers how many matches it lists and whether
--- it grouped them.
--- @param f table the window
--- @param lists table
--- @param o table
--- @return number total, boolean grouped
function GR.Paint(f, lists, o)
    f.groupOpts = o
    f.groupPool = f.groupPool or NS.Pool.New()
    NS.Pool.ReleaseAll(f.matchPool)
    NS.Pool.ReleaseAll(f.groupPool)
    local m, w = o.metrics, o.width
    local h = m.height
    local grouped = B.Grouped(lists)
    local sub = o.subject or {}
    local y, total = 0, 0
    for _, group in ipairs(B.GROUPS) do
        local rows = lists[group] or {}
        local hd = f.groupHeads and f.groupHeads[group]
        total = total + #rows
        if grouped and #rows > 0 then
            hd = head(f, group)
            paintHead(hd, group, #rows, B.SORT_LABEL[group][o.sortOf(group)], w, y)
            y = y + ISG.HEADER_H
        elseif hd then
            hd:Hide()
        end
        if not (grouped and GR.IsFolded(group)) then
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
        end
    end
    f.matchContent:SetSize(w, math.max(1, y))
    return total, grouped
end

--- The creature and quest rows the list draws now, in order (for the tests).
--- @param f table|nil
--- @return table
function GR.Rows(f)
    local out = {}
    for i, row in ipairs(f and f.groupPool and f.groupPool.active or {}) do out[i] = row end
    return out
end
