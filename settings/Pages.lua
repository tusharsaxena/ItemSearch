local addonName, NS = ...
-- settings/Pages.lua — the Item Search page and the Comparison page (options-ui-§1, §13), between
-- General (settings/General.lua, registered first) and Profiles (settings/Profiles.lua, last).
--
--   Item Search  the rows of settings/ItemSearchRows.lua and settings/ItemSearchArrowRows.lua on
--                three schema tabs (Item tooltip, Item Search window, Waypoints) and the library's
--                Keybindings host tab over the Item Search key (settings/ItemSearchPage.lua), the
--                section order's drag list after Item tooltip's rows and the arrow's Reset position
--                after its Position block.
--   Comparison   the verdict's six settings, LibKa0s-Verdict-1.0's drop-in section (owner ruling
--                R10, `NS.Verdict.Settings`): its four scalar rows on the Scoring tab and its two
--                editors (Weights, Unwanted types) as host tabs, every value stored at this addon's
--                `comparison.*` (defaults/Profile.lua), so a fresh install judges as Ka0s Drop
--                Watcher does out of the box. Without the library major there is no row and no page.
--
-- Each page's Defaults button resets that page's rows; the global reset is General's.

local H   = NS.Helpers
local L   = NS.L
local ISP = NS.Settings.ItemSearchPage

local PAGES = {
    { key = "itemSearch", title = L["Item Search"],
      tip = L["Reset the Item Search page's settings (the item tooltip's block, its sections and their order, the Item Search window, the waypoints and Item Search's arrow) to their defaults. The Item Search key is not changed."],
      afterGroup = { [L["Item tooltip"]] = function(ctx) ISP.SectionOrder(ctx) end },
      beforeClear = function(ctx) ISP.Park(ctx) end,
      -- The Waypoints tab's arrow Position block's Reset position (settings/ItemSearchArrowRows.lua).
      afterSubgroup = NS.Settings.ITEM_SEARCH_ARROW_HOOKS,
      keybinds = function() return ISP.KeybindTab() end },
}

-- ── the Comparison section (owner ruling R10) ───────────────────────────────────────────────

local VS = NS.Verdict and NS.Verdict.Settings

--- The section's spec: the six values at `comparison.*`, read and written through this addon's
--- schema seam, the class list WoW Forever's.
NS.COMPARISON_SPEC = {
    root = "comparison", L = NS.L, client = "forever", page = "comparison",
    get = function(path) return NS.GetSetting(path) end,
    set = function(path, value) return NS.SetByPath(path, value) end,
    print = function(line) NS.Print(line) end,
}

if VS then
    local D = NS.defaults.profile.comparison
    local rows = VS.Rows(NS.COMPARISON_SPEC)
    for _, row in ipairs(rows) do
        -- The default is defaults/Profile.lua's (savedvariables-§2), which holds the library's DEFAULTS.
        if D[row.key] ~= nil then row.default = D[row.key] end
        -- A comparison change makes every kept badge verdict stale, and the panel repaints.
        row.onChange = function()
            local IVD = NS.ItemSearchVerdict
            if IVD and IVD.Bump then IVD.Bump() end
            local W = NS.ItemSearchWindow
            if W and W.Refresh then W.Refresh() end
        end
    end
    NS.RegisterSchemaRows(rows)
    PAGES[#PAGES + 1] = { key = "comparison", title = L["Comparison"],
        tip = L["Reset the Comparison page's settings (scoring, every spec's weights and unwanted types) to their defaults."],
        tabs = VS.Tabs(H, NS.COMPARISON_SPEC) }
end

-- ── the builder ─────────────────────────────────────────────────────────────────────────────

local function builder(page)
    return function(parentCategory)
        local ctx = H.CreatePanel(addonName .. page.key .. "Panel", page.title, {
            pageKey = page.key, defaultsButton = true, defaultsTooltip = page.tip,
        })
        ctx.panel.defaultsOnClick = function() H.RestoreDefaults(page.key, ctx) end
        local opts = { tabs = page.tabs, afterSubgroup = page.afterSubgroup }
        local function render(c)
            if page.beforeClear then page.beforeClear(c) end
            H.ClearScroll(c)
            -- A page with a key editor takes its Keybindings tab fresh each render, after its own
            -- tabs; the stub's KeybindingsTab answers nil, so no tab.
            if page.keybinds then
                local tabs = {}
                for i, t in ipairs(page.tabs or {}) do tabs[i] = t end
                tabs[#tabs + 1] = page.keybinds()
                opts.tabs = tabs
            end
            H.RenderTabbedSchema(c, page.key, page.afterGroup, nil, opts)
        end
        -- A tab click renders the same way, its park included (`rerender`).
        if page.beforeClear then opts.rerender = render end
        H.SetRenderer(ctx, render)
        return Settings.RegisterCanvasLayoutSubcategory(parentCategory, ctx.panel, page.title)
    end
end

for _, page in ipairs(PAGES) do
    NS.RegisterOptionsPage(page.key, page.title, builder(page))
end
