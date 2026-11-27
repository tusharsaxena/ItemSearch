local _, NS = ...
-- modules/Chrome.lua — the window's thin UI helpers (moved with Item Search from Ka0s Drop Watcher,
-- DropWatcher#19, where they were the main window's): a widget's tooltip (NS.Chrome.AttachTooltip),
-- the flat text button (NS.Chrome.TextButton, NS.Chrome.SetButtonMark), a colored text escape
-- (NS.Colored) and the table rows' look (NS.Rows: the row metrics, a text's tone, the rows' font,
-- the hover wash). None clears library-stack-§7's bars on its own (Drop Watcher keeps its own copy
-- of the shapes it still draws), so they are this addon's.
--
-- WHERE A TOOLTIP OPENS (standalone-windows, *Tooltip placement*): by where the hovered element
-- sits, never by the pointer. A widget's `place` says which: `chrome` (a title-bar control, a tab,
-- a section header's control, the footer) is attached centered above it
-- (NS.RowTooltip.PlaceChrome); anything else is a body element (a row, a cell, the item header, a
-- panel line), placed beside the window with its top level with the row's
-- (NS.RowTooltip.PlaceOrFallback). Every tooltip is owned at ANCHOR_NONE and placed after Show, so
-- the room is measured on its real size.
--
-- THE ROWS. Every row, cell and match is drawn at one row height (C.WINDOW.ROW_H) in the skin's
-- table face at its template's size: Item Search has no table font block of its own.

NS.Chrome = NS.Chrome or {}
local CH = NS.Chrome
NS.Rows = NS.Rows or {}
local WR = NS.Rows
local C = NS.Constants
local K = C.WINDOW

local floor, max, min = math.floor, math.max, math.min

-- ── a colored text ──────────────────────────────────────────────────────────────────────────

local function byte(v) return floor(max(0, min(1, v)) * 255 + 0.5) end

--- `text` in a color, as an inline escape; plain when the color is unknown.
--- @param text string
--- @param r number|nil
--- @param g number|nil
--- @param b number|nil
--- @return string
function NS.Colored(text, r, g, b)
    if type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number" then return text end
    return ("|cff%02x%02x%02x%s|r"):format(byte(r), byte(g), byte(b), text)
end

-- ── tooltips ────────────────────────────────────────────────────────────────────────────────

local PLACERS = {
    chrome = function(tip, w) NS.RowTooltip.PlaceChrome(tip, w) end,
    body = function(tip, w) NS.RowTooltip.PlaceOrFallback(tip, w) end,
}

-- One line under the title: a string wraps at the tooltip's width; `{ text, wrap = false }` does
-- not; `{ grid = rows }` (NS.TipMarks.Grid) reserves a line per row, painted as columns by
-- NS.TipGrid. The lines are the skin's tooltip value color and the title its tooltip title;
-- GameTooltip's frame stays the client's (skinning-§7).
local function addTipLine(line)
    if type(line) == "table" and type(line.grid) == "table" then
        NS.TipGrid.Add(GameTooltip, line)
        return
    end
    local r, g, b = NS.Skin.Color("gtip.value")
    if type(line) == "table" then
        GameTooltip:AddLine(line.text, r, g, b, line.wrap ~= false)
    else
        GameTooltip:AddLine(line, r, g, b, true)
    end
end

local tipFor   -- the widget whose tooltip showTooltip last raised, until its leave

local function showTooltip(self)
    local lines = { self.tooltip() }
    if #lines == 0 or not GameTooltip then return end
    tipFor = self
    local placer = PLACERS[self.tipPlace] or PLACERS.body
    NS.TipGrid.Begin()
    GameTooltip:SetOwner(self, "ANCHOR_NONE")
    local r, g, b = NS.Skin.Color("gtip.title")
    GameTooltip:SetText(lines[1], r, g, b)
    for i = 2, #lines do addTipLine(lines[i]) end
    GameTooltip:Show()
    NS.TipGrid.Paint(GameTooltip)   -- after Show: it measures, widens and shows again
    placer(GameTooltip, self)
end

local function hideTooltip()
    tipFor = nil
    if GameTooltip then GameTooltip:Hide() end
end

--- Give `widget` a tooltip: `fn()` answers the title, then each line (a string, which wraps,
--- `{ text, wrap = false }`, which does not, or `{ grid = rows }`). Read on every hover, so it is
--- never stale, and kept as `widget.tooltip` so a suite reads exactly what a hover would show.
--- Hooked rather than set, so a library widget keeps its own hover tint. A button shows it while
--- disabled too. `place` is `chrome` or nil (a body element; see the header).
--- @param widget table
--- @param fn function
--- @param place string|nil
function CH.AttachTooltip(widget, fn, place)
    widget.tooltip = fn
    widget.tipPlace = place
    if widget.EnableMouse then widget:EnableMouse(true) end
    if widget.SetMotionScriptsWhileDisabled then widget:SetMotionScriptsWhileDisabled(true) end
    widget:HookScript("OnEnter", showTooltip)
    widget:HookScript("OnLeave", hideTooltip)
    widget:HookScript("OnEnter", function(self) WR.WashRowOf(self, true) end)
    widget:HookScript("OnLeave", function(self) WR.WashRowOf(self, false) end)
end

--- Read `widget`'s tooltip again while it is the one shown (a control whose own click changes what
--- the next click does). Nothing while another tooltip, or none, shows.
--- @param widget table|nil
function CH.RefreshTooltip(widget)
    if widget == nil or tipFor ~= widget or not (GameTooltip and GameTooltip:IsShown()) then return end
    showTooltip(widget)
end

--- What a hover over `widget` shows, as a list (title first), or an empty list.
--- @param widget table|nil
--- @return table
function CH.TooltipOf(widget)
    if not (widget and widget.tooltip) then return {} end
    return { widget.tooltip() }
end

-- ── the flat text button ────────────────────────────────────────────────────────────────────

-- The box is the skin's Button, with the fill and edge remapped to the owner tokens `is.btnBg` /
-- `is.btnBorder`; paintTextButton is the degraded arm's box, where S.Button draws nothing.
local BUTTON_OPTS = { tokens = { bg = "is.btnBg", border = "is.btnBorder" } }

local function paintTextButton(b)
    b:SetBackdropColor(NS.SkinColor("is.btnBg"))
    b:SetBackdropBorderColor(NS.SkinColor("is.btnBorder"))
end

--- A flat button's look: the label in `btn.text`, or `btn.hover` under the pointer, the mark in
--- `btn.icon`. Run at build, on the hover and on a skin switch.
--- @param b table a CH.TextButton
function CH.PaintButtonLook(b)
    b.label:SetTextColor(NS.SkinColor(b.isHot and "btn.hover" or "btn.text"))
    if b.art then b.art:SetVertexColor(NS.SkinColor("btn.icon")) end
end

local function buttonHot(b, on)
    b.isHot = on
    CH.PaintButtonLook(b)
end

--- A flat button: the skin's fill and inner line, a label kept centered and a mark beside it
--- (standalone-windows: a wide action button keeps its label). `onClick(b)` runs on a click.
--- @param parent table
--- @param width number
--- @param icon string|nil a declared LibKa0s icon (NS.Icon)
--- @param text string
--- @param onClick function
--- @return table
function CH.TextButton(parent, width, icon, text, onClick)
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetSize(width, K.CONTROL_H)
    local S = NS.SKIN
    if b.SetBackdrop and S.bgFile then
        b:SetBackdrop({ bgFile = S.bgFile, edgeFile = S.edgeFile, edgeSize = S.edgeSize })
        NS.SkinPaint(b, paintTextButton)
    end
    NS.Skin.Button(b, BUTTON_OPTS)
    b.markNudge = 7   -- the label's nudge right past the mark
    b.art = b:CreateTexture(nil, "ARTWORK")
    b.art:SetSize(12, 12)
    b.art:SetPoint("LEFT", b, "LEFT", 6, 0)
    b.art:SetTexture(icon and NS.Icon(icon) or nil)
    b.label = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.label:SetPoint("CENTER", b, "CENTER", b.markNudge, 0)
    NS.Skin.Font(b.label)
    b.label:SetText(text)
    NS.SkinPaint(b.label, function() CH.PaintButtonLook(b) end)
    b:SetScript("OnClick", onClick)
    b:HookScript("OnEnter", function(self) buttonHot(self, true) end)
    b:HookScript("OnLeave", function(self) buttonHot(self, false) end)
    return b
end

--- A TextButton's label and catalog mark: the text, the mark's texture (none when `icon` is nil)
--- and the label centered, nudged right past the mark when there is one.
--- @param b table a CH.TextButton
--- @param text string
--- @param icon string|nil a catalog name (NS.Icon)
function CH.SetButtonMark(b, text, icon)
    b.label:SetText(text)
    b.art:SetTexture(icon and NS.Icon(icon) or nil)
    b.art:SetShown(icon ~= nil)
    b.label:ClearAllPoints()
    b.label:SetPoint("CENTER", b, "CENTER", icon and (b.markNudge or 7) or 0, 0)
end

-- ── the rows ────────────────────────────────────────────────────────────────────────────────

-- One table, rewritten by every read: a repaint reads the font once, and nothing keeps its answer
-- past the next read, so a pass allocates nothing here (performance-§9).
local fontRead = {}

--- The rows' font for one repaint: { face (nil: the skin's painted face), flags (the skin's window
--- flags), shadow (false), plain (nil: the skin's plain color), key (one string per look) }.
--- @return table
function WR.ReadFont()
    local S = NS.Skin
    local flags = S and S.FontFlags and S.FontFlags(nil, "window")
    if type(flags) ~= "string" then flags = "" end
    fontRead.face, fontRead.flags, fontRead.shadow, fontRead.shadowFromSkin = nil, flags, false, true
    fontRead.plain = nil
    fontRead.key = "|" .. flags
    return fontRead
end

--- The rows' metrics for one repaint: { height, fontSize (nil: the template's), icon, font }.
--- @return table
function WR.Metrics()
    local h = K.ROW_H
    return { height = h, fontSize = nil, icon = min(K.ROW_ICON, h - 2), font = WR.ReadFont() }
end

--- Color a table text in `tone` (a C.TONE key; an unknown one is plain).
--- @param fs table a FontString
--- @param tone string|nil
function WR.SetTone(fs, tone)
    local c = C.TONE[tone] or C.TONE.plain
    fs:SetTextColor(c.r, c.g, c.b)
end

-- The skin's generation: bumped on every skin switch, which repaints each text's face at its
-- template's size, so a face cached before it is stale.
local gen = 0

--- A skin switch happened: every cached face and row size is read again on its next use.
function WR.OnLooksChanged() gen = gen + 1 end
if NS.Skin and NS.Skin.OnLooksChanged then NS.Skin.OnLooksChanged(function() WR.OnLooksChanged() end) end

--- A font string at `size` points, keeping its face and flags; nil puts back the size it had
--- before the first change.
--- @param fs table a FontString
--- @param size number|nil
function WR.SetFontSize(fs, size)
    local base = fs.isBaseFont
    if base and fs.isFontGen ~= gen then base, fs.isBaseFont = nil, nil end
    if not base then
        if size == nil then return end
        local file, own, flags = fs:GetFont()
        if type(file) ~= "string" then return end
        base = { file, own, flags or "" }
        fs.isBaseFont, fs.isFontGen = base, gen
    end
    fs:SetFont(base[1], size or base[2], base[3])
end

-- The face, size and flags `fs` was painted in, read once per skin generation. Nil while the
-- string has no font yet.
local function paintedFont(fs)
    local base = fs.isBaseFont
    if base and fs.isFontGen == gen then return base end
    local file, own, flags = fs:GetFont()
    if type(file) ~= "string" then
        fs.isBaseFont = nil
        return nil
    end
    base = { file, own, flags or "" }
    fs.isBaseFont, fs.isFontGen = base, gen
    return base
end

local hudOpts = {}

--- A table text in the rows' look at `size` (nil = the painted size), through S.HudFont. The
--- painted color is kept.
--- @param fs table a FontString
--- @param size number|nil
--- @param font table WR.ReadFont's answer
function WR.SetTableFont(fs, size, font)
    local base = paintedFont(fs)
    if not base then return end
    hudOpts.face, hudOpts.size, hudOpts.flags = font.face or base[1], size or base[2], font.flags
    hudOpts.shadow, hudOpts.shadowFromSkin = font.shadow, font.shadowFromSkin
    local r, g, b, a = fs:GetTextColor()
    NS.Skin.HudFont(fs, hudOpts)
    if r then fs:SetTextColor(r, g, b, a) end
end

local TEXTS  = { "text", "sub", "level", "mark" }
local GLYPHS = { "glyph" }

--- Every text of a row's cells (`row.cells[key].text`, `.sub`, `.level`, `.mark`) in the rows'
--- font at `size`, and the glyphs (`.glyph`: the monospace face) at `size`, once per change. Marks
--- each text a table text (`isTableText`).
--- @param row table
--- @param size number|nil
--- @param font table|nil WR.ReadFont's answer (nil reads it)
function WR.ApplyRowFont(row, size, font)
    font = font or WR.ReadFont()
    local key = (size or 0) .. "|" .. font.key
    if row.isFontSize == key and row.isFontGen == gen then return end
    row.isFontSize, row.isFontGen = key, gen
    for _, f in pairs(row.cells) do
        for _, part in ipairs(TEXTS) do
            local fs = f[part]
            if fs then
                fs.isTableText = true
                WR.SetTableFont(fs, size, font)
            end
        end
        for _, part in ipairs(GLYPHS) do
            local fs = f[part]
            if fs then
                fs.isTableText = true
                WR.SetFontSize(fs, size)
            end
        end
    end
end

--- A row's `list.hover` wash on (`on`) or off, from the row or from anything inside it: the row is
--- the nearest ancestor marked `tipRow`; a frame in none has no wash.
--- @param owner table the hovered frame
--- @param on boolean
function WR.WashRowOf(owner, on)
    local row = NS.RowTooltip.RowOf(owner)
    if row.tipRow == true then NS.Skin.ListRow(row, on and "hover" or "normal") end
end

--- Wash `row` while the pointer is over it.
--- @param row table a frame marked `tipRow`
function WR.HoverWash(row)
    if row.EnableMouse then row:EnableMouse(true) end
    row:HookScript("OnEnter", function(self) WR.WashRowOf(self, true) end)
    row:HookScript("OnLeave", function(self) WR.WashRowOf(self, false) end)
end
