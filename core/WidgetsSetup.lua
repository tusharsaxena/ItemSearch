local _, NS = ...
-- core/WidgetsSetup.lua — NS.Widgets from LibKa0s-Widgets-1.0. Reached today: TestStrip, the Item
-- Search window's test strip, docked under its title bar (`dock = "title"`), and HeaderButtons with
-- HEADER, the window's title-bar marks (lock, settings, close).

local lib = LibStub and LibStub("LibKa0s-Widgets-1.0", true)
if lib then
    NS.Widgets = lib
    return
end

-- Degrade, never error: no strip and no marks; the window keeps a plain close control
-- (modules/Window.lua) and says "Test mode" in its title instead of drawing the strip.
NS.Widgets = {
    TestStrip     = function() return nil end,
    HeaderButtons = function() return nil end,
    HEADER        = { PAD = 6, GAP = 6, SIZE = 18 },
    CloseMenu     = function() end,
}
