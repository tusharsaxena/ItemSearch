local _, NS = ...
-- modules/NPCSearch.lua — NPC Search's cached creature model (ItemSearch#10; the run's spec,
-- Ka0sAddonsCommonTasks docs/2026-12-18-NPC_SEARCH/03_SPEC.md §4 and §5): the contexts the pure
-- model (modules/NPCSearchModel.lua) reads, the per-creature cache and the quest-log set.
--
-- THE READS NEVER LOAD. ForeverDB's state is NS.ItemSearch's (IS.State, modules/ItemSearch.lua): the
-- model reads the reader only once it is "loaded", and nothing here loads it. The creature lookups'
-- reverse indexes are built by NPC.Prepare (the library's PrepareIndexes), out of combat, at a moment
-- the caller chooses and never inside a tooltip post call (NPC.PrepareSoon asks for it the next
-- frame); a lookup that would build one in combat answers "cannot say now" and the static facts it
-- gave are not kept (`partial`), so the next call reads again. An NPC.Invalidate forgets the
-- prepare (a ForeverDB_Full load changes the tables the indexes read, so the library rebuilds them)
-- and, when the session had prepared, asks for it again the next frame, so no hover pays for it.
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

NS.NPCSearch = NS.NPCSearch or {}
local NPC = NS.NPCSearch

local cache, related, quests = {}, {}, {}
local log = { ids = nil, stale = true }
local prepared, prepareAsked = false, false

--- Ask for NPC.Prepare the next frame (never inside the caller, so a tooltip post call never builds
--- an index): once per ask, on a cancelable handle the stand-down cancels (slash-commands-§7, IS-26);
--- nothing where the client has no C_Timer.NewTimer.
function NPC.PrepareSoon()
    if prepareAsked then return end
    local timer = C_Timer
    if type(timer) ~= "table" or type(timer.NewTimer) ~= "function" then return end
    prepareAsked = timer.NewTimer(0, function()
        prepareAsked = false
        NPC.Prepare()
    end)
end

-- The stand-down: a next-frame prepare still pending is canceled, so nothing builds while stood down.
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
    if prepareAsked then prepareAsked:Cancel(); prepareAsked = false end
end

--- Empty every kept creature, related group and quest view (IS.Invalidate calls it), and forget that
--- the creature indexes were prepared: a ForeverDB_Full load changes the tables they read, and a
--- lookup over the new tables would rebuild them wherever it runs. A session that had prepared
--- prepares again the next frame (a build after a Full load, nothing when the tables are the same).
function NPC.Invalidate()
    cache, related, quests = {}, {}, {}
    local was = prepared
    prepared = false
    if was then NPC.PrepareSoon() end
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

-- ── the contexts ────────────────────────────────────────────────────────────────────────────

local function staticContext()
    local IS = NS.ItemSearch
    return { fdb = IS.State(), db = IS.Reader(), clientItem = NS.Compat.ItemInfoByID, recipes = NS.Recipes }
end

-- Whether the verdict's collection part calls the item new for the player (a recipe of a
-- profession they have and do not know, a pet, mount or toy they lack): the verdict engine's judge
-- of the client's link. False while the client has not cached the item or the engine is absent.
local function collect(itemID)
    local v = NS.VerdictEngine
    local info = NS.Compat.ItemInfoByID(itemID)
    if not (v and type(info) == "table" and info.link) then return false end
    local ok, me = pcall(v.Judge, v, info.link)
    return ok and type(me) == "table" and me.collect == true and me.verdict == "newCollect"
end

-- The item's verdict badge, as the item tooltip's (IVD.For over IS.Get and IS.Me).
local function badgeFor(me)
    local IS, IVD = NS.ItemSearch, NS.ItemSearchVerdict
    if not (IVD and IVD.For) then return nil end
    return function(itemID)
        local facts = IS.Get(itemID)
        if not facts then return nil end
        me.item = me.item or IS.Me(facts.ranks)
        return IVD.For(itemID, facts, me.item)
    end
end

--- The live context for the player now (NPC.Live's `me`): level, race, class, faction, ranks, the
--- known-spell and quest-state reads, the collection and badge reads, and `opts`' order, rows,
--- otherFaction, groupRepeat and hideGray. `opts.badge` false leaves the badges out.
--- @param opts table|nil
--- @return table
function NPC.Me(opts)
    opts = opts or {}
    local Compat = NS.Compat
    local race, class = Compat.PlayerRaceClassIDs()
    local me = {
        level = Compat.UnitLevel("player"), race = race, class = class, faction = Compat.PlayerFactionLetter(),
        ranks = Compat.SkillLineRanks(), knows = Compat.SpellKnown, questState = NPC.QuestState, collect = collect,
        order = opts.order, rows = opts.rows, otherFaction = opts.otherFaction, groupRepeat = opts.groupRepeat,
        hideGray = opts.hideGray,
    }
    if opts.badge ~= false then me.badge = badgeFor({}) end
    return me
end

-- ── the indexes ─────────────────────────────────────────────────────────────────────────────

--- Build the creature lookups' indexes now (the library's PrepareIndexes), once ForeverDB is loaded
--- and out of combat; once a session until NPC.Invalidate. Answers whether they are built.
--- @return boolean
function NPC.Prepare()
    if prepared then return true end
    local IS = NS.ItemSearch
    if IS.State() ~= "loaded" or NS.Compat.InCombatLockdown() then return false end
    local db = IS.Reader()
    if type(db.PrepareIndexes) ~= "function" then return false end
    local ok, reason = db.PrepareIndexes()
    NS.Debug("SEARCH", "creature indexes: %s (%s)", tostring(ok == true), tostring(reason))
    prepared = ok == true
    return prepared
end

--- Whether NPC.Prepare built the indexes this session (since the last NPC.Invalidate).
--- @return boolean
function NPC.Prepared()
    return prepared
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

--- The static facts about creature `npcID` (NPC.StaticFacts'), kept for the session once ForeverDB is
--- loaded and the reader could answer in full; nil for no creature id.
--- @param npcID number
--- @return table|nil
function NPC.Static(npcID)
    local static = cache[npcID]
    if static then return static end
    static = NPC.StaticFacts(npcID, staticContext())
    if static and static.fdb == "loaded" and not static.partial then cache[npcID] = static end
    return static
end

--- Everything Item Search knows about creature `npcID` for the player now (NPC.Live over the kept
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

-- QUEST_LOG_UPDATE is shared (core/ItemSearch.lua's dispatcher): the set is read again on its next ask.
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "QUEST_LOG_UPDATE", "OnNPCSearchQuestLog" }

function NS.addon.OnNPCSearchQuestLog()
    log.stale = true
end
