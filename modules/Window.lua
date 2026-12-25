local _, NS = ...
-- modules/Window.lua — NS.Window, the one surface every opener of the Search Master window calls (the
-- `show` / `hide` / `toggle` verbs, the launcher's Show window entry, test mode, the key bindings,
-- the Master controls), over the window itself (modules/ItemSearchWindow.lua); and the two key
-- bindings' buttons and labels (launcher-§6: one module owns the binding globals).
--
-- THE BINDINGS (Bindings.xml, in this addon's category):
--   * Show window, `CLICK SearchMasterToggleWindow:LeftButton` (launcher-§6): one toggle per press,
--     W.Toggle, the handler `/sm toggle` and the launcher's Show window run. No default key.
--   * Search Master, `CLICK SearchMasterKey:LeftButton` (C.ITEM_SEARCH.BINDING, owner ruling R11): the
--     item under the pointer opened in the window, or the window toggled (NS.ItemSearchKey.Press).
--     Ctrl-Alt-S is set for it once per character, only while that key runs nothing
--     (modules/ItemSearchKey.lua); Bindings.xml carries no `default` attribute (launcher-§6).
--   * Show Wowhead link, `CLICK SearchMasterWowheadKey:LeftButton` (C.ITEM_SEARCH.WOWHEAD.BINDING, the
--     owner's request of 2026-12-19): the item, creature or quest under the pointer in the Wowhead
--     link window (NS.Wowhead.Press). Ctrl-Alt-W is set for it once per character by the same rules.
-- All three buttons are plain (no secure template), hidden, and named for good: the client stores the
-- player's key against the name, so a rename unbinds every player's key. A press while stood down
-- refuses on the one refusal line, as `/sm toggle` does.
--
-- LOAD-BEARING: creates the binding buttons and publishes NS.BINDINGS at FILE SCOPE, read by
-- settings/General.lua's Keybindings tab and settings/ItemSearchPage.lua at FILE SCOPE (the
-- # Modules -> # Settings order).

NS.Window = NS.Window or {}
local W = NS.Window
local L, C = NS.L, NS.Constants

local function ISW() return NS.ItemSearchWindow end

W.FRAME_NAME = C.ITEM_SEARCH.WINDOW.NAME

--- The window frame, or nil before the first show (the suites and the skin-switch test read it).
function W.Frame() return ISW().Frame() end

function W.IsShown() return ISW().IsShown() end

--- Show the window (empty, the search box focused). Refused while stood down, through the one
--- refusal helper; refused with a line while the window is switched off.
--- @return boolean
function W.Show()
    local refusal = NS.StoodDownRefusal()
    if refusal then NS.Print(refusal) return false end
    if ISW().IsShown() then return true end
    if not ISW().Available() then
        NS.Print(L["Search Master's window is switched off."])
        return false
    end
    return ISW().Open()
end

function W.Hide() ISW().Close() end

--- `/sm toggle`, the launcher's Show window entry (toggleWindow) and the Show window key binding.
--- @return boolean shown
function W.Toggle()
    local refusal = NS.StoodDownRefusal()
    if refusal then NS.Print(refusal) return false end
    return ISW().Toggle()
end

--- One repaint of an open window (the perf scenarios and the suites).
function W.Render() ISW().Refresh() end

--- Re-apply the stored scale, opacity, lock, size and position, and repaint an open window.
function W.ApplySettings() ISW().ApplySettings() end

--- Master controls' Reset position: the window back to the screen's center.
function W.ResetPosition() ISW().ResetPosition() end

--- The stand-down: the window comes down with the addon (slash-commands-§7).
function W.StandDown() W.Hide() end

-- ---------------------------------------------------------------------------------------------
-- The key bindings (see the header). Each button is filed under its permanent name.
-- ---------------------------------------------------------------------------------------------
W.TOGGLE_BUTTON = "SearchMasterToggleWindow"
W.KEY_BUTTON = "SearchMasterKey"
W.WOWHEAD_BUTTON = "SearchMasterWowheadKey"
do
    local toggle = CreateFrame("Button", W.TOGGLE_BUTTON, UIParent)
    toggle:RegisterForClicks("AnyDown")
    toggle:SetScript("OnClick", function() W.Toggle() end)
    toggle:Hide()
    W.__toggleButton = toggle   -- the binding suites drive it by reference

    local key = CreateFrame("Button", W.KEY_BUTTON, UIParent)
    key:RegisterForClicks("AnyDown")
    key:SetScript("OnClick", function() NS.ItemSearchKey.Press() end)
    key:Hide()
    W.__keyButton = key

    local wowhead = CreateFrame("Button", W.WOWHEAD_BUTTON, UIParent)
    wowhead:RegisterForClicks("AnyDown")
    wowhead:SetScript("OnClick", function() NS.Wowhead.Press() end)
    wowhead:Hide()
    W.__wowheadButton = wowhead

    BINDING_HEADER_SEARCHMASTER = C.BRAND
    local toggleCommand = ("CLICK %s:LeftButton"):format(W.TOGGLE_BUTTON)
    rawset(_G, "BINDING_NAME_" .. toggleCommand, L["Toggle Search Master window"])
    rawset(_G, "BINDING_NAME_" .. C.ITEM_SEARCH.BINDING, L["Search Master"])
    rawset(_G, "BINDING_NAME_" .. C.ITEM_SEARCH.WOWHEAD.BINDING, L["Show Wowhead link"])
    NS.BINDINGS = {
        { command = toggleCommand, tooltip = L["Shows or hides the Search Master window."] },
        { command = C.ITEM_SEARCH.BINDING,
          tooltip = L["Opens Search Master on the item under the pointer; with no item under it, shows or hides the window."] },
        { command = C.ITEM_SEARCH.WOWHEAD.BINDING,
          tooltip = L["Shows the Wowhead link of the item, creature or quest under the pointer, to copy."] },
    }
end
