local addonName, NS = ...
-- settings/SectionList.lua — the Contents tabs' Sections list (FU-IS-SECTLIST, the owner 2026-12-23,
-- two screenshots: "Make both of these just the drag and drop container with an enabled checkbox for
-- each row"): one drag list a page, a row a tooltip section, each row the library's drag handle and an
-- enabled checkbox carrying the section's label and tooltip. Dragging a row writes the whole order;
-- the box writes that section's switch. The Item Search page's (settings/ItemSearchPage.lua, over
-- `tooltip.order` and `tooltip.sections.*`) and the Creatures page's (settings/CreaturePage.lua, over
-- `creatures.sectionOrder` and `creatures.sections.*`) are the same list over their own spec.
--
--   Settings.SectionList.Moved(order, from, to)   a fresh order with one entry moved (pure)
--   Settings.SectionList.Move(spec, from, to)     move one section and store the whole order
--   Settings.SectionList.Toggle(spec, key, on)    store one section's switch
--   Settings.SectionList.Render(ctx, spec)        the subsection's afterSubgroup: the help, then the list
--   Settings.SectionList.Park(ctx)                end a drag in flight, park the host off its placeholder
--
-- A spec: `{ orderPath, sections = { { key, label, tip } }, pathOf = fn(key) -> the switch's path,
-- order = fn() -> the order the block writes (known keys once each), disabled = fn() -> the boxes
-- dimmed, help = the one-line help }`.
--
-- THE ROW. LibKa0s-Widgets-1.0's ReorderPool (options-ui-§18, LibKa0s#161) owns the row frames, their
-- handles and boxes, made once and bound again on every repaint. Each row is dressed once (`create`)
-- with one AceGUI CheckBox, painted in the panel's skin as every other row's box (NS.SkinPaintAce),
-- its frame parented to the row past the handle's gutter: the box and its label are the row's content,
-- so a click on the label ticks it too, as on the flow's checkboxes. `bind` points the row at the
-- section the block writes `i`th: the box's label, value and dimming, and its tooltip (attached again
-- only when the row's section changed). Every script reads the row's section at fire time
-- (`row.key`), never an upvalue. The list is never released while the page lives (Park keeps it), so
-- the boxes are never handed back to AceGUI.
--
-- COMBAT. A box and a drop are host writes the page's combat cover may not see first: each asks the
-- Options instance's refusal (O.RefuseInCombat, options-ui-§2) and, refused, writes nothing; the box
-- goes back to the stored value.
--
-- THE HOST IS BUILT ONCE and re-parented to a fresh AceGUI placeholder on each render; the
-- placeholder's OnRelease parks it (options-ui-§19). The pages keep their tab bodies (`keep`,
-- LibKa0s#160): a tab click or a profile switch leaves the host on its kept placeholder and the
-- refresher binds the rows again.

local Settings = NS.Settings
local L        = NS.L

local SL = {}
Settings.SectionList = SL

SL.ROW_H  = 24   -- a row's box
SL.STRIDE = 28   -- top of a row to the next row's top: the drop arithmetic's step
local HANDLE_W_FALLBACK = 30
local CHECK_GAP = 6
local RIGHT_PAD = 4

local function H() return NS.Helpers end

local function widgets()
    local W = LibStub and LibStub("LibKa0s-Widgets-1.0", true)
    return (W and W.ReorderPool) and W or nil
end

local function gutter()
    local W = widgets()
    return (W and W.ROW_BOX and W.ROW_BOX.HANDLE_W) or HANDLE_W_FALLBACK
end

local function sectionOf(spec, key)
    for _, s in ipairs(spec.sections) do
        if s.key == key then return s end
    end
    return { key = key, label = tostring(key), tip = "" }
end

-- True, having printed the library's notice, while the panel is combat-locked.
local function refused(kind, subject)
    local h = H()
    return h ~= nil and type(h.RefuseInCombat) == "function" and h.RefuseInCombat(kind, subject) == true
end

-- ── pure ────────────────────────────────────────────────────────────────────────────────────

--- `order` with its `from`th entry moved to `to` (a fresh table; `order` is not changed). An index
--- outside the list leaves the order as it was.
--- @param order table
--- @param from number
--- @param to number
--- @return table
function SL.Moved(order, from, to)
    local out = {}
    for i, key in ipairs(order) do out[i] = key end
    if type(from) ~= "number" or type(to) ~= "number" or not out[from] then return out end
    local key = table.remove(out, from)
    table.insert(out, math.max(1, math.min(#out + 1, to)), key)
    return out
end

-- ── the writes ──────────────────────────────────────────────────────────────────────────────

--- Move one section and store the whole order through the seam. Answers the seam's answer; false,
--- having written nothing, in combat.
--- @param spec table
--- @param from number
--- @param to number
--- @return boolean
function SL.Move(spec, from, to)
    if from == to then return true end
    if refused("move", spec.orderPath) then return false end
    return (NS.SchemaRuntime.Set(spec.orderPath, SL.Moved(spec.order(), from, to))) and true or false
end

--- Store section `key`'s switch through the seam (the same path as the switch the list replaced).
--- Answers the seam's answer; false, having written nothing, in combat.
--- @param spec table
--- @param key string
--- @param on boolean
--- @return boolean
function SL.Toggle(spec, key, on)
    local path = spec.pathOf(key)
    if refused("toggle", path) then return false end
    return (NS.SchemaRuntime.Set(path, on and true or false)) and true or false
end

-- ── the list ────────────────────────────────────────────────────────────────────────────────

-- A row's box, made once per pooled row (the list's `create`): an AceGUI CheckBox on the row, past the
-- handle's gutter, its writes through the spec.
local function createRow(t, spec, row)
    local cb = H().AceGUI:Create("CheckBox")
    NS.SkinPaintAce(cb)
    cb.frame:SetParent(row)
    cb.frame:ClearAllPoints()
    cb.frame:SetPoint("LEFT", row, "LEFT", gutter() + CHECK_GAP, 0)
    cb.frame:SetPoint("RIGHT", row, "RIGHT", -RIGHT_PAD, 0)
    cb.frame:Show()
    cb:SetCallback("OnValueChanged", function(_, _, value)
        local key = row.key
        if key then SL.Toggle(spec, key, value) end
        if t.list then t.list:Refresh() end
    end)
    row.check = cb
end

-- Row `i` names the section the block writes `i`th (the list's `bind`); answers the carried copy's words.
local function bindRow(spec, row, i)
    local key = spec.order()[i]
    local s = sectionOf(spec, key)
    row.key = key
    local cb = row.check
    cb:SetLabel(s.label)
    cb:SetValue(NS.GetSetting(spec.pathOf(key)) == true)
    cb:SetDisabled(spec.disabled ~= nil and spec.disabled() == true)
    if row.tipKey ~= key then
        row.tipKey = key
        local h = H()
        if type(h.AttachTooltip) == "function" then h.AttachTooltip(cb, s.label, s.tip) end
    end
    return { ghostText = s.label, draggable = true }
end

-- The host and its one list, built once (ReorderPool, LibKa0s#161): a drop stores the new order and
-- binds the rows again. `t.rows` is the pool (top to bottom), for the suites.
local function buildHost(ctx, spec)
    local host = CreateFrame("Frame", nil, ctx.panel)
    host:Hide()
    local t = { host = host, rows = {} }
    local W = widgets()
    if not W then return t end
    t.list = W.ReorderPool(host, {
        stride = SL.STRIDE, rowHeight = SL.ROW_H, owner = addonName,
        count = function() return #spec.sections end,
        handleIcon = NS.Icon and NS.Icon("move") or nil,
        handleTooltip = L["Drag to reorder"],
        create = function(row) createRow(t, spec, row) end,
        bind = function(row, i) return bindRow(spec, row, i) end,
        onMove = function(from, to)
            if SL.Move(spec, from, to) then t.list:Refresh() end
        end,
    })
    t.rows = t.list.frames
    return t
end

-- Bind every row again: the stored order and switches, the dimming, the skin's colors.
local function paintRows(t)
    if t.list then t.list:Refresh() end
end

--- End a drag in flight (the list keeps its rows), then park the host: the placeholder's OnRelease
--- (a structural refresh releasing the body), and the suites.
--- @param ctx table
function SL.Park(ctx)
    if ctx.isSectionList then ctx.isSectionList:Cancel() end
    local t = ctx.isSectionOrder
    if not t then return end
    t.host:Hide()
    t.host:SetParent(ctx.panel)
    t.host:ClearAllPoints()
end

--- The Sections subsection's afterSubgroup (its heading is the subsection's, drawn by the flow
--- engine): the one-line help, then the list on a placeholder the height of its rows. Repainted on
--- every render and after every write (Defaults, a profile switch, `/is set`), through the page's
--- refreshers. One list a page: `ctx.isSectionOrder` (the host) and `ctx.isSectionList` (the list).
--- @param ctx table
--- @param spec table
function SL.Render(ctx, spec)
    local h = H()
    local scroll = h.EnsureScroll(ctx)
    if not scroll then return end
    h.TextRow(ctx, spec.help, { fontObject = "GameFontHighlightSmall", gapBelow = true }) -- the row gap above the list (LibKa0s#127)
    local holder = h.AceGUI:Create("SimpleGroup")
    NS.SkinPaintAce(holder)
    holder:SetLayout(nil)
    holder:SetFullWidth(true)
    holder:SetHeight(SL.STRIDE * #spec.sections + 4)
    scroll:AddChild(holder)
    local t = ctx.isSectionOrder or buildHost(ctx, spec)
    ctx.isSectionOrder = t
    NS.SkinOnRelease(holder, function(w)
        if t.host:GetParent() == w.frame then SL.Park(ctx) end
    end)
    t.host:SetParent(holder.frame)
    t.host:ClearAllPoints()
    t.host:SetAllPoints(holder.frame)
    t.host:Show()
    paintRows(t)
    ctx.isSectionList = t.list
    ctx.refreshers[#ctx.refreshers + 1] = function() paintRows(t) end
end
