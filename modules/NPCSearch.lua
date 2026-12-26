local _, NS = ...
-- modules/NPCSearch.lua — NPC Search's cached creature model (ItemSearch#10; the run's spec,
-- Ka0sAddonsCommonTasks docs/2026-12-18-NPC_SEARCH/03_SPEC.md §4 and §5): the contexts the pure
-- model (modules/NPCSearchModel.lua) reads, the per-creature cache and the quest-log set.
--
-- THE READS NEVER LOAD. ForeverDB's state is NS.ItemSearch's (IS.State, modules/ItemSearch.lua): the
-- model reads the reader only once it is "loaded", and nothing here loads it.
--
-- THE INDEXES ARE STEPPED (NS-FIX-3, the owner's smoke of 2026-12-18). The creature lookups' reverse
-- indexes are built a few milliseconds a frame through the library's PrepareIndexesStep, never in one
-- go: built in one go over ForeverDB_Full they froze the client for most of a second (1.67 million
-- drop pairs). Search Master opts in to the stepped build before its first load (NPC.OptIn, from
-- IS.Schedule), so from then on no lookup ever builds an index: a lookup answers from the index last
-- built (the base's while Full's rebuild steps), or "cannot say now" before any build. NPC.PrepareSoon
-- arms the stepper, a chain of cancelable next-frame handles (the stand-down cancels the pending one,
-- slash-commands-§7, IS-26), one PrepareIndexesStep call of C.ITEM_SEARCH.INDEX_STEP.BUDGET ms a
-- frame, re-armed while the library answers "pending". It steps only once IS.State() is "loaded",
-- never in a frame where ForeverDB or ForeverDB_Full loaded (it waits a frame while a load is pending
-- or has just happened), and never in combat (it waits for PLAYER_REGEN_ENABLED, the progress kept).
-- When a run that had work finishes, the kept creatures, related groups and quest views are emptied
-- and an open window showing a creature or a quest repaints, so Full's rows replace the base's
-- without a lookup ever building. NPC.Prepare (the one-go PrepareIndexes) stays for the tests and the
-- perf scenarios; no production path calls it.
--
-- THE CACHE. NPC.Get(npcID, opts) keeps NPC.StaticFacts' answer per creature for the session and adds the
-- live reads (quest states, level, professions, the verdict) on every call, as IS.Get does for an
-- item. The cache is emptied with the item cache (IS.Invalidate: ForeverDB's state moving,
-- ForeverDB_Full loading, test mode, a recipe learned), so a Full load reads Full's rows. The
-- related groups (NPC.RelatedOf) and the quest views (NPC.Quest) are kept the same way.
--
-- THE QUEST LOG. A quest's in-log state is read first from a set of the log's quest ids
-- (NS.Compat.QuestLogIDs), read once after each QUEST_LOG_UPDATE (on the next ask, so a burst of
-- updates costs one read). The set is only a positive shortcut: the 1.12-style log lists only its
-- visible entries, so a quest under a collapsed header is missing from it, and a quest not in the
-- set is asked of Compat.QuestInLog (C_QuestLog's per-quest read, as the item block does).
--
-- THE FEW (ItemSearch#16, IS16-3, the owner's ruling of 2026-12-24). A Still need candidate the scan judged
-- and the client has not loaded (collect's second answer) is asked of the client (NS.Compat.RequestItem,
-- C_Item.RequestLoadItemDataByID), each id at most once a session: a hover asks for at most
-- C.ITEM_SEARCH.STILL_NEED_SCAN items, only ones it judged, never a drop it did not (FU-IS-FLOOD: some 750
-- loads in one frame). An asked item's arrival (GET_ITEM_INFO_RECEIVED or ITEM_DATA_LOAD_RESULT, shared
-- rows of core/SearchMaster.lua's dispatcher) moves NPC.NeedGeneration on the next frame, once for all of a
-- frame's arrivals, which lets the creature tooltip's held lines go (NS.NPCSearchTipCache keys on it), and
-- refreshes the open creature tooltip (NS.NPCSearchTip.RefreshOpen: out of combat, while it still shows
-- the creature it was written for). The refresh judges the arrivals and asks for nothing already asked,
-- so it never loops. A failed load is not asked again.

NS.NPCSearch = NS.NPCSearch or {}
local NPC = NS.NPCSearch
local C = NS.Constants

local cache, related, quests = {}, {}, {}
local log = { ids = nil, stale = true }
local prepared = false   -- an index build finished this session (NPC.Prepare, or a stepped run)
local optedIn = false    -- NPC.OptIn ran: the library's lookups never build from then on
-- The stepper (THE INDEXES ARE STEPPED): its armed handle, whether it waits for combat's end, whether
-- the run in progress had work (so its end empties the caches), and the steps taken (diagnostics).
local step = { timer = nil, waitCombat = false, fresh = true, dirty = false, steps = 0, runs = 0, down = false }
-- THE FEW: the items asked for this session, the ones not in yet, the arrivals' next-frame handle and the
-- generation they move.
local need = { asked = {}, waiting = {}, timer = nil, gen = 0, down = false }

local function liveReader()
    local db = NS.ItemSearch.Reader()
    return type(db) == "table" and type(db.PrepareIndexesStep) == "function" and db or nil
end

--- Opt in to the library's stepped build (its PrepareIndexesStep's first call), once a session, at
--- the stand-up (OnEnable's), so before Search Master's first ForeverDB load (IS.Schedule asks again,
--- for a stand-up that came in test mode): from then on no lookup builds an index. ForeverDB not
--- loaded yet, the call reads no table; another addon having loaded it, the call is one step of no
--- budget (a few dozen entries). Nothing in test mode.
function NPC.OptIn()
    if optedIn then return end
    local db = NS.ForeverDB
    if type(db) ~= "table" or type(db.PrepareIndexesStep) ~= "function" then return end
    if NS.IsTestMode and NS.IsTestMode() then return end
    optedIn = true
    db.PrepareIndexesStep(0)
end

local function cancelStep()
    if step.timer then step.timer:Cancel(); step.timer = nil end
end

local tick

local function arm()
    local timer = C_Timer
    if type(timer) ~= "table" or type(timer.NewTimer) ~= "function" then return end
    cancelStep()
    step.timer = timer.NewTimer(0, tick)
end

-- A finished build's window: the first one runs the last search again, else a shown creature or quest
-- repaints.
local function afterBuild(first)
    local W = NS.ItemSearchWindow
    if not (W and W.IsShown and W.IsShown()) then return end
    if first and W.SearchAgain() then return end
    local s = W.Subject()
    if s and (s.kind == "npc" or s.kind == "quest") then W.Refresh() end
end

-- A run ended with every index built for the tables read now: when it had work, the kept creatures
-- are read again and an open window repaints if it shows a creature or a quest (onFull's path,
-- W.Refresh). After the session's first build the window's last search runs again (W.SearchAgain): its
-- creature and quest groups were read before there was an index to answer them.
local function finish()
    local first = not prepared
    prepared = true
    step.builtFull = NS.ItemSearch.FullIn()
    local dirty = step.dirty
    step.fresh, step.dirty = true, false
    if not dirty then return end
    step.runs = step.runs + 1
    cache, related, quests = {}, {}, {}
    -- the session's first build: the first creature lookup's setup, warmed at an idle moment (PL-IS-14)
    if first then
        local S = LibStub and LibStub("LibKa0s-Stepper-1.0", true)
        if S and S.WhenIdle then S.WhenIdle("ItemSearch-npc-prewarm", NPC.Prewarm) end
    end
    NS.Debug("SEARCH", "creature indexes built (%d steps this session)", step.steps)
    NS.Debug("TIMING", "index build: %d steps, %.0f ms of steps in all, largest step %.1f ms", step.steps,
        step.ms or 0, step.largest or 0)
    afterBuild(first)
end

-- Whether a load is pending or has just run (never step in a load's frame): re-armed for the next frame.
local function loadFrame(IS)
    return IS.LoadPending() or IS.FullPending() or IS.JustLoaded()
end

-- ForeverDB not loaded yet: the stepper waits a frame for the base's next-frame load, or for combat's
-- end when the load waits for it; else it stops (the next ask arms it again).
local function beforeLoad(IS)
    local deferred, waitCombat = IS.LoadPending()
    if deferred then return arm() end
    if waitCombat then step.waitCombat = true end
end

-- The factor past which a step is logged as over its budget: LibKa0s-Stepper-1.0's OVER_FACTOR (2).
local function overFactor()
    local S = LibStub and LibStub("LibKa0s-Stepper-1.0", true)
    return S and type(S.OVER_FACTOR) == "number" and S.OVER_FACTOR or 2
end

-- A step's time, from `t0` (nil when the clock is not read): added to the run's sum and largest, logged
-- when clearly over its budget, and noted. Once a build has finished, a later run's first step is always
-- in the console, however cheap (NS-FIX-9 review: the stray 0.0 ms "index step 335" reached only a
-- later long frame's note, so NS-PERF-13's check could never fail). One line a run: a ForeverDB_Full
-- rebuild's, or a stray.
local function noteStep(t0, runStart)
    local ms = t0 and (NS.Timing.Clock() or t0) - t0 or 0
    if t0 then
        step.ms, step.largest = (step.ms or 0) + ms, math.max(step.largest or 0, ms)
        -- logged only when clearly over: past LibKa0s-Stepper-1.0's OVER_FACTOR x the budget, the
        -- library stepper's own convention (FU-IS-STEPLOG: a step a hair over 5 ms is the budget met)
        if ms > C.ITEM_SEARCH.INDEX_STEP.BUDGET * overFactor() then
            NS.Debug("TIMING", "index step %d: %.1f ms (over the %d ms budget)", step.steps, ms,
                C.ITEM_SEARCH.INDEX_STEP.BUDGET)
        end
        NS.Timing.Note(("index step %d (%.1f ms)"):format(step.steps, ms))
    end
    if prepared and runStart then
        NS.Debug("TIMING", "index step %d after the build: %.1f ms (%s)", step.steps, ms,
            step.dirty and "a rebuild" or "nothing to build")
    end
end

-- A step that did not finish the build: a search tab that says "Indexing..." searches again once its
-- index is built (LibKa0s#156, R6); then the next frame (`pending`), combat's end (`combat`), or a stop.
local function afterStep(reason)
    local WS = NS.ItemSearchWindowSearch
    if WS and WS.IndexStep then WS.IndexStep() end
    if reason == "pending" then step.dirty = true; return arm() end
    if reason == "combat" then step.waitCombat = true; return end
    step.fresh = true
    NS.Debug("SEARCH", "creature indexes: stepping stopped (%s)", tostring(reason))
end

-- One frame's step (THE INDEXES ARE STEPPED).
tick = function()
    step.timer = nil
    if step.down then return end
    local IS = NS.ItemSearch
    local db = liveReader()
    if not db then return end
    if IS.State() ~= "loaded" then return beforeLoad(IS) end
    if loadFrame(IS) then return arm() end
    if NS.Compat.InCombatLockdown() then step.waitCombat = true; return end
    local runStart = step.fresh
    if step.fresh then
        local _, overall = db.IndexStatus()
        step.fresh, step.dirty = false, type(overall) == "table" and overall.pending == true
    end
    local t0 = NS.Timing.Clock()
    step.at = GetTime()
    local done, reason = db.PrepareIndexesStep(C.ITEM_SEARCH.INDEX_STEP.BUDGET)
    step.steps = step.steps + 1
    noteStep(t0, runStart)
    if done then return finish() end
    afterStep(reason)
end

-- Whether a build finished this session over the tables read now: the only change to those tables
-- in a session is ForeverDB_Full coming in (IS.FullIn), so a build that ended with Full in the same
-- state leaves nothing to step. A plain comparison: no library read and no table, as every window
-- show asks.
local function upToDate()
    return prepared and step.builtFull ~= nil and step.builtFull == NS.ItemSearch.FullIn()
end

--- Whether the stepper has a step armed, waits for combat's end (a run under way) or stepped in this
--- frame: a plain boolean (Search Master's name warm keeps out of a step's frame; modules/ItemSearch.lua's
--- IS.WarmNames).
--- @return boolean
function NPC.Stepping()
    return step.timer ~= nil or step.waitCombat == true or step.at == GetTime()
end

--- The first creature lookup's setup, run once at an idle moment after the session's first index build
--- (ItemSearch#14, LibKa0s-Stepper-1.0's WhenIdle): the player's context the lookups read (level, race,
--- class, faction, the skill ranks) and, when the target or the mouseover is a creature, its static
--- facts, so the first hover over it finds them kept. Nothing while stood down, in test mode or in combat.
--- @return boolean warmed
function NPC.Prewarm()
    if (NS.IsStoodDown and NS.IsStoodDown()) or (NS.IsTestMode and NS.IsTestMode()) then return false end
    local Compat = NS.Compat
    if Compat.InCombatLockdown() or NS.ItemSearch.State() ~= "loaded" then return false end
    local t = NS.Timing.Start("creature prewarm")
    NPC.Me({ badge = false })
    local id
    for _, unit in ipairs({ "target", "mouseover" }) do
        id = id or Compat.CreatureIDFromGUID(Compat.UnitGUID and Compat.UnitGUID(unit) or nil)
    end
    if id then NPC.Static(id) end
    NS.Timing.Done(t, id and ("creature %d"):format(id) or "(no creature in view)")
    return true
end

--- Arm the stepper (THE INDEXES ARE STEPPED): its first step runs the next frame at the earliest, never
--- inside the caller, so a tooltip post call never builds an index. Once per ask: a stepper already
--- armed, or waiting for combat's end, is left as it is. Nothing where the client has no
--- C_Timer.NewTimer, or the reader has nothing to step (test mode's canned one), and nothing once a
--- build finished and the indexes are built for the tables read now (NS-FIX-9: every window show and
--- every IS.Invalidate asked, and the stepper took one empty step to learn it; the owner's log named
--- that step as the last Search Master work before a long frame). ForeverDB_Full's load changes the
--- tables, so its ask still arms. Nothing while Search Master is switched off (its switch turned on asks
-- again, modules/ItemSearch.lua's IS.Refresh).
function NPC.PrepareSoon()
    if step.timer or step.waitCombat or step.down then return end
    if not NS.ItemSearch.Wanted() then return end
    if not liveReader() or upToDate() then return end
    arm()
end

-- The stand-down: the stepper's pending handle is canceled and no ask arms it until the stand-up (a
-- later stand-down step's cache clear included), so nothing builds while stood down; a run in
-- progress keeps its progress in the library and goes on at the next ask.
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
    cancelStep()
    step.waitCombat, step.fresh, step.down = false, true, true
    -- THE FEW: a pending refresh is canceled; what was asked stays asked (once a session)
    if need.timer then need.timer:Cancel(); need.timer = nil end
    need.down = true
end

-- The stand-up (OnEnable's included): the stepper may be asked again, and Search Master opts in to the
-- stepped build now, before any load of its own (NPC.OptIn).
NS.STAND_UP[#NS.STAND_UP + 1] = function()
    step.down, need.down = false, false
    NPC.OptIn()
end

--- Empty every kept creature, related group and quest view (IS.Invalidate calls it). Once a build
--- ended this session, the stepper is armed when the tables the indexes read changed (a ForeverDB_Full
--- load: until the run ends every lookup answers from the indexes built before, the base's); the tables
--- unchanged (a recipe learned, a price recorded), nothing is armed (NPC.PrepareSoon). Before any build
--- nothing is armed: the indexes are built on first use (a creature hover, the window), never for an
--- item hover.
function NPC.Invalidate()
    cache, related, quests = {}, {}, {}
    if prepared then NPC.PrepareSoon() end
end

-- ── the quest log ───────────────────────────────────────────────────────────────────────────

--- The quest log's ids now, `{ [questID] = true }`, read again only after a QUEST_LOG_UPDATE; nil
--- when the client answers no set. The same table until the next read: a caller only reads it.
--- @return table|nil
function NPC.QuestLog()
    if log.stale then
        log.ids = NS.Compat.QuestLogIDs()
        log.stale = false
    end
    return log.ids
end

--- A quest's state for the player: "done", "ready", "log" or "todo" (the item model's words); a
--- canned quest's while test mode is on.
--- @param questID number
--- @return string
function NPC.QuestState(questID)
    local canned = NS.TestMode and NS.TestMode.QuestState(questID)
    if canned then return canned end
    local Compat = NS.Compat
    if Compat.QuestDone(questID) then return "done" end
    local ids = NPC.QuestLog()
    -- the set answers only yes: a quest under a collapsed 1.12-style header is not in it
    local inLog = (ids ~= nil and ids[questID] == true) or Compat.QuestInLog(questID) == true
    if not inLog then return "todo" end
    return Compat.QuestReady(questID) == true and "ready" or "log"
end

-- The objectives read per quest under the verdict's generation (IR-IS-T2): every quest log event
-- moves it (IVD.Generation), so a hover held over a creature reads each in-log quest's objectives
-- once, and the next kill or loot reads them again. `false` keeps a quest no rung answered.
local objectivesKept, objectivesGen = {}, nil

--- A quest's objectives in the log (NS.Compat.QuestObjectives' list) or nil, read once per quest
--- per quest-log generation; a canned quest's while test mode is on (NS.TestMode.Objectives: its quests
--- are never in the log, docs/test-sim/2026-12-26 TS-1).
--- @param questID number
--- @return table|nil
function NPC.Objectives(questID)
    local TM = NS.TestMode
    if TM and TM.QuestState(questID) then return TM.Objectives(questID) end
    local gen = NS.ItemSearchVerdict.Generation()
    if gen ~= objectivesGen then objectivesKept, objectivesGen = {}, gen end
    local kept = objectivesKept[questID]
    if kept == nil then
        local list, rung = NS.Compat.QuestObjectives(questID)
        kept = list or false
        objectivesKept[questID] = kept
        NS.Debug("SEARCH", "quest %s objectives: %d (%s)", tostring(questID), list and #list or 0, tostring(rung))
    end
    return kept or nil
end

-- ── the contexts ────────────────────────────────────────────────────────────────────────────

-- The facts a drop's Auction or Vendor answer is judged on (FU-IS-WORTH, owner call C4): what
-- IVD.ClientFacts reads for the badge, so a drop's Value and its Verdict badge never disagree. A
-- canned item's in test mode (NS.TestMode.ClientFacts: Auctionator counts as loaded there), else the
-- model's sell price, the client's bind type and stack size (`info`, the sell price's read; an item
-- the client has not cached has neither, and counts as one an auction takes) and Auctionator's price
-- on its link or the id. One scratch table, refilled each call: IAU.Via reads it and keeps nothing.
local viaFacts = {}
local function auctionFacts(itemID, sell, info)
    local f = viaFacts
    local canned = NS.TestMode.ClientFacts(itemID)
    if canned then
        f.sellPrice, f.bindType, f.stackCount = canned.sellPrice, canned.bindType, canned.stackCount
        f.auctionPrice = canned.auctionPrice
        return f
    end
    if type(info) ~= "table" then info = nil end
    f.sellPrice = sell
    f.bindType, f.stackCount = info and info.bindType or nil, info and info.stackCount or nil
    f.auctionPrice = NS.Compat.AuctionPrice(info and info.link or nil, itemID)
    return f
end

-- The static context, filled into `into` when given (NPC.Static's one table: the model reads it
-- during the call and keeps none of it), else a new one. The auction rule is a copy of IAU.Rule's
-- (that one table is refilled on every read); the drops are judged by it only while Compare with
-- Auctionator prices is on and Auctionator is loaded (or test mode is on), as the verdict is.
local function staticContext(into)
    local IS = NS.ItemSearch
    local ctx = into or {}
    -- the client's item info only for an item it has loaded: never a load per drop (FU-IS-FLOOD)
    ctx.fdb, ctx.db, ctx.clientItem, ctx.recipes = IS.State(), IS.Reader(), NS.Compat.LoadedItemInfo, NS.Recipes
    local live = NS.ItemSearchAuction.Rule()
    local rule = ctx.auctionRule or {}
    rule.on, rule.duration, rule.cut, rule.margin = live.on, live.duration, live.cut, live.margin
    ctx.auctionRule = rule
    local priced = live.on and ((NS.IsTestMode and NS.IsTestMode()) or NS.Compat.AuctionatorLoaded())
    ctx.auctionFacts = priced and auctionFacts or nil
    return ctx
end

-- The collection answers kept per item under the verdict's generation (NS-FIX-8: a hover's Still need
-- judged every drop past the top rows again on each rebuild of its lines).
local collected, collectedGen = {}, nil

-- Whether the verdict's collection part calls the item new for the player (a recipe of a
-- profession they have and do not know, a pet, mount or toy they lack): the verdict engine's judge
-- of the client's link, read without its side effects (IVD.PeekJudge: no load, no engine cache entry),
-- kept per item until the verdict's generation moves (IVD.Generation). False, and not kept, while the
-- client has not cached the item, with a second answer true where the client says so (THE FEW); false
-- while the engine is absent. A canned collectible's answer while test mode is on (NS.TestMode.Collect,
-- docs/test-sim/2026-12-26 TS-4), never the engine's.
local function collect(itemID)
    local canned = NS.TestMode and NS.TestMode.Collect(itemID)
    if canned ~= nil then return canned end
    local IVD = NS.ItemSearchVerdict
    local gen = IVD.Generation()
    if gen ~= collectedGen then collected, collectedGen = {}, gen end
    local kept = collected[itemID]
    if kept ~= nil then return kept end
    -- never a load (FU-IS-FLOOD): where the client says, an item it has not loaded is not read (false and
    -- true: pending, THE FEW); where it cannot say, the read stays (Still need's scan is bounded,
    -- C.ITEM_SEARCH.STILL_NEED_SCAN)
    local Compat = NS.Compat
    local loaded = Compat.ItemLoaded(itemID)
    if loaded == false then return false, true end
    local info
    if loaded == nil then info = Compat.ItemInfoByID(itemID) else info = Compat.LoadedItemInfo(itemID) end
    if not (NS.VerdictEngine and type(info) == "table" and info.link) then return false end
    local t0 = NS.Timing.Clock()
    local me = IVD.PeekJudge(info.link)
    NS.Timing.Count("collect(Judge)", t0)
    if type(me) ~= "table" then return false end
    local new = me.collect == true and me.verdict == "newCollect"
    collected[itemID] = new
    return new
end

-- Ask the client for a Still need candidate it has not loaded (THE FEW), once a session. Answers whether
-- it asked now.
local function want(itemID)
    if need.asked[itemID] then return false end
    need.asked[itemID] = true
    need.waiting[itemID] = true
    NS.Compat.RequestItem(itemID)
    return true
end

--- The generation of Still need's arrivals (THE FEW): it moves a frame after an asked item comes in, so
--- the creature tooltip's held lines are built again.
--- @return number
function NPC.NeedGeneration()
    return need.gen
end

-- How many creatures drop each item (ForeverDB.ItemSourceCounts' `creatures`), the common turn-in rule's
-- count (ItemSearch#15, IS15-1), kept per item for the session: a count is a static fact of the tables
-- read now, so the memo is emptied only when those change, ForeverDB_Full coming in (IS.FullIn) or the
-- reader changing (test mode). `false` keeps an item no count answered for. Never a load: the reader
-- is read only while ForeverDB is loaded, and ItemSourceCounts builds no row and no index.
local counts = { by = {}, db = nil, full = nil }

local function dropCount(itemID)
    local IS = NS.ItemSearch
    local db, full = IS.Reader(), IS.FullIn()
    if db ~= counts.db or full ~= counts.full then counts.by, counts.db, counts.full = {}, db, full end
    local kept = counts.by[itemID]
    if kept ~= nil then return kept or nil end
    local fn = type(db) == "table" and db.ItemSourceCounts or nil
    local c = type(fn) == "function" and IS.State() == "loaded" and fn(itemID) or nil
    local n = type(c) == "table" and type(c.creatures) == "number" and c.creatures or nil
    counts.by[itemID] = n or false
    return n
end

-- The item's verdict badge, as the item tooltip's, kept per item (NS.NPCSearchBadges' memo). With
-- `budgetMs` (the window's show, NS-FIX-9), once that many ms of the real clock are spent from the
-- first call, a badge not kept is put off (nil, true): the window's badge pass works it out later.
local function badgeFor(me, budgetMs)
    local IVD = NS.ItemSearchVerdict
    if not (IVD and IVD.ForBadge) then return nil end
    local NB = NS.NPCSearchBadges
    if not budgetMs or type(debugprofilestop) ~= "function" then
        return function(itemID) return NB.Badge(itemID, me) end
    end
    local deadline
    return function(itemID)
        local now = debugprofilestop()
        deadline = deadline or now + budgetMs
        if now >= deadline then
            local answer, kept = NB.Peek(itemID)
            if kept then return answer end
            return nil, true
        end
        return NB.Badge(itemID, me)
    end
end

-- The kept badge only (NS.NPCSearchBadges.Peek): the window's rows past its first ones.
local function badgeKept(itemID) return NS.NPCSearchBadges.Peek(itemID) end

--- The live context for the player now (NPC.Live's `me`): level, race, class, faction, ranks, the
--- known-spell and quest-state reads, the collection and badge reads, the items' drop counts (the
--- common turn-in rule's, ItemSearch#15), and `opts`' order, rows, otherFaction, groupRepeat, hideGray,
--- hideCommon, questHide, questShow and keepCommon (IS15-1, IS15-2), stillNeedWorld (ItemSearch#16, IS16-2)
--- and worldDrops (false leaves the world drops out, ItemSearch#13). `opts.badge` false leaves the badges out; `opts.badgeNow`
--- (the window's, NS-FIX-8) works out that many badges now, within `opts.badgeBudget` ms (NS-FIX-9),
--- and only reads the kept ones past them (`badgeKept`). `opts.stillNeed` false leaves Still need out (the window draws none); the tooltip's
--- scans at most C.ITEM_SEARCH.STILL_NEED_SCAN candidates (`stillNeedScan`) and asks the client for the
--- uncached ones it judged (`want`, THE FEW).
--- @param opts table|nil
--- @return table
function NPC.Me(opts)
    opts = opts or {}
    local Compat = NS.Compat
    local race, class = Compat.PlayerRaceClassIDs()
    local me = {
        level = Compat.UnitLevel("player"), race = race, class = class, faction = Compat.PlayerFactionLetter(),
        ranks = Compat.SkillLineRanks(), knows = Compat.SpellKnown, questState = NPC.QuestState, collect = collect,
        objectives = NPC.Objectives, dropCount = dropCount, want = want,
        hideCommon = opts.hideCommon, keepCommon = opts.keepCommon, questHide = opts.questHide,
        questShow = opts.questShow,
        order = opts.order, rows = opts.rows, otherFaction = opts.otherFaction, groupRepeat = opts.groupRepeat,
        hideGray = opts.hideGray, worldDrops = opts.worldDrops, stillNeed = opts.stillNeed,
        stillNeedWorld = opts.stillNeedWorld,
        stillNeedScan = C.ITEM_SEARCH.STILL_NEED_SCAN,
    }
    if opts.badge ~= false then
        -- the window's badges ask the client for an item it has not loaded (NS-FIX-10); a hover's never
        me.badge = badgeFor({ window = opts.badgeNow ~= nil }, opts.badgeNow and opts.badgeBudget or nil)
        if opts.badgeNow then me.badgeNow, me.badgeKept = opts.badgeNow, badgeKept end
    end
    return me
end

-- ── the indexes ─────────────────────────────────────────────────────────────────────────────

--- Build the creature lookups' indexes now, in one go (the library's PrepareIndexes), once ForeverDB
--- is loaded and out of combat. For the tests and the perf scenarios only: no production path calls
--- it (THE INDEXES ARE STEPPED). Answers whether they are built.
--- @return boolean
function NPC.Prepare()
    local IS = NS.ItemSearch
    if IS.State() ~= "loaded" or NS.Compat.InCombatLockdown() then return false end
    local db = IS.Reader()
    if type(db.PrepareIndexes) ~= "function" then return false end
    local ok, reason = db.PrepareIndexes()
    NS.Debug("SEARCH", "creature indexes: %s (%s)", tostring(ok == true), tostring(reason))
    if ok == true then prepared, step.builtFull = true, IS.FullIn() end
    return ok == true
end

--- Whether an index build finished this session (the lookups have indexes to answer from, the
--- current tables' or, while a rebuild steps, the ones before).
--- @return boolean
function NPC.Prepared()
    return prepared
end

--- The stepper now, for the diagnostics and the tests: `{ armed, waitingForCombat, steps, runs }`
--- (`steps` every step this session, `runs` the runs that had work), a new table.
--- @return table
function NPC.StepState()
    return { armed = step.timer ~= nil, waitingForCombat = step.waitCombat, steps = step.steps, runs = step.runs }
end

--- How many creatures, related groups and quest views are kept now (the diagnostics' read).
--- @return number creatures, number related, number quests
function NPC.Counts()
    local function count(t)
        local n = 0
        for _ in pairs(t) do n = n + 1 end
        return n
    end
    return count(cache), count(related), count(quests)
end

-- ── the model, cached ───────────────────────────────────────────────────────────────────────

-- The auction scan stamp the kept static facts were priced under (NS.ItemSearchAuction.Stamp, R5,
-- IR-IS-T4), and NPC.Static's one context table.
local cacheStamp, staticCtx = 0, {}

--- The static facts about creature `npcID` (NPC.StaticFacts'), kept for the session once ForeverDB is
--- loaded and the reader could answer in full; nil for no creature id. The kept facts are keyed on
--- the auction scan stamp too: their drops are priced at Auctionator's under the Prices tab's rule,
--- so once the house shuts or that rule changes (the stamp moves, FU-IS-WORTH) they are emptied and each is worked out again on its next ask, a new table (the
--- lines caches, keyed on it, miss).
--- @param npcID number
--- @return table|nil
function NPC.Static(npcID)
    local stamp = NS.ItemSearchAuction.Stamp()
    if stamp ~= cacheStamp then cache, cacheStamp = {}, stamp end
    local static = cache[npcID]
    if static then return static end
    static = NPC.StaticFacts(npcID, staticContext(staticCtx))
    if static and static.fdb == "loaded" and not static.partial then cache[npcID] = static end
    return static
end

--- Everything Search Master knows about creature `npcID` for the player now (NPC.Live over the kept
--- static facts), or nil for no creature id. `opts` is NPC.Me's.
--- @param npcID number
--- @param opts table|nil
--- @return table|nil
function NPC.Get(npcID, opts)
    if type(npcID) ~= "number" then return nil end
    local static = NPC.Static(npcID)
    if not static then return nil end
    return NPC.Live(static, NPC.Me(opts))
end

--- The static facts kept for `npcID`, or nil while none are kept. The same table until the cache
--- empties, so a caller that keeps what it drew from them keys on it.
--- @param npcID number
--- @return table|nil
function NPC.Kept(npcID)
    return cache[npcID]
end

--- The creature's related groups (NPC.Related), kept per creature; the window's ask, never a hover.
--- @param npcID number
--- @return table|nil
function NPC.RelatedOf(npcID)
    if type(npcID) ~= "number" then return nil end
    local kept = related[npcID]
    if kept then return kept end
    local static = NPC.Static(npcID)
    if not (static and static.fdb == "loaded") then return nil end
    kept = NPC.Related(static, NS.ItemSearch.Reader())
    if not static.partial then related[npcID] = kept end
    return kept
end

--- The related groups kept for `npcID` (NPC.RelatedOf's), or nil while none are kept: a read that never
--- builds (the window's show paints "Related ..." and reads them a frame later, PL-R-ItemSearch).
--- @param npcID number
--- @return table|nil
function NPC.RelatedKept(npcID)
    return related[npcID]
end

--- The quest view's facts for `questID`: NPC.QuestStatic's answer (kept per quest) with `status` and
--- `inLog` read now, a new table; nil when ForeverDB knows no such quest or is not loaded.
--- @param questID number
--- @return table|nil
function NPC.Quest(questID)
    if type(questID) ~= "number" then return nil end
    local q = quests[questID]
    if not q then
        q = NPC.QuestStatic(questID, staticContext())
        if not q then return nil end
        quests[questID] = q
    end
    local out = {}
    for k, v in pairs(q) do out[k] = v end
    local me = { level = NS.Compat.UnitLevel("player"), questState = NPC.QuestState }
    out.status = NPC.QuestStatus(q, me)
    out.inLog = out.status == "log" or out.status == "ready"
    return out
end

-- ── events ──────────────────────────────────────────────────────────────────────────────────

-- QUEST_LOG_UPDATE is shared (core/SearchMaster.lua's dispatcher): the set is read again on its next ask.
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "QUEST_LOG_UPDATE", "OnNPCSearchQuestLog" }

function NS.addon.OnNPCSearchQuestLog()
    log.stale = true
end

-- PLAYER_REGEN_ENABLED is shared too: a stepper that waited for combat's end goes on the next frame.
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "PLAYER_REGEN_ENABLED", "OnNPCSearchRegen" }

function NS.addon.OnNPCSearchRegen()
    if not step.waitCombat then return end
    step.waitCombat = false
    arm()
end

-- THE FEW: a frame's arrivals let the held creature lines go and refresh the open creature tooltip.
local function needLanded()
    need.timer = nil
    need.gen = need.gen + 1
    if need.down then return end
    local NT = NS.NPCSearchTip
    if NT and NT.RefreshOpen then NT.RefreshOpen() end
end

-- GET_ITEM_INFO_RECEIVED and ITEM_DATA_LOAD_RESULT are shared (core/SearchMaster.lua's dispatcher): an item
-- Still need asked for came in (THE FEW). One lookup for every other item the client loads.
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "GET_ITEM_INFO_RECEIVED", "OnNPCSearchNeedItem" }
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "ITEM_DATA_LOAD_RESULT", "OnNPCSearchNeedItem" }

function NS.addon.OnNPCSearchNeedItem(_, _, itemID, success)
    if not need.waiting[itemID] then return end
    need.waiting[itemID] = nil
    if success == false or need.timer then return end
    local timer = C_Timer
    if type(timer) ~= "table" or type(timer.NewTimer) ~= "function" then return end
    need.timer = timer.NewTimer(0, needLanded)
end
