local _, NS = ...
-- modules/ItemSearch.lua — Search Master's gate, ForeverDB's first-use load and the cached model
-- (moved from Ka0s Drop Watcher, DropWatcher#17 and #19; Item Search spec §1, §2, §4.3).
--
-- THE LOAD (clients-§11, performance-§14; LibKa0s#150, the owner's ruling of 2026-12-19). Search Master
-- never loads ForeverDB itself. LibKa0s-ForeverDB-1.0's scheduler does, once a session for every
-- addon: IS.Schedule records Search Master's wish at the stand-up (OnEnable's), "idle" while Search Master
-- is wanted (its tooltip block or its window switched on), so the base loads a few seconds after
-- PLAYER_ENTERING_WORLD, out of combat, in a frame no input caused. A feature used before that moment
-- (the window's open or show, the key, a tooltip's first hover) calls IS.Ask, which asks the
-- scheduler (RequestLoad): the load runs on the next safe frame, never inside the caller (in combat
-- after the combat's end, never in the regen frame), and the window shows its partial state
-- ("ForeverDB: loading…") until it lands. A frame after the load (RequestLoad's onDone, or for a
-- load no ask of ours made, the frame after its ADDON_LOADED) Search Master notices it and does its
-- after-load work once: the item-name index warmed in a frame of its own (IS.WarmNames), the
-- creature indexes' stepper armed (they and the item -> quests index build stepped,
-- modules/NPCSearch.lua), ForeverDB_Full asked if the open window wants it, and an open window
-- repainted. Nothing is asked while Search Master is off, stood down, or test mode is on (its canned
-- reader stands in); a switch moving records the wish again (IS.Refresh) and loads nothing. The
-- after-load work is Search Master's own: a load another addon made while Search Master is off or stood
-- down builds nothing, and the switch turned on (IS.Refresh) or the stand-up runs it the frame after.
--
-- THE READS NEVER LOAD. IS.State answers where ForeverDB stands without loading anything (the
-- adapter's Status() is a diagnostics read): "loaded" once this file's load answered true,
-- "failed" when it answered false (disabled, or a reshaped database), "missing" when the client
-- does not know the addon, "off" while Search Master is off, and "loading" before the load; "loaded"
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
-- slice leaves out. The scheduler loads it (RequestLoad{ full = true }, a frame of its own); WHEN is this file's policy, the
-- `fullDB` setting: "window" (the default) loads it on the Search Master window's first
-- open of a session (IS.WantFull, from modules/ItemSearchWindow.lua), "never" never does. It loads
-- only once ForeverDB itself is loaded, and never in combat (the scheduler waits for the combat's
-- end and loads on a later frame). The ask lasts as long
-- as the window stays open (IS.UnwantFull on its close, and the stand-down, clear it; IS-27), so the
-- tooltip never loads it, not even after a window opened and closed in test mode (its perf ceilings). After the load the per-item cache and the spot memo are emptied,
-- the debug log names its cost, and the open window repaints the frame after. When another addon loads Full, the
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
local full = { asked = false, waitCombat = false, done = false, ok = false, reason = nil, requested = false }
local lastState
-- The clock reading (GetTime, one value a frame on the client) of the last ForeverDB or ForeverDB_Full
-- load, until IS.JustLoaded reads it: the creature indexes' stepper never steps in a load's frame.
local loadMark
-- Whether the client knows ForeverDB, read once: its addon list is fixed for the session, and the
-- adapter's Status() builds a new table on every call (IS-SD-6: a pre-load hover paid for it each time).
local present
local pruned = false
-- The one-shot timers this file arms, each a cancelable handle the stand-down cancels
-- (slash-commands-§7, IS-26): the item-name warm, Full's repaint, the after-load work.
local timers = { warm = nil, full = nil, landed = nil }

local HOST = NS.Constants.BRAND   -- Search Master's name to the load scheduler
local stateNow, repaintWindow     -- defined under "the load"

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

--- Whether Search Master runs on this client: always (the addon loads on WoW Forever alone,
--- clients-§9); kept so a caller reads one gate.
--- @return boolean
function IS.Enabled()
    return true
end

--- Whether the player wants Search Master now: the addon stands up, and its tooltip block or its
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

--- IS.State's answer, read without acting on it: a state that moved since the last IS.State keeps
--- the per-item cache (the diagnostics report reads this one; review F-007).
--- @return string
function IS.PeekState()
    if NS.IsTestMode and NS.IsTestMode() then return "loaded" end
    return stateNow()
end

--- Where ForeverDB stands for Search Master, never loading it: "loaded", "failed", "missing", "off" or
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

-- Whether the Search Master window is on screen: the one place ForeverDB_Full may be asked from.
local function windowShown()
    local W = NS.ItemSearchWindow
    return W ~= nil and W.IsShown ~= nil and W.IsShown() == true
end

-- ── the load (THE LOAD: LibKa0s-ForeverDB-1.0's scheduler) ──────────────────────────────────────

local function now()
    return type(GetTime) == "function" and GetTime() or 0
end

-- The scheduler's live word on an ask of ours not landed yet: armed for the next frame, waiting for
-- combat's end (LoadStats, read only while an ask is out, so no table once the load answered).
local function scheduled(which, asked)
    if not asked then return false, false end
    local st = NS.ForeverDB.LoadStats()
    local pending, waiting = st.pending or {}, st.waiting or {}
    return pending[which] == true, waiting[which] == true
end

--- Whether ForeverDB or ForeverDB_Full loaded in this frame (the clock has not moved since), or the
--- scheduler holds a load armed (LibKa0s-Stepper-1.0's FrameFree false): read once, the mark forgotten by the read. The creature indexes' stepper (modules/NPCSearch.lua) waits a
--- frame on a true answer, so its step never shares a frame with a load.
--- @return boolean
-- LibKa0s-Stepper-1.0's word on this frame: false while the scheduler holds a load armed or in the
-- frame a load ran in (its SkipFrame), for any host's load, ForeverDB_Full's included.
local function stepperBusy()
    local S = LibStub and LibStub("LibKa0s-Stepper-1.0", true)
    return type(S) == "table" and type(S.FrameFree) == "function" and not S.FrameFree()
end

function IS.JustLoaded()
    local mark = loadMark
    loadMark = nil
    return (mark ~= nil and mark == now()) or stepperBusy()
end

--- Whether ForeverDB or ForeverDB_Full loaded in this frame, read without forgetting the mark (the
--- window's badge pass, modules/NPCSearchBadges.lua, waits a frame on a true answer and leaves the
--- mark to IS.JustLoaded's reader).
--- @return boolean
function IS.LoadedThisFrame()
    return (loadMark ~= nil and loadMark == now()) or stepperBusy()
end

--- Whether ForeverDB_Full's load is armed for the scheduler's next frame (not while it waits for
--- combat's end: the steppers pause in combat on their own).
--- @return boolean
function IS.FullPending()
    if full.done or not full.requested then return false end
    return (scheduled("full", true))
end

--- The scheduler's wish for Search Master (performance-§14, LibKa0s#150): the base loads at the idle
--- moment a few seconds after login (out of combat, once a session, shared with every other host)
--- while Search Master is wanted, never while it is off or stood down; ForeverDB_Full only on the
--- window's ask ("use"), or never, by the `fullDB` setting. Called at the stand-up (OnEnable's),
--- when a switch moves (IS.Refresh) and at the stand-down. Records a wish only: nothing loads here.
function IS.Schedule()
    local F = NS.ForeverDB
    if type(F.ScheduleLoad) ~= "function" then return end
    local on = IS.Wanted()
    -- the creature lookups never build an index once opted in (NPC.OptIn, once a session; again here
    -- for a stand-up that came in test mode, before any load the wish brings)
    if on and NS.NPCSearch and NS.NPCSearch.OptIn then NS.NPCSearch.OptIn() end
    F.ScheduleLoad({ host = HOST, moment = on and "idle" or "never",
        full = (on and IS.FullPolicy() == "window") and "use" or "never" })
end

-- The base load is in (the scheduler's, another addon's, or a lookup's): kept as Search Master's
-- answer. Available() only answers here, since ForeverDB is loaded (it never loads a loaded addon).
local function notice()
    if load.done then return true end
    local F = NS.ForeverDB
    if not (type(F.IsLoaded) == "function" and F.IsLoaded()) then return false end
    local ok, reason = F.Available()
    if reason == "combat" then return false end
    load.done, load.ok, load.reason = true, ok == true, reason
    load.deferred, load.waitCombat = false, false
    -- The frame it is first seen in counts as the load's (it may be: the scheduler's load frame runs
    -- every host's timers after it), so no stepper steps in it; seen later, that costs one frame.
    loadMark = loadMark or now()
    NS.Debug("SEARCH", "ForeverDB load: %s (%s)", tostring(ok == true), tostring(reason))
    IS.TimeLoad("base", "ForeverDB load")
    return true
end

--- One [TIMING] line for a large load the library made (`which` "base" or "full", its LoadStats cost:
--- ms, the heap it added and the moment that asked), while debug logging is on; nothing for a load
--- another addon made (no cost recorded). The hitch watch's last-work note names it.
--- @param which string
--- @param label string
function IS.TimeLoad(which, label)
    if not NS.Timing.Clock() then return end
    local F = NS.ForeverDB
    local st = type(F.LoadStats) == "function" and F.LoadStats() or nil
    local c = type(st) == "table" and st[which] or nil
    if type(c) ~= "table" then return end
    NS.Debug("TIMING", "%s: %s ms, heap %+.1f MB (%s)", label, type(c.ms) == "number" and ("%.0f"):format(c.ms) or "?",
        c.mb or 0, tostring(c.via))
    NS.Timing.Note(label)
end

-- ForeverDB's state for Search Master, outside test mode, computed and nothing more (a load another
-- host made, the idle one included, is noticed here: a plain IsLoaded read until then).
stateNow = function()
    if load.done or notice() then return load.ok and "loaded" or "failed" end
    if present == nil then present = NS.ForeverDB.Status().present == true end
    if not present then return "missing" end
    if not IS.Wanted() then return "off" end
    return "loading"
end

-- What follows a load, once, a frame after it at the earliest (never in the load's frame, never in
-- the regen frame of a load combat put off: the scheduler tells a frame after the load): the item-name
-- index warmed in idle time (warmNames), ForeverDB_Full asked if the open window wants it, the creature
-- indexes' stepper armed (NPC.PrepareSoon: stepped, a few ms a frame) and an open window repainted.
local after = false
local function afterLoad(painted)
    if after or not (load.done and load.ok) then return end
    -- switched off or stood down: nothing is built for a feature the player turned off (the switch
    -- turned on, or the stand-up, runs this then: resumeAfterLoad)
    if not IS.Wanted() then return end
    -- never in a load's frame (Full's, or another host's, landing in the same frame): the next one
    if IS.LoadedThisFrame() then return nextFrame("landed", function() afterLoad(painted) end) end
    after = true
    -- Full already loaded by another addon is noticed now (IS-38). Else a window opened before
    -- this load asked for ForeverDB_Full, and asks it now while it is still open (a tooltip hover
    -- never loads Full; IS-27).
    if not IS.NoticeFull() and full.asked and windowShown() then IS.TryFull() end
    if NS.NPCSearch and NS.NPCSearch.PrepareSoon then NS.NPCSearch.PrepareSoon() end
    IS.WarmNames()
    if not painted then repaintWindow() end
end

-- The scheduler's answer to Search Master's ask, a frame after the load (RequestLoad's onDone), or the
-- frame after another host's load (ADDON_LOADED, noticed).
local function landed(ok, reason)
    load.deferred, load.waitCombat = false, false
    if not notice() and ok == false and reason ~= "combat" then
        load.done, load.ok, load.reason = true, false, reason
        NS.Debug("SEARCH", "ForeverDB load: false (%s)", tostring(reason))
    end
    IS.State()
    afterLoad()
end

-- Search Master wanted again (a switch turned on, the stand-up): the after-load work a load made while
-- it was off or stood down still owes (that load's ADDON_LOADED may never have reached Search Master, so
-- it is noticed here), the frame after; done already, the creature stepper asked again for what
-- changed meanwhile (ForeverDB_Full; NPC.PrepareSoon arms nothing when the indexes are up to date).
local function resumeAfterLoad()
    if not IS.Wanted() or not ((load.done or notice()) and load.ok) then return end
    if not after then return nextFrame("landed", afterLoad) end
    if NS.NPCSearch and NS.NPCSearch.PrepareSoon then NS.NPCSearch.PrepareSoon() end
end

--- The item-name index (SearchItems'), built once a session in idle time after the load, so no search
--- pays for it: a frame of its own once the creature indexes' stepper is done, out of combat (it waits
--- for the combat's end), never in a load's frame. The item -> quests index is not warmed here: the
--- creature indexes' stepper builds it, stepped (LibKa0s PrepareIndexesStep's order, PL-LK-R). The name
--- index is one library pass with no stepped form (docs/performance.md, "Large loads": a deviation
--- until LibKa0s steps it).
local named, warmWait = false, false
function IS.WarmNames()
    if named then return end
    warmWait = false
    nextFrame("warm", function()
        if named or not (load.done and load.ok) then return end
        if NS.Compat.InCombatLockdown() then warmWait = true; return end   -- combat's end arms it again
        -- never in a load's frame or under a load the scheduler holds armed, nor beside a creature
        -- index step (its own frame: the stepper first, then this)
        local NPC = NS.NPCSearch
        if IS.LoadedThisFrame() or (NPC and NPC.Stepping and NPC.Stepping()) then return IS.WarmNames() end
        named = true
        local t0 = NS.Timing.Clock()
        NS.ForeverDB.SearchItems("zz", 1)
        if t0 then NS.Debug("TIMING", "item-name index: %.1f ms", (NS.Timing.Clock() or t0) - t0) end
    end)
end

-- ── the recipe index at idle (FU-IS-STUT1) ──────────────────────────────────────────────────

-- LibKa0s-Recipes-1.0's indexes (the shipped table's 2,494 recipes by reagent and by made item, some
-- 3 MB resident, 6-8 ms offline in one go) used to be built by the session's first item hover (its
-- crafting rows, IS.CraftingRows' ByReagent, and IS.Learned's prune) or the first creature hover with
-- the badge on, in the hover's own frame: the owner's micro stutter on the first tooltip after a
-- /reload (2026-12-23). They are built at the idle moment instead, stepped: one LibKa0s-Stepper-1.0
-- WhenIdle job (queued at the stand-up, OnEnable's included, so its frame hears PLAYER_ENTERING_WORLD)
-- starts the library's StartIndexing, one step of at most INDEX_STEP.BUDGET ms a frame, paused in
-- combat, stopped while the latch is down. The table is not ForeverDB's, so the build waits for no
-- load (the stepper keeps out of a load's frame itself: the scheduler's SkipFrame and holds). A hover
-- before it finishes keeps the library's sync fallback: the lookup finishes the build in its frame,
-- from where the steps were (correct, just not faster). Another addon's copy may be building it
-- already: StartIndexing answers nil once the index is ready, and while another host's build is under
-- way both steppers advance the one shared job.
local RECIPE_IDLE_KEY = "ItemSearch-recipes"
local recipeIdle = { stepper = nil, owed = false }

--- Start (or, after a stand-down, resume) the stepped recipe index build: the idle job, and the
--- stand-up's step once the job is spent. Nothing while stood down or not wanted (remembered: the
--- stand-up or a switch turned on starts it then), nor once the index is ready. Answers whether a
--- stepper is now armed.
--- @return boolean
function IS.StartRecipeIndex()
    local R = NS.Recipes
    if not IS.Wanted() then recipeIdle.owed = true; return false end
    recipeIdle.owed = false
    if R.IndexReady() then return false end
    local st = recipeIdle.stepper
    if st then return st:Start() == true end
    -- `debug`: the stepper's own [TIMING] lines, with debug logging on (NS.Debug is gated): one when the
    -- build finishes ("ItemSearch-recipes: N steps, X ms of steps in all, largest step Y ms") and one
    -- for each step past twice the budget
    st = R.StartIndexing({ name = RECIPE_IDLE_KEY, budget = NS.Constants.ITEM_SEARCH.INDEX_STEP.BUDGET,
        combat = "pause", lifecycle = NS.Lifecycle, debug = function(tag, message) NS.Debug(tag, "%s", message) end })
    recipeIdle.stepper = st
    return st ~= nil
end

--- The recipe build's stepper (nil before the idle job started one, or when the index was ready), for
--- the diagnostics and the tests.
--- @return table|nil
function IS.RecipeStepper()
    return recipeIdle.stepper
end

-- The stand-up's half: the idle job queued once a session (a spent job, or one a stand-down or the
-- switches put off, is started again now; its first step lands in a later frame).
local function queueRecipeIndex()
    local S = LibStub and LibStub("LibKa0s-Stepper-1.0", true)
    if not (S and type(S.WhenIdle) == "function") then return end
    if S.IdleState(RECIPE_IDLE_KEY) == nil then
        S.WhenIdle(RECIPE_IDLE_KEY, IS.StartRecipeIndex)
    elseif recipeIdle.owed or recipeIdle.stepper then
        IS.StartRecipeIndex()
    end
end

-- ── ForeverDB_Full (round 3 spec §4.6) ──────────────────────────────────────────────────────

--- The `fullDB` setting: "window" (load ForeverDB_Full on the window's first open) or
--- "never".
--- @return string
function IS.FullPolicy()
    return NS.GetSetting("fullDB") == "never" and "never" or "window"
end

-- ForeverDB_Full is in: what was read without it is read again, and an open window repaints the
-- frame after (never in Full's load frame: the scheduler tells a frame after its load; another addon's
-- load is noticed in its ADDON_LOADED and repainted the frame after).
local function onFull(measured)
    full.done, full.ok, full.requested = true, true, false
    IS.Invalidate()
    if IS.ForgetSpots then IS.ForgetSpots() end
    local cost = measured and NS.ForeverDB.FullCost() or nil
    if type(cost) == "table" and type(cost.kb) == "number" then
        NS.Debug("SEARCH", "ForeverDB_Full loaded: %.1f MB, %s ms", cost.kb / 1024,
            type(cost.ms) == "number" and ("%d"):format(math.floor(cost.ms + 0.5)) or "?")
    else
        NS.Debug("SEARCH", "ForeverDB_Full already loaded by another addon")
    end
    nextFrame("full", repaintWindow)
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

-- The scheduler's answer to the window's Full ask, a frame after the load.
local function fullLanded(ok, reason)
    full.requested, full.waitCombat = false, false
    if full.done then return end
    if ok then
        IS.TimeLoad("full", "ForeverDB_Full load")
        return onFull(true)
    end
    full.done, full.reason = reason ~= "combat", reason
    NS.Debug("SEARCH", "ForeverDB_Full load refused: %s", tostring(reason))
end

--- Ask the scheduler for ForeverDB_Full if the window asked for it this session, the setting allows
--- it, ForeverDB itself is loaded and Full is installed and loadable. It loads on the next safe frame
--- (in combat, after the combat's end), never inside this call. Answers whether Full is in now.
--- @return boolean
function IS.TryFull()
    if full.done then return full.ok end
    if not full.asked or IS.FullPolicy() ~= "window" or not (load.done and load.ok) then return false end
    local FDB = NS.ForeverDB
    local status = FDB.FullStatus()
    if status == "loaded" then onFull(false); return true end
    -- "failed" (ForeverDB 9.2.2, LibKa0s#155): a LoadFull this session, Search Master's or another
    -- addon's, failed and the library keeps it. Full will not load this session: the ask is settled,
    -- the fullDB row dims and the footer and the diagnostics say why.
    if status == "failed" then
        full.done, full.ok, full.reason, full.requested = true, false, "failed", false
        NS.Debug("SEARCH", "ForeverDB_Full will not load this session: an earlier load failed")
        return false
    end
    if status ~= "available" or full.requested then return false end
    IS.Schedule()
    local ok, how = FDB.RequestLoad({ host = HOST, full = true, onDone = fullLanded })
    if ok and how == "loaded" then onFull(false); return true end
    if not ok then
        full.done, full.reason = how ~= "timer", how
        NS.Debug("SEARCH", "ForeverDB_Full load refused: %s", tostring(how))
        return false
    end
    full.requested, full.waitCombat = true, how == "combat"
    return false
end

--- The Search Master window opened: the session's ForeverDB_Full load may be asked now (IS.TryFull).
--- @return boolean
function IS.WantFull()
    full.asked = true
    return IS.TryFull()
end

--- The Search Master window closed: its ask for ForeverDB_Full ends with it (IS-27), so a later load of
--- the base (a tooltip hover's) asks no Full load; the next open asks again. A Full load the scheduler
--- already armed still lands (the library's; its repaint finds no window).
function IS.UnwantFull()
    full.asked = false
end

--- Where ForeverDB_Full stands for Search Master: `{ asked, waitingForCombat, done, ok, reason }`, a
--- new table (the diagnostics and the tests).
--- @return table
function IS.FullState()
    return { asked = full.asked, waitingForCombat = full.waitCombat, done = full.done, ok = full.ok,
        reason = full.reason }
end

--- Whether ForeverDB_Full is in for Search Master (its load, or another addon's, noticed): a plain
--- boolean, no table (the creature indexes' stepper asks it on every window show, NS-FIX-9).
--- @return boolean
function IS.FullIn()
    return full.done == true and full.ok == true
end

-- A load that landed after the asking call: an open window repaints with ForeverDB's facts.
repaintWindow = function()
    local W = NS.ItemSearchWindow
    if W and W.IsShown and W.IsShown() and W.Refresh then W.Refresh() end
end

--- A feature's ask for ForeverDB (clients-§11, performance-§14): the window's open or show, the key, a
--- tooltip's first hover. It never loads in the caller's frame: it asks the scheduler
--- (LibKa0s-ForeverDB-1.0's RequestLoad), which loads on the next safe frame (out of combat; in combat
--- after the combat's end) and tells Search Master a frame after the load, so the window paints its
--- partial state ("ForeverDB: loading…") until then. Once the load answered, an ask does nothing more.
--- Nothing is asked while Search Master is not wanted or test mode is on. Answers whether ForeverDB is
--- loaded now. (`defer`, the tooltip's old next-frame flag, is the only way now and is ignored.)
--- @return boolean
function IS.Ask()
    if load.done or notice() then
        -- loaded before this ask (another host's load, seen now): the after-load work the frame after,
        -- with no repaint (the asking window paints with ForeverDB's facts itself)
        if load.ok and not after then nextFrame("landed", function() afterLoad(true) end) end
        return load.ok
    end
    if not IS.Wanted() or (NS.IsTestMode and NS.IsTestMode()) then return false end
    if load.deferred or load.waitCombat then return false end
    IS.Schedule()
    local ok, how = NS.ForeverDB.RequestLoad({ host = HOST, onDone = landed })
    if not ok then
        if how ~= "timer" and how ~= "never" then
            load.done, load.ok, load.reason = true, false, how
            NS.Debug("SEARCH", "ForeverDB load: false (%s)", tostring(how))
            IS.State()
        end
        return false
    end
    if how == "loaded" then return IS.Ask() end
    load.deferred, load.waitCombat = how == "pending", how == "combat"
    return false
end

--- A switch moved: the state is read again (the cache follows it). Never a load: a switch is not
--- a feature asking (clients-§11).
function IS.Refresh()
    IS.State()
    IS.Schedule()
    resumeAfterLoad()
    if recipeIdle.owed then IS.StartRecipeIndex() end   -- a switch turned on: the recipe build it put off
end

--- Whether an ask waits for the scheduler's next frame; whether it waits for combat's end. For the
--- steppers (never a step while a load is armed), the diagnostics and the tests.
--- @return boolean pending, boolean waitingForCombat
function IS.LoadPending()
    if load.done then return false, false end
    return scheduled("base", load.deferred or load.waitCombat)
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

--- Everything Search Master knows about `itemID` (IS.Facts' shape), or nil for no item id. Reads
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

-- PLAYER_ENTERING_WORLD and PLAYER_REGEN_ENABLED are shared (core/SearchMaster.lua's dispatcher).
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "PLAYER_ENTERING_WORLD", "OnItemSearchWorld" }
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "PLAYER_REGEN_ENABLED", "OnItemSearchRegen" }
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "ADDON_LOADED", "OnItemSearchAddonLoaded" }

-- The login event loads nothing (clients-§11); it is the key's one-time default.
function NS.addon.OnItemSearchWorld()
    if NS.ItemSearchKey then NS.ItemSearchKey.OnWorld() end
end

-- ForeverDB or ForeverDB_Full loaded (the scheduler's idle load, another addon's, or ours): the load's
-- frame is marked (no stepped work in it) and Search Master notices it the frame after, never in it.
-- Another addon's Full (TradeCraft's Recipe tree loads it on its first open) resets once, never a load
-- of ours (IS-38).
function NS.addon.OnItemSearchAddonLoaded(_, _, name)
    if name == "ForeverDB" then
        loadMark = now()
        nextFrame("landed", function() landed(true) end)
    elseif name == "ForeverDB_Full" then
        loadMark = now()
        -- our own ask out: the scheduler's answer (fullLanded) names the load and its cost; noticed
        -- here first, it would read as another addon's (its ADDON_LOADED fires inside LoadAddOn,
        -- before the scheduler arms its answer)
        if not full.requested then nextFrame("full", IS.NoticeFull) end
    end
end

-- Combat's end: the key's and the price recorder's own waits. No load here: the scheduler waits for
-- the combat's end itself and loads on a later frame (never the regen frame).
function NS.addon.OnItemSearchRegen()
    if warmWait then IS.WarmNames() end   -- arms the warm for a later frame; nothing runs in this one
    if NS.ItemSearchKey then NS.ItemSearchKey.OnRegen() end
    if NS.ItemSearchPrices then NS.ItemSearchPrices.OnRegen() end
end

-- A stand-down cancels every one-shot this file armed (slash-commands-§7), drops the window's ask for
-- Full, tells the scheduler Search Master wants no load, then withdraws Search Master's pending asks
-- (ForeverDB 9.2.2's WithdrawLoad, LibKa0s#155): with no other waiter and no idle wish left, the armed
-- load is canceled, so nothing loads for a stood-down Search Master. A load another host still waits on
-- lands (the library's), and Search Master's after-load work waits for the stand-up. The stand-up
-- records the wish again (the idle moment, once a session) and notices a Full another addon loaded
-- meanwhile; its next ask asks afresh.
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
    cancel("warm"); cancel("full"); cancel("landed")
    if recipeIdle.stepper then recipeIdle.stepper:Cancel() end   -- the recipe build goes on at the stand-up
    warmWait = false
    load.waitCombat, load.deferred = false, false
    full.asked, full.waitCombat, full.requested = false, false, false
    IS.Schedule()
    local F = NS.ForeverDB
    if type(F.WithdrawLoad) == "function" then F.WithdrawLoad(HOST) end
end

NS.STAND_UP[#NS.STAND_UP + 1] = function()
    IS.Schedule()
    IS.NoticeFull()
    resumeAfterLoad()
    queueRecipeIndex()
end
