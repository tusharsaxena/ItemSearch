-- tests/wow_mock_search.lua
--
-- The FRESH-INSTANCE mock the Item Search suites build on (tests/loader.lua): the kit's mock_base
-- (testing-§1) with the client surface Search Master reads, moved with the suites from Ka0s Drop
-- Watcher's tests/wow_mock.lua (DropWatcher#19) and cut to what they use. tests/wow_mock.lua stays
-- the shared environment's thin builder (tests/run.lua); this one is the per-case one.
--
-- Returns a BUILDER: each call is a fresh, isolated environment. `M._G = M`, so the table a suite
-- reads as `mock` and the table the addon's chunks read as `_G` are the same object.
--
-- Mock fields:
--   inCombat       InCombatLockdown()'s answer, and UnitAffectingCombat("player")'s
--   loadedAddons   the names C_AddOns.IsAddOnLoaded answers true for (this addon's own folder is in)
--   prints         every line handed to the Lua global `print` (the printer's sink)
--   popupsShown    every StaticPopup_Show(which, ...) call, in order; popupsHidden every StaticPopup_Hide
--   ldbObjects     LibDataBroker objects by name; minimapButtons LibDBIcon registrations by name
--   fireEvent      fireEvent(name, ...) dispatches a game event to AceEvent handlers
--   fireLoadEvent  fireLoadEvent(name, ...) also fires the ForeverDB load scheduler's and the Stepper idle frames
--   tooltips       C_TooltipInfo's answers: .bag["bag:slot"], .inventory["unit:slot"], .hyperlink[link]
--   upgradeInfo, accountBound, accountBoundUE  C_Item's answers per link; bagGUIDs["bag:slot"]
--   items          the item cache C_Item reads: items[link] = { name, quality, ilvl, effectiveIlvl,
--                  equipLoc, classID, subClassID, bindType, setID, stats, specs, unique, transmog,
--                  loadsNeeded }; addItem(link, def) seeds one. While loadsNeeded > 0 the item is
--                  uncached and each RequestLoadItemDataByID of its id counts it down on the next timer
--                  pass; loadRequests records those ids in order
--   inventory      GetInventoryItemLink's answers: inventory[unit][slot] = link
--   bags           C_Container's bags: bags[bag] = { size = n, [slot] = link }
--   specID         GetSpecializationInfo's first return; seedTalents(specID, groups) WoW Forever's
--                  spec and talent trees (C_SpecializationInfo, C_Traits)
--   units          the group's unit tokens: units[token] = { guid, name, realm, class, classFile };
--                  "player" is read from the base's __context unless set
--   inventoryIDs   inventoryIDs[unit][slot] is GetInventoryItemID's answer where no link is worn;
--                  hooksecurefunc(name, fn) and hooksecurefunc(table, name, fn) really hook
--   advance        advance(seconds): the mocked clock; GetTime() and time() move, and every queued
--                  timer that falls due runs, in due order
--   itemIcons, RAID_CLASS_COLORS, shift / ctrl, chatLinks, dressUps, tooltipLinks, tooltipSets: the
--                  table surface (an item button, the class colors, the modifier keys, the chat and
--                  dressing-room links, the game tooltip's setters, owner, points and lines)
--   textCharWidth  opt-in measured text (a font string's width is its characters times this)
--   Enum           the members the reads resolve by name, and the enUS GlobalStrings they parse
-- The collection reads are tests/wow_mock_collect.lua's; the key bindings the kit's
-- (tests/_kit/mock_bindings.lua); the frame layers the kit's (tests/_kit/mock_layers.lua).

local base = dofile("tests/_kit/mock_base.lua")

local WINDOW_NAME = "SearchMasterWindow"

-- The main window and every frame built inside it, recorded (modules/Window.lua and the tabs it
-- hosts): the kit's frame answers every unmodeled getter with the frame itself, so "the window went
-- back to where it started" or "the badge reads `Encounter · 2 queued`" could not fail without this.
-- A frame is decorated when it is the Search Master window (`SearchMasterWindow`, WINDOW_NAME), or when
-- its parent is decorated (`__isTree`), so the whole tree is, and nothing outside it changes.

-- Text, color, font, texture, vertex color and check state, recorded on any widget or region of
-- the tree (a font string never given a font answers the game's default face at 10 points).
local function decorateText(f)
    f.SetText = function(self, t) self.__text = t; return self end
    f.GetText = function(self) return self.__text end
    f.SetFormattedText = function(self, fmt, ...) self.__text = fmt:format(...); return self end
    f.SetTextColor = function(self, r, g, b, a) self.__textColor = { r, g, b, a }; return self end
    f.GetTextColor = function(self)
        local c = self.__textColor or { 1, 1, 1, 1 }
        return c[1], c[2], c[3], c[4]
    end
    f.SetTexture = function(self, tex) self.__texture = tex; return self end
    -- A region's alpha and desaturation (the header lock mark's unlocked look, RX-08).
    f.SetAlpha = function(self, a) self.__alpha = a; return self end
    f.GetAlpha = function(self) return self.__alpha or 1 end
    f.SetDesaturated = function(self, on) self.__desaturated = on and true or false; return self end
    f.IsDesaturated = function(self) return self.__desaturated == true end
    -- A color texture (a stripe, a wash, a rule; the skin's colors since DW-02), as given.
    f.SetColorTexture = function(self, r, g, b, a) self.__colorTexture = { r, g, b, a }; return self end
    f.GetTexture = function(self) return self.__texture end
    -- A texture's crop (Window › Icons' zoom, feedback-21 G11); unset answers the whole texture.
    f.SetTexCoord = function(self, ...) self.__texCoord = { ... }; return self end
    f.GetTexCoord = function(self)
        local c = self.__texCoord or { 0, 1, 0, 1 }
        return c[1], c[2], c[3], c[4]
    end
    -- A texture's vertex color (a chevron's tint, feedback-5 spec §0); unset answers white.
    f.SetVertexColor = function(self, r, g, b, a) self.__vertex = { r, g, b, a or 1 }; return self end
    f.GetVertexColor = function(self)
        local c = self.__vertex or { 1, 1, 1, 1 }
        return c[1], c[2], c[3], c[4]
    end
    -- Horizontal justification; unset answers the game's default, CENTER.
    f.SetJustifyH = function(self, j) self.__justifyH = j; return self end
    f.GetJustifyH = function(self) return self.__justifyH or "CENTER" end
    -- Word wrap (the test-mode strip's text, DW-06); unset answers the game's default, wrapping.
    f.SetWordWrap = function(self, v) self.__wordWrap = not not v; return self end
    f.GetWordWrap = function(self) return self.__wordWrap ~= false end
    f.SetFont = function(self, file, size, flags) self.__font = { file, size, flags }; return self end
    f.GetFont = function(self)
        local font = self.__font or { "Fonts\\FRIZQT__.TTF", 10, "" }
        return font[1], font[2], font[3]
    end
    f.SetChecked = function(self, v) self.__checked = not not v; return self end
    f.GetChecked = function(self) return self.__checked == true end
    return f
end

-- Measured text on a font string, opt-in: with M.textCharWidth set, its one-line width is its text's
-- length in characters (a glyph such as `▼` one, not its UTF-8 bytes: feedback-21 R5) times that,
-- an inline texture escape counting two (GetUnboundedStringWidth), and GetStringWidth is that
-- bounded by the width its anchors give it (`__boundWidth`, which a case sets, else SetWidth's), as on Retail since 10.0.
-- Unset, both answer nil, as a font not yet loaded does.
local function measureText(M, r)
    r.GetUnboundedStringWidth = function(s)
        local cw = M.textCharWidth
        return cw and #((s.__text or ""):gsub("|T.-|t", "##"):gsub("[\128-\191]", "")) * cw or nil
    end
    r.GetStringWidth = function(s)
        local w = s:GetUnboundedStringWidth()
        local bound = s.__boundWidth or s.__width
        if w and bound and bound > 0 then return math.min(w, bound) end
        return w
    end
end

local function decorateGeometry(M, f)
    f.__isTree = true
    -- Regions are objects of their own here: the base answers CreateFontString with the frame
    -- itself, so hiding the banner would hide the window.
    f.__regions = {}
    local function region(kind)
        return function(self, _, layer, template)
            local r = M.__stubFrame()
            r.__objType = kind
            -- The region answers its kind, as the client does: the skin library paints a FontString or a
            -- Texture only once GetObjectType says it is one (LibKa0s-Skin-1.0, P.kind).
            r.GetObjectType = function() return kind end
            -- The draw layer and the font template it was made with (a case reads `__template`).
            r.__layer, r.__template = layer, template
            self.__regions[#self.__regions + 1] = r
            decorateText(r)
            if kind == "FontString" then
                measureText(M, r)
                -- the wrap it was given (`__wrap`): a one-line label truncates where its points end
                r.SetWordWrap = function(s, v) s.__wrap = v; return s end
            end
            r.__points = {}
            r.SetPoint = function(s, ...) s.__points[#s.__points + 1] = { ... }; return s end
            r.ClearAllPoints = function(s) s.__points = {}; return s end
            return r
        end
    end
    f.CreateFontString = region("FontString")
    f.CreateTexture = region("Texture")
    f.__points = {}
    f.SetPoint = function(self, point, rel, relPoint, x, y)
        self.__points[#self.__points + 1] = { point, rel, relPoint, x, y }
        return self
    end
    f.ClearAllPoints = function(self) self.__points = {}; return self end
    f.GetPoint = function(self, i)
        local pt = self.__points[i or 1]
        if pt then return pt[1], pt[2], pt[3], pt[4], pt[5] end
    end
    -- The parent CreateFrame was given (the kit records it as `__parent`), and a reparent: the item
    -- tooltip walks up to the window it goes beside (modules/RowTooltip.lua, Place).
    f.GetParent = function(self) return self.__parent end
    f.SetParent = function(self, p) self.__parent = p; return self end
    f.SetSize = function(self, w, h) self.__width, self.__height = w, h; return self end
    f.SetWidth = function(self, w) self.__width = w; return self end
    f.SetHeight = function(self, h) self.__height = h; return self end
    f.GetWidth = function(self) return self.__width or 0 end
    f.GetHeight = function(self) return self.__height or 0 end
    f.SetScale = function(self, s) self.__scale = s; return self end
    f.GetScale = function(self) return self.__scale or 1 end
    f.SetAlpha = function(self, a) self.__alpha = a; return self end
    f.GetAlpha = function(self) return self.__alpha or 1 end
    -- The pointer: a case sets `__mouseOver` on a frame (the toast's hover pause).
    f.IsMouseOver = function(self) return self.__mouseOver == true end
    -- The flat skin (BackdropTemplate), an edit box's font and insets, and a check button's tick:
    -- recorded, so a case can compare a control's look with Ka0s Loot History's.
    f.SetBackdrop = function(self, b) self.__backdrop = b; return self end
    f.SetBackdropColor = function(self, ...) self.__backdropColor = { ... }; return self end
    f.SetBackdropBorderColor = function(self, ...) self.__backdropBorder = { ... }; return self end
    f.SetFontObject = function(self, font) self.__fontObject = font; return self end
    f.SetTextInsets = function(self, ...) self.__textInsets = { ... }; return self end
    f.SetCheckedTexture = function(self, tex) self.__checkedTexture = tex; return self end
    f.GetCheckedTexture = function(self) return self.__checkedTexture end
    f.SetHitRectInsets = function(self, ...) self.__hitInsets = { ... }; return self end
    decorateText(f)
    return f
end

-- The enUS GlobalStrings the verdict engine's reads build their patterns from. A case that models another
-- client language overwrites them on the mock after the load (Compat reads them at call time).
local GLOBAL_STRINGS = {
    BIND_TRADE_TIME_REMAINING = "You may trade this item with players that were also eligible to "
        .. "loot this item for the next %s.",
    INT_SPELL_DURATION_HOURS = "%d |4hour:hrs;",
    INT_SPELL_DURATION_MIN = "%d min",
    INT_SPELL_DURATION_SEC = "%d sec",
    TIME_UNIT_DELIMITER = " ",
    ITEM_LEVEL = "Item Level %d",
    ITEM_UPGRADE_TOOLTIP_FORMAT_STRING = "Upgrade Level: %s %d/%d",
    ITEM_CLASSES_ALLOWED = "Classes: %s",
    LIST_DELIMITER = ", ",
    -- The primary stat lines of an item's tooltip (`%c` is the sign).
    ITEM_MOD_STRENGTH = "%c%s Strength",
    ITEM_MOD_AGILITY = "%c%s Agility",
    ITEM_MOD_INTELLECT = "%c%s Intellect",
}

-- The client's classFile -> localized class name maps, enUS (both genders spell the same here).
local CLASS_NAMES = {
    WARRIOR = "Warrior", PALADIN = "Paladin", HUNTER = "Hunter", ROGUE = "Rogue", PRIEST = "Priest",
    DEATHKNIGHT = "Death Knight", SHAMAN = "Shaman", MAGE = "Mage", WARLOCK = "Warlock",
    MONK = "Monk", DRUID = "Druid", DEMONHUNTER = "Demon Hunter", EVOKER = "Evoker",
}

-- The item cache behind C_Item's readers and the transmog collection (core/CompatSearch.lua and
-- LibKa0s-Verdict-1.0's libs/LibKa0s/VerdictReads.lua read it).
-- Each reader answers only for a cached item (loadsNeeded 0 or nil); GetItemInfo's seventeen
-- returns are the client's order.
local function cachedItem(M, link)
    local d = M.items[link]
    if not d or (d.loadsNeeded or 0) > 0 then return nil end
    return d
end

local function installItemCache(M)
    M.items, M.loadRequests = {}, {}
    local item = M.C_Item
    function M.addItem(link, def)
        def.itemID = tonumber(link:match("item:(%d+)"))
        M.items[link] = def
        return link
    end
    item.GetItemInfo = function(link)
        local d = cachedItem(M, link)
        if not d then return nil end
        return d.name, link, d.quality, d.ilvl, 1, "", "", 1, d.equipLoc or "", 0, 0, d.classID,
            d.subClassID, d.bindType or 0, 0, d.setID, false
    end
    -- Needs no cache, as in the client: any added item answers its id, equip slot and classes.
    item.GetItemInfoInstant = function(link)
        local d = M.items[link]
        if not d then return nil end
        return d.itemID, "", "", d.equipLoc or "", 0, d.classID, d.subClassID
    end
    item.GetDetailedItemLevelInfo = function(link)
        local d = cachedItem(M, link)
        if d then return d.effectiveIlvl or d.ilvl, false, d.ilvl end
    end
    item.GetItemStats = function(link)
        local d = cachedItem(M, link)
        return d and d.stats
    end
    item.GetItemSpecInfo = function(link)
        local d = cachedItem(M, link)
        return d and d.specs
    end
    -- unique = { isUnique, categoryName, categoryCount, categoryID }
    item.GetItemUniquenessByID = function(link)
        local d = cachedItem(M, link)
        if d and d.unique then return d.unique[1], d.unique[2], d.unique[3], d.unique[4] end
        return false
    end
    -- The data arrives later, as in the client: on the next timer pass, ahead of LoadItem's callback.
    item.RequestLoadItemDataByID = function(id)
        M.loadRequests[#M.loadRequests + 1] = id
        M.C_Timer.After(0, function()
            for _, d in pairs(M.items) do
                if d.itemID == id and (d.loadsNeeded or 0) > 0 then d.loadsNeeded = d.loadsNeeded - 1 end
            end
        end)
    end
    M.C_TransmogCollection = {
        PlayerHasTransmogByItemInfo = function(link)
            local d = cachedItem(M, link)
            if d then return d.transmog == true end
            return false
        end,
    }
    M.LOCALIZED_CLASS_NAMES_MALE, M.LOCALIZED_CLASS_NAMES_FEMALE = {}, {}
    for classFile, name in pairs(CLASS_NAMES) do
        M.LOCALIZED_CLASS_NAMES_MALE[classFile] = name
        M.LOCALIZED_CLASS_NAMES_FEMALE[classFile] = name
    end
end

-- What core/Compat.lua reaches, as controllable fakes. Enum values are this mock's own numbers;
-- the addon resolves every member by NAME, so a case that deletes a member models a client that
-- renamed it.
local function installCompatSurface(M)
    for k, v in pairs(GLOBAL_STRINGS) do M[k] = v end

    M.Enum = {
        TooltipDataLineType = { ItemBinding = 20, RestrictedRaceClass = 21, ItemUpgradeLevel = 32,
            TradeTimeRemaining = 36, ItemLevel = 41 },
        AddOnRestrictionType = { Combat = 0, Encounter = 1, ChallengeMode = 2, PvPMatch = 3, Map = 4,
            Chat = 5 },
        AddOnRestrictionState = { Inactive = 0, Activating = 1, Active = 2 },
    }

    -- C_TooltipInfo: the data a getter answers, keyed "bag:slot", "unit:slot" and by link.
    M.tooltips = { bag = {}, inventory = {}, hyperlink = {} }
    M.C_TooltipInfo = {
        GetBagItem = function(bag, slot) return M.tooltips.bag[bag .. ":" .. slot] end,
        GetInventoryItem = function(unit, slot) return M.tooltips.inventory[unit .. ":" .. slot] end,
        GetHyperlink = function(link) return M.tooltips.hyperlink[link] end,
    }

    -- C_Item: upgradeInfo[link], accountBound[link], accountBoundUE[link], bagGUIDs["bag:slot"].
    M.upgradeInfo, M.accountBound, M.accountBoundUE, M.bagGUIDs = {}, {}, {}, {}
    M.C_Item = {
        GetItemUpgradeInfo = function(link) return M.upgradeInfo[link] end,
        IsItemBindToAccount = function(link) return M.accountBound[link] == true end,
        IsItemBindToAccountUntilEquip = function(link) return M.accountBoundUE[link] == true end,
        DoesItemExist = function(loc) return M.bagGUIDs[loc.bag .. ":" .. loc.slot] ~= nil end,
        GetItemGUID = function(loc) return M.bagGUIDs[loc.bag .. ":" .. loc.slot] end,
        -- The exact reads at a location (LibKa0s-Verdict-1.0's VerdictReads.lua): bagItemReads["bag:slot"] = { ilvl, quality }.
        GetCurrentItemLevel = function(loc)
            local r = M.bagItemReads[loc.bag .. ":" .. loc.slot]
            return r and r.ilvl
        end,
        GetItemQuality = function(loc)
            local r = M.bagItemReads[loc.bag .. ":" .. loc.slot]
            return r and r.quality
        end,
    }
    M.bagItemReads = {}
    M.ItemLocation = {
        CreateFromBagAndSlot = function(_, bag, slot) return { bag = bag, slot = slot } end,
    }
    installItemCache(M)

    M.C_Container = {}

    -- What the player wears and carries (LibKa0s-Verdict-1.0's VerdictReads.lua), and the spec the client answers.
    M.inventory, M.bags = { player = {} }, {}
    M.GetInventoryItemLink = function(unit, slot)
        local worn = M.inventory[unit]
        return worn and worn[slot]
    end
    M.C_Container.GetContainerNumSlots = function(bag)
        local b = M.bags[bag]
        return b and b.size or 0
    end
    M.C_Container.GetContainerItemLink = function(bag, slot)
        local b = M.bags[bag]
        return b and b[slot]
    end
    M.specID = 250
    M.GetSpecializationInfo = function() return M.specID, M.__context.spec end
    M.seedTalents = function(specID, groups)
        M.specID, M.talents = specID, groups or {}
        M.C_SpecializationInfo = {
            GetSpecialization = function() return 1 end,
            GetSpecializationInfo = function(i) if i == 1 then return M.specID, M.__context.class end end,
            GetActiveSpecGroup = function() return 1 end,
            GetCombatConfigIDForSpecGroup = function(group) if group == 1 then return 7001 end end,
        }
        M.C_Traits = {
            GetConfigInfo = function(id) if id == 7001 then return { treeIDs = { 801 } } end end,
            GetGroupDisplayInfoByTreeID = function(treeID)
                if treeID ~= 801 then return nil end
                local out = {}
                for i, g in ipairs(M.talents) do out[i] = { groupID = 11000 + i, displayName = g.name, orderIndex = i } end
                return out
            end,
            GetGroupCurrencyInfo = function(configID)
                if configID ~= 7001 then return nil end
                local out = {}
                for i, g in ipairs(M.talents) do
                    out[i] = { traitNodeGroupID = 11000 + i, currencyInfos = { { spent = g.spent } } }
                end
                return out
            end,
        }
    end
end

-- The group's units (the player's class for core/CompatSearch.lua and LibKa0s-Verdict-1.0, the perf
-- capture's context). The player's row is the base's __context, read live, so the perf context and
-- the unit reads agree; any other token answers only when units[token] is set.
local PLAYER_GUID = "Player-1-00000001"

local function installUnits(M)
    M.units = {}
    M.normalizedRealm = "Testrealm"
    local function row(unit)
        local r = M.units[unit]
        if r or unit ~= "player" then return r end
        local c = M.__context
        return { guid = PLAYER_GUID, name = c.name, class = c.class, classFile = c.classToken,
            connected = true }
    end
    local baseExists = M.UnitExists
    M.UnitExists = function(unit) return row(unit) ~= nil or baseExists(unit) end
    M.UnitGUID = function(unit)
        local r = row(unit)
        return r and r.guid
    end
    M.UnitName = function(unit)
        local r = row(unit)
        if r then return r.name, r.realm end
    end
    M.UnitClass = function(unit)
        local r = row(unit)
        if r then return r.class, r.classFile end
    end
    M.UnitIsConnected = function(unit)
        local r = row(unit)
        return r ~= nil and r.connected ~= false
    end
    -- A row with `npc` set is a follower or a companion (a follower dungeon's party, a delve's Brann);
    -- `isPlayer` overrides the answer outright (a secret, in the suites that test the guard).
    M.UnitIsPlayer = function(unit)
        local r = row(unit)
        if r and r.isPlayer ~= nil then return r.isPlayer end
        return r ~= nil and r.npc ~= true
    end
    M.GetNormalizedRealmName = function() return M.normalizedRealm end
    -- Forever's regional names (forever-quirks-§4), read at call time, after the kit stamped the profile.
    M.RegionalUniqueNamesEnabled = function()
        return M.WOW_PROJECT_CAMELOT ~= nil and M.WOW_PROJECT_ID == M.WOW_PROJECT_CAMELOT
    end
    M.UNKNOWNOBJECT = "Unknown"

    --- Seed a group: `others` are the rows besides the player, in unit order. A party gives the
    --- player "player" and the others party1..; a raid gives raid1 to the player, then the others.
    function M.setGroup(others, raid)
        M.units = {}
        local first = 1
        if raid then
            M.units.raid1 = row("player")
            first = 2
        end
        for i, r in ipairs(others) do
            local token = raid and ("raid" .. (i + first - 1)) or ("party" .. i)
            M.units[token] = r
        end
        M.__context.inGroup = #others > 0
        M.__context.inRaid = raid and true or false
        M.__context.groupSize = #others > 0 and #others + 1 or 0
    end

    -- IsInGroup(category): LE_PARTY_CATEGORY_INSTANCE answers instanceGroup (an instance group,
    -- the announce channel's INSTANCE_CHAT); any other category, or none, is the base's answer.
    M.LE_PARTY_CATEGORY_HOME, M.LE_PARTY_CATEGORY_INSTANCE = 1, 2
    M.instanceGroup = false
    local inGroup = M.IsInGroup
    M.IsInGroup = function(category)
        if category == M.LE_PARTY_CATEGORY_INSTANCE then return M.instanceGroup == true end
        return inGroup(category)
    end
end

-- The inspect surface: every call recorded, every answer settable. No Search Master reader inspects today.
local function installInspect(M)
    M.inspect = { notified = {}, cleared = 0, cannot = {}, far = {}, specs = {} }
    M.inventoryIDs = {}
    M.NotifyInspect = function(unit)
        M.inspect.notified[#M.inspect.notified + 1] = { unit = unit, at = M.GetTime() }
    end
    M.ClearInspectPlayer = function() M.inspect.cleared = M.inspect.cleared + 1 end
    M.CanInspect = function(unit) return M.UnitExists(unit) and not M.inspect.cannot[unit] end
    -- Index 1 is the inspect range, index 2 the (shorter) trade range: far for inspect is far for both.
    M.tradeFar = {}
    M.CheckInteractDistance = function(unit, index)
        if index == 2 and M.tradeFar[unit] then return false end
        return not M.inspect.far[unit]
    end
    M.GetInspectSpecialization = function(unit) return M.inspect.specs[unit] or 0 end
    M.GetInventoryItemID = function(unit, slot)
        local link = M.GetInventoryItemLink(unit, slot)
        if link then return tonumber(link:match("item:(%d+)")) end
        local ids = M.inventoryIDs[unit]
        return ids and ids[slot]
    end
    -- A real hook: the original runs first, then the hook, with the same arguments.
    M.hooksecurefunc = function(a, b, c)
        local tbl, name, fn = M, a, b
        if type(a) == "table" then tbl, name, fn = a, b, c end
        local orig = tbl[name]
        if type(orig) ~= "function" then return end
        tbl[name] = function(...)
            orig(...)
            fn(...)
        end
    end
end

-- The mocked clock. C_Timer's two fakes are wrapped IN PLACE (a library that took the table at load
-- still reaches the wrappers) so each queue entry carries its due time.
local function dueOf(t)
    if t.due then return t.due end
    if t.timer and t.timer.ends then return t.timer.ends end
    return 0
end

local function earliestDue(M, limit)
    local best, at
    for i, t in ipairs(M.__timers) do
        local due = dueOf(t)
        if due <= limit + 1e-9 and (not best or due < at) then best, at = i, due end
    end
    return best, at
end

-- One frame of the mocked clock: a zero-delay handle queued in a frame runs this much later.
local FRAME = 1e-6

local function installClock(M)
    local after, newTimer = M.C_Timer.After, M.C_Timer.NewTimer
    -- The kit's one pass of the queue is one frame: the clock moves on a FRAME first, so a GetTime()
    -- compare (a load's frame, a skipped frame) sees each pass as the next frame, as the client's does.
    local fire = M.__fireTimers
    M.__fireTimers = function()
        M.__now = M.__now + FRAME
        return fire()
    end
    M.C_Timer.After = function(delay, fn)
        after(delay, fn)
        M.__timers[#M.__timers].due = M.__now + (delay or 0)
    end
    M.C_Timer.NewTimer = function(delay, fn)
        local t = newTimer(delay, fn)
        t.due = M.__now + (delay or 0)
        t.born = M.__now
        return t
    end
    -- A repeating ticker: the handle is its own queue entry, queued again after each run (with the
    -- handle as the callback's argument, as the client passes it) until canceled or its
    -- `iterations` are spent. Cancel takes it off the queue, so M.__timers() stops counting it
    -- live; `ticker` marks it, `stopped` records the cancel.
    M.C_Timer.NewTicker = function(period, fn, iterations)
        local h = { delay = period, remaining = iterations, ticker = true, stopped = false }
        h.Cancel = function()
            h.stopped = true
            for i = #M.__timers, 1, -1 do
                if M.__timers[i] == h then table.remove(M.__timers, i) end
            end
        end
        local function queue()
            h.due = M.__now + period
            M.__timers[#M.__timers + 1] = h
        end
        h.fn = function()
            if h.stopped then return end
            fn(h)
            if h.remaining then
                h.remaining = h.remaining - 1
                if h.remaining <= 0 then h.stopped = true end
            end
            if not h.stopped then queue() end
        end
        queue()
        return h
    end
    function M.advance(seconds)
        local target = M.__now + seconds
        while true do
            local i, due = earliestDue(M, math.max(target, M.__now))   -- a FRAME chain runs on past `target`
            if not i then break end
            local rest = M.__timers
            local t = table.remove(rest, i)
            if due > M.__now then M.__now = due end
            -- A zero-delay handle queued in this very frame runs on the NEXT frame, whose GetTime() the
            -- client moves on: a FRAME later here, so a "never in the load's frame" check (a GetTime()
            -- compare: LibKa0s-ForeverDB-1.0's scheduler, LibKa0s-Stepper-1.0's skip) sees a new frame
            -- instead of spinning in one instant (PL-R-ItemSearch, the scheduler adoption).
            if t.born == M.__now and (t.delay or 0) == 0 then M.__now = M.__now + FRAME end
            -- Run through the kit's own pass, so its rule for a taken-back entry is the one applied;
            -- whatever the entry queues lands back on the remaining queue.
            M.__timers = setmetatable({ t }, getmetatable(rest))
            fire()
            for _, queued in ipairs(M.__timers) do rest[#rest + 1] = queued end
            M.__timers = rest
        end
        if M.__now < target then M.__now = target end
    end
    -- time() moves with GetTime(), as the client's two clocks do (whole seconds from the load's
    -- epoch): the price recorder stamps each entry with time() (modules/ItemSearchPrices.lua) and the
    -- Sold by tab writes it as a day (core/CompatSearch.lua, Compat.DateText). A case that sets
    -- `time` itself replaces it. Given a date table, it answers that date's time, as the client's does.
    local epoch0 = os.time()
    M.time = function(t)
        if t ~= nil then return os.time(t) end
        return epoch0 + math.floor(M.__now)
    end
end

-- The window tables' client surface (core/Compat.lua and core/CompatSearch.lua): item icons, class
-- colors, the modifier keys, the chat link, the dressing room and the item tooltip.
local function installTableSurface(M)
    M.itemIcons = {}
    M.C_Item.GetItemIconByID = function(item) return M.itemIcons[item] or 134400 end
    M.RAID_CLASS_COLORS = {
        PRIEST = { r = 1, g = 1, b = 1 }, MAGE = { r = 0.25, g = 0.78, b = 0.92 },
        ROGUE = { r = 1, g = 0.96, b = 0.41 }, WARRIOR = { r = 0.78, g = 0.61, b = 0.43 },
    }
    M.shift, M.ctrl = false, false
    M.IsShiftKeyDown = function() return M.shift == true end
    M.IsControlKeyDown = function() return M.ctrl == true end
    -- The pointer, in screen pixels: LibKa0s-Widgets' menu opened `cursor = true` (the History row
    -- menu, V89A-DWH) is placed there.
    M.cursorX, M.cursorY = 300, 400
    M.GetCursorPosition = function() return M.cursorX, M.cursorY end
    M.chatLinks, M.dressUps = {}, {}
    M.ChatEdit_InsertLink = function(link) M.chatLinks[#M.chatLinks + 1] = link; return true end
    M.DressUpItemLink = function(link) M.dressUps[#M.dressUps + 1] = link; return true end
    M.tooltipLinks, M.tooltipSets = {}, {}
    local tip = M.GameTooltip
    tip.__points = {}
    tip.SetOwner = function(self, owner, anchor)
        self.__owner, self.__anchor, self.__points, self.__lines = owner, anchor, {}, {}
        return self
    end
    -- the client's owner readers: LibKa0s-Tooltip-1.0's HideFor and FollowGrowth ask GetOwner first
    tip.GetOwner = function(self) return self.__owner end
    tip.IsOwned = function(self, owner) return owner ~= nil and self.__owner == owner end
    tip.__lines = {}
    tip.SetText = function(self, text)
        self.__lines = { { text = text } }
        return self
    end
    tip.AddLine = function(self, text, _, _, _, wrap)
        self.__lines[#self.__lines + 1] = { text = text, wrap = wrap }
        return self
    end
    tip.NumLines = function(self) return #self.__lines end
    tip.SetMinimumWidth = function(self, w) self.__minWidth = w; return self end
    tip.GetMinimumWidth = function(self) return self.__minWidth or 0 end
    tip.ClearAllPoints = function(self) self.__points = {}; return self end
    tip.SetPoint = function(self, point, rel, relPoint, x, y)
        self.__points[#self.__points + 1] = { point, rel, relPoint, x, y }
        return self
    end
    tip.GetPoint = function(self, i)
        local pt = self.__points[i or 1]
        if pt then return pt[1], pt[2], pt[3], pt[4], pt[5] end
    end
    M.GameTooltip.SetHyperlink = function(self, link)
        M.tooltipLinks[#M.tooltipLinks + 1] = link
        M.tooltipSets[#M.tooltipSets + 1] = "link:" .. tostring(link)
        return self
    end
    M.GameTooltip.SetBagItem = function(self, bag, slot)
        M.tooltipSets[#M.tooltipSets + 1] = ("bag:%s:%s"):format(tostring(bag), tostring(slot))
        return self
    end
    M.GameTooltip.SetInventoryItem = function(self, unit, slot)
        M.tooltipSets[#M.tooltipSets + 1] = ("inventory:%s:%s"):format(tostring(unit), tostring(slot))
        return self
    end
    -- The detail card's looter spec: GetSpecializationInfoByID's id and name.
    M.specNames = { [256] = "Discipline", [257] = "Holy", [258] = "Shadow", [250] = "Blood", [577] = "Havoc" }
    M.GetSpecializationInfoByID = function(id)
        local name = M.specNames[id]
        if name then return id, name end
        return nil
    end
end

-- The trade window's contents (core/Compat.lua's TradeItemLinks, the history's trade completion):
-- tradeItems.player[i] and tradeItems.target[i] are GetTradePlayerItemLink(i) and
-- GetTradeTargetItemLink(i). The partner is units.NPC (UnitName("NPC")), seeded by the case.
-- UI_INFO_MESSAGE's "Trade complete." is LE_GAME_ERR_TRADE_COMPLETE (a made-up number: the real
-- one is the client's) with ERR_TRADE_COMPLETE's text.
local function build()
    local M = base()
    M._G = M

    M.inCombat     = false
    M.prints       = {}
    M.popupsShown  = {}
    M.popupsHidden = {}
    M.loadedAddons = { ItemSearch = true }

    M.InCombatLockdown    = function() return M.inCombat == true end
    M.UnitAffectingCombat = function() return M.inCombat == true end

    -- The client's addon list; the base leaves C_AddOns out on purpose (its own NOTE).
    M.C_AddOns = {
        IsAddOnLoaded = function(name)
            local on = M.loadedAddons[name] == true
            return on, on
        end,
        GetAddOnMetadata = function(_, field) return field == "Version" and "3.0.0" or nil end,
    }

    -- What reaches the player, captured so a suite can read it back: the Lua global `print`, and
    -- the chat frame the printer (core/CoreSetup.lua, LibKa0s-Core-1.0's default sink) writes to,
    -- the kit's own record kept as well (M.__printed).
    M.print = function(...)
        local parts = {}
        for i = 1, select("#", ...) do parts[i] = tostring((select(i, ...))) end
        M.prints[#M.prints + 1] = table.concat(parts, " ")
    end
    local chat = M.DEFAULT_CHAT_FRAME
    local addMessage = chat and chat.AddMessage
    if chat and addMessage then
        chat.AddMessage = function(self, line, ...)
            M.prints[#M.prints + 1] = tostring(line)
            return addMessage(self, line, ...)
        end
    end

    -- The client defines BackdropTemplateMixin; LibKa0s-Widgets' SearchBox (LibKa0s#52) asks for the
    -- BackdropTemplate only when it is there, so the filter bar's box wears the template here as it
    -- does in game.
    M.BackdropTemplateMixin = M.BackdropTemplateMixin or {}

    M.StaticPopup_Show = function(which, ...) M.popupsShown[#M.popupsShown + 1] = { which, ... } end
    M.StaticPopup_Hide = function(which) M.popupsHidden[#M.popupsHidden + 1] = which end

    M.fireEvent = function(event, ...) return M.__fireEvent(event, ...) end
    -- The library-owned frames a raw RegisterEvent made (AceEvent never sees them): LibKa0s-ForeverDB-1.0's
    -- load scheduler frame (PLAYER_ENTERING_WORLD, PLAYER_REGEN_ENABLED) and LibKa0s-Stepper-1.0's idle
    -- frame. fireLoadEvent(name) fires `name` at both, as the client does, then at AceEvent's handlers.
    M.fireLoadEvent = function(event, ...)
        local fdb = M.LibStub and M.LibStub("LibKa0s-ForeverDB-1.0", true)
        local step = M.LibStub and M.LibStub("LibKa0s-Stepper-1.0", true)
        for _, f in ipairs({ fdb and fdb.__loadFrame or false, step and step.__idleFrame or false }) do
            if f and f.__fire then f:__fire("OnEvent", event, ...) end
        end
        return M.__fireEvent(event, ...)
    end

    installCompatSurface(M)
    dofile("tests/wow_mock_collect.lua")(M)   -- the collection reads (LibKa0s-Verdict-1.0's VerdictReads.lua)
    installUnits(M)
    installInspect(M)
    installClock(M)
    installTableSurface(M)

    -- A NAMED Button is filed in the environment under its name, as the client files it in _G: the
    -- Show window key binding (launcher-§6, Bindings.xml) reaches its button by global name and
    -- nothing else, so "the button exists under that name" is a question a suite has to ask. A
    -- Button also records RegisterForClicks, which the stub frame's metatable would swallow: a
    -- CLICK binding fires the button only for a registered click, so the registration is behavior.
    -- Its OnClick fires through the kit's `__fire`. A case that sets `M.__decorateUIParent` before
    -- the load also gets the geometry and text regions on every frame parented to UIParent (the roll
    -- popup mark's owned cards, DW-FP20), so it can read what they say.
    local baseCreateFrame = M.CreateFrame
    -- Mouse input, TRACKED (RX-12): the stub's catch-all answered IsMouseEnabled with the frame,
    -- truthy for every frame, so "is this frame mouse-transparent" could not be asked. As in the
    -- client, a Frame starts transparent and a clickable type (Button, CheckButton, EditBox,
    -- Slider) takes the mouse; EnableMouse sets it either way.
    local MOUSE_TYPES = { Button = true, CheckButton = true, EditBox = true, Slider = true }
    local function trackMouse(f, frameType)
        if rawget(f, "EnableMouse") ~= nil then return end
        f.__mouseEnabled = MOUSE_TYPES[frameType] == true
        f.EnableMouse = function(self, on) self.__mouseEnabled = on and true or false; return self end
        f.IsMouseEnabled = function(self) return self.__mouseEnabled == true end
    end
    M.CreateFrame = function(frameType, name, parent, template)
        local f = baseCreateFrame(frameType, name, parent, template)
        if name == WINDOW_NAME or (type(parent) == "table" and parent.__isTree)
            or (M.__decorateUIParent and parent ~= nil and parent == M.UIParent) then
            decorateGeometry(M, f)
        end
        -- An undecorated frame is its own font string (the base's CreateFontString), so the stub's
        -- catch-all would answer a measure with the frame itself, and a hover test with the frame
        -- (truthy). Unmeasured text answers nil, as a font not yet loaded does, and the pointer is
        -- over a frame only when a case says so (`__mouseOver`): LibKa0s-Widgets' shared menu (the
        -- compact Filters ▾ cascade) sizes itself from its rows' labels and reads an outside press
        -- that way.
        if rawget(f, "GetStringWidth") == nil then
            f.GetStringWidth = function() return nil end
            f.GetUnboundedStringWidth = function() return nil end
        end
        if rawget(f, "IsMouseOver") == nil then
            f.IsMouseOver = function(self) return self.__mouseOver == true end
        end
        trackMouse(f, frameType)
        if frameType == "Button" then
            function f:RegisterForClicks(...) self.__clicks = { ... }; return self end
            if type(name) == "string" then rawset(M, name, f) end
        end
        return f
    end

    -- The launcher's two libraries (launcher-§1), present by default because both are vendored and
    -- TOC-listed. Their whole surface as LibKa0s-Launcher-1.0 uses it; a case that wants the
    -- degraded install clears one through the loader's `mock` option.
    M.ldbObjects = {}
    M.__libs["LibDataBroker-1.1"] = {
        NewDataObject = function(_, name, tbl)
            if M.ldbObjects[name] then return nil end
            M.ldbObjects[name] = tbl
            return tbl
        end,
        GetDataObjectByName = function(_, name) return M.ldbObjects[name] end,
    }
    M.minimapButtons = {}
    M.__libs["LibDBIcon-1.0"] = {
        Register = function(_, name, object, db)
            M.minimapButtons[name] = { object = object, db = db, shown = not (db and db.hide) }
        end,
        IsRegistered = function(_, name) return M.minimapButtons[name] ~= nil end,
        Show = function(_, name)
            local b = M.minimapButtons[name]
            if b then b.shown = true end
        end,
        Hide = function(_, name)
            local b = M.minimapButtons[name]
            if b then b.shown = false end
        end,
        GetMinimapButton = function(_, name) return M.minimapButtons[name] end,
    }

    -- The client's key-binding API (launcher-§6, options-ui-§20), from the kit.
    dofile("tests/_kit/mock_bindings.lua")(M)

    -- The kit's frame-layer recorder (frame-layering; item 030), on every frame and UIParent: the
    -- addon sets levels relative to a parent's GetFrameLevel, which the base answers with the frame
    -- itself, and tests/test_window.lua pins the window's strata.
    dofile("tests/_kit/mock_layers.lua")(M)

    return M
end

return build
