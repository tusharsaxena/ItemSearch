local _, NS = ...
-- modules/ItemSearchKey.lua — the Search Master key (moved from Ka0s Drop Watcher, DropWatcher#17 and
-- #19; owner ruling R11): what a press does, and the one-time default key.
--
-- THE BINDING. Bindings.xml's second row, `CLICK SearchMasterKey:LeftButton` (C.ITEM_SEARCH.BINDING),
-- in this addon's category beside the Show window binding, labeled "Search Master". Its button,
-- labels and NS.BINDINGS entry are made in modules/Window.lua with the Show window one
-- (launcher-§6: one module owns the binding globals); the button's click is IK.Press.
--
-- A PRESS ("hover -> open on it; no hover -> toggle"):
--   * an item is hovered (GameTooltip or a comparison tooltip, the first that is shown and holds an
--     item): the window shows that item, opening if it is closed. Over the item it already shows,
--     the window stays open with its tab and nothing is repainted;
--   * else a creature is hovered (GameTooltip shown on a unit whose GUID is a creature's; NPC Search,
--     ItemSearch#10): the window shows that creature, opening if it is closed; over the creature it
--     already shows, nothing is repainted;
--   * none is hovered: the key toggles the window (closed: it opens empty with the search box
--     focused; open: it closes).
--   A chat link's pinned tooltip (ItemRefTooltip and its comparisons) is not a hover: it stays on
--   screen after the mouse has left it, so it never counts.
-- Stood down, a press refuses as the Show window key does (NS.StoodDownRefusal's one line).
--
-- THE DEFAULT KEY (R11): Ctrl-Alt-S, stored `ALT-CTRL-S` (C.ITEM_SEARCH.DEFAULT_KEY, the client's
-- canonical modifier order: a press of Ctrl+Alt+S arrives as ALT-CTRL-S), set ONCE per character
-- and only while that key runs nothing and the binding has no key of its own, so it never steals a
-- key the player bound. The try runs at the session's first PLAYER_ENTERING_WORLD, out of combat (in
-- combat it waits for PLAYER_REGEN_ENABLED; SetBinding is #nocombat), and is recorded in
-- db.char.keyDefaulted whatever it found, so a key the player clears later is never put back.
-- Bindings.xml itself carries no `default` attribute (launcher-§6's MUST NOT). No binding is read
-- from or carried over from any other addon (owner ruling R5).
--
-- THE WOWHEAD KEY (modules/Wowhead.lua, the owner's request of 2026-12-19) gets its default here too:
-- Ctrl-Alt-W, stored `ALT-CTRL-W` (C.ITEM_SEARCH.WOWHEAD.DEFAULT_KEY), by the same rules, recorded in
-- its own flag, db.char.wowheadKeyDefaulted. Its press is NS.Wowhead.Press, which reads the hover
-- through IK.HoveredItem and IK.HoveredCreature below.

NS.ItemSearchKey = NS.ItemSearchKey or {}
local IK = NS.ItemSearchKey
local C  = NS.Constants

local Compat = NS.Compat

-- LibKa0s-TooltipBlock-1.0's shown-item read (a shown, readable tooltip's GetItem link, else its own
-- item tooltip data), or nil without the library.
local TipBlock = LibStub and LibStub("LibKa0s-TooltipBlock-1.0", true)

--- The tooltips a press reads, in order: the hovered one, then its comparisons. A chat link's
--- pinned ItemRefTooltip (and ItemRefShoppingTooltip1/2) is left out: it is not a hover (round 3
--- spec §4.7).
IK.TOOLTIPS = { "GameTooltip", "ShoppingTooltip1", "ShoppingTooltip2" }

local waitCombat = false

--- The item an item tooltip on screen holds (the first of IK.TOOLTIPS that is shown and holds
--- one), or nil.
--- @return number|nil
function IK.HoveredItem()
    if not TipBlock then return nil end
    for _, name in ipairs(IK.TOOLTIPS) do
        local tip = _G[name]
        local id = tip ~= nil and TipBlock.ShownItemID(tip) or nil
        if id then return id end
    end
    return nil
end

--- The creature GameTooltip shows while it is on screen (its unit's GUID through NS.Compat, secret-
--- checked before any string work), or nil.
--- @return number|nil
function IK.HoveredCreature()
    local tip = _G.GameTooltip
    if not (tip and tip.IsShown and tip:IsShown()) then return nil end
    return Compat.CreatureIDFromGUID(Compat.TooltipUnitGUID(tip))
end

--- What a press does, from the window's state and the hovered item or creature (pure): "show" (the
--- hovered item, whatever the window shows), else "creature" (the hovered creature), else a toggle:
--- "close" or "open" (empty, search focused). `shown` no longer decides anything (round 3 spec
--- §4.7); it stays in the signature for callers.
--- @param open boolean the window is shown
--- @param shown number|nil the item it shows
--- @param hovered number|nil the hovered item tooltip's item
--- @param creature number|nil the hovered creature
--- @return string
function IK.Decide(open, shown, hovered, creature) -- luacheck: no unused args
    if hovered then return "show" end
    if creature then return "creature" end
    return open and "close" or "open"
end

-- What the press decided, done on window `W`.
local function doAct(W, act, hovered, creature)
    if act == "close" then
        W.Close()
    elseif act == "show" then
        -- Over the item already shown in the open window: nothing new to paint (round 3 spec §4.7).
        if not (W.IsShown() and W.ShownItem() == hovered) then W.ShowItem(hovered) end
    elseif act == "creature" then
        local s = W.Subject()
        if not (W.IsShown() and s and s.kind == "npc" and s.id == creature) then W.ShowCreature(creature) end
    else
        W.Open()
    end
end

--- The key's press (the binding button's click). Answers what it did: "refused", "off" (the window
--- is switched off), "close", "show", "creature" or "open".
--- @return string
function IK.Press()
    local line = NS.StoodDownRefusal()
    if line then
        NS.Print(line)
        return "refused"
    end
    local W = NS.ItemSearchWindow
    if not W.Available() then
        NS.Print(NS.L["Search Master's window is switched off."])
        return "off"
    end
    local t = NS.Timing.Start("key press")
    local hovered = IK.HoveredItem()
    local creature = not hovered and IK.HoveredCreature() or nil
    local act = IK.Decide(W.IsShown(), W.ShownItem(), hovered, creature)
    NS.Timing.Mark(t, "decide")
    doAct(W, act, hovered, creature)
    NS.Timing.Done(t, ("act=%s%s"):format(tostring(act),
        creature and (" creature=" .. creature) or hovered and (" item=" .. hovered) or ""))
    return act
end

-- ── the default key ─────────────────────────────────────────────────────────────────────────

local function charStore()
    local db = NS.db
    local c = db and db.char
    return type(c) == "table" and c or nil
end

-- One default key's try (see the header): `d` is { flag, command, key, name }, `flag` the char
-- store's field that records the try.
local function tryDefault(d)
    local store = charStore()
    if not store then return "unavailable" end
    if store[d.flag] == true then return "done" end
    if Compat.InCombatLockdown() then
        waitCombat = true
        return "combat"
    end
    local has, action = Compat.HasBinding(d.command), Compat.BindingAction(d.key)
    if has == nil or action == nil then return "unavailable" end
    store[d.flag] = true
    if has then return "has" end
    if action ~= "" then
        NS.Debug("SEARCH", "default key %s left alone: it runs %s", d.key, action)
        return "taken"
    end
    if not Compat.BindKey(d.key, d.command) then
        store[d.flag] = nil
        return "unavailable"
    end
    NS.Debug("SEARCH", "default key %s bound to %s", d.key, d.name)
    return "bound"
end

-- The two default keys: the Search Master key's, and the Wowhead key's (modules/Wowhead.lua, the
-- owner's request of 2026-12-19), each with its own once-per-character flag.
IK.DEFAULTS = {
    search  = { flag = "keyDefaulted", command = C.ITEM_SEARCH.BINDING, key = C.ITEM_SEARCH.DEFAULT_KEY,
                name = "Search Master" },
    wowhead = { flag = "wowheadKeyDefaulted", command = C.ITEM_SEARCH.WOWHEAD.BINDING,
                key = C.ITEM_SEARCH.WOWHEAD.DEFAULT_KEY, name = "the Wowhead link" },
}

--- Set the Search Master key's default once per character (see the header). Answers what happened:
--- "bound", "taken" (the key runs something else), "has" (the binding already has a key), "done"
--- (tried before), "combat" (waits for the combat's end) or "unavailable".
--- @return string
function IK.TryDefaultKey() return tryDefault(IK.DEFAULTS.search) end

--- The same for the Wowhead key: Ctrl-Alt-W (`ALT-CTRL-W`), its own flag `char.wowheadKeyDefaulted`.
--- @return string
function IK.TryWowheadKey() return tryDefault(IK.DEFAULTS.wowhead) end

-- ── keys carried across the rename ──────────────────────────────────────────────────────────

-- The 2026-12-25 rename to Search Master (ItemSearch#11) renamed the three binding buttons, but the
-- client's bindings still map the player's keys to the old CLICK commands: they click nothing, and
-- they would make Ctrl-Alt-S / Ctrl-Alt-W look busy to the defaults below. So at every login, out of
-- combat and BEFORE the defaults, each key an old command holds (up to two) moves to its new command,
-- saved once. No flag: once moved the old command holds nothing, and a character's own binding set
-- is moved at that character's login.
IK.RENAMED_BINDINGS = {
    { old = "CLICK ItemSearchToggleWindow:LeftButton", new = "CLICK SearchMasterToggleWindow:LeftButton" },
    { old = "CLICK ItemSearchKey:LeftButton",          new = C.ITEM_SEARCH.BINDING },
    { old = "CLICK ItemSearchWowheadKey:LeftButton",   new = C.ITEM_SEARCH.WOWHEAD.BINDING },
}

--- Move the old commands' keys (see above). Answers "moved", "none", "combat" (waits for the
--- combat's end) or "unavailable".
--- @return string
function IK.MoveOldBindings()
    if Compat.InCombatLockdown() then
        waitCombat = true
        return "combat"
    end
    local moved = 0
    for _, r in ipairs(IK.RENAMED_BINDINGS) do
        local keys = Compat.BindingKeys(r.old)
        if keys == nil then return "unavailable" end
        for _, key in ipairs(keys) do
            if Compat.SetKey(key, r.new) then moved = moved + 1 end
        end
    end
    if moved == 0 then return "none" end
    Compat.SaveBindingSet()
    NS.Debug("SEARCH", "moved %d key(s) from the old ItemSearch bindings", moved)
    return "moved"
end

local function tryBoth()
    waitCombat = false
    if IK.MoveOldBindings() == "combat" then return end
    IK.TryDefaultKey()
    IK.TryWowheadKey()
end

-- PLAYER_ENTERING_WORLD and PLAYER_REGEN_ENABLED are shared (core/SearchMaster.lua's dispatcher);
-- modules/ItemSearch.lua's handlers call these.
function IK.OnWorld()
    tryBoth()
end

function IK.OnRegen()
    if waitCombat then tryBoth() end
end
