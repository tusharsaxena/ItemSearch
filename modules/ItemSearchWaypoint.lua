local addonName, NS = ...
-- modules/ItemSearchWaypoint.lua — who draws the way to a Search Master pin (Item Search feedback spec
-- §6, W11 and W12; ISF-DW-07; LibKa0s#141, the owner's R14). The Search Master window's pins are its one
-- caller (modules/ItemSearchWindow.lua, and modules/NPCSearchPane.lua's Nearest spawn through it).
--
--   NS.ItemSearchWaypoint.Choice() / .Method() / .Set(spot, title, zone) / .Clear() / .ArrowAvailable()
--   NS.ItemSearchWaypoint.TomTomLoaded() / .SetLine(spot, title, zone, how) / .Values()
--   NS.ItemSearchWaypoint.Instance() / .ApplySettings() / .OpenSettings() / .SettingsRows(opts)
--   NS.ItemSearchWaypoint.PATHS / .CHOICES / .MethodLabel(how)
--   NS.ItemSearchWaypoint.Yards(map, x, y)   how far a map point is (NPC Search's Nearest spawn)
--
-- THE SETTING, `waypoints`: LibKa0s-WaypointArrow-1.0's shared list (WaypointArrowProvider.lua,
-- LibKa0s#141): "auto" (the default: TomTom when it is loaded, else Search Master's arrow, else chat;
-- the spec's W12 call, a player who installed TomTom chose it), "tomtom" (TomTom, else the arrow, else
-- chat), "arrow" (the arrow, else TomTom, else chat) or "chat" (one chat line, no arrow). A pin never
-- does nothing. The library's Resolve decides; TomTom is told by its folder name (the library's
-- TomTomLoaded), and the library's AddTomTomWaypoint hands it the point under pcall. The saved values
-- before the shared list ("auto", "tomtom", "arrow") keep their meaning: core/Database.lua's step 5
-- runs them through the library's MigrateProvider once.
--
-- DROP WATCHER'S ARROW is LibKa0s-WaypointArrow-1.0 (vendored; docs/api/WaypointArrow/
-- version-5.3.1-docs.md is the contract), driven the way Skill Master's modules/WaypointArrow.lua
-- drives it: one instance built on first use, configured from the profile at PATHS
-- (`arrow.*`, each the library's own key name, the three "Use the skin's ..." companions
-- at their rows' paths plus "FromSkin"), its drag, lock and Reset position written back through the
-- write seam (NS.SchemaRuntime.Set), its right-click menu the library's with Arrow settings... added.
-- Within the library's arrival distance it clears itself and chat says so.
--
-- THE CLIENT'S OWN USER WAYPOINT (C_Map.SetUserWaypoint) IS NOT USED (spec §6): it draws no arrow
-- on WoW Forever. Every waypoint set prints one chat line, the library's SetLine (the window's
-- ISW.SetPin).
--
-- Without the library major there is no shared list and no arrow: Method() answers nil and no pin
-- shows.

NS.ItemSearchWaypoint = NS.ItemSearchWaypoint or {}
local WP = NS.ItemSearchWaypoint
local L  = NS.L

local Arrow = LibStub and LibStub("LibKa0s-WaypointArrow-1.0", true)

WP.FRAME_NAME = "SearchMasterWaypointArrow"
WP.SETTING    = "waypoints"
WP.DEFAULT    = "auto"
WP.CHOICES    = Arrow and Arrow.PROVIDERS or { "auto", "tomtom", "arrow", "chat" }
WP.PAGE       = "itemSearch"

local P = "arrow."
--- The profile paths the arrow's settings live at: each the library's key under arrow.
WP.PATHS = {
    style = P .. "style", useSkinColors = P .. "useSkinColors", farColor = P .. "farColor",
    nearColor = P .. "nearColor", scale = P .. "scale",
    font = P .. "font", fontSize = P .. "fontSize", fontColor = P .. "fontColor",
    useClassColorFont = P .. "useClassColorFont", fontFlags = P .. "fontFlags",
    fontShadow = P .. "fontShadow", textPosition = P .. "textPosition", showLabel = P .. "showLabel",
    distanceUnits = P .. "distanceUnits", x = P .. "x", y = P .. "y", lock = P .. "lock",
}

local inst
local target            -- { title, zone } of the arrow's waypoint, for the arrival line

-- ── the choice ──────────────────────────────────────────────────────────────────────────────

local VALID = {}
for _, v in ipairs(WP.CHOICES) do VALID[v] = true end

-- The library's provider words, keyed as its PROVIDER_STRINGS, in Search Master's own words.
local WORDS = {
    PROVIDER_AUTO = L["Automatic"], PROVIDER_TOMTOM = L["TomTom"],
    PROVIDER_ARROW = L["Search Master's arrow"], PROVIDER_CHAT = L["Chat only"],
}
local LABEL_OPTS = { L = WORDS, arrowLabel = L["Search Master's arrow"] }

--- The stored choice ("auto" | "tomtom" | "arrow" | "chat").
--- @return string
function WP.Choice()
    local v = NS.GetSetting and NS.GetSetting(WP.SETTING) or nil
    return VALID[v] and v or WP.DEFAULT
end

--- Whether Search Master's arrow can draw (the library major is vendored and loaded).
--- @return boolean
function WP.ArrowAvailable() return Arrow ~= nil and type(Arrow.New) == "function" end

--- Whether TomTom is loaded, told by its folder name (the library's TomTomLoaded): a TomTom global
--- another addon set is not TomTom. False without the library.
--- @return boolean
function WP.TomTomLoaded()
    return Arrow ~= nil and type(Arrow.TomTomLoaded) == "function" and Arrow.TomTomLoaded() == true
end

--- Who draws the next waypoint now: "tomtom", "arrow" or "chat" (the library's Resolve); nil without
--- the library, which has no shared list.
--- @return string|nil
function WP.Method()
    if not (Arrow and type(Arrow.Resolve) == "function") then return nil end
    return Arrow.Resolve(WP.Choice(), WP.TomTomLoaded(), WP.ArrowAvailable())
end

--- A table paint's `canPin(spot)`: the method for a spot on a map while `pins` is on, else nil. The
--- method is read once a paint, at the first pinned row (TomTom's folder read is a client call), not
--- once a row.
--- @param pins boolean
--- @return function
function WP.PinMethod(pins)
    local how
    return function(spot)
        if not (pins and type(spot) == "table" and type(spot.map) == "number") then return nil end
        if how == nil then how = WP.Method() or false end
        return how or nil
    end
end

--- The method's name as the pin's tooltip, the settings and the chat line write it (the library's
--- ProviderLabel in Search Master's words); "No arrow" for none.
--- @param how string|nil
--- @return string
function WP.MethodLabel(how)
    if how == nil or not (Arrow and type(Arrow.ProviderLabel) == "function") then return L["No arrow"] end
    return Arrow.ProviderLabel(how, LABEL_OPTS)
end

--- The Waypoints row's choices, `{ value, text }` in the shared order (the library's ProviderValues in
--- Search Master's words).
--- @return table
function WP.Values()
    if not (Arrow and type(Arrow.ProviderValues) == "function") then
        return { { value = "auto", text = L["Automatic"] } }
    end
    return Arrow.ProviderValues(WORDS, LABEL_OPTS)
end

-- ── the arrow ───────────────────────────────────────────────────────────────────────────────

local function setSetting(path, value)
    if NS.SchemaRuntime and NS.SchemaRuntime.Set then NS.SchemaRuntime.Set(path, value) end
    local H = NS.Helpers
    if H and H.RefreshScalars then H.RefreshScalars() end
end

local function get(path) return NS.GetSetting(path) end

local function onArrive()
    local t = target
    target = nil
    if t then NS.Print(L["You have arrived: %s"]:format(t.title)) end
    NS.Debug("SEARCH", "waypoint arrow: arrived at %s", tostring(t and t.title))
end

-- The arrow is a HUD display of one icon, a body element whose window group is itself: its
-- tooltip opens beside it (NS.RowTooltip.PlaceOrFallback, LibKa0s-Tooltip-1.0's PlaceBeside), owned
-- at ANCHOR_NONE, in the skin's tooltip colors (skinning-§7), as every Search Master tooltip is.
local function tipLine(text, token)
    local r, g, b = NS.Skin.Color(token)
    GameTooltip:AddLine(text, r, g, b, true)
end

local function onEnter(f)
    if not GameTooltip then return end
    GameTooltip:SetOwner(f, "ANCHOR_NONE")
    local r, g, b = NS.Skin.Color("gtip.title")
    GameTooltip:SetText(target and target.title or L["Waypoint"], r, g, b)
    if target and target.zone then tipLine(target.zone, "gtip.value") end
    local locked = inst ~= nil and inst:IsLocked()
    tipLine(locked and L["Right-click for options."] or L["Right-click for options. Drag to move the arrow."],
        "is.tipHint")
    GameTooltip:Show()
    NS.RowTooltip.PlaceOrFallback(GameTooltip, f)
end

local function onLeave(f)
    NS.RowTooltip.HideFor(GameTooltip, f)
end

-- The library's words, keyed as its STRINGS: the distance, the sample's label and the menu.
local ARROW_STRINGS = {
    DISTANCE = L["%d yd"], DISTANCE_COMPACT = L["%.1fk yd"], SAMPLE = L["Waypoint"],
    MENU_CLEAR = L["Clear waypoint"], MENU_SHARE = L["Share in chat"], MENU_MAP = L["Show on map"],
    MENU_LOCK = L["Lock the arrow"], MENU_UNLOCK = L["Unlock the arrow"], MENU_RESET = L["Reset position"],
    MENU_SHARE_TIP = L["Opens the chat box with a /way line for this waypoint. Press Enter to send it to the channel the box is set to, or edit it first. Nothing is sent until you do."],
    MENU_NO_MAP = L["This waypoint has no map point to share or show."],
    MENU_COMBAT = L["Not available in combat."],
}

-- The library's menu, then Arrow settings... (off in combat, where the panel will not open).
local function menuItems(items)
    local combat = NS.Compat.InCombatLockdown()
    items[#items + 1] = { id = "settings", label = L["Arrow settings..."], disabled = combat,
        tooltip = combat and L["Not available in combat."]
            or L["Open Items > Waypoints, where the arrow's look, text and position are set."],
        onClick = function() WP.OpenSettings() end }
    return items
end

--- The library instance, built on first use (nil without the library).
--- @return table|nil
function WP.Instance()
    if inst or not WP.ArrowAvailable() then return inst end
    inst = Arrow:New({
        addon = addonName, name = WP.FRAME_NAME, skin = addonName,
        paths = WP.PATHS, set = setSetting,
        onEnter = onEnter, onLeave = onLeave, onArrive = onArrive,
        onClear = function() WP.Clear() end,
        menuItems = menuItems, strings = ARROW_STRINGS,
        debug = function(_, msg) NS.Debug("SEARCH", "waypoint arrow: %s", tostring(msg)) end,
    })
    inst:ConfigureFrom(get, WP.PATHS)
    return inst
end

--- The arrow's waypoint goes and the arrow hides.
function WP.Clear()
    target = nil
    if inst then inst:Clear() end
end

--- A settings row moved, a profile switch or a skin change: the arrow takes its settings again; a
--- choice that no longer draws Search Master's arrow takes it down.
function WP.ApplySettings()
    if not inst then return end
    inst:ConfigureFrom(get, WP.PATHS)
    if WP.Method() ~= "arrow" then WP.Clear() end
end

--- The arrow's menu: the settings panel on Search Master's page.
function WP.OpenSettings()
    if NS.OpenOptionsPanel then NS.OpenOptionsPanel(WP.PAGE) end
end

-- ── setting a waypoint ──────────────────────────────────────────────────────────────────────

local function plain(v) return type(v) == "number" and v == v and not NS.Compat.IsSecret(v) end

--- Set a waypoint at `spot` ({ map, x, y }, x and y 0..1), named `title`, through Method(). Answers
--- the method used ("tomtom" | "arrow" | "chat"), or nil when nothing could take it (no library, a
--- spot the arrow cannot place). TomTom refusing the point falls to the arrow when it can draw, else
--- to chat, as the library's Resolve orders them.
--- @param spot table|nil
--- @param title string|nil
--- @param zone string|nil the zone's name, for the arrow's tooltip
--- @return string|nil
function WP.Set(spot, title, zone)
    if type(spot) ~= "table" or not (plain(spot.map) and plain(spot.x) and plain(spot.y)) then return nil end
    local how = WP.Method()
    if how == "tomtom" then
        local spec = { mapID = spot.map, x = spot.x, y = spot.y, title = title }
        if Arrow.AddTomTomWaypoint(spec, NS.Constants.BRAND) then return how end
        how = WP.ArrowAvailable() and "arrow" or "chat"
    end
    if how == "chat" then return how end
    if how ~= "arrow" then return nil end
    local a = WP.Instance()
    if not a then return nil end
    a:ConfigureFrom(get, WP.PATHS)
    target = { title = tostring(title or L["Waypoint"]), zone = zone }
    if a:SetTarget({ mapID = spot.map, x = spot.x, y = spot.y, label = target.title }) == false then
        target = nil
        return nil
    end
    NS.Debug("SEARCH", "waypoint arrow: %s at map %d", target.title, spot.map)
    return how
end

--- The one chat line a waypoint set writes (the library's SetLine, in Search Master's localized format):
--- "Waypoint set: <title> (<zone>, x, y), shown by <who>.", or nil without the library or a plain point.
--- @param spot table { map, x, y }
--- @param title string|nil
--- @param zone string|nil
--- @param how string the method Set answered
--- @return string|nil
function WP.SetLine(spot, title, zone, how)
    if not (Arrow and type(Arrow.SetLine) == "function") or type(spot) ~= "table" then return nil end
    return Arrow.SetLine({ mapID = spot.map, x = spot.x, y = spot.y, title = title and tostring(title) or "",
        zone = zone }, WP.MethodLabel(how), L["Waypoint set: %s (%s, %.1f, %.1f), shown by %s."])
end

--- How far a map point (x and y 0..1) is from the player, in yards: the arrow library's world reads
--- (MapWorldPos, PlayerWorldPos; C_Map's GetWorldPosFromMapPos and GetPlayerMapPosition). Nil when
--- either is not known or the point is in another instance (another continent): NPC Search's Nearest
--- spawn then names the place with no distance.
--- @param map number
--- @param x number
--- @param y number
--- @return number|nil
function WP.Yards(map, x, y)
    if not (Arrow and type(Arrow.MapWorldPos) == "function" and type(Arrow.PlayerWorldPos) == "function") then
        return nil
    end
    local i1, x1, y1 = Arrow.MapWorldPos(map, x, y)
    local i2, x2, y2 = Arrow.PlayerWorldPos()
    if not (i1 and i2 and i1 == i2) then return nil end
    return math.sqrt((x1 - x2) ^ 2 + (y1 - y2) ^ 2)
end

-- ── the settings rows ───────────────────────────────────────────────────────────────────────

--- The library's settings blocks (the look, the Text block, the Position block) at PATHS, each
--- row's change re-applying the settings. Answers the rows and the afterSubgroup hooks (the
--- Position block's Reset position button); `{}, {}` without the library.
--- @param opts table page, group, subgroup, textSubgroup, positionSubgroup, L, options
--- @return table, table
function WP.SettingsRows(opts)
    if not (Arrow and type(Arrow.SettingsRows) == "function") then return {}, {} end
    local o = {}
    for k, v in pairs(opts or {}) do o[k] = v end
    o.paths = WP.PATHS
    o.onChange = function() WP.ApplySettings() end
    o.onResetPosition = function() local a = WP.Instance(); if a then a:ResetPosition() end end
    local rows, hooks = Arrow.SettingsRows(o)
    return rows, hooks or {}
end

-- A skin switch: the built arrow takes its settings again (its skin-following colors and font).
if NS.Skin and type(NS.Skin.OnLooksChanged) == "function" then
    NS.Skin.OnLooksChanged(function() WP.ApplySettings() end)
end

-- A stand-down takes the arrow down.
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function() WP.Clear() end
