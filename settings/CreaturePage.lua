local _, NS = ...
-- settings/CreaturePage.lua — the Creatures page's host piece (FU-IS-SECTLIST, the owner 2026-12-23):
-- settings/Pages.lua registers the page and takes it.
--
--   Settings.CreaturePage.Sections   Sections' afterSubgroup: the creature block's eight sections as
--                                    one drag list, a row a section with its enabled checkbox
--                                    (settings/SectionList.lua), in the order the block writes them.
--                                    A drop writes the whole order through the seam
--                                    (`creatures.sectionOrder`, a map row); a box its section's switch
--                                    (`creatures.sections.<key>`).
--   Settings.CreaturePage.Order / Move  the order the block writes, and one move stored (the suites).
--   Settings.CreaturePage.QuestLists  Quests' afterSubgroup (ItemSearch#15, IS15-2): the Always hide and
--                                    Never hide quest lists, each a LibKa0s IdList over its map row
--                                    (`creatures.questHide`, `creatures.questShow`), written through
--                                    CP.AddQuest and CP.RemoveQuest (a new list each write, so the
--                                    tooltip's lines cache sees the change by identity).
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

-- ── the quest lists (ItemSearch#15, IS15-2) ─────────────────────────────────────────────────

-- The two lists, by their key under creatures: the label, the other list (a quest is on one only).
local QUEST_LISTS = {
    questHide = { label = L["Always hide these quests"], other = "questShow" },
    questShow = { label = L["Never hide these quests"], other = "questHide" },
}
local QUEST_LIST_ORDER = { "questHide", "questShow" }
CP.QUEST_LISTS = QUEST_LISTS

--- The IdList kind for a quest (the library knows spells, items and currencies): an id or a shift-clicked
--- quest link, named from ForeverDB's quest row once ForeverDB is loaded (a read never loads it); no icon
--- (a quest has none of its own, and a texture literal here would be one the skin cannot reach).
CP.QUEST_KIND = {
    noun = "quest", plural = "quests", link = "quest",
    info = function(id)
        local IS = NS.ItemSearch
        if IS.PeekState() ~= "loaded" then return nil end
        local db = IS.Reader()
        local row = type(db) == "table" and type(db.Quest) == "function" and db.Quest(id) or nil
        return type(row) == "table" and row.title or nil
    end,
}

local function listOf(key)
    local v = NS.GetSetting("creatures." .. key)
    return type(v) == "table" and v or {}
end

local function has(list, id)
    for _, x in ipairs(list) do if x == id then return true end end
    return false
end

--- The list's quests as IdList's entries, in the stored order.
--- @param key string "questHide" or "questShow"
--- @return table
function CP.Entries(key)
    local out = {}
    for i, id in ipairs(listOf(key)) do out[i] = { id = id } end
    return out
end

--- Add quest `id` to list `key` through the seam, a new list. Answers true, or false and the sentence why
--- (already there, or on the other list: a quest is on one list only).
--- @param key string
--- @param id number
--- @return boolean, string|nil
function CP.AddQuest(key, id)
    local spec = QUEST_LISTS[key]
    if not (spec and type(id) == "number") then return false, L["Not a quest id."] end
    local list = listOf(key)
    if has(list, id) then return false, L["Quest %d is on this list already."]:format(id) end
    if has(listOf(spec.other), id) then
        return false, L["Quest %d is on %s: remove it there first."]:format(id, QUEST_LISTS[spec.other].label)
    end
    local out = {}
    for i, x in ipairs(list) do out[i] = x end
    out[#out + 1] = id
    return (NS.SetByPath("creatures." .. key, out))
end

--- Take quest `id` off list `key` through the seam, a new list. Answers whether it was there.
--- @param key string
--- @param id number
--- @return boolean
function CP.RemoveQuest(key, id)
    if not QUEST_LISTS[key] then return false end
    local out, found = {}, false
    for _, x in ipairs(listOf(key)) do
        if x == id then found = true else out[#out + 1] = x end
    end
    if not found then return false end
    return (NS.SetByPath("creatures." .. key, out))
end

-- A writer's refusal raised as its sentence, so IdList keeps the typed text and says why under the box.
local function write(fn, key, id)
    local ok, why = fn(key, id)
    if not ok and why then error(why, 0) end
end

--- Quests' afterSubgroup: the two lists, each an IdList under its label (drawn dimmed while the block is
--- off, as the rows above). The library takes its own kept-body probe on each list's entries.
--- @param ctx table
function CP.QuestLists(ctx)
    local h = NS.Helpers
    if type(h.IdList) ~= "function" then return end
    local tip = L["Type a quest id, or shift-click a quest link into the box."]
    for _, key in ipairs(QUEST_LIST_ORDER) do
        h.IdList(ctx, {
            heading = nil, kind = CP.QUEST_KIND, columns = 2, removeStyle = "icon", disabled = off(),
            label = QUEST_LISTS[key].label, tooltip = tip,
            entries = function() return CP.Entries(key) end,
            onAdd = function(id) write(CP.AddQuest, key, id) end,
            onRemove = function(id) write(CP.RemoveQuest, key, id) end,
        })
    end
end
