local _, NS = ...
-- settings/ItemSearchPage.lua — the Item Search page's host pieces (Item Search spec §4.7,
-- mockup board 3; moved from Ka0s Drop Watcher, DropWatcher#19): settings/Pages.lua registers the
-- page and takes these.
--
--   Settings.ItemSearchPage.Sections      Sections' afterSubgroup (FU-IS-SECTLIST): the block's
--                                         sections as one drag list, a row a section with its enabled
--                                         checkbox (settings/SectionList.lua over LibKa0s-Widgets-1.0's
--                                         ReorderPool, options-ui-§18; LibKa0s#161), in the stored
--                                         order. A drop writes the whole order through the seam
--                                         (`tooltip.order`, a map row); a box its section's switch
--                                         (`tooltip.sections.<key>`).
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
-- settings reorg of 2026-11-29). The list's host, its rows and their lifetime are
-- settings/SectionList.lua's.

local Settings = NS.Settings
local L        = NS.L
local SL       = Settings.SectionList

local ISP = {}
Settings.ItemSearchPage = ISP

ISP.ORDER_PATH = "tooltip.order"

local function H() return NS.Helpers end

--- The sections in the order the tooltip writes them (NS.ItemSearchTip.Options' order: the stored
--- one, known keys once each, any missing key after it in the default order).
--- @return table
function ISP.Order()
    return NS.ItemSearchTip.Options().order
end

-- The list's spec (settings/SectionList.lua): the item block's sections, their switches and order.
ISP.SPEC = {
    orderPath = ISP.ORDER_PATH,
    sections = Settings.ITEM_SEARCH_SECTIONS,
    pathOf = function(key) return "tooltip.sections." .. key end,
    order = function() return ISP.Order() end,
    disabled = function() return NS.GetSetting("tooltip.enabled") ~= true end,
    help = L["Tick a section to show it in the tooltip. Drag a section by its handle to change the order the tooltip writes them in."],
}

--- `order` with its `from`th entry moved to `to` (SectionList.Moved; a fresh table).
ISP.Moved = SL.Moved

--- Move one section and store the whole order through the seam. Answers the seam's answer.
--- @param from number
--- @param to number
function ISP.Move(from, to) return SL.Move(ISP.SPEC, from, to) end

--- End a drag in flight, then park the list's host (SectionList.Park).
--- @param ctx table
function ISP.Park(ctx) SL.Park(ctx) end

--- Sections' afterSubgroup: the help and the drag list (SectionList.Render).
--- @param ctx table
function ISP.Sections(ctx) SL.Render(ctx, ISP.SPEC) end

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
