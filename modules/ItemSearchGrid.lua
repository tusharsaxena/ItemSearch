local addonName, NS = ...
-- modules/ItemSearchGrid.lua — the Item Search window's blocks and tables, the frame edge over the
-- pure rows of modules/ItemSearchCells.lua and the columns of modules/ItemSearchTabs.lua (Item Search
-- feedback spec §5.2, §5.4 to §5.6; mockups V2Window and V2Tabs). modules/ItemSearchWindow.lua builds
-- the window and lays these out.
--
-- THE SECTION HEADER (spec §5.5, Skill Master's block header the model): a band in the skin's
-- `list.header.bg` (Ka0s Default black .35, the band Skill Master's blocks draw), the title in `list.header.text` (Ka0s Default gold), the count after it and
-- the sort in force at the right, dim; then its marks, right-aligned, left to right Filter · Sort ·
-- Reset, each with a tooltip: the library's HeaderButtons strip on the header (WidgetsHeader 3, HB-IS,
-- the owner's option A), a companion strip with no close and no settings mark, at the strip's own pad
-- and gap (HEADER.PAD 6 from the edge, HEADER.GAP 6 apart, as every Ka0s window's title bar). A mark
-- rests in `icon.tint` and lights `text.link` under the pointer. The filter mark while a filter
-- narrows the rows wears the mark's own badge (`btn:SetBadge`): a square in the accent,
-- `text.accent`, the funnel on it in the window's own fill, `win.bg`, kept across a skin switch.
-- Reset shows only off the default (`btn:SetShownState`; a hidden mark takes no slot and the strip
-- re-lays), and the note sits left of the leftmost shown mark (the strip's `onLayout`). With no
-- library the header draws no marks, as the title bar keeps no lock (core/WidgetsSetup.lua).
-- Crafting's header carries one chip besides: My professions / All professions (spec §4).
--
-- THE TABLE (spec §5.4): the column labels on the skin's sort-header band (NS.Skin.SortHeaderBar,
-- as every Ka0s table's), each a button that sorts (a second click flips; the arrow shows which),
-- then a scroll frame of pooled rows. A sortable label lights `text.link` under the pointer (the
-- marks' ISG.MARK_HOT), and while it is not the sort in force shows, faint (ISG.ARROW_HINT_ALPHA),
-- the triangle its click would give (round 3 spec §4.1, item 5). The triangles are LibKa0s's
-- open-iconic `sort-up` (ascending) and `sort-down`, LootHistory's, at the label's line height and
-- tinted `list.header.arrow` (item 11). A label with no sort gets no hover. Every row is the table row: the stripe on every
-- other row (`list.stripe`), the skin's hover wash (NS.Rows' `tipRow` rows), the main
-- window's table font and row height (NS.Rows.Metrics: Window > Layout's rows, the skin's face
-- and its scale), and a tooltip under the Ka0s rules (spec §5.6: the title, label and value rows,
-- dim hint lines last; NS.Chrome.AttachTooltip places it beside the window). A container's row and a
-- recipe's Makes cell show the item's own game tooltip instead, and a shift-click links that item in
-- chat (NS.ItemSearchGrid.LinkItem). The pin column's button, a dim map pin lit on its row's hover,
-- sets the waypoint (TomTom's or Item Search's arrow, modules/ItemSearchWaypoint.lua).
--
-- A CELL'S ICON AND A CELL'S HOVER (IR-IS-W4, spec §3.4 of Ka0sAddonsCommonTasks
-- docs/2026-12-21-IS_REDESIGN_LK140). A text cell with `iconItem` (or `iconSpell`, IR-IS-W5) draws that
-- item's (spell's) icon (the client's, read at paint, so a build of hundreds of rows reads none) at the
-- cell's left, cropped 0.08 through LibKa0s-Core's SetIcon (skinning-§11), the text after it; a drag of
-- the window moves the icon with its text. THE ONE COLUMN GRAMMAR (IR-IS-W5, spec §3.5): a text cell's
-- `mark` (a quest's state mark) or `craft` (a recipe's glyph) is drawn before its text, its `tag` (a
-- creature's rank, in its tone) after it; a row's `lazySpot(r)` names its place on its first paint. A row with `cellTips` (a column key to a
-- `{ title, rows, hints }` tip, or to a function of the row answering one) gets a pooled overlay
-- over each such cell with that tip under the Ka0s rules; its click is the row's click, so a select
-- or an open behaves the same over it.
--
-- THE MATCH ROW (spec §5.2): the icon, the name in its quality color and the id dim at the right;
-- the stripe, the hover wash, and the selected look on the item the right pane shows: a wash and a
-- left edge in the selection color (NS.SelectedColor: Ka0s Default's gold in every skin, the
-- 2026-11-24 ruling, W5). Hovering it shows the item's game tooltip; a shift-click links the item.

NS.ItemSearchGrid = NS.ItemSearchGrid or {}
local ISG  = NS.ItemSearchGrid
local TABS = NS.ItemSearchTabs
local C    = NS.Constants
local L    = NS.L

local Compat = NS.Compat
local K = C.WINDOW
local Core = LibStub and LibStub("LibKa0s-Core-1.0", true)

ISG.HEADER_H = 22
ISG.CELLS = 8          -- a row's most text cells (no tab has more than six columns since IR-IS-W5)
ISG.SEL_ALPHA = 0.26   -- the selected row's wash over the selection color (Ka0s Default's list.sel)
ISG.SEL_EDGE = 2       -- the selected row's left edge, in pixels
ISG.MARK_REST, ISG.MARK_HOT = "icon.tint", "text.link"
ISG.BADGE = "text.accent"   -- the filter mark's badge while a filter narrows the rows
ISG.NOTE_GAP = 6             -- the note's gap left of the leftmost shown mark
ISG.HEADER_BG, ISG.HEADER_TEXT = "list.header.bg", "list.header.text"
ISG.ARROW_HINT_ALPHA = 0.5   -- the next-sort triangle's alpha on a hovered label that is not the sort
ISG.ARROW_SIZE = 10          -- the triangle's size when the label's line height is not measured yet
ISG.ICON_GAP = 4             -- a cell icon's gap before its text

local function TM() return NS.TipMarks end

-- ── the item behind a row: its tooltip and its link ─────────────────────────────────────────

local function itemLink(id)
    local it = Compat.ItemInfoByID(id)
    return it and it.link or nil
end

--- The item's own game tooltip on `owner`, placed beside the window (a body element), and placed
--- again when the client fills it late, an item it had not cached (NS.RowTooltip.PlaceItemTip).
--- @param owner table
--- @param id number|nil
function ISG.ItemTip(owner, id)
    if not (GameTooltip and id) then return end
    GameTooltip:SetOwner(owner, "ANCHOR_NONE")
    Compat.TooltipHyperlink(GameTooltip, itemLink(id) or ("item:" .. id))
    GameTooltip:Show()
    NS.RowTooltip.PlaceItemTip(GameTooltip, owner)
end

--- Hide the game tooltip on a leave of `owner`, only while `owner` still owns it; with no `owner`
--- (the window's close), whoever owns it (NS.RowTooltip.HideFor).
--- @param owner table|nil
function ISG.HideTip(owner)
    NS.RowTooltip.HideFor(GameTooltip, owner)
end

--- Put `id`'s link in the chat box (the client's shift-click): answers whether it went. An item the
--- client has not cached yet is asked for, and the chat line says to try again.
--- @param id number|nil
--- @return boolean
function ISG.LinkItem(id)
    if not id then return false end
    local link = itemLink(id)
    if not link then
        Compat.RequestItem(id)
        NS.Print(L["That item is still loading: try again in a moment."])
        return false
    end
    return Compat.LinkInChat(link) == true
end

-- ── text ────────────────────────────────────────────────────────────────────────────────────

local function cellText(parent)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    NS.Skin.Font(fs)
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
    return fs
end

local function toneRGB(tone)
    local t = C.TONE[tone or "plain"] or C.TONE.plain
    return t.r, t.g, t.b
end

local function partsText(parts)
    local out = {}
    for _, p in ipairs(parts) do out[#out + 1] = NS.Colored(p.text, toneRGB(p.tone)) end
    return table.concat(out, " ")
end

-- ── the section header ──────────────────────────────────────────────────────────────────────

-- The note: right of it the leftmost shown mark (the strip's `right` is outermost first), else the
-- header's own edge. The strip's `onLayout` calls this after each re-lay.
local function placeNote(h)
    local right = h.headerButtons and h.headerButtons.right
    local inner = right and right[#right]
    h.note:ClearAllPoints()
    if inner then
        h.note:SetPoint("RIGHT", inner.frame, "LEFT", -ISG.NOTE_GAP, 0)
    else
        h.note:SetPoint("RIGHT", h, "RIGHT", -ISG.NOTE_GAP, 0)
    end
end

-- The marks: the library's HeaderButtons strip on `h` (a companion: no close, no settings mark), each
-- extra with its chrome tooltip (`tip()`, title, rows and hints, hooked so the mark keeps the
-- library's hover tint). No strip without the library (NS.Widgets' stub answers nil).
local function buildMarks(h, marks)
    h.marks = {}
    if #marks == 0 then return end
    local extras = {}
    for i, m in ipairs(marks) do
        extras[i] = { key = m.key, icon = m.icon, glyph = m.glyph, onClick = m.onClick }
    end
    local hb = NS.Widgets.HeaderButtons(h, { owner = addonName, close = false, companion = true,
        extras = extras, onLayout = function() placeNote(h) end })
    if not hb then return end
    for _, m in ipairs(marks) do
        local b = hb.extras[m.key]
        if b then
            h.marks[m.key] = b
            if m.tip then NS.Chrome.AttachTooltip(b, m.tip, "chrome") end
        end
    end
end

--- A section header: `h.title`, `h.count`, `h.note`, `h.chip` and `h.marks[key]` for each of
--- `marks` (`{ { key, icon, glyph, onClick, tip } }`, left to right), the library's HeaderButtons
--- extras (`h.headerButtons`, the strip). ISG.PaintHeader fills it.
--- @param parent table
--- @param marks table
--- @return table
function ISG.Header(parent, marks)
    local h = CreateFrame("Frame", nil, parent)
    h:SetHeight(ISG.HEADER_H)
    h.bg = h:CreateTexture(nil, "BACKGROUND")
    h.bg:SetAllPoints(h)
    NS.SkinPaint(h.bg, function(t) t:SetColorTexture(NS.SkinColor(ISG.HEADER_BG)) end)
    h.title = h:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    h.title:SetPoint("LEFT", h, "LEFT", 8, 0)
    NS.Skin.Text(h.title, ISG.HEADER_TEXT)
    h.count = cellText(h)
    h.count:SetPoint("LEFT", h.title, "RIGHT", 4, 0)
    NS.Skin.Text(h.count, "text.muted")
    h.note = cellText(h)
    h.note:SetJustifyH("RIGHT")
    NS.Skin.Text(h.note, "text.muted")
    buildMarks(h, marks)
    placeNote(h)
    h.chip = NS.Chrome.TextButton(h, 110, nil, "", function() if h.onChip then h.onChip() end end)
    NS.Chrome.SetButtonMark(h.chip, "", nil)
    h.chip:SetHeight(ISG.HEADER_H - 4)
    h.chip:SetPoint("LEFT", h.count, "RIGHT", 8, 0)
    h.chip:Hide()
    NS.Chrome.AttachTooltip(h.chip, function() if h.chipTip then return h.chipTip() end end, "chrome")
    return h
end

--- Fill a section header: `spec` `{ title, count, note, marks = { [key] = { shown, badge } },
--- chip = { text, tip, onClick } | nil }`. A mark's shown flag re-lays the strip (a hidden Reset
--- leaves no hole) and its badge is the mark's own, ISG.BADGE.
--- @param h table ISG.Header's
--- @param spec table
function ISG.PaintHeader(h, spec)
    h.title:SetText(spec.title or "")
    h.count:SetText(spec.count and ("· " .. spec.count) or "")
    h.note:SetText(spec.note or "")
    for key, b in pairs(h.marks) do
        local m = spec.marks and spec.marks[key]
        b:SetShownState(m ~= nil and m.shown ~= false)
        b:SetBadge(m ~= nil and m.badge == true and ISG.BADGE or false)
    end
    local chip = spec.chip
    h.chip:SetShown(chip ~= nil)
    if chip then
        NS.Chrome.SetButtonMark(h.chip, chip.text, nil)
        h.onChip, h.chipTip = chip.onClick, chip.tip
    end
end

-- ── a table row ─────────────────────────────────────────────────────────────────────────────

-- A `{ title, rows, hints }` tip as the tooltip's lines (title, label and value rows, dim hints).
local function tipLines(tip)
    local out = { tip.title or "" }
    for _, r in ipairs(tip.rows or {}) do out[#out + 1] = TM().Row(r[1], r[2]) end
    for _, h in ipairs(tip.hints or {}) do out[#out + 1] = TM().Hint(h) end
    return out
end

local function rowTip(row)
    local tip = row._tip
    if type(tip) ~= "table" or tip.item then return end
    local out = tipLines(tip)
    if row._npc and row._openNPC then out[#out + 1] = TM().Hint(L["Click: show this creature"]) end
    if row._quest and row._openQuest then out[#out + 1] = TM().Hint(L["Click: show this quest"]) end
    return unpack(out)
end

local function onRowEnter(row)
    local tip = row._tip
    if type(tip) == "table" and tip.item then ISG.ItemTip(row, tip.item) end
end

local function onRowClick(row)
    local id = row._item
    -- a source row that is a creature (Drops from, Sold by, Skinned from) opens it, a quest row its
    -- quest (NPC Search)
    if not id then
        if Compat.ShiftDown() then return end
        if row._npc and row._openNPC then return row._openNPC(row._npc) end
        if row._quest and row._openQuest then row._openQuest(row._quest) end
        return
    end
    if Compat.ShiftDown() then return ISG.LinkItem(id) end
    -- a table that selects (a creature's Drops, R7): the first click selects the row, the selected
    -- row's click opens its item
    if row._select and not row.isSelected then return row._select(row._row) end
    if row._open then row._open(id) end
end

-- The selected look (a table row's and a match row's): a wash and a left edge in the selection color
-- (NS.SelectedColor: Ka0s Default's gold in every skin, the 2026-11-24 ruling, W5).
local function paintSelected(row)
    local r, g, b = NS.SelectedColor()
    if r then
        row.selected:SetColorTexture(r, g, b, ISG.SEL_ALPHA)
        row.edge:SetColorTexture(r, g, b)
    end
end

local function selectedLook(row)
    row.selected = row:CreateTexture(nil, "BACKGROUND")
    row.selected:SetAllPoints(row)
    row.selected:Hide()
    row.edge = row:CreateTexture(nil, "ARTWORK")
    row.edge:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
    row.edge:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 0)
    row.edge:SetWidth(ISG.SEL_EDGE)
    row.edge:Hide()
    NS.SkinPaint(row, paintSelected)
end

-- THE PIN (Item Search feedback spec §6, W11): a map-pin icon (Phosphor `map-pin`), dim at rest
-- (ISG.PIN_ALPHA of `icon.tint`) and lit `text.link` while the pointer is on its row or on it. Its
-- tooltip: Set a waypoint, the place, the arrow that will point the way, the click hint.
ISG.PIN_ICON, ISG.PIN_ALPHA = "ph:map-pin", 0.5

local function paintPinArt(pin)
    local r, g, b = NS.SkinColor(pin._hot and ISG.MARK_HOT or ISG.MARK_REST)
    pin.art:SetVertexColor(r, g, b, pin._hot and 1 or ISG.PIN_ALPHA)
end

--- Light or dim a row's pin (its row's, or its own, hover).
--- @param row table
--- @param hot boolean
function ISG.PinHot(row, hot)
    local pin = row and row.pin
    if not pin then return end
    pin._hot = hot == true
    paintPinArt(pin)
end

local function newPin(row)
    local pin = CreateFrame("Button", nil, row)
    pin:SetSize(C.ITEM_SEARCH.WINDOW.PIN, C.ITEM_SEARCH.WINDOW.PIN)
    pin.art = pin:CreateTexture(nil, "ARTWORK")
    pin.art:SetAllPoints(pin)
    pin.art:SetTexture(NS.Icon(ISG.PIN_ICON))
    NS.SkinPaint(pin.art, function() paintPinArt(pin) end)
    pin:SetScript("OnClick", function(self) if row._pin then row._pin(self.spot, self.title) end end)
    NS.Chrome.AttachTooltip(pin, function()
        return L["Set a waypoint"], TM().Row(L["At"], pin.where or ""),
            TM().Row(L["Arrow"], NS.ItemSearchWaypoint.MethodLabel(pin.how)), TM().Hint(L["Click: set a waypoint"])
    end)
    pin:HookScript("OnEnter", function() ISG.PinHot(row, true) end)
    pin:HookScript("OnLeave", function() ISG.PinHot(row, false) end)
    return pin
end

-- A cell hover's lines: the painted row's `cellTips[key]`, a tip or a function of the row answering one.
local function hoverTip(row, key)
    local r = row._row
    local tip = type(r) == "table" and type(r.cellTips) == "table" and r.cellTips[key] or nil
    if type(tip) == "function" then tip = tip(r) end
    if type(tip) ~= "table" then return end
    return unpack(tipLines(tip))
end

-- One pooled cell hover of `row` (A CELL'S HOVER): its tip, the row's click, the pin lit as on the row.
local function newHover(row)
    local b = CreateFrame("Button", nil, row)
    b:SetScript("OnClick", function() onRowClick(row) end)
    NS.Chrome.AttachTooltip(b, function() return hoverTip(row, b.key) end)
    b:HookScript("OnEnter", function() ISG.PinHot(row, true) end)
    b:HookScript("OnLeave", function() ISG.PinHot(row, false) end)
    b:Hide()
    row.hovers[#row.hovers + 1] = b
    return b
end

-- The overlay over a cell that stands for an item (a recipe's Makes): its game tooltip and its link.
local function newLink(row)
    local b = CreateFrame("Button", nil, row)
    b:SetScript("OnEnter", function(self) ISG.ItemTip(self, self.itemID) end)
    b:SetScript("OnLeave", ISG.HideTip)
    b:SetScript("OnClick", function(self)
        if Compat.ShiftDown() then ISG.LinkItem(self.itemID) elseif row._open then row._open(self.itemID) end
    end)
    b:Hide()
    return b
end

--- One pooled table row: ISG.CELLS text cells (`row.cells[i].text`), a chance bar, a pin and an item
--- overlay, the stripe, the hover wash and the tooltip.
--- @param parent table
--- @return table
function ISG.NewRow(parent)
    local row = CreateFrame("Button", nil, parent)
    row.tipRow = true
    row.stripe = row:CreateTexture(nil, "BACKGROUND")
    row.stripe:SetAllPoints(row)
    NS.SkinPaint(row.stripe, function(t) t:SetColorTexture(NS.SkinColor("list.stripe")) end)
    selectedLook(row)
    row.cells = {}
    for i = 1, ISG.CELLS do row.cells[i] = { text = cellText(row) } end
    row.barBack = row:CreateTexture(nil, "ARTWORK")
    row.barFill = row:CreateTexture(nil, "OVERLAY")
    NS.SkinPaint(row.barBack, function(t) t:SetColorTexture(NS.SkinColor("list.stripe")) end)
    row.pin = newPin(row)
    row.link = newLink(row)
    row.hovers = {}
    NS.Chrome.AttachTooltip(row, function() return rowTip(row) end)
    row:HookScript("OnEnter", onRowEnter)
    row:HookScript("OnEnter", function(self) ISG.PinHot(self, true) end)
    row:HookScript("OnLeave", function(self) ISG.PinHot(self, false) end)
    row:HookScript("OnLeave", function(self) if type(self._tip) == "table" and self._tip.item then ISG.HideTip(self) end end)
    row:SetScript("OnClick", onRowClick)
    return row
end

local function placeAt(fs, row, x, w, h, justify)
    fs:ClearAllPoints()
    fs:SetPoint("LEFT", row, "LEFT", x, 0)
    fs:SetSize(math.max(1, w), h)
    fs:SetJustifyH(justify or "LEFT")
    fs:Show()
end

local function place(fs, row, at, h, justify) placeAt(fs, row, at.x, at.w, h, justify) end

-- Whether a text cell draws an icon at its left (A CELL'S ICON): an item's or a spell's.
local function hasIcon(cell) return cell.iconItem ~= nil or cell.iconSpell ~= nil end

-- The geometry of an icon cell: the slot's icon (made on its first use) at the cell's left, the text
-- after it. Answers the icon texture.
local function placeIcon(row, slot, at, h, justify)
    local tex = slot.icon
    if not tex then
        tex = row:CreateTexture(nil, "ARTWORK")
        slot.icon = tex
    end
    local size = math.max(8, h - 4)
    tex:ClearAllPoints()
    tex:SetPoint("LEFT", row, "LEFT", at.x, 0)
    tex:SetSize(size, size)
    local skip = size + ISG.ICON_GAP
    placeAt(slot.text, row, at.x + skip, at.w - skip, h, justify)
    return tex
end

-- A text cell with `iconItem` or `iconSpell` (A CELL'S ICON): that item's or spell's icon at the cell's
-- left, cropped 0.08 through LibKa0s-Core's SetIcon, the text placed after it.
local function placeIconText(row, slot, at, h, cell, justify)
    local tex = placeIcon(row, slot, at, h, justify)
    local art = cell.iconItem ~= nil and Compat.ItemIcon(cell.iconItem) or nil
    if not art and cell.iconSpell ~= nil then art = Compat.SpellIcon(cell.iconSpell) end
    art = art or NS.Icon("gi:help")
    if Core and Core.SetIcon then Core.SetIcon(tex, art) else tex:SetTexture(art) end
    tex:Show()
end

-- A text cell's words (the one column grammar, IR-IS-W5): its quest mark (`mark`, through
-- opts.questMark) or recipe glyph (`craft`) before its text, its tag (`tag`, a creature's rank in its
-- tone) after it.
local function cellWords(cell, opts)
    local text = cell.text or ""
    if cell.mark ~= nil and opts.questMark then
        text = opts.questMark(cell.mark) .. " " .. text
    elseif cell.craft ~= nil then
        text = NS.ItemSearchTip.CraftMark(cell.craft) .. " " .. text
    end
    local tag = cell.tag
    if type(tag) == "table" and tag.text then text = text .. "  " .. NS.Colored(tag.text, toneRGB(tag.tone)) end
    return text
end

local function paintText(fs, cell, opts)
    fs:SetText(cellWords(cell, opts or {}))
    local r, g, b
    if cell.quality ~= nil then r, g, b = NS.QualityColor(cell.quality) end
    if r then fs:SetTextColor(r, g, b) else NS.Rows.SetTone(fs, cell.tone or "plain") end
end

-- Where a chance bar and its percent sit in `at` (geometry only: no color, no text).
local function placeBar(row, fs, at, h, cell)
    local pctW = math.min(48, at.w)
    local barW = math.max(1, at.w - pctW - 4)
    local barH = math.max(4, h - 10)
    row.barBack:ClearAllPoints()
    row.barBack:SetPoint("LEFT", row, "LEFT", at.x, 0)
    row.barBack:SetSize(barW, barH)
    local w = (cell.fraction or 0) > 0 and math.max(1, math.floor(barW * cell.fraction + 0.5)) or 0
    row.barFill:ClearAllPoints()
    row.barFill:SetPoint("LEFT", row, "LEFT", at.x, 0)
    row.barFill:SetSize(math.max(w, 1), barH)
    place(fs, row, { x = at.x + barW + 4, w = pctW }, h, "RIGHT")
    return w
end

local function paintBar(row, fs, at, h, cell, opts)
    local w = placeBar(row, fs, at, h, cell)
    row.barBack:SetShown(cell.known == true)
    row.barFill:SetColorTexture(opts.barColor())
    row.barFill:SetShown(w > 0)
    fs:SetText(cell.pct or "")
    NS.Rows.SetTone(fs, cell.known and "plain" or "muted")
end

-- A row's place: its `spot`, else the one its `lazySpot(r)` reads on the first paint, kept on the row
-- (false for none), so a tab of thousands of rows reads only the ones painted (IR-IS-W5).
local function spotOf(r)
    local spot = r.spot
    if spot == nil and type(r.lazySpot) == "function" then
        spot = r.lazySpot(r) or false
        r.spot = spot
    end
    return spot or nil
end
ISG.SpotOf = spotOf

local function paintPin(row, at, r, opts)
    local pin = row.pin
    local spot = spotOf(r)
    local how = spot and opts.canPin(spot) or nil
    pin.spot, pin.title, pin.how = spot, r.tip and r.tip.title or nil, how
    pin.where = spot and ("%s %.1f, %.1f"):format(Compat.MapName(spot.map) or L["Map %d"]:format(spot.map),
        spot.x * 100, spot.y * 100) or nil
    ISG.PlacePin(row, at)
    pin:SetShown(how ~= nil)
end

--- Center a row's pin in its column `at`.
function ISG.PlacePin(row, at)
    row.pin:ClearAllPoints()
    row.pin:SetPoint("LEFT", row, "LEFT", at.x + math.floor((at.w - C.ITEM_SEARCH.WINDOW.PIN) / 2), 0)
end

-- One cell of a row, by its column's kind, in text slot `slot` (`{ text, icon }`).
local function paintCell(row, slot, c, at, h, r, opts)
    local cell = r.cells[c.key]
    if c.kind == "pin" then return paintPin(row, at, r, opts) end
    if cell == nil then return end
    local fs = slot.text
    if c.kind == "bar" then return paintBar(row, fs, at, h, cell, opts) end
    if hasIcon(cell) then placeIconText(row, slot, at, h, cell, c.justify) else place(fs, row, at, h, c.justify) end
    if cell.parts then
        fs:SetText(partsText(cell.parts))
    else
        paintText(fs, cell, opts)
    end
end

local function blank(row)
    for _, f in ipairs(row.cells) do
        f.text:Hide()
        if f.icon then f.icon:Hide() end
    end
    for _, b in ipairs(row.hovers) do b:Hide() end
    row.barBack:Hide()
    row.barFill:Hide()
    row.pin:Hide()
    row.link:Hide()
end

-- A cell hover over each cell the row has a tip for (A CELL'S HOVER), pooled on the row.
local function placeHovers(row, cols, layout, r, h)
    local tips = r.cellTips
    if type(tips) ~= "table" then return end
    local used = 0
    for _, c in ipairs(cols) do
        local at = layout[c.key]
        if at and tips[c.key] ~= nil then
            used = used + 1
            local b = row.hovers[used] or newHover(row)
            b.key = c.key
            b:ClearAllPoints()
            b:SetPoint("LEFT", row, "LEFT", at.x, 0)
            b:SetSize(math.max(1, at.w), h)
            b:Show()
        end
    end
end

local function placeLink(row, layout, r, h)
    local at = r.makesID and layout.makes or nil
    row.link.itemID = r.makesID
    if not at then return row.link:Hide() end
    row.link:ClearAllPoints()
    row.link:SetPoint("LEFT", row, "LEFT", at.x, 0)
    row.link:SetSize(math.max(1, at.w), h)
    row.link:Show()
end

--- Paint one table row: `r` (an ISC row) across `cols` laid out as `layout`, `i` its place (the
--- stripe on every other one). `opts`: { barColor() -> r, g, b, canPin(spot), questMark(status),
--- onPin(spot, title), onOpen(itemID), onOpenNPC(npcID), onOpenQuest(questID), onSelect(r),
--- isSelected(r) }: a row with an `npcID` (a creature source) opens that creature on a click, one with a
--- `questID` that quest. With `onSelect` (a creature's Drops, R7) an item row's first click selects it
--- (the selected look while `isSelected(r)`), and the selected row's click opens its item.
function ISG.PaintRow(row, cols, layout, r, i, h, opts)
    blank(row)
    row.stripe:SetShown(i % 2 == 0)
    local sel = opts.isSelected ~= nil and opts.isSelected(r) == true
    row.selected:SetShown(sel)
    row.edge:SetShown(sel)
    row.isSelected = sel
    row._tip, row._item, row._row = r.tip, r.itemID, r
    row._pin, row._open, row._select = opts.onPin, opts.onOpen, opts.onSelect
    row._npc, row._openNPC = r.npcID, opts.onOpenNPC
    row._quest, row._openQuest = r.questID, opts.onOpenQuest
    local n = 0
    for _, c in ipairs(cols) do
        local at = layout[c.key]
        if at and c.kind ~= "pin" then n = n + 1 end
        if at then paintCell(row, row.cells[math.max(1, n)], c, at, h, r, opts) end
    end
    placeLink(row, layout, r, h)
    placeHovers(row, cols, layout, r, h)
end

-- ── the table ───────────────────────────────────────────────────────────────────────────────

local function scrollArea(parent)
    local scroll = CreateFrame("ScrollFrame", nil, parent, "UIPanelScrollFrameTemplate")
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(1, 1)
    scroll:SetScrollChild(content)
    local bar = rawget(scroll, "ScrollBar")
    if bar then NS.Skin.ScrollBar(bar) end
    return scroll, content
end
ISG.ScrollArea = scrollArea

local function columnTip(t, key)
    local c = TABS.Column(t.tab, key)
    if not c then return end
    local hint = t.sort and t.sort.col == key and L["Click again: reverse the order"]
        or L["Click: sort by %s; click again to reverse"]:format(c.title)
    return c.title, TM().Row(L["Shows"], c.tip or c.title), TM().Hint(hint)
end

--- The triangle for a sort direction: `sort-down` for high to low, `sort-up` for low to high.
--- @param desc boolean
--- @return string
function ISG.ArrowIcon(desc) return desc and "sort-down" or "sort-up" end

-- The label's line height, rounded (the triangle's size); ISG.ARROW_SIZE before the client measures.
local function arrowSize(b)
    local h = b.text.GetStringHeight and b.text:GetStringHeight() or 0
    h = type(h) == "number" and math.floor(h + 0.5) or 0
    return h > 0 and h or ISG.ARROW_SIZE
end

-- One column label's look: its tone (hot under the pointer while it sorts) and its triangle (the sort
-- in force, else the next sort faint while hovered, else none).
local function paintLabel(b)
    local hot = b._hot == true and b.key ~= nil
    b.text:SetTextColor(NS.SkinColor(hot and ISG.MARK_HOT or ISG.HEADER_TEXT))
    b.arrow:SetVertexColor(NS.SkinColor("list.header.arrow"))
    local t, sort = b._table, b._table and b._table.sort
    local on = b.key ~= nil and sort ~= nil and sort.col == b.key
    local desc = sort and sort.desc
    if not on and hot and sort then desc = TABS.NextSort(t.tab, sort, b.key).desc end
    local size = arrowSize(b)
    b.arrow:SetSize(size, size)
    b.arrow:SetTexture(NS.Icon(ISG.ArrowIcon(desc == true)))
    b.arrow:SetAlpha(on and 1 or ISG.ARROW_HINT_ALPHA)
    b.arrow:SetShown(on or hot)
end
ISG.PaintLabel = paintLabel

local function newColumnLabel(t)
    local b = CreateFrame("Button", nil, t.head)
    b._table = t
    b:SetHeight(K.COLHEAD_H)
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    b.text:SetPoint("LEFT", b, "LEFT", 0, 0)
    NS.Skin.Text(b.text, ISG.HEADER_TEXT)
    b.arrow = b:CreateTexture(nil, "OVERLAY")
    b.arrow:SetSize(ISG.ARROW_SIZE, ISG.ARROW_SIZE)
    b.arrow:SetPoint("LEFT", b.text, "RIGHT", 3, 0)
    b.arrow:Hide()
    NS.SkinPaint(b, paintLabel)
    b:HookScript("OnEnter", function(self) self._hot = true; paintLabel(self) end)
    b:HookScript("OnLeave", function(self) self._hot = false; paintLabel(self) end)
    b:SetScript("OnClick", function(self) if t.onSort and self.key then t.onSort(self.key) end end)
    NS.Chrome.AttachTooltip(b, function() return columnTip(t, b.key) end)
    return b
end

--- A table: its column labels (`t.head`, `t.labels[i]`), its scroll frame and pooled rows. Anchor
--- `t.frame` and paint it with ISG.PaintTable. A scroll (the wheel, the bar, a drag) or a new height
--- paints the rows that came into view (ISG.Scrolled, THE VIRTUAL ROWS).
--- @param parent table
--- @return table
function ISG.Table(parent)
    local t = { frame = CreateFrame("Frame", nil, parent), labels = {}, pool = NS.Pool.New(), shown = {}, spare = {} }
    t.head = CreateFrame("Frame", nil, t.frame)
    t.head:SetPoint("TOPLEFT", t.frame, "TOPLEFT", 0, 0)
    t.head:SetPoint("TOPRIGHT", t.frame, "TOPRIGHT", -K.SCROLL_W, 0)
    t.head:SetHeight(K.COLHEAD_H)
    NS.Skin.SortHeaderBar(t.head)
    for i = 1, ISG.CELLS do t.labels[i] = newColumnLabel(t) end
    t.scroll, t.content = scrollArea(t.frame)
    t.scroll:SetPoint("TOPLEFT", t.head, "BOTTOMLEFT", 0, -2)
    t.scroll:SetPoint("BOTTOMRIGHT", t.frame, "BOTTOMRIGHT", -K.SCROLL_W, 0)
    t.scroll:HookScript("OnVerticalScroll", function() ISG.Scrolled(t) end)
    t.scroll:HookScript("OnSizeChanged", function() ISG.Scrolled(t) end)
    t.empty = cellText(t.frame)
    t.empty:SetPoint("TOP", t.head, "BOTTOM", 0, -16)
    NS.Skin.Text(t.empty, "text.muted")
    return t
end

local function paintLabels(t, cols, layout)
    for _, b in ipairs(t.labels) do b:Hide() end
    local i = 0
    for _, c in ipairs(cols) do
        local at = layout[c.key]
        if at and c.title then
            i = i + 1
            local b = t.labels[i]
            b.key = c.sort and c.key or nil
            b:ClearAllPoints()
            b:SetPoint("LEFT", t.head, "LEFT", at.x, 0)
            b:SetWidth(math.max(1, at.w))
            b.text:SetText(c.title)
            if b.EnableMouse then b:EnableMouse(b.key ~= nil) end
            paintLabel(b)
            b:Show()
        end
    end
end

-- THE VIRTUAL ROWS (NS-FIX-9, the owner's [TIMING] log of 2026-12-19: the first Ctrl-Alt-S over a
-- creature with 577 drops spent 462 ms painting every row, and each reopen some 140-210 ms). A table
-- paints only the rows in view plus ISG.BUFFER each side; the content keeps the height of every row,
-- so the scroll bar is true. A scroll or a new height paints the rows that came into view and parks
-- the ones that left (t.spare: hidden, still the pool's, so the next full paint's ReleaseAll takes
-- them back); a row still in view is not touched. While the scroll frame has no height yet (not laid
-- out), ISG.FALLBACK_ROWS rows are painted from the top.
ISG.BUFFER = 4
ISG.FALLBACK_ROWS = 40

--- The rows of table `t` to paint now: `first, last` (data indexes; last < first when there are none),
--- from the scroll offset and the scroll frame's height at row height `h`, ISG.BUFFER each side; then
--- the rows on screen alone, `seenFirst, seenLast`, without the buffer (the window's badge pass works
--- out only those, NS-FIX-9 review).
--- @param t table
--- @param n number the row count
--- @param h number the row height
--- @return number first, number last, number seenFirst, number seenLast
function ISG.ViewRange(t, n, h)
    if n <= 0 then return 1, 0, 1, n end   -- no rows: last < first in both ranges
    local scroll = t.scroll
    local top = scroll and scroll.GetVerticalScroll and scroll:GetVerticalScroll()
    local seen = scroll and scroll.GetHeight and scroll:GetHeight()
    top = type(top) == "number" and top > 0 and top or 0
    local count = ISG.FALLBACK_ROWS
    if h > 0 and type(seen) == "number" and seen > 0 then count = math.ceil(seen / h) + 1 end
    local first = h > 0 and math.floor(top / h) + 1 or 1
    if first > n then first = math.max(1, n - count + 1) end
    return math.max(1, first - ISG.BUFFER), math.min(n, first + count - 1 + ISG.BUFFER),
        first, math.min(n, first + count - 1)
end

-- Paint data row `i` into a pooled row frame (a parked one first) at its place in the content.
local function paintAt(t, i)
    local row = table.remove(t.spare)
    if row then
        row:Show()
    else
        row = NS.Pool.Acquire(t.pool, function() return ISG.NewRow(t.content) end)
    end
    local h, m = t.h, t.opts.metrics
    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", t.content, "TOPLEFT", 0, -(i - 1) * h)
    row:SetSize(t.width, h)
    NS.Rows.ApplyRowFont(row, m.fontSize, m.font)
    ISG.PaintRow(row, t.cols, t.layout, t.rows[i], i, h, t.opts)
    t.shown[i] = row
end

-- The rows in view now: park the ones that left, paint the ones that came. Answers how many it painted.
local function fill(t)
    local first, last, seenFirst, seenLast = ISG.ViewRange(t, #t.rows, t.h)
    for i, row in pairs(t.shown) do
        if i < first or i > last then
            row:Hide()
            row._row = nil
            t.spare[#t.spare + 1] = row
            t.shown[i] = nil
        end
    end
    local painted = 0
    for i = first, last do
        if not t.shown[i] then
            paintAt(t, i)
            painted = painted + 1
        end
    end
    t.first, t.last, t.seenFirst, t.seenLast = first, last, seenFirst, seenLast
    t.painted = (t.painted or 0) + painted
    if t.opts.onView then t.opts.onView(t, seenFirst, seenLast) end
    return painted
end

--- Paint table `t` with tab `tab`'s `rows` (already filtered and sorted) at `width`: the rows in view
--- only (THE VIRTUAL ROWS), the content as tall as every row. `opts` is ISG.PaintRow's, plus
--- { metrics (NS.Rows.Metrics'), sort, onSort(key), empty (text), onView(t, first, last) (called after
--- each paint of the rows in view, a scroll's included, with the rows on screen: the buffer's left out) }.
function ISG.PaintTable(t, tab, rows, width, opts)
    local cols = TABS.Columns(tab)
    local layout = TABS.Layout(cols, width)
    t.tab, t.sort, t.onSort = tab, opts.sort, opts.onSort
    paintLabels(t, cols, layout)
    NS.Pool.ReleaseAll(t.pool)
    t.shown, t.spare, t.painted = {}, {}, 0
    t.cols, t.layout, t.rows, t.width, t.opts, t.h = cols, layout, rows, width, opts, opts.metrics.height
    t.content:SetSize(width, math.max(1, #rows * t.h))
    t.empty:SetText(opts.empty or "")
    t.empty:SetShown(#rows == 0 and opts.empty ~= nil)
    fill(t)
end

--- The table was scrolled or sized: paint the rows that came into view (the rows still in view keep
--- what they drew). Nothing before the first ISG.PaintTable. Answers how many rows it painted.
--- @param t table
--- @return number
function ISG.Scrolled(t)
    if not (t and t.rows and t.opts) then return 0 end
    return fill(t)
end

--- Paint again, in place, the rows in view whose data row is in `which` (a set of ISG rows' data
--- tables; nil: every row in view): their data changed (a badge came in). Nothing is sorted or moved.
--- Answers how many it painted.
--- @param t table
--- @param which table|nil
--- @return number
function ISG.RepaintRows(t, which)
    if not (t and t.rows and t.opts) then return 0 end
    local n = 0
    for i, row in pairs(t.shown) do
        local r = t.rows[i]
        if r and (which == nil or which[r]) then
            ISG.PaintRow(row, t.cols, t.layout, r, i, t.h, t.opts)
            n = n + 1
        end
    end
    return n
end

-- Move one painted row's cells to `layout` (no text, color or font is set: the row keeps what
-- ISG.PaintRow drew).
local function placeRow(row, cols, layout, h)
    local r = row._row
    if not r then return end
    local n = 0
    for _, c in ipairs(cols) do
        local at = layout[c.key]
        if at and c.kind ~= "pin" then n = n + 1 end
        local cell = at and r.cells[c.key]
        local slot = row.cells[math.max(1, n)]
        local fs = slot.text
        if at and c.kind == "pin" then
            ISG.PlacePin(row, at)
        elseif cell ~= nil and c.kind == "bar" then
            placeBar(row, fs, at, h, cell)
        elseif cell ~= nil and hasIcon(cell) then
            placeIcon(row, slot, at, h, c.justify)   -- the icon moves with its text
        elseif cell ~= nil then
            place(fs, row, at, h, c.justify)
        end
    end
    placeLink(row, layout, r, h)
end

--- While the window is being sized (R7-DW-01): lay table `t`'s columns across `width` again, moving
--- the cells of the rows in view only. Nothing is sorted, painted or refonted; the buffer's rows
--- keep the old layout until the full paint that ends the drag. Answers how many rows it moved.
--- @param t table
--- @param width number
--- @param rowH number
--- @return number
function ISG.Relayout(t, width, rowH)
    if not (t and t.tab and TABS.DEF[t.tab]) then return 0 end
    local cols = TABS.Columns(t.tab)
    local layout = TABS.Layout(cols, width)
    paintLabels(t, cols, layout)
    t.layout, t.width = layout, width
    local first, last = t.first or 1, t.last or 0
    local scroll = t.scroll
    local top = scroll and scroll.GetVerticalScroll and scroll:GetVerticalScroll()
    local seen = scroll and scroll.GetHeight and scroll:GetHeight()
    if rowH > 0 and type(top) == "number" and type(seen) == "number" and seen > 0 then
        first = math.max(first, math.floor(top / rowH) + 1)
        last = math.min(last, first + math.ceil(seen / rowH))
    end
    local moved = 0
    for i = first, last do
        local row = t.shown[i]
        if row then
            row:SetWidth(width)
            placeRow(row, cols, layout, rowH)
            moved = moved + 1
        end
    end
    t.content:SetWidth(width)
    return moved
end

--- The rows table `t` draws now, in order (for the tests and the tooltip checks): the rows in view
--- and the buffer (THE VIRTUAL ROWS).
--- @return table
function ISG.Rows(t)
    local out = {}
    for i = t.first or 1, t.last or 0 do
        if t.shown[i] then out[#out + 1] = t.shown[i] end
    end
    return out
end

-- ── a match row ─────────────────────────────────────────────────────────────────────────────

--- One pooled match row (the left pane's list): icon, name, id, the stripe, the selected look, the
--- item's game tooltip on hover and a shift-click that links it. `open(id)` is the plain click's.
--- @param parent table
--- @param open function
--- @return table
function ISG.MatchRow(parent, open)
    local row = CreateFrame("Button", nil, parent)
    row.tipRow = true
    row.stripe = row:CreateTexture(nil, "BACKGROUND")
    row.stripe:SetAllPoints(row)
    NS.SkinPaint(row.stripe, function(t) t:SetColorTexture(NS.SkinColor("list.stripe")) end)
    selectedLook(row)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetPoint("LEFT", row, "LEFT", 4, 0)
    row.cells = { name = { text = cellText(row) }, id = { text = cellText(row) } }
    row.cells.id.text:SetJustifyH("RIGHT")
    row:SetScript("OnEnter", function(self) ISG.ItemTip(self, self.itemID) end)
    row:SetScript("OnLeave", ISG.HideTip)
    NS.Rows.HoverWash(row)   -- hooked after the scripts are set, so it is kept
    row:SetScript("OnClick", function(self)
        if Compat.ShiftDown() then ISG.LinkItem(self.itemID) else open(self.itemID) end
    end)
    return row
end

--- Paint a match row: `r` `{ id, name, quality, icon }`, `i` its place, `selected` whether the right
--- pane shows it.
function ISG.PaintMatch(row, r, i, width, h, selected, m)
    row.itemID = r.id
    row.stripe:SetShown(i % 2 == 0)
    row.selected:SetShown(selected)
    row.edge:SetShown(selected)
    row.isSelected = selected
    NS.Rows.ApplyRowFont(row, m.fontSize, m.font)
    local iconSize = math.max(8, h - 4)
    row.icon:SetSize(iconSize, iconSize)
    -- the item's icon cropped by the library (skinning-§11); the missing-icon glyph drawn whole
    local art = r.icon or Compat.ItemIcon(r.id) or NS.Icon("gi:help")
    if Core and Core.SetIcon then Core.SetIcon(row.icon, art) else row.icon:SetTexture(art) end
    local idW = 56
    local name, id = row.cells.name.text, row.cells.id.text
    name:ClearAllPoints()
    name:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
    name:SetSize(math.max(1, width - iconSize - idW - 18), h)
    name:SetText(r.name or L["Item %d"]:format(r.id))
    local qr, qg, qb = NS.QualityColor(r.quality)
    if qr then name:SetTextColor(qr, qg, qb) else NS.Rows.SetTone(name, "plain") end
    id:ClearAllPoints()
    id:SetPoint("RIGHT", row, "RIGHT", -4, 0)
    id:SetSize(idW, h)
    id:SetText(tostring(r.id))
    NS.Rows.SetTone(id, "muted")
end
