local _, NS = ...
-- modules/RowTooltip.lua — the addon's one seam onto LibKa0s-Tooltip-1.0 (standalone-windows,
-- *Tooltip placement*; moved with Item Search from Ka0s Drop Watcher, DropWatcher#19): where every
-- tooltip the addon places itself opens. Each one is a BODY element's or a CHROME element's.
--
-- BODY (RT.Place, RT.PlaceOrFallback, RT.PlaceItemTip): a match row's and a table row's item
-- tooltip, every cell's tooltip, the item header and the verdict panel's lines. The library's
-- PlaceBeside puts the tooltip beside the WINDOW GROUP, outside its outer edge: its TOPLEFT a
-- TIP_GAP right of the group's right edge, else its TOPRIGHT a TIP_GAP left of its left edge, its
-- top level with the ROW's top (the nearest ancestor marked `tipRow`; else the hovered frame),
-- clamped on screen. With room on neither side, it attaches above the row (the library's fallback).
--
-- THE WINDOW GROUP (RT.GroupOf). The outermost frame under UIParent the row sits in, and every
-- frame that frame names in `tipDocks` while it is shown and docked beside it (`dock` right or
-- left). The Search Master window docks nothing today, so its group is the window alone; the rule
-- stays general so a docked panel takes room the day one exists. A window row's tooltip sits flush
-- beside the window itself and goes past a docked panel only when that flush rectangle would
-- overlap it (RT.FlushOverlaps).
--
-- CHROME (RT.PlaceChrome): a title-bar control, a tab, a section header's control, a footer line or
-- mark. The library's PlaceAttached centers the tooltip on the control, TIP_GAP above it, below
-- only when the screen has no room above.
--
-- NEVER THE CURSOR. Every placement is applied after Show (so the tooltip's real size is measured)
-- and the tooltip is owned at ANCHOR_NONE. Both rules go through the library's PlaceOr (Tooltip
-- minor 2, RV124A-IS), which remembers the whole chain as one call for its Replace. When the library
-- is absent or a geometry read is not a plain number, the fallback attaches the tooltip centered
-- above the element (BOTTOM on its TOP, TIP_GAP up), as the library's own sites do; never at the
-- pointer, never at a corner.
--
-- HIDING (RT.HideFor): a leave hides the game tooltip only while the control left still owns it
-- (the library's HideFor), so a tooltip another frame took in the meantime stays up. The window's
-- close passes no owner and hides it whoever owns it.

NS.RowTooltip = NS.RowTooltip or {}
local RT = NS.RowTooltip
local K  = NS.Constants.WINDOW

-- The placement major (minor 2 or later: PlaceOr, FollowGrowth, HideFor), read at call time (a
-- suite's spy reaches it), or nil.
local function tipLib()
    local Tip = LibStub and LibStub("LibKa0s-Tooltip-1.0", true)
    if type(Tip) == "table" and type(Tip.PlaceBeside) == "function" and type(Tip.PlaceOr) == "function"
        and type(Tip.FollowGrowth) == "function" and type(Tip.HideFor) == "function" then
        return Tip
    end
    return nil
end

local function parentOf(frame)
    local p = frame.GetParent and frame:GetParent()
    if type(p) ~= "table" or p == frame or p == UIParent then return nil end
    return p
end

local function isRow(f) return f.tipRow == true end

--- The row `owner` sits in: its nearest ancestor marked `tipRow`, else `owner` itself.
--- @param owner table the hovered frame
--- @return table
function RT.RowOf(owner)
    local f = owner
    for _ = 1, 32 do
        if isRow(f) then return f end
        f = parentOf(f)
        if not f then return owner end
    end
    return owner
end

-- The outermost frame under UIParent `f` sits in (`f` itself when it is one).
local function outerOf(f)
    for _ = 1, 32 do
        local p = parentOf(f)
        if not p then return f end
        f = p
    end
    return f
end

local function dockedBeside(panel)
    return panel.dock == "right" or panel.dock == "left"
end

--- The window group `element` sits in, as LibKa0s-Tooltip-1.0's PlaceBeside reads one:
--- `{ main, panels }`, `main` the outermost frame under UIParent and `panels` every frame it names
--- in `tipDocks` that is docked beside it (the library keeps the shown ones), in name order.
--- @param element table
--- @return table
function RT.GroupOf(element)
    local main = outerOf(element)
    local names, panels = {}, {}
    for name, panel in pairs(main.tipDocks or {}) do
        if type(panel) == "table" and panel ~= main and dockedBeside(panel) then names[#names + 1] = name end
    end
    table.sort(names)
    for _, name in ipairs(names) do panels[#panels + 1] = main.tipDocks[name] end
    return { main = main, panels = panels }
end

-- A plain, non-secret number, or nil (the library's guard: no arithmetic touches a secret).
local function num(v)
    if type(v) ~= "number" or NS.Compat.IsSecret(v) then return nil end
    return v
end

local function read(frame, method)
    local fn = type(frame) == "table" and frame[method]
    if type(fn) ~= "function" then return nil end
    return num(fn(frame))
end

-- A frame's left, bottom, right and top in screen units (its own times its effective scale), or nil.
local function screenRect(frame)
    local l, b, r, t = read(frame, "GetLeft"), read(frame, "GetBottom"), read(frame, "GetRight"), read(frame, "GetTop")
    if not (l and b and r and t) then return nil end
    local s = read(frame, "GetEffectiveScale") or 1
    return l * s, b * s, r * s, t * s
end

-- The docked panel of `group` that `row` sits in, or nil (a window row).
local function hostPanel(row, group)
    local set = {}
    for _, p in ipairs(group.panels) do set[p] = true end
    local f = row
    for _ = 1, 32 do
        if set[f] then return f end
        f = parentOf(f)
        if not f then return nil end
    end
    return nil
end

local function isShown(frame)
    local fn = frame.IsShown
    return type(fn) ~= "function" or fn(frame) and true or false
end

--- Whether `tip` placed flush beside the window `group.main` (the body rule on the window alone:
--- right when it fits, else left, TIP_GAP off, its top level with `row`'s, clamped on screen) would
--- overlap a shown docked panel of `group`. True too when the flush spot cannot be predicted (no
--- screen, no tooltip size, an unreadable window or row, no room beside the window), so the caller
--- keeps the whole group; a panel that cannot be measured takes no room.
--- @param tip table a GameTooltip, shown
--- @param row table the row the hovered frame sits in
--- @param group table RT.GroupOf(row)
--- @return boolean
-- The flush rectangle's left, bottom, right and top in screen units: beside the window `main`
-- (right when it fits, else left, TIP_GAP off), its top level with `row`'s, clamped on screen. Nil
-- when it cannot be predicted (no screen, no tooltip size, an unreadable window or row, no room).
local function flushRect(tip, row, main)
    local ui = UIParent
    local uiS = read(ui, "GetEffectiveScale") or 1
    local sw, sh = read(ui, "GetWidth"), read(ui, "GetHeight")
    local tw, th = read(tip, "GetWidth"), read(tip, "GetHeight")
    local ml, _, mr = screenRect(main)
    local _, _, _, rt = screenRect(row)
    if not (sw and sh and tw and th and ml and rt) then return nil end
    sw, sh = sw * uiS, sh * uiS
    local ts = read(tip, "GetEffectiveScale") or 1
    tw, th = tw * ts, th * ts
    local gap = K.TIP_GAP
    local l
    if mr + gap + tw <= sw then l = mr + gap elseif ml - gap - tw >= 0 then l = ml - gap - tw else return nil end
    local top = math.min(math.max(rt, th), sh)
    return l, top - th, l + tw, top
end

function RT.FlushOverlaps(tip, row, group)
    local l, b, r, top = flushRect(tip, row, group.main)
    if not l then return true end
    for _, p in ipairs(group.panels) do
        if isShown(p) then
            local pl, pb, pr, pt = screenRect(p)
            if pl and l < pr and pl < r and b < pt and pb < top then return true end
        end
    end
    return false
end

--- The body rule on a shown tooltip, its top level with the row's top (LibKa0s-Tooltip-1.0's
--- PlaceBeside): a window row's flush beside the window unless that would overlap a docked panel
--- (RT.FlushOverlaps), else, and for a panel's own row, beside the whole window group. Answers
--- `right` or `left`, the library's fallback `above` or `below` (no room beside the group), or nil
--- with nothing placed (no library, or geometry that cannot be read; the caller attaches it).
--- @param tip table a GameTooltip, shown
--- @param owner table the hovered frame
--- @return string|nil
function RT.Place(tip, owner)
    local Tip = tipLib()
    if not Tip then return nil end
    local row = RT.RowOf(owner)
    local group = RT.GroupOf(row)
    if #group.panels > 0 and not hostPanel(row, group) and not RT.FlushOverlaps(tip, row, group) then
        return Tip.PlaceBeside(tip, row, { main = group.main, panels = {} })
    end
    return Tip.PlaceBeside(tip, row, group)
end

-- The fallback of both rules without the library: centered above `element`, TIP_GAP up, by a
-- relative point (the library's PlaceOr falls back to the same point).
local function attachAbove(tip, element)
    tip:ClearAllPoints()
    tip:SetPoint("BOTTOM", element, "TOP", 0, K.TIP_GAP)
    return "attached"
end

--- The chrome rule on a shown tooltip: centered on `owner`, above it, below only when the screen
--- has no room above (LibKa0s-Tooltip-1.0's PlaceOr, chrome kind: PlaceAttached); else (no library,
--- unreadable geometry) attached above it. Answers `above`, `below` or `attached`.
--- @param tip table a GameTooltip, shown
--- @param owner table the hovered control
--- @return string
function RT.PlaceChrome(tip, owner)
    local Tip = tipLib()
    if Tip then return Tip.PlaceOr(tip, owner, "chrome") end
    return attachAbove(tip, owner)
end

--- Place a shown body tooltip: RT.Place for the row the hovered frame sits in, else (no library,
--- unreadable geometry) attached above that row (LibKa0s-Tooltip-1.0's PlaceOr with RT.Place as
--- its kind; RT.Place re-derives the same row from it). Answers what RT.Place did, or `attached`.
--- @param tip table a GameTooltip, shown
--- @param owner table the hovered frame
--- @return string
function RT.PlaceOrFallback(tip, owner)
    local Tip, row = tipLib(), RT.RowOf(owner)
    if Tip then return Tip.PlaceOr(tip, row, RT.Place) end
    return attachAbove(tip, row)
end

-- LATE GROWTH (ISR3-DW-09: the Search Master window's Makes cell once opened its item's tooltip at
-- the top right of the screen, over the window). An item the
-- client has not cached yet (a recipe's product the player never saw) shows a short "Retrieving
-- item information" tooltip at Show, which the body rule places; the client then refills it when
-- the item arrives and it grows. A tooltip placed for its first size no longer fits where it was
-- put: the screen clamp slides it back over the window, and the comparison anchor type the placer
-- set re-anchors it on the owner's corner. RT.PlaceItemTip places it, then hands it to the
-- library's FollowGrowth (Tooltip minor 2, RV124A-IS, promoted from this file's own machinery):
-- placed again, by the same remembered PlaceOr chain, on each OnSizeChanged and once on the next
-- frame, while the hovered frame still owns the shown tooltip. Its OnHide, or another owner, ends it.

--- RT.PlaceOrFallback for an ITEM tooltip, which the client may fill again after Show: it is placed
--- again, by the same rule, when it changes size and once on the next frame, while `owner` owns it.
--- Answers what the first placement did.
--- @param tip table a GameTooltip, shown
--- @param owner table the hovered frame
--- @return string
function RT.PlaceItemTip(tip, owner)
    local side = RT.PlaceOrFallback(tip, owner)
    local Tip = tipLib()
    if Tip then Tip.FollowGrowth(tip, owner) end
    return side
end

--- Hide `tip` only while `owner` still owns it (LibKa0s-Tooltip-1.0's HideFor; without the library,
--- the client's IsOwned). `owner` nil hides it whoever owns it: the window's close. Answers whether
--- it was hidden.
--- @param tip table|nil a GameTooltip
--- @param owner table|nil the control the pointer left
--- @return boolean
function RT.HideFor(tip, owner)
    if type(tip) ~= "table" then return false end
    if owner == nil then tip:Hide(); return true end
    local Tip = tipLib()
    if Tip then return Tip.HideFor(tip, owner) end
    local fn = tip.IsOwned
    if type(fn) == "function" and not fn(tip, owner) then return false end
    tip:Hide()
    return true
end
