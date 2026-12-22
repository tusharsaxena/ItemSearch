local addonName, NS = ...
-- settings/ItemSearchPage.lua — the Item Search page's host pieces (Item Search spec §4.7,
-- mockup board 3; moved from Ka0s Drop Watcher, DropWatcher#19): settings/Pages.lua registers the
-- page and takes these.
--
--   Settings.ItemSearchPage.SectionOrder  Section order's afterSubgroup: the section order as a drag
--                                         list (LibKa0s-Widgets-1.0 ReorderPool, the widget set's
--                                         pooled reorder control, options-ui-§18; LibKa0s#161), a row
--                                         per section in the stored order. A drop writes the whole
--                                         order through the seam (`tooltip.order`, a map row).
--   Settings.ItemSearchPage.SectionIcons  Section icons' afterSubgroup (IS-7): one LibKa0s O.IconChooser
--                                         per section heading, over the `tooltip.icons` and
--                                         `tooltip.iconColors` map rows (NS.ItemSearchHeadIcons).
--   Settings.ItemSearchPage.Park          the placeholder's OnRelease: ends a drag in flight (the
--                                         list's Cancel, which keeps its rows), then parks the list's
--                                         host off its placeholder.
--   Settings.ItemSearchPage.WaypointsProbe  Map pins' afterSubgroup: the kept Waypoints body's probe
--                                         on the choice that shows or hides the arrow's rows.
--
-- The page has no Keybindings tab: the Item Search key is set on General > Keybindings (the
-- settings reorg of 2026-11-29).
--
-- THE HOST IS BUILT ONCE and re-parented to a fresh AceGUI placeholder on each render, as Drops ›
-- Situations' table is (Ka0s Drop Watcher's settings/PageEditors.lua): its rows are raw frames, and a raw frame left on
-- a released AceGUI container would ride it into whatever AceGUI hands that container to next. The
-- placeholder's own OnRelease parks it (options-ui-§19, the canonical undo). The page keeps its tab
-- bodies (`keep`, LibKa0s#160; settings/Pages.lua): a tab click or a profile switch leaves the host on
-- its kept placeholder, hidden and shown with it, and the refresher binds the rows again. THE LIST IS BUILT ONCE with the host (LibKa0s-Widgets-1.0's ReorderPool, LibKa0s#161): it owns
-- its rows, handles and boxes, made once and bound again on every render (`Refresh`), so nothing is
-- made per render and nothing rides an AceGUI pool. Park ends a drag in flight and keeps the rows.

local Settings = NS.Settings
local L        = NS.L

local ISP = {}
Settings.ItemSearchPage = ISP

ISP.ORDER_PATH = "tooltip.order"
ISP.ROW_H      = 24   -- a row's box
ISP.STRIDE     = 28   -- top of a row to the next row's top: the drop arithmetic's step
local HANDLE_W_FALLBACK = 30
local LABEL_GAP = 8

local function H() return NS.Helpers end

local function widgets()
    local W = LibStub and LibStub("LibKa0s-Widgets-1.0", true)
    return (W and W.ReorderPool) and W or nil
end

local function labelOf(key)
    for _, s in ipairs(Settings.ITEM_SEARCH_SECTIONS) do
        if s.key == key then return s.label end
    end
    return key
end

-- ── pure ────────────────────────────────────────────────────────────────────────────────────

--- `order` with its `from`th entry moved to `to` (a fresh table; `order` is not changed). An
--- index outside the list leaves the order as it was.
--- @param order table
--- @param from number
--- @param to number
--- @return table
function ISP.Moved(order, from, to)
    local out = {}
    for i, key in ipairs(order) do out[i] = key end
    if type(from) ~= "number" or type(to) ~= "number" or not out[from] then return out end
    local key = table.remove(out, from)
    table.insert(out, math.max(1, math.min(#out + 1, to)), key)
    return out
end

--- The sections in the order the tooltip writes them (NS.ItemSearchTip.Options' order: the stored
--- one, known keys once each, any missing key after it in the default order).
--- @return table
function ISP.Order()
    return NS.ItemSearchTip.Options().order
end

--- Move one section and store the whole order through the seam. Answers the seam's answer.
--- @param from number
--- @param to number
function ISP.Move(from, to)
    if from == to then return true end
    return NS.SchemaRuntime.Set(ISP.ORDER_PATH, ISP.Moved(ISP.Order(), from, to))
end

-- ── the list ────────────────────────────────────────────────────────────────────────────────

local function gutter()
    local W = widgets()
    return (W and W.ROW_BOX and W.ROW_BOX.HANDLE_W) or HANDLE_W_FALLBACK
end

-- A row's label, made once per pooled row (the list's `create`).
local function createRow(row)
    row.label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    row.label:SetPoint("LEFT", row, "LEFT", gutter() + LABEL_GAP, 0)
    row.label:SetJustifyH("LEFT")
end

-- Row `i` names the section the tooltip writes `i`th, in the panel's body color (the list's `bind`);
-- answers the carried copy's words.
local function bindRow(row, i)
    local key = ISP.Order()[i]
    row.key = key
    row.label:SetText(labelOf(key))
    local r, g, b = NS.SkinPanelColor("text.body")
    if r then row.label:SetTextColor(r, g, b) end
    return { ghostText = labelOf(key), draggable = true }
end

-- The host and its one list, built once (ReorderPool, LibKa0s#161): a drop stores the new order and
-- binds the rows again. `t.rows` is the pool (top to bottom), for the suites.
local function buildHost(ctx)
    local host = CreateFrame("Frame", nil, ctx.panel)
    host:Hide()
    local t = { host = host, rows = {} }
    local W = widgets()
    if not W then return t end
    t.list = W.ReorderPool(host, {
        stride = ISP.STRIDE, rowHeight = ISP.ROW_H, owner = addonName,
        count = function() return #Settings.ITEM_SEARCH_SECTIONS end,
        handleIcon = NS.Icon and NS.Icon("move") or nil,
        handleTooltip = L["Drag to reorder"],
        create = createRow, bind = bindRow,
        onMove = function(from, to)
            if ISP.Move(from, to) then t.list:Refresh() end
        end,
    })
    t.rows = t.list.frames
    return t
end

-- Bind every row again: the stored order, the skin's colors.
local function paintRows(t)
    if t.list then t.list:Refresh() end
end

--- End a drag in flight (the list keeps its rows), then park the host: the placeholder's OnRelease
--- (a structural refresh releasing the body), and the suites.
--- @param ctx table
function ISP.Park(ctx)
    if ctx.isSectionList then ctx.isSectionList:Cancel() end
    local t = ctx.isSectionOrder
    if not t then return end
    t.host:Hide()
    t.host:SetParent(ctx.panel)
    t.host:ClearAllPoints()
end

--- Section order's afterSubgroup (its heading is the subsection's, drawn by the flow engine): the
--- one-line help, then the drag list on a placeholder the height of its rows. Repainted on every render and after every write (Defaults, a profile
--- switch, `/is set`), through the page's refreshers.
--- @param ctx table
function ISP.SectionOrder(ctx)
    local h = H()
    local scroll = h.EnsureScroll(ctx)
    if not scroll then return end
    h.TextRow(ctx, L["The order the tooltip writes its sections in. Drag a section by its handle to move it."],
        { fontObject = "GameFontHighlightSmall", gapBelow = true }) -- the row gap above the list (LibKa0s#127)
    local holder = H().AceGUI:Create("SimpleGroup")
    NS.SkinPaintAce(holder)
    holder:SetLayout(nil)
    holder:SetFullWidth(true)
    holder:SetHeight(ISP.STRIDE * #Settings.ITEM_SEARCH_SECTIONS + 4)
    scroll:AddChild(holder)
    local t = ctx.isSectionOrder or buildHost(ctx)
    ctx.isSectionOrder = t
    NS.SkinOnRelease(holder, function(w)
        if t.host:GetParent() == w.frame then ISP.Park(ctx) end
    end)
    t.host:SetParent(holder.frame)
    t.host:ClearAllPoints()
    t.host:SetAllPoints(holder.frame)
    t.host:Show()
    paintRows(t)
    ctx.isSectionList = t.list
    ctx.refreshers[#ctx.refreshers + 1] = function() paintRows(t) end
end

-- ── the Waypoints tab's probe (LibKa0s#160) ──────────────────────────────────────────────────

--- Map pins' afterSubgroup: draws nothing; takes the kept body's probe on the Waypoints choice, whose
--- value shows or hides the arrow's rows (their `shownWhen`), a shape no refresher redraws. A profile
--- switch to another choice builds the tab anew; the same choice re-shows it.
--- @param ctx table
function ISP.WaypointsProbe(ctx)
    local h = H()
    if type(h.KeepProbe) == "function" then
        h.KeepProbe(ctx, function() return NS.GetSetting(NS.ItemSearchWaypoint.SETTING) end)
    end
end

-- ── Section icons (IS-7, ItemSearch#7) ──────────────────────────────────────────────────────

--- The Section icons rows' spec for section `s` (Settings.ITEM_SEARCH_SECTIONS' entry): O.IconChooser
--- reads the stored pick and color, draws the shipped icon for none, and writes through
--- NS.ItemSearchHeadIcons (a pick equal to the shipped icon is stored as none; a color only with a
--- glyph). The browser is the Options instance's own lease (`db`: a profile change closes it), built
--- on the first click, never at render.
--- @param s table
--- @return table
function ISP.IconSpec(s)
    local HI, key = NS.ItemSearchHeadIcons, s.key
    return {
        label = s.label, title = NS.Constants.BRAND_SHORT, db = NS.db,
        tooltip = L["Opens the icon browser, on this section's icon: a game icon, a marker or a glyph, which takes a color."],
        get = function() return HI.Pick(key), HI.ColorOf(key) end,
        default = function() return HI.DEFAULTS[key] end,
        choose = function(icon, color) HI.Set(key, icon, color) end,
        setColor = function(color) HI.SetColor(key, color) end,
    }
end

--- Section icons' afterSubgroup (its heading is the subsection's, drawn by the flow engine): the
--- one-line help, then one icon chooser per section, in the sections' default order. Nothing is drawn
--- without the Options instance's O.IconChooser (a library older than v1.123.0, or none). Each row
--- repaints on every render and after every write through the page's refreshers (the chooser's own).
--- @param ctx table
function ISP.SectionIcons(ctx)
    local h = H()
    if type(h.IconChooser) ~= "function" then return end
    h.TextRow(ctx, L["The icon in front of each section's heading, in the tooltip and the Item Search window."],
        { fontObject = "GameFontHighlightSmall", gapBelow = true })
    for _, s in ipairs(Settings.ITEM_SEARCH_SECTIONS) do h.IconChooser(ctx, ISP.IconSpec(s)) end
end

-- The addon's stand-down closes the icon browser and refuses an open until the stand-up (the Options
-- instance's leases, built or not: a lease built later starts down).
local function chooserStep(name)
    return function()
        local h = H()
        if h and type(h[name]) == "function" then h[name]() end
    end
end
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = chooserStep("IconChooserStandDown")
NS.STAND_UP[#NS.STAND_UP + 1] = chooserStep("IconChooserStandUp")
