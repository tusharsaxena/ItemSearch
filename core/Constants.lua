local addonName, NS = ...
-- core/Constants.lua — the brand, the logo paths, the monospace face and the one layers table.
NS.Constants = NS.Constants or {}
local C = NS.Constants

-- The brand in plain text (launcher-§1): the LDB label, the disabled line's subject, the Options
-- parent title, the key binding's section and the diagnostics markers. Never the TOC ## Title,
-- never the folder name.
C.BRAND = "Ka0s Item Search"

-- A real client font as the last rung, never nil (debug-logging-§2).
C.FALLBACK_FONT = "Fonts\\FRIZQT__.TTF"
C.FONT_MONO_NAME = "JetBrains Mono"
C.FONT_MONO = NS.MediaFont and NS.MediaFont(C.FONT_MONO_NAME) or C.FALLBACK_FONT

-- The landing page's logo (300x300) and the icon-sized one (128x128, uncompressed 32-bit) that is
-- also the TOC's ## IconTexture, the minimap button and the broker icon (layout-§4, launcher-§4).
C.LOGO_PATH = ("Interface\\AddOns\\%s\\media\\logos\\%s.logo.tga"):format(addonName, addonName:lower())
C.LOGO_ICON_PATH = ("Interface\\AddOns\\%s\\media\\logos\\%s.logo.128.tga")
    :format(addonName, addonName:lower())

-- The minimap button's visibility as the CLI path reads it (launcher-§3). The stored key stays
-- LibDBIcon's own `global.minimap.hide`; the row's get/set invert onto it.
C.MINIMAP_PATH = "global.minimap.shown"

-- The layers table (frame-layering-§5). Every SetFrameStrata / SetFrameLevel in this addon reads it.
-- This addon's stack, bottom to top (frame-layering-§1 tiers):
--   T4 window  the Item Search window (modules/Window.lua), MEDIUM, toplevel, clamped; its title-bar
--              marks + CHROME and its test strip + OVERLAY over the window's own level
-- Library- and Blizzard-owned tiers this addon relies on (frame-layering-§6): the debug console
-- and perf panel DIALOG, toplevel; the copy window FULLSCREEN; the skin picker and menus
-- FULLSCREEN_DIALOG; the Settings panel HIGH; GameTooltip TOOLTIP.
C.LAYERS = {
    STRATA = { WINDOW = "MEDIUM" },
    LEVEL  = { CONTENT = 2, OVERLAY = 4, CHROME = 10 },
}
