local _, NS = ...
-- modules/ItemSearchPaneSplit.lua — the Search Master window's left pane split (FU-IS-PANE; the owner's
-- notes F2 and F3, Ka0sAddonsCommonTasks docs/2026-12-22-IR_FOLLOWUPS/03_SPEC.md §2.1). Geometry and the
-- one rule of when the verdict shows; modules/ItemSearchVerdictPanel.lua lays the panel out by it and
-- modules/ItemSearchWindow.lua asks it which item the panel judges.
--
-- WHEN THE VERDICT SHOWS (F3). Only for an item, and only on the Items search tab: an item shown while
-- the Items tab is open. A creature, a quest, nothing shown, or the NPCs or Quests tab open, and the
-- panel hides, the Matches list spanning the whole column down to the footer. This replaces R7's verdict
-- on a creature's top drop or the Drops row clicked (IR-IS-W3): a Drops row's click opens its item again.
--
-- THE SPLIT (F2). The column under the search tabs (the Matches header's top down to the footer) splits
-- C.ITEM_SEARCH.PANEL.SPLIT (40%) to the verdict panel at the bottom and the rest, less the GAP between
-- them, to the Matches header and its list above. Each part scrolls on its own. Worked out from the
-- window's height on every repaint and on every step of a corner drag, so a resize keeps the split.
-- Rows so tall that 40% cannot hold the panel's header, its badge and one line give the panel that much
-- and the Matches list the rest.

NS.ItemSearchPaneSplit = NS.ItemSearchPaneSplit or {}
local SPL = NS.ItemSearchPaneSplit
local C   = NS.Constants

local WIN = C.ITEM_SEARCH.WINDOW
local P   = C.ITEM_SEARCH.PANEL
local K   = C.WINDOW

--- The column's top, down from the window's top edge: the title band, the search box and the search
--- tabs with their gaps (modules/ItemSearchWindow.lua's buildTitle and buildSearch,
--- modules/ItemSearchGroups.lua's BuildTabs). The Matches header hangs here.
--- @return number
function SPL.Top()
    local T = WIN.SEARCH_TABS
    return 1 + K.TITLE_H + 8 + K.CONTROL_H + T.TOP + T.H + T.GAP
end

--- The column's bottom, up from the window's bottom edge: the footer and its gap.
--- @return number
function SPL.Bottom()
    return NS.FooterMetric("HEIGHT") + 4
end

local function windowHeight(f)
    local h = f:GetHeight()
    if type(h) ~= "number" or h <= 0 then h = f._h or WIN.HEIGHT end
    return h
end

--- The column's height on window `f`: from the Matches header's top to the footer.
--- @param f table the Search Master window
--- @return number
function SPL.Column(f)
    return math.max(0, windowHeight(f) - SPL.Top() - SPL.Bottom())
end

--- The verdict panel's height on window `f`: SPLIT of the column, rounded, and at least `least` (the
--- panel's header, badge and one line).
--- @param f table
--- @param least number
--- @return number
function SPL.PanelHeight(f, least)
    return math.max(least, math.floor(SPL.Column(f) * P.SPLIT + 0.5))
end

--- The item the verdict panel judges: `shownItem` while the open search tab is the Items tab, else nil.
--- @param shownItem number|nil the item the right pane shows
--- @param openTab string|nil the open search tab (NS.ItemSearchGroups.OpenTab)
--- @return number|nil
function SPL.Judged(shownItem, openTab)
    if shownItem ~= nil and openTab == "items" then return shownItem end
    return nil
end
