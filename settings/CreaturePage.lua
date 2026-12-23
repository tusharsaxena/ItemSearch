local _, NS = ...
-- settings/CreaturePage.lua — the Creatures page's host piece (FU-IS-SECTLIST, the owner 2026-12-23):
-- settings/Pages.lua registers the page and takes it.
--
--   Settings.CreaturePage.Sections   Sections' afterSubgroup: the creature block's seven sections as
--                                    one drag list, a row a section with its enabled checkbox
--                                    (settings/SectionList.lua), in the order the block writes them.
--                                    A drop writes the whole order through the seam
--                                    (`creatures.sectionOrder`, a map row); a box its section's switch
--                                    (`creatures.sections.<key>`).
--   Settings.CreaturePage.Order / Move  the order the block writes, and one move stored (the suites).
--
-- Rare and spawn count is not a row here: it is a part of the block's label line, not a section, so it
-- has no place in the order (a plain checkbox under Details, settings/CreatureRows.lua).

local Settings = NS.Settings
local L        = NS.L
local SL       = Settings.SectionList

local CP = {}
Settings.CreaturePage = CP

CP.ORDER_PATH = "creatures.sectionOrder"

-- The orderable sections (Settings.CREATURE_SECTIONS without `rare`), each with its label and tooltip.
local LISTED = {}
for _, s in ipairs(Settings.CREATURE_SECTIONS) do
    if s.key ~= "rare" then LISTED[#LISTED + 1] = s end
end

--- The sections in the order the creature block writes them (NS.NPCSearchTip.Options' sectionOrder:
--- the stored one, known keys once each, any missing key after it in the default order).
--- @return table
function CP.Order()
    return NS.NPCSearchTip.Options().sectionOrder
end

local function off()
    return NS.GetSetting("tooltip.enabled") ~= true or NS.GetSetting("creatures.enabled") ~= true
end

-- The list's spec (settings/SectionList.lua): the creature block's sections, their switches and order.
CP.SPEC = {
    orderPath = CP.ORDER_PATH,
    sections = LISTED,
    pathOf = function(key) return "creatures.sections." .. key end,
    order = function() return CP.Order() end,
    disabled = off,
    help = L["Tick a section to show it in the creature tooltip. Drag a section by its handle to change the order the tooltip writes them in."],
}

--- Move one section and store the whole order through the seam. Answers the seam's answer.
--- @param from number
--- @param to number
function CP.Move(from, to) return SL.Move(CP.SPEC, from, to) end

--- Sections' afterSubgroup: the help and the drag list (SectionList.Render).
--- @param ctx table
function CP.Sections(ctx) SL.Render(ctx, CP.SPEC) end
