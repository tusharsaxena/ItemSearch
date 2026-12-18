local _, NS = ...
-- modules/ItemSearch.lua — Item Search's gate, ForeverDB's first-use load and the cached model
-- (moved from Ka0s Drop Watcher, DropWatcher#17 and #19; Item Search spec §1, §2, §4.3).
--
-- THE LOAD (clients-§11: on first use, never at login; audit IS-01). Nothing at file load,
-- OnInitialize, OnEnable or a login event loads ForeverDB, and no timer does. A feature's first ask
-- does: IS.Ask, called by the window's open (modules/ItemSearchWindow.lua, which a search, `/is
-- search` and the key all go through) at once, and by the tooltip's post call on the first item
-- hover (modules/ItemSearchTip.lua) deferred to the next frame, so the tooltip itself never waits on
-- the load. Out of combat IS.TryLoad then calls the adapter's Available(), the one call that loads
-- ForeverDB (some 12 MB); in combat it waits for PLAYER_REGEN_ENABLED and tries then. Straight after
-- a load the adapter's two session indexes (the item -> quests index and the name index) are built,
-- one per frame, so no hover pays for them (spec §4.4), and an open window repaints. Nothing loads
-- while Item Search is switched off entirely (its tooltip block and its window both off), the addon
-- stands down, or test mode is on (its canned reader stands in); a switch moving is not an ask.
--
-- THE READS NEVER LOAD. IS.State answers where ForeverDB stands without loading anything (the
-- adapter's Status() is a diagnostics read): "loaded" once this file's load answered true,
-- "failed" when it answered false (disabled, or a reshaped database), "missing" when the client
-- does not know the addon, "off" while Item Search is off, and "loading" before the load; "loaded"
-- too while test mode is on (its canned reader, modules/TestMode.lua, IS.Reader). IS.Get reads
-- ForeverDB only in "loaded". A canned quest's state is the canned set's while test mode is on
-- (NS.TestMode.QuestState): the live quest log never holds an invented id.
--
-- THE CACHE (spec §4.3). IS.Get(itemID) keeps IS.Static's answer per item for the session and adds
-- the live reads (quest states, known recipes, ranks) on every call. The cache is emptied when
-- ForeverDB's state moves and when the profession window learns a recipe; an item the client has
-- not cached yet (no name) is not kept, so it is read again once it is.
--
-- FOREVERDB_FULL (round 3 spec §4.6). The uncapped companion addon holds the map spots the base
-- slice leaves out. LibKa0s's LoadFull() is its one loader; WHEN is this file's policy, the
-- `fullDB` setting: "window" (the default) loads it on the Item Search window's first
-- open of a session (IS.WantFull, from modules/ItemSearchWindow.lua), "never" never does. It loads
-- only once ForeverDB itself is loaded (LoadFull would otherwise load the base), and never in
-- combat: an open in combat waits for one PLAYER_REGEN_ENABLED, then tries once. The ask lasts as long
-- as the window stays open (IS.UnwantFull on its close, and the stand-down, clear it; IS-27), so the
-- tooltip never loads it, not even after a window opened and closed in test mode (its perf ceilings). After the load the per-item cache and the spot memo are emptied,
-- the debug log names its cost, and the open window repaints. When another addon loads Full, the
-- same reset runs once, with no load of ours and whatever `fullDB` says (IS.NoticeFull: on its
-- ADDON_LOADED, after the base's own load, and at a stand-up; IS-38).
--
-- THE LEARNED RECIPES (spec §4.2 B) live account-wide in `db.global.learnedRecipes`
-- (modules/ItemSearchLearn.lua writes them). IS.Learned() answers that table, made on first use on
-- WoW Forever alone, and drops, once a session, every entry the shipped table covers.

NS.ItemSearch = NS.ItemSearch or {}
local IS = NS.ItemSearch

local cache = {}
-- IS.BadgeFacts' lighter facts per item (NS-FIX-8), emptied with `cache`.
local light = { rows = {}, n = 0 }
local load = { deferred = false, waitCombat = false, done = false, ok = false, reason = nil }
local full = { asked = false, waitCombat = false, done = false, ok = false, reason = nil }
local lastState
-- The clock reading (GetTime, one value a frame on the client) of the last ForeverDB or ForeverDB_Full
-- load, until IS.JustLoaded reads it: the creature indexes' stepper never steps in a load's frame.
local loadMark
-- Whether the client knows ForeverDB, read once: its addon list is fixed for the session, and the
-- adapter's Status() builds a new table on every call (IS-SD-6: a pre-load hover paid for it each time).
local present
local pruned = false
-- The one-shot timers this file arms, each a cancelable handle the stand-down cancels
-- (slash-commands-§7, IS-26): the index warm-up chain, Full's next-frame try, the hover's deferred load.
local timers = { warm = nil, full = nil, defer = nil }

local function cancel(key)
    local t = timers[key]
    if t then t:Cancel(); timers[key] = nil end
end

-- `fn` the next frame, on the handle `key` (a handle still armed under that key is canceled first).
local function nextFrame(key, fn)
    cancel(key)
    timers[key] = C_Timer.NewTimer(0, function()
        timers[key] = nil
        fn()
    end)
end

-- ── the gate ────────────────────────────────────────────────────────────────────────────────

--- Whether Item Search runs on this client: always (the addon loads on WoW Forever alone,
--- clients-§9); kept so a caller reads one gate.
--- @return boolean
function IS.Enabled()
    return true
end

--- Whether the player wants Item Search now: the addon stands up, and its tooltip block or its
--- window is switched on.
--- @return boolean
function IS.Wanted()
    if NS.IsStoodDown and NS.IsStoodDown() then return false end
    return NS.GetSetting("tooltip.enabled") == true or NS.GetSetting("window.enabled") == true
end

--- Empty the per-item cache and the badges' lighter facts, IS.BadgeFacts' (a recipe learned,
--- ForeverDB's state moved, ForeverDB_Full loaded, a vendor's price recorded), and with them the
--- tooltip badge's verdicts (round 3 spec §4.5), which read those facts, and NPC Search's kept
--- creatures (modules/NPCSearch.lua, ItemSearch#10).
function IS.Invalidate()
    cache = {}
    if light.n > 0 then light.rows, light.n = {}, 0 end
    local npcs = NS.NPCSearch
    if npcs and npcs.Invalidate then npcs.Invalidate() end
    local verdicts = NS.ItemSearchVerdict
    if verdicts and verdicts.Bump then verdicts.Bump() end
end

--- The ForeverDB reader the views read: LibKa0s-ForeverDB-1.0's (NS.ForeverDB), or while test mode
--- is on the canned one (modules/TestMode.lua).
--- @return table
function IS.Reader()
    if NS.IsTestMode and NS.IsTestMode() and NS.TestMode then return NS.TestMode.Reader end
    return NS.ForeverDB
end

-- ForeverDB's state for Item Search, outside test mode, computed and nothing more.
local function stateNow()
    if load.done then return load.ok and "loaded" or "failed" end
    if present == nil then present = NS.ForeverDB.Status().present == true end
    if not present then return "missing" end
    if not IS.Wanted() then return "off" end
    return "loading"
end

--- IS.State's answer, read without acting on it: a state that moved since the last IS.State keeps
--- the per-item cache (the diagnostics report reads this one; review F-007).
--- @return string
function IS.PeekState()
    if NS.IsTestMode and NS.IsTestMode() then return "loaded" end
    return stateNow()
end

--- Where ForeverDB stands for Item Search, never loading it: "loaded", "failed", "missing", "off" or
--- "loading" (see the header). While test mode is on, "loaded": the canned reader is. A state that
--- moved since the last call empties the per-item cache and the remembered spots.
--- @return string
function IS.State()
    if NS.IsTestMode and NS.IsTestMode() then return "loaded" end
    local state = stateNow()
    if state ~= lastState then
        lastState = state
        IS.Invalidate()
        if IS.ForgetSpots then IS.ForgetSpots() end
    end
    return state
end

--- The adapter's answer to "why not loaded", after a failed load ("disabled", "missing", ...), or nil.
--- @return string|nil
function IS.FailReason()
    return load.done and not load.ok and load.reason or nil
end

-- Whether the Item Search window is on screen: the one place ForeverDB_Full may be asked from.
local function windowShown()
    local W = NS.ItemSearchWindow
    return W ~= nil and W.IsShown ~= nil and W.IsShown() == true
end

-- ── the load ────────────────────────────────────────────────────────────────────────────────

local function now()
    return type(GetTime) == "function" and GetTime() or 0
end

--- Whether ForeverDB or ForeverDB_Full loaded in this frame (the clock has not moved since): read
--- once, the mark forgotten by the read. The creature indexes' stepper (modules/NPCSearch.lua) waits a
--- frame on a true answer, so its step never shares a frame with a load.
--- @return boolean
function IS.JustLoaded()
    local mark = loadMark
    loadMark = nil
    return mark ~= nil and mark == now()
end

--- Whether ForeverDB or ForeverDB_Full loaded in this frame, read without forgetting the mark (the
--- window's badge pass, modules/NPCSearchBadges.lua, waits a frame on a true answer and leaves the
--- mark to IS.JustLoaded's reader).
--- @return boolean
function IS.LoadedThisFrame()
    return loadMark ~= nil and loadMark == now()
end

--- Whether ForeverDB_Full's load waits for the next frame (the window opened before the base loaded).
--- @return boolean
function IS.FullPending()
    return timers.full ~= nil
end

-- The adapter's session indexes, built now rather than on a hover: one per frame.
local function warmIndexes()
    local FDB = NS.ForeverDB
    nextFrame("warm", function()
        FDB.QuestsForItem(1)
        nextFrame("warm", function() FDB.SearchItems("zz", 1) end)
    end)
end

--- Load ForeverDB now if Item Search wants it, it is not loaded yet and the player is out of
--- combat; in combat the load waits for the combat's end. True when this call loaded it.
--- @return boolean
function IS.TryLoad()
    if load.done or not IS.Wanted() then return false end
    if NS.Compat.InCombatLockdown() then
        load.waitCombat = true
        return false
    end
    load.waitCombat = false
    -- the creature lookups never build an index once opted in (NPC.OptIn, at the stand-up; asked
    -- again here, before the load); their indexes are stepped a frame at a time (modules/NPCSearch.lua)
    if NS.NPCSearch and NS.NPCSearch.OptIn then NS.NPCSearch.OptIn() end
    local t0 = NS.Timing.Clock()
    local kb0 = t0 and collectgarbage("count")
    local ok, reason = NS.ForeverDB.Available()
    if t0 then
        NS.Debug("TIMING", "ForeverDB load: %.0f ms, heap %+.1f MB", (NS.Timing.Clock() or t0) - t0,
            (collectgarbage("count") - kb0) / 1024)
        NS.Timing.Note("ForeverDB load")
    end
    loadMark = now()
    load.done, load.ok, load.reason = true, ok == true, reason
    NS.Debug("SEARCH", "ForeverDB load: %s (%s)", tostring(ok == true), tostring(reason))
    IS.State()
    if load.ok then
        warmIndexes()
        -- Full already loaded by another addon is noticed now (IS-38). Else a window opened before
        -- this load asked for ForeverDB_Full: the next frame, not this one, and only while that
        -- window is still open (a tooltip hover never loads Full; IS-27).
        if not IS.NoticeFull() and full.asked and windowShown() then nextFrame("full", IS.TryFull) end
    end
    return load.ok
end

-- ── ForeverDB_Full (round 3 spec §4.6) ──────────────────────────────────────────────────────

--- The `fullDB` setting: "window" (load ForeverDB_Full on the window's first open) or
--- "never".
--- @return string
function IS.FullPolicy()
    return NS.GetSetting("fullDB") == "never" and "never" or "window"
end

-- ForeverDB_Full is in: what was read without it is read again, and an open window repaints.
local function onFull(measured)
    full.done, full.ok = true, true
    loadMark = now()
    IS.Invalidate()
    if IS.ForgetSpots then IS.ForgetSpots() end
    local cost = measured and NS.ForeverDB.FullCost() or nil
    if type(cost) == "table" and type(cost.kb) == "number" then
        NS.Debug("SEARCH", "ForeverDB_Full loaded: %.1f MB, %s ms", cost.kb / 1024,
            type(cost.ms) == "number" and ("%d"):format(math.floor(cost.ms + 0.5)) or "?")
    else
        NS.Debug("SEARCH", "ForeverDB_Full already loaded by another addon")
    end
    local W = NS.ItemSearchWindow
    if W and W.Refresh then W.Refresh() end
end

--- ForeverDB_Full loaded by another addon, seen without loading anything (IS-38): once ForeverDB itself
--- is loaded and Full is in, the per-item cache and the spot memo are emptied once, whatever the
--- `fullDB` setting and whether a window asked. Answers whether this call noticed it.
--- @return boolean
function IS.NoticeFull()
    if full.done or not (load.done and load.ok) then return false end
    if NS.ForeverDB.FullStatus() ~= "loaded" then return false end
    onFull(false)
    return true
end

--- Load ForeverDB_Full now if the window asked for it this session, the setting allows it,
--- ForeverDB itself is loaded, Full is installed and loadable, and the player is out of combat (in
--- combat it waits for the combat's end, once). Answers whether Full is in after this call.
--- @return boolean
function IS.TryFull()
    if full.done then return full.ok end
    if not full.asked or IS.FullPolicy() ~= "window" or not (load.done and load.ok) then return false end
    local FDB = NS.ForeverDB
    local status = FDB.FullStatus()
    if status == "loaded" then onFull(false); return true end
    if status ~= "available" then return false end
    if NS.Compat.InCombatLockdown() then
        full.waitCombat = true
        return false
    end
    full.waitCombat = false
    local t0 = NS.Timing.Clock()
    local kb0 = t0 and collectgarbage("count")
    local ok, reason = FDB.LoadFull()
    if t0 then
        NS.Debug("TIMING", "ForeverDB_Full load: %.0f ms, heap %+.1f MB (%s)", (NS.Timing.Clock() or t0) - t0,
            (collectgarbage("count") - kb0) / 1024, tostring(ok and "loaded" or reason))
        NS.Timing.Note("ForeverDB_Full load")
    end
    if ok then
        local t1 = NS.Timing.Clock()
        onFull(true)
        if t1 then NS.Debug("TIMING", "after Full: caches emptied + repaint %.0f ms", (NS.Timing.Clock() or t1) - t1) end
        return true
    end
    full.done, full.reason = reason ~= "combat", reason
    NS.Debug("SEARCH", "ForeverDB_Full load refused: %s", tostring(reason))
    return false
end

--- The Item Search window opened: the session's ForeverDB_Full load may happen now (IS.TryFull).
--- @return boolean
function IS.WantFull()
    full.asked = true
    return IS.TryFull()
end

--- The Item Search window closed: its ask for ForeverDB_Full ends with it (IS-27), so a later load of
--- the base (a tooltip hover's) schedules no Full load; the next open asks again.
function IS.UnwantFull()
    full.asked = false
end

--- Where ForeverDB_Full stands for Item Search: `{ asked, waitingForCombat, done, ok, reason }`, a
--- new table (the diagnostics and the tests).
--- @return table
function IS.FullState()
    return { asked = full.asked, waitingForCombat = full.waitCombat, done = full.done, ok = full.ok,
        reason = full.reason }
end

--- Whether ForeverDB_Full is in for Item Search (its load, or another addon's, noticed): a plain
--- boolean, no table (the creature indexes' stepper asks it on every window show, NS-FIX-9).
--- @return boolean
function IS.FullIn()
    return full.done == true and full.ok == true
end

-- A load that did not happen inside the asking call (the next frame's, or combat's end) is in:
-- an open window repaints with ForeverDB's facts.
local function repaintWindow()
    local W = NS.ItemSearchWindow
    if W and W.IsShown and W.IsShown() and W.Refresh then W.Refresh() end
end

-- The next frame's load, one at a time.
local function deferredLoad()
    load.deferred = false
    if IS.TryLoad() then repaintWindow() end
end

--- A feature's first ask for ForeverDB (clients-§11): the window's open, or `defer` true the
--- tooltip's first item hover, which loads it the next frame instead of inside the post call. Once
--- the load answered, an ask does nothing more. Nothing is asked while Item Search is not wanted
--- or test mode is on. Answers whether ForeverDB is loaded after this call.
--- @param defer boolean|nil
--- @return boolean
function IS.Ask(defer)
    if load.done then return load.ok end
    if not IS.Wanted() or (NS.IsTestMode and NS.IsTestMode()) then return false end
    if not defer then return IS.TryLoad() end
    if not load.deferred then
        load.deferred = true
        nextFrame("defer", deferredLoad)
    end
    return false
end

--- A switch moved: the state is read again (the cache follows it). Never a load: a switch is not
--- a feature asking (clients-§11).
function IS.Refresh()
    IS.State()
end

--- Whether an ask waits for the next frame; whether a load waits for combat's end. For the
--- diagnostics and the tests.
--- @return boolean pending, boolean waitingForCombat
function IS.LoadPending()
    return load.deferred == true, load.waitCombat == true
end

-- ── the model, cached ───────────────────────────────────────────────────────────────────────

-- The shipped recipe table: LibKa0s-Recipes-1.0 through the NS.Recipes seam (core/RecipesSetup.lua),
-- or nil before the seam exists.
local function shippedRecipes()
    return NS.Recipes
end

--- The profession window's learned recipes, `{ [spell] = { skillLine, reagents, made, name, build } }`,
--- account-wide; nil before the database exists. The first call of a session drops every entry the
--- shipped table now covers.
--- @return table|nil
function IS.Learned()
    local db = NS.db
    local g = db and db.global
    if type(g) ~= "table" then return nil end
    local store = g
    if type(store.learnedRecipes) ~= "table" then store.learnedRecipes = {} end
    if not pruned then
        pruned = true
        IS.PruneLearned(store.learnedRecipes, shippedRecipes())
    end
    return store.learnedRecipes
end

--- Drop every learned entry the shipped table covers: `R` is a recipe reader (`R.Get(spell)`,
--- NS.Recipes) or nil. Answers how many went.
--- @param learned table
--- @param R table|nil
--- @return number
function IS.PruneLearned(learned, R)
    local n = 0
    if type(learned) ~= "table" or type(R) ~= "table" or type(R.Get) ~= "function" then return 0 end
    for spell in pairs(learned) do
        if R.Get(spell) ~= nil then learned[spell] = nil; n = n + 1 end
    end
    return n
end

local function staticContext(state)
    local race, class = NS.Compat.PlayerRaceClassIDs()
    return {
        fdb = state, db = IS.Reader(), clientItem = NS.Compat.ItemInfoByID,
        recipes = shippedRecipes(), learned = IS.Learned(), race = race, class = class,
        seenPrice = NS.ItemSearchPrices and NS.ItemSearchPrices.Seen or nil,
    }
end

-- A quest's state for the player (round 3 spec §4.2): turned in, then in the log and complete
-- (waiting to be turned in), then in the log, else not picked up.
local function questState(questID)
    local canned = NS.TestMode.QuestState(questID)   -- a canned quest while test mode is on (TS-2)
    if canned then return canned end
    local Compat = NS.Compat
    if Compat.QuestDone(questID) then return "done" end
    if Compat.QuestInLog(questID) then
        return Compat.QuestReady(questID) == true and "ready" or "log"
    end
    return "todo"
end

local function liveContext()
    return { questState = questState, knows = NS.Compat.SpellKnown, ranks = NS.Compat.SkillLineRanks() }
end

--- The ranking's context for the player now (Item Search feedback spec §3, IS.Rank's `me`): level,
--- zone and continent, side, ranks, the known-spell and quest-state reads, and ForeverDB's spots
--- once it is loaded (never a load). `ranks`, when given (a facts table's, read by IS.Get this call),
--- saves a second read of the skill list. `into`, when given, is filled and answered in place of a
--- new table (the tooltip's hover reuses one: it runs on every post call and never keeps it).
--- @param ranks table|nil
--- @param into table|nil
--- @return table
function IS.Me(ranks, into)
    local Compat = NS.Compat
    local zone, continent = Compat.PlayerZone()
    local db = IS.State() == "loaded" and IS.Reader() or nil
    local me = into or {}
    me.level, me.mapID, me.continentID, me.continentOf = Compat.UnitLevel("player"), zone, continent, Compat.ContinentOf
    me.faction, me.ranks, me.known = Compat.PlayerFactionLetter(), ranks or Compat.SkillLineRanks(), Compat.SpellKnown
    me.questState, me.spots = questState, db and db.Spots or nil
    return me
end

--- Whether the views show only the professions the player knows (spec §4: one setting for the
--- tooltip and the window's default, on by default).
--- @return boolean
function IS.MyProfessionsOnly()
    return NS.GetSetting("myProfessionsOnly") ~= false
end

--- Whether the views leave out the vendors only the other faction can buy from (R4-DW-08: one
--- setting for the tooltip and the window's default, on by default).
--- @return boolean
function IS.HideOtherFaction()
    return NS.GetSetting("hideOtherFaction") ~= false
end

--- The window's view defaults the settings give (NS.ItemSearchTabs.DefaultState's `opts`): the
--- Crafting tab's "Only my professions" and the Sold by tab's "Only my faction".
--- @return table { mine, faction }
function IS.ViewDefaults()
    return { mine = IS.MyProfessionsOnly(), faction = IS.HideOtherFaction() }
end

-- The static facts' counts, written to the debug log once per item: the nameless objects and the
-- test-named sources left out (round 3 spec §4.3), and the fishing nodes that yield a herb.
local function logStatic(itemID, static)
    if (static.unnamedObjects or 0) > 0 then
        NS.Debug("SEARCH", "item %d: %d unnamed object source(s) left out", itemID, static.unnamedObjects)
    end
    if (static.testSources or 0) > 0 then
        NS.Debug("SEARCH", "item %d: %d test-named source(s) left out", itemID, static.testSources)
    end
    if (static.fishingHerbs or 0) > 0 then
        NS.Debug("SEARCH", "item %d: %d fishing node(s) yield this herb (ForeverDB's data)", itemID, static.fishingHerbs)
    end
end

--- Everything Item Search knows about `itemID` (IS.Facts' shape), or nil for no item id. Reads
--- ForeverDB only once it is loaded; never loads it.
--- @param itemID number
--- @return table|nil
function IS.Get(itemID)
    if type(itemID) ~= "number" then return nil end
    local state = IS.State()
    local static = cache[itemID]
    if not static then
        static = IS.Static(itemID, staticContext(state))
        if not static then return nil end
        -- Logged once, when the facts are kept: an item the client has not named yet misses the
        -- cache on every hover, and would log on every tooltip show until its name arrives.
        if static.item.name then
            cache[itemID] = static
            logStatic(itemID, static)
        end
    end
    return IS.Live(static, liveContext())
end

--- The facts a verdict badge reads for `itemID` (NS-FIX-8): IS.Get's when its cache keeps the item,
--- else IS.BadgeStatic's lighter facts (no drop, reward or skinning rows), kept apart from IS.Get's
--- cache (at most C.ITEM_SEARCH.BADGE_STEP.MEMO_CAP of them, then emptied) and emptied with it, so a
--- creature's hundreds of drops never fill IS.Get's cache with facts nothing else reads. With the live
--- reads added, as IS.Get's. Nil for no item id. Never loads ForeverDB.
--- @param itemID number
--- @return table|nil
function IS.BadgeFacts(itemID)
    if type(itemID) ~= "number" then return nil end
    if cache[itemID] then return IS.Get(itemID) end
    local static = light.rows[itemID]
    if not static then
        static = IS.BadgeStatic(itemID, staticContext(IS.State()))
        if not static then return nil end
        if static.item.name then
            if light.n >= NS.Constants.ITEM_SEARCH.BADGE_STEP.MEMO_CAP then light.rows, light.n = {}, 0 end
            light.rows[itemID], light.n = static, light.n + 1
        end
    end
    return IS.Live(static, liveContext())
end

--- The static facts kept for `itemID` (IS.Get's per-item cache), or nil while none are kept (an item
--- the client has not named yet, or after IS.Invalidate). The same table until the cache empties, so
--- a caller that keeps what it built from the facts (the tooltip's lines cache, ItemSearch#4) keys on it.
--- @param itemID number
--- @return table|nil
function IS.Kept(itemID)
    return cache[itemID]
end

-- ── events and the lifecycle ────────────────────────────────────────────────────────────────

-- PLAYER_ENTERING_WORLD and PLAYER_REGEN_ENABLED are shared (core/ItemSearch.lua's dispatcher).
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "PLAYER_ENTERING_WORLD", "OnItemSearchWorld" }
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "PLAYER_REGEN_ENABLED", "OnItemSearchRegen" }
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "ADDON_LOADED", "OnItemSearchAddonLoaded" }

-- The login event loads nothing (clients-§11); it is the key's one-time default.
function NS.addon.OnItemSearchWorld()
    if NS.ItemSearchKey then NS.ItemSearchKey.OnWorld() end
end

-- Another addon loaded ForeverDB_Full (TradeCraft's Recipe tree does on its first open): the reset
-- runs once, never a load of ours (IS-38).
function NS.addon.OnItemSearchAddonLoaded(_, _, name)
    if name == "ForeverDB_Full" then IS.NoticeFull() end
end

function NS.addon.OnItemSearchRegen()
    if load.waitCombat and IS.TryLoad() then repaintWindow() end
    if full.waitCombat then IS.TryFull() end
    if NS.ItemSearchKey then NS.ItemSearchKey.OnRegen() end
    if NS.ItemSearchPrices then NS.ItemSearchPrices.OnRegen() end
end

-- A stand-down drops a load that waits for combat's end, the window's ask for Full, a next-frame ask
-- and every one-shot this file armed (each canceled, slash-commands-§7); the stand-up asks nothing:
-- the next feature use does.
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
    cancel("warm"); cancel("full"); cancel("defer")
    load.waitCombat, load.deferred = false, false
    full.asked, full.waitCombat = false, false
end

-- A Full another addon loaded while Item Search stood down (no ADDON_LOADED heard) is noticed here.
NS.STAND_UP[#NS.STAND_UP + 1] = function() IS.NoticeFull() end
