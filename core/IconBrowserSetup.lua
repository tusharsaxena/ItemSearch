local _, NS = ...
-- core/IconBrowserSetup.lua: NS.IconBrowserLib from LibKa0s-IconBrowser-1.0, the icon browser's seam
-- (library-stack-§7; IS-7, ItemSearch#7). Loot History's core/IconBrowserSetup.lua is the shape followed.
--
-- Two callers read it, both at call time: modules/ItemSearchHeadIcons.lua, which draws each section
-- heading's icon (Resolve, IsGlyph: a picked glyph in its color, a game icon with its border cropped),
-- and settings/ItemSearchPage.lua, whose Section icons rows (Item Search > Contents) are LibKa0s-Options-1.0's
-- O.IconChooser (the browser itself is that row's lease, built on the first click, never at load).
-- The addon ships the whole icon catalog (`LibKa0s icons: all` in CLAUDE.md), so the browser offers
-- every tab, Glyphs included.
--
-- An absent major means no browser and no glyph. The stub has no New and no Lease, so O.IconChooser
-- draws the rows disabled and says why; Resolve answers the stored pick, else the default, with no
-- tint; IsGlyph answers nil for every icon; ColorFrom stores none. ValidColor keeps the real check, so
-- the schema never refuses a stored color a degraded install could not draw anyway.

local IB = LibStub and LibStub("LibKa0s-IconBrowser-1.0", true)

local function validColor(v)
    if v == nil or v == false then return true end
    if type(v) == "string" and v:match("^%x%x%x%x%x%x$") and v == v:lower() then return true end
    return false, "badColor"
end

local function usable(v)
    if type(v) == "number" then return v == v and v > 0 and v < math.huge and v == math.floor(v) end
    return type(v) == "string" and v:find("%S") ~= nil
end

NS.IconBrowserLib = IB or {
    IsGlyph = function() return nil end,
    ValidColor = validColor,
    ColorFrom = function() return false end,
    Resolve = function(stored, default)
        if usable(stored) then return stored, nil, false end
        if usable(default) then return default, nil, true end
        return nil, nil, true
    end,
}
