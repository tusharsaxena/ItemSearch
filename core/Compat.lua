local _, NS = ...
-- core/Compat.lua — NS.Compat, every client call Ka0s Search Master makes outside the library's majors
-- (compat). The verdict engine's own reads are LibKa0s-Verdict-1.0's (core/VerdictSetup.lua), the
-- ForeverDB reads LibKa0s-ForeverDB-1.0's (core/ForeverDBSetup.lua); what is left is here and in
-- core/CompatSearch.lua (Search Master's own: quests, professions, the tooltip hook, merchants,
-- TomTom, Auctionator).
--
-- THE RULES: globals read bare at call time, a value that may be secret meets nothing but IsSecret
-- first, a missing API answers its documented absent value and never raises.
--
-- WoW Forever only (clients-§9): nothing here branches on the client.

NS.Compat = NS.Compat or {}
local Compat = NS.Compat

local CompatLib = LibStub and LibStub("LibKa0s-Compat-1.0", true)

--- True when `v` is a 12.0 secret value. Exactly one boolean. The library's answer, or the same
--- one-rung body: for a GUARD "the library is absent" is not "the client has no secrets".
Compat.IsSecret = CompatLib and CompatLib.IsSecret or function(v)
    return issecretvalue ~= nil and issecretvalue(v) and true or false
end

local function plainNumber(v)
    if Compat.IsSecret(v) or type(v) ~= "number" or v ~= v then return nil end
    return v
end

local function plainId(v)
    v = plainNumber(v)
    return v and v > 0 and v or nil
end

-- ── the world ───────────────────────────────────────────────────────────────────────────────

--- InCombatLockdown() as a plain boolean (false without the API).
--- @return boolean
function Compat.InCombatLockdown()
    return InCombatLockdown ~= nil and InCombatLockdown() == true
end

--- UnitClass(unit): localized name, classFile, classID, raw. Nil without the API.
function Compat.UnitClass(unit)
    if not UnitClass then return nil end
    return UnitClass(unit)
end

--- UnitGUID(unit), raw (it may be secret). Nil without the API.
function Compat.UnitGUID(unit)
    if not UnitGUID then return nil end
    return UnitGUID(unit)
end

--- UnitLevel(unit) as a plain level: nil for a secret, a non-number, 0 or less, or no API.
--- @return number|nil
function Compat.UnitLevel(unit)
    if not UnitLevel then return nil end
    local level = UnitLevel(unit)
    if Compat.IsSecret(level) or type(level) ~= "number" or level <= 0 then return nil end
    return level
end

--- The creature id in a unit GUID ("Creature-0-<server>-<instance>-<zone>-<npcID>-<spawn>", and
--- "Vehicle-" alike): nil for a secret (checked before any string work), a non-string, a player's
--- or a pet's GUID, or any other kind.
--- @param guid any
--- @return number|nil
function Compat.CreatureIDFromGUID(guid)
    if Compat.IsSecret(guid) or type(guid) ~= "string" then return nil end
    local kind, id = guid:match("^(%a+)%-%d+%-%d+%-%d+%-%d+%-(%d+)%-")
    if kind ~= "Creature" and kind ~= "Vehicle" then return nil end
    return plainId(tonumber(id))
end

--- The GUID a unit tooltip shows, raw (it may be secret): the post call's data.guid, else the unit
--- the tooltip's GetUnit names, through UnitGUID. Nil when neither answers or a call errors.
--- @param tip table|nil
--- @param data table|nil the post call's tooltip data
--- @return any
function Compat.TooltipUnitGUID(tip, data)
    if type(data) == "table" and not Compat.IsSecret(data) and data.guid ~= nil then return data.guid end
    if type(tip) ~= "table" or type(tip.GetUnit) ~= "function" then return nil end
    local ok, _, unit = pcall(tip.GetUnit, tip)
    if not ok or Compat.IsSecret(unit) or type(unit) ~= "string" then return nil end
    local got, guid = pcall(Compat.UnitGUID, unit)
    return got and guid or nil
end

-- ── items ───────────────────────────────────────────────────────────────────────────────────

--- An item's icon texture (C_Item.GetItemIconByID, which needs no item cache), or nil.
--- @param item number|string an item id or link
--- @return number|string|nil
function Compat.ItemIcon(item)
    local fn = C_Item and C_Item.GetItemIconByID
    if not fn or item == nil then return nil end
    local v = fn(item)
    if Compat.IsSecret(v) then return nil end
    if type(v) == "number" or type(v) == "string" then return v end
    return nil
end

--- A spell's icon texture (C_Spell.GetSpellTexture), or nil: a recipe's and a trainer's spell name carry
--- it in the window's tables (IR-IS-W5).
--- @param spellID number
--- @return number|string|nil
function Compat.SpellIcon(spellID)
    if type(spellID) ~= "number" then return nil end
    local fn = C_Spell and C_Spell.GetSpellTexture
    if not fn then return nil end
    local ok, v = pcall(fn, spellID)
    if not ok or Compat.IsSecret(v) then return nil end
    if type(v) == "number" or type(v) == "string" then return v end
    return nil
end

--- The item worn in `unit`'s inventory slot `slot`, by id; nil when none or no API.
function Compat.InventoryItemID(unit, slot)
    if not GetInventoryItemID then return nil end
    return plainNumber(GetInventoryItemID(unit, slot))
end

local FIRST_WORN, LAST_WORN = 1, 19

local function wornCount(itemID)
    local n = 0
    for slot = FIRST_WORN, LAST_WORN do
        if Compat.InventoryItemID("player", slot) == itemID then n = n + 1 end
    end
    return n
end

--- How many of `itemID` you hold (the verdict panel): in your bags, and in your bags and bank
--- together (C_Item.GetItemCount; the bank from the client's cached count), what you wear taken out.
--- Each 0 for an id that is not a number, a secret or missing answer, or no API.
--- @return number bags, number total
function Compat.ItemCount(itemID)
    local item = C_Item
    if type(itemID) ~= "number" or not (item and item.GetItemCount) then return 0, 0 end
    local bags = plainNumber(item.GetItemCount(itemID, false)) or 0
    local total = plainNumber(item.GetItemCount(itemID, true)) or 0
    if bags <= 0 and total <= 0 then return 0, 0 end
    local worn = wornCount(itemID)
    bags = math.max(0, bags - worn)
    return bags, math.max(bags, total - worn)
end

-- ── tooltips ────────────────────────────────────────────────────────────────────────────────

local function setTooltip(tip, method, ...)
    if type(tip) ~= "table" or type(tip[method]) ~= "function" then return false end
    tip[method](tip, ...)
    return true
end

--- Shows `link` on `tip` (GameTooltip:SetHyperlink). True when it was called.
function Compat.TooltipHyperlink(tip, link)
    if type(link) ~= "string" or Compat.IsSecret(link) then return false end
    return setTooltip(tip, "SetHyperlink", link)
end

--- Refill a shown tooltip from its own data (the client's tooltip data mixin's RefreshData), so its post
--- calls run again (ItemSearch#16, IS16-3: the creature tooltip once Still need's items came in). True when
--- it was called; false on a tooltip without it (the client's next refill or hover then draws the new lines).
--- @param tip table
--- @return boolean
function Compat.RefreshTooltip(tip)
    return setTooltip(tip, "RefreshData")
end

-- ── chat ────────────────────────────────────────────────────────────────────────────────────

--- Inserts `link` into the open chat edit box (ChatFrameUtil.InsertLink, then ChatEdit_InsertLink).
--- True when one was called.
function Compat.InsertChatLink(link)
    local util = ChatFrameUtil and ChatFrameUtil.InsertLink
    local fn = util or ChatEdit_InsertLink
    if type(link) ~= "string" or not fn then return false end
    fn(link)
    return true
end

--- Puts `link` in chat: into the open edit box, else opens the chat edit box with it
--- (ChatFrameUtil.OpenChat, then ChatFrame_OpenChat). True when one was called.
function Compat.LinkInChat(link)
    if type(link) ~= "string" or Compat.IsSecret(link) then return false end
    local box = type(ChatEdit_GetActiveWindow) == "function" and ChatEdit_GetActiveWindow() or nil
    if box and Compat.InsertChatLink(link) then return true end
    local util = ChatFrameUtil and ChatFrameUtil.OpenChat
    local open = util or ChatFrame_OpenChat
    if type(open) == "function" then
        open(link)
        return true
    end
    return Compat.InsertChatLink(link)
end

-- ── spells and professions ──────────────────────────────────────────────────────────────────

local function knownReaders()
    local out = {}
    if type(IsPlayerSpell) == "function" then out[#out + 1] = IsPlayerSpell end
    local sb = C_SpellBook
    if type(sb) == "table" and type(sb.IsSpellKnown) == "function" then out[#out + 1] = sb.IsSpellKnown end
    if type(IsSpellKnown) == "function" then out[#out + 1] = IsSpellKnown end
    return out
end

--- Whether the player knows a spell (a recipe's known mark): IsPlayerSpell, falling back to
--- C_SpellBook.IsSpellKnown and IsSpellKnown. True when any says so; false when every reader said
--- no; nil for no reader, or a secret answer before any true one.
--- @return boolean|nil
function Compat.SpellKnown(spellID)
    if not plainId(spellID) then return nil end
    local readers = knownReaders()
    if #readers == 0 then return nil end
    for _, fn in ipairs(readers) do
        local known = fn(spellID)
        if Compat.IsSecret(known) then return nil end
        if known then return true end
    end
    return false
end

--- The player's rank in each profession, `{ [skillLine] = rank }` (GetProfessions' indices,
--- GetProfessionInfo's third and seventh returns): core/CompatSearch.lua's SkillLineRanks
--- fallback when the client has no C_SkillInfo skill list. Nil for no API.
--- @return table|nil
function Compat.ProfessionRanks()
    if not (GetProfessions and GetProfessionInfo) then return nil end
    local indices, out = { GetProfessions() }, {}
    for i = 1, 5 do
        local index = plainId(indices[i])
        if index then
            local _, _, rank, _, _, _, line = GetProfessionInfo(index)
            rank, line = plainNumber(rank), plainId(line)
            if rank and line then out[line] = rank end
        end
    end
    return out
end
