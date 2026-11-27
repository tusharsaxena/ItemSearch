local _, NS = ...
-- defaults/Profile.lua — the AceDB defaults tree, the only place a default is written
-- (savedvariables-§2). Every schema row's `default` reads it.

NS.defaults = {
    profile = {
        enabled = true,     -- the Enable Ka0s Item Search row (slash `enable` / `disable`)
        scale   = 1,        -- the Item Search window's scale (0.5 .. 2)
        alpha   = 1,        -- the Item Search window's opacity (0 .. 1)
        locked  = false,    -- the Item Search window cannot be dragged while true
        -- The window's drop point, drag-only geometry no control sets, written by modules/Window.lua
        -- alone (architecture-§5's named-owner rule; docs/ARCHITECTURE.md names the writer). false:
        -- the screen's center.
        window = { point = false },
        skin = {
            source      = "ka0s",                     -- Ka0s skins, or EllesmereUI
            skin        = NS.DEFAULT_SKIN or "ka0s",  -- the library's per-client default: WoW Forever here
            ignorePanel = true,                       -- skinning-§3: the settings panel keeps the client look by default
            ignoreFonts = false,
            font        = "",                         -- a LibSharedMedia key; "" keeps the skin's
            texture     = "",                         -- a LibSharedMedia key; "" keeps the skin's
            outline     = "hud",
            pickerSeen  = false,                      -- the first-run skin picker was closed here
        },
    },
    -- 0, never the current version: AceDB strips a value equal to its default at logout and
    -- backfills it onto legacy accounts (savedvariables-§1). minimap is LibDBIcon's own table,
    -- shared with the Minimap button row (launcher-§3).
    global = { schemaVersion = 0, minimap = { hide = false } },
}
