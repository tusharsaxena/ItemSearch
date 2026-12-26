local _, NS = ...
-- modules/NPCSearchBadges.lua — a creature's drop badges: the memo, and the window's badge pass for the
-- rows in view (NS-FIX-8, then NS-FIX-9: the owner's second [TIMING] log of 2026-12-19 measured some
-- 19 ms a badge in game, so NS-FIX-8's run-to-completion stepper, at least one badge a frame until
-- every drop had one, cost the player 300 fps down to 40 for seconds after each Ctrl-Alt-S).
--
-- THE BADGE is the item tooltip's verdict (NS.ItemSearchVerdict's IVD.ForBadge) over the facts a
-- verdict reads (NS.ItemSearch.BadgeFacts: IS.Get's when its cache keeps the item, else the lighter
-- IS.BadgeStatic, with no drop, reward or skinning rows). The verdict engine's judge is read without
-- its side effects (IVD.PeekJudge): no item load, no entry in the engine's item-facts cache, no score
-- retry. Its cost is kept in parts (NB.Parts): the facts, the engine's client read (ReadFacts, Pawn's
-- score included), the engine's judge (JudgeFacts) and the rest (the client's item info and the
-- verdict itself), for the [TIMING] lines.
--
-- THE MEMO keeps each item's badge answer, with the verdict memo's own stale rule: until its retry
-- time while the client had not cached the item or Pawn had not scored it, and for gear while your
-- gear's signature stands. Its generations (NS-FIX-12, the owner's ruling of 2026-12-19: badges
-- survive the quest log updates that cannot change them): the memo empties when the verdict's steady
-- generation moves (IVD.SteadyGeneration: a skill change, a level, a recipe, mount, pet or toy
-- learned, the auction house shut, a spell learned, and every NS.ItemSearch.Invalidate), and an entry
-- whose answer can read the quest state (QUEST-LINKED, below) is stale once the full generation
-- moves too (IVD.Generation: also the quest log updates and turn-ins). QUEST-LINKED is decided from
-- what the verdict reads (modules/ItemSearchVerdict.lua): the quest state is read only through the
-- item's quest rows (`facts.quests`, QuestsForItem and QuestsSourcingItem: questPart, trivial and the
-- confidence's questsAnswered) and the quest it starts (`facts.startsQuest`: questPart, trivial); the
-- quest item's floor reads the quest part's sum, 0 without either, and the client's facts, the gear
-- and collection judges read no quest. So an entry is quest-linked when its facts carry a quest row or
-- a quest it starts, or when there are no facts to tell (conservative). A reopen or a repaint of the
-- same creature reads the memo and works nothing out. At most C.ITEM_SEARCH.BADGE_STEP.MEMO_CAP answers;
-- past that it empties. The creature tooltip's few badges read and fill the same memo.
--
-- THE PASS (NS-FIX-9). The window's show works out at most BADGE_STEP.FIRST badges in its own frame,
-- within SHOW_BUDGET ms (modules/NPCSearch.lua's NPC.Me); every other drop's badge is pending. Each
-- paint of the Drops tab's rows in view (modules/ItemSearchGrid.lua, a scroll's included) hands the
-- pending drops on screen (the grid's buffer rows left out, NS-FIX-9 review), in the view's order,
-- here (NB.Want, from modules/NPCSearchPane.lua). Nothing
-- works out a badge off screen, except while the tab is sorted by Badge (it needs every badge to
-- sort): then the rest are filled after the rows in view. One chain of cancelable next-frame handles
-- (slash-commands-§7) works them out under a HARD AVERAGE CAP measured with the real clock: a badge
-- runs only while the credit is above zero, its real cost taken off it, at most MOST badges a frame.
-- So a badge that costs more than the credit leaves it in debt and the next frames idle until it is
-- paid. The rows in view (VIEW) earn RATE ms of credit a frame (never more than RATE banked): at the
-- owner's 19 ms a badge, one every third frame. THE FILL (NS-FIX-13, the owner's ruling of 2026-12-19:
-- the Badge sort took some 1.5 minutes over 577 drops at 60 fps, its 2 ms a frame following the frame
-- rate) earns a share of the real time instead: SHARE of the ms since the last frame of the pass (at
-- least FLOOR ms a frame, so a clock that does not move still goes on), never more than BANK banked,
-- so Search Master takes about SHARE of the time at any frame rate and a 300 fps client keeps most of its
-- frames. Within a frame the fill starts no badge, after its first, that its last badge's cost says
-- would carry the frame's work past SLICE ms (a single badge dearer than that still runs alone). At
-- 4 ms a badge that is some 4.6 s over 577 drops at 300 fps, and two badges a frame at 60 fps (some
-- 4.8 s where the frame has the idle time, some 7 s where the client already takes the whole 16.7 ms).
-- The pace is independent of the frame rate from about 60 fps up; below that BANK binds every frame,
-- so the fill takes BANK ms a frame and slows with the frame rate (some 10 s at 30 fps), the price of
-- keeping each frame's share bounded (NS-FIX-13 review). Without a clock (no debugprofilestop) no cost
-- is measured, and the fill works out at most BLIND badges a frame.
-- Never in a frame where ForeverDB or ForeverDB_Full loaded (it waits a frame),
-- never in combat (it waits for PLAYER_REGEN_ENABLED, the progress kept). Each frame's badges land in
-- the pane's rows in place and the rows in view repaint (NS.NPCSearchPane.BadgesLanded); while the fill
-- runs, the section header reads "Reading badges: n left", and its end re-sorts once
-- (NS.NPCSearchPane.BadgesIn). The pass is canceled by a stand-down, by the window hiding, and by the
-- window showing another subject.
--
-- THE UNCACHED (NS-FIX-10, the owner's report of 2026-12-19 over creature 7431: Tiger Meat read Hold
-- in the window while its tooltip said Auction 75, until a hover loaded it). A badge is never worked out
-- from an item the client has not loaded: without it IVD.ClientFacts knows no sell price, auction or
-- bind, and the verdict says a plain Hold. Such a drop's badge stays PENDING (the muted "...", last
-- under the Badge sort) and nothing is kept in the memo for it. The window's badges (the show's first
-- ones and the pass's, `me.window`) ask the client for the item (NS.Compat.RequestItem) at most once an
-- item a window show, within the pass's caps (a visit counts toward MOST), and the item then waits:
-- the pass's lists leave it out until the client has it, so the pass never spins on it. Its arrival
-- (GET_ITEM_INFO_RECEIVED or ITEM_DATA_LOAD_RESULT with success, both shared rows of core/SearchMaster.lua's
-- dispatcher, so a client without one keeps the other) for an item asked for here, while the pass is
-- the open window's, is collected and handed on the next frame, all of a frame's arrivals at once, to
-- the pane (NS.NPCSearchPane.Arrived): the arrived drops still pending are handed to the pass, the
-- fill left as it is, wherever their rows sit, and land in place. Only the pass over the rows on screen
-- asks (`me.window`); the Badge sort's fill leaves the uncached out (NS-FIX-10 review). Nothing while the window
-- is hidden (the hide forgets what was asked), and the pass itself waits out combat. The creature
-- tooltip's badges ask for nothing: an uncached drop there simply has no badge yet.
--
-- [TIMING] (debug logging on): each pass for the rows in view ends with a "badges in view" line, the
-- fill with a "badge fill" line: the badges, the frames (the fill's also the seconds from its first
-- frame to its end), the time and its parts, the largest frame, and the items the client had not loaded. Arrivals handed back write a "badge items in" line.

NS.NPCSearchBadges = NS.NPCSearchBadges or {}
local NB = NS.NPCSearchBadges
local C = NS.Constants

local K = C.ITEM_SEARCH.BADGE_STEP

local memo, count, generation = {}, 0, nil
local run = { timer = nil, npcID = nil, view = nil, fill = nil, credit = 0, at = nil, waitCombat = false, down = false }
local stats = { computed = 0, runs = 0, last = nil, lastFill = nil, uncached = 0 }
-- THE UNCACHED: the items asked for this window show, the ones still waiting for the client, and the
-- arrivals not handed on yet (with their next-frame handle).
local asked, waiting = {}, {}
local arrival = { timer = nil, items = {} }
-- The parts of the badges worked out (THE BADGE): IVD.PeekJudge adds `read` and `judge` while set.
local parts = { n = 0, total = 0, facts = 0, read = 0, judge = 0 }

local function IVD() return NS.ItemSearchVerdict end

local function clock()
    return type(debugprofilestop) == "function" and debugprofilestop() or nil
end

-- The memo under the verdict's steady generation now: a move empties it (THE MEMO).
local function sync()
    local g = IVD().SteadyGeneration()
    if g ~= generation then memo, count, generation = {}, 0, g end
end

-- Whether a badge worked out from `facts` can move with the quest state (THE MEMO's QUEST-LINKED).
local function questLinked(facts)
    if type(facts) ~= "table" or type(facts.quests) ~= "table" then return true end
    return #facts.quests > 0 or facts.startsQuest ~= nil
end

local function fresh(e)
    if e.questGen and e.questGen ~= IVD().Generation() then return false end
    if e.retryAt and IVD().Now() >= e.retryAt then return false end
    return e.gearSig == nil or IVD().GearSignature() == e.gearSig
end

--- The badge kept for `itemID`: its answer (nil for an item with none) and true, or nil, false while
--- none is kept or the kept one is stale. Works nothing out.
--- @param itemID number
--- @return table|nil answer, boolean kept
function NB.Peek(itemID)
    sync()
    local e = memo[itemID]
    if e and fresh(e) then return e.answer, true end
    return nil, false
end

-- An item the client has not loaded (THE UNCACHED): no badge yet, nothing kept; for the window
-- (`me.window`) asked for once this show and waiting for it. Answers nil, true (pending).
local function uncached(itemID, me)
    stats.uncached = stats.uncached + 1
    if run.stat then run.stat.uncached = (run.stat.uncached or 0) + 1 end
    if me and me.window then
        waiting[itemID] = true
        if not asked[itemID] then
            asked[itemID] = true
            NS.Compat.RequestItem(itemID)
        end
    end
    return nil, true
end

--- The badge for `itemID`: the kept one, else worked out now (see THE BADGE) and kept. `me` is the
--- caller's scratch for the player's ranking context (`me.item`, NS.ItemSearch.Me's, read once), and
--- `me.window` true for the window's badges. An item the client has not loaded answers nil, true:
--- pending, nothing kept (THE UNCACHED).
--- @param itemID number
--- @param me table
--- @return table|nil answer, boolean|nil pending
function NB.Badge(itemID, me)
    local answer, kept = NB.Peek(itemID)
    if kept then return answer end
    if not IVD().ClientCached(itemID) then return uncached(itemID, me) end
    local t0 = clock()
    local IS = NS.ItemSearch
    local facts = IS.BadgeFacts(itemID)
    local t1 = clock()
    local retryAt, gearSig, notLoaded
    if facts and IVD() and IVD().ForBadge then
        me.item = me.item or IS.Me(facts.ranks)
        IVD().SetPartsSink(parts)
        answer, retryAt, gearSig, notLoaded = IVD().ForBadge(itemID, facts, me.item)
        IVD().SetPartsSink(nil)
    end
    if notLoaded then return uncached(itemID, me) end
    if not memo[itemID] then
        if count >= K.MEMO_CAP then memo, count = {}, 0 end
        count = count + 1
    end
    memo[itemID] = { answer = answer, retryAt = retryAt, gearSig = gearSig,
        questGen = questLinked(facts) and IVD().Generation() or nil }
    stats.computed = stats.computed + 1
    if t0 then
        parts.n, parts.facts, parts.total = parts.n + 1, parts.facts + (t1 - t0), parts.total + (clock() - t0)
    end
    if t0 and NS.Timing.Clock() then NS.Timing.Count("badge", t0) end
    return answer
end

--- The parts of the badges worked out since the last NB.TakeParts (THE BADGE): `{ n, total, facts,
--- read, judge }` in ms, then emptied. `rest` is total less the three.
--- @return table
function NB.TakeParts()
    local out = { n = parts.n, total = parts.total, facts = parts.facts, read = parts.read, judge = parts.judge }
    out.rest = math.max(0, out.total - out.facts - out.read - out.judge)
    parts.n, parts.total, parts.facts, parts.read, parts.judge = 0, 0, 0, 0, 0
    return out
end

local function partsText(p)
    return ("facts %.1f, read %.1f, judge %.1f, rest %.1f"):format(p.facts, p.read, p.judge, p.rest)
end

-- ── the pass ────────────────────────────────────────────────────────────────────────────────

local tick

local function arm()
    local timer = C_Timer
    if type(timer) ~= "table" or type(timer.NewTimer) ~= "function" then return end
    if run.timer then run.timer:Cancel() end
    run.timer = timer.NewTimer(0, tick)
end

local function newStat() return { frames = 0, badges = 0, ms = 0, largest = 0, parts = nil, uncached = 0 } end

--- Cancel the pass, if any: its pending handle and its lists (the window hid, showed another subject,
--- or the addon stood down).
function NB.Cancel()
    if run.timer then run.timer:Cancel() end
    if arrival.timer then arrival.timer:Cancel() end
    arrival.timer, arrival.items = nil, {}
    run.timer, run.npcID, run.view, run.fill, run.waitCombat = nil, nil, nil, nil, false
    run.viewStat, run.fillStat = nil, nil
    if NS.NPCSearchPane and NS.NPCSearchPane.BadgeNote then NS.NPCSearchPane.BadgeNote(nil) end
end

-- Whether the window still shows creature `npcID`.
local function showing(npcID)
    local W = NS.ItemSearchWindow
    if not (W and W.IsShown()) then return false end
    local s = W.Subject()
    return s ~= nil and s.kind == "npc" and s.id == npcID
end

-- The next id of `list` (a `{ ids, at }`) still to land, or nil.
local function nextOf(list)
    if not list then return nil end
    local id = list.ids[list.at]
    if id then list.at = list.at + 1 end
    return id
end

local function left(list) return list and (#list.ids - list.at + 1) or 0 end

local function addFrame(st, n, ms)
    st.frames, st.badges, st.ms, st.largest = st.frames + 1, st.badges + n, st.ms + ms, math.max(st.largest, ms)
end

local function addParts(st, p)
    local q = st.parts or { n = 0, total = 0, facts = 0, read = 0, judge = 0, rest = 0 }
    for k, v in pairs(p) do q[k] = (q[k] or 0) + v end
    st.parts = q
end

-- A pass ended: its [TIMING] line.
local function report(kind, st)
    if st.badges == 0 and st.frames == 0 then return end
    local p = st.parts or { facts = 0, read = 0, judge = 0, rest = 0 }
    if kind == "view" then
        stats.last = st
        NS.Debug("TIMING", "badges in view: creature %d: %d badges in %d frames, %.1f ms (%s), largest frame %.1f ms, %d not loaded by the client",
            run.npcID, st.badges, st.frames, st.ms, partsText(p), st.largest, st.uncached or 0)
        NS.Timing.Note(("badges in view (%d)"):format(st.badges))
    else
        stats.lastFill = st
        local now = clock()
        NS.Debug("TIMING", "badge fill: creature %d: %d badges in %d frames over %.1f s, %.1f ms in all, %.2f ms a frame (%s), largest frame %.1f ms, %d not loaded by the client",
            run.npcID, st.badges, st.frames, (now and st.start) and (now - st.start) / 1000 or 0, st.ms,
            st.ms / math.max(1, st.frames), partsText(p), st.largest, st.uncached or 0)
        NS.Timing.Note(("badge fill (%d)"):format(st.badges))
    end
    stats.runs = stats.runs + 1
end

-- The mode this frame works in: the rows in view first, then the fill.
local function mode()
    if left(run.view) > 0 then return "view", run.view, K.VIEW end
    if left(run.fill) > 0 then return "fill", run.fill, K.FILL end
    return nil
end

-- This frame's credit (THE PASS): the rows in view earn VIEW.RATE ms a frame; the fill earns
-- FILL.SHARE of the real ms since the pass's last frame, at least FLOOR, up to BANK (THE FILL).
local function earn(kind, cap, now)
    local since = (now and run.at) and math.max(0, now - run.at) or 0
    run.at = now
    if kind == "view" then return math.min(cap.RATE, run.credit + cap.RATE) end
    return math.min(cap.BANK, run.credit + math.max(cap.FLOOR, cap.SHARE * since))
end

-- Whether the fill's frame is full (THE FILL's SLICE): after the frame's first badge, one more like
-- the last would carry its work (`spent` ms) past SLICE.
local function sliceFull(cap, tries, spent, last)
    return cap.SLICE ~= nil and tries > 0 and spent + last > cap.SLICE
end

-- Work out badges from `list` within the credit; answers the ids landed and the badges worked out.
-- Every badge not kept counts toward MOST, an item the client has not loaded included (THE UNCACHED:
-- it is asked for and stays pending, not landed).
local function work(list, cap)
    local landed, n, tries, scratch = {}, 0, 0, run.me
    local spent, last = 0, 0
    -- without a clock no cost is measured, so neither the credit nor the slice can bound the frame:
    -- BLIND badges at most (NS-FIX-13 review)
    local most = clock() == nil and (cap.BLIND or cap.MOST) or cap.MOST
    while run.credit > 0 and tries < most do
        local id = nextOf(list)
        if not id then break end
        local answer, kept = NB.Peek(id)
        local pending = false
        if not kept then
            if sliceFull(cap, tries, spent, last) then
                list.at = list.at - 1   -- next frame's first
                break
            end
            local t0 = clock()
            answer, pending = NB.Badge(id, scratch)
            tries = tries + 1
            if not pending then n = n + 1 end
            if t0 then
                last = (clock() or t0) - t0
                spent, run.credit = spent + last, run.credit - last
            end
        end
        if not pending then landed[#landed + 1] = { id = id, answer = answer } end
    end
    return landed, n
end

-- Whether this frame's pass may work: stood down or no creature, nothing; the creature no longer shown,
-- the pass canceled; a load pending or run this frame, a frame's wait; combat, a wait for its end.
local function passMayRun()
    if run.down or not run.npcID then return false end
    if not showing(run.npcID) then NB.Cancel(); return false end
    local IS = NS.ItemSearch
    if IS.LoadPending() or IS.FullPending() or IS.LoadedThisFrame() then arm(); return false end
    if NS.Compat.InCombatLockdown() then run.waitCombat = true; return false end
    return true
end

-- After a frame's work: a list that ran out is reported and its stat started again; the fill's end
-- notes the window and hands it the badges. Answers true when the fill ended (the pass is done).
local function afterWork(kind, st, npcID)
    if kind == "view" and left(run.view) == 0 then
        report("view", st)
        run.viewStat = newStat()
    end
    if kind ~= "fill" then return false end
    if left(run.fill) == 0 then
        report("fill", st)
        run.fillStat, run.fill = newStat(), nil
        NS.NPCSearchPane.BadgeNote(nil)
        NS.NPCSearchPane.BadgesIn(npcID)
        return true
    end
    NS.NPCSearchPane.BadgeNote(left(run.fill))
    return false
end

-- One frame's work (THE PASS).
tick = function()
    run.timer = nil
    if not passMayRun() then return end
    local kind, list, cap = mode()
    if not kind then return end
    local t0 = clock()
    run.credit = earn(kind, cap, t0)
    NB.TakeParts()
    local st = kind == "view" and run.viewStat or run.fillStat
    st.start = st.start or t0
    run.stat = st
    -- only the rows on screen ask the client for an item (THE UNCACHED); the fill skips the uncached
    run.me.window = kind == "view"
    local landed, n = work(list, cap)
    run.stat = nil
    local ms = t0 and (clock() or t0) - t0 or 0
    addFrame(st, n, ms)
    addParts(st, NB.TakeParts())
    local npcID = run.npcID
    if #landed > 0 then NS.NPCSearchPane.BadgesLanded(npcID, landed) end
    if not run.npcID then return end   -- the landing's repaint canceled the pass
    if afterWork(kind, st, npcID) then return end
    if mode() then arm() end
end

--- The badges creature `npcID`'s window wants (THE PASS): `view`, the pending drops' item ids in view
--- in the view's order, and `fill`, every pending drop's (only while the Drops tab is sorted by
--- Badge), or nil. Replaces what the pass wanted before; a new creature starts a new pass. The items
--- waiting for the client are left out (THE UNCACHED). Nothing while stood down or where the client
--- has no C_Timer.NewTimer; the work starts the next frame.
--- @param npcID number|nil nil: want nothing (another tab, another subject)
--- @param view table|nil
--- @param fill table|nil
--- @param keepFill boolean|nil true: `view` only, the fill left as it is (an arrival, NP.Arrived)
-- `ids` less the items waiting for the client (THE UNCACHED), as a pass list, or nil when none is
-- left. An item the client has since loaded (its arrival not heard) stops waiting here.
-- `cachedOnly` (the Badge sort's fill, NS-FIX-10 review): the items the client has not loaded are
-- left out too, so the fill never asks for a drop off screen and never ends with one still pending
-- (its end re-sorts, which would paint, want and fill the same drops again).
local function listOf(ids, cachedOnly)
    if type(ids) ~= "table" then return nil end
    local out = ids
    if next(waiting) or cachedOnly then
        out = {}
        for _, id in ipairs(ids) do
            if waiting[id] and IVD().ClientCached(id) then waiting[id] = nil end
            if not waiting[id] and (not cachedOnly or IVD().ClientCached(id)) then out[#out + 1] = id end
        end
    end
    return #out > 0 and { ids = out, at = 1 } or nil
end

function NB.Want(npcID, view, fill, keepFill)
    if run.down then return end
    if npcID ~= run.npcID then
        NB.Cancel()
        if not npcID then return end
        run.npcID, run.me, run.credit, run.at = npcID, { window = true }, 0, clock()
        run.viewStat, run.fillStat = newStat(), newStat()
    end
    run.view = listOf(view)
    local hadFill = run.fill ~= nil
    if not keepFill then run.fill = listOf(fill, true) end
    -- a new fill (none was running) counts its own frames, badges and seconds (NS-FIX-13 review)
    if run.fill and not hadFill then run.fillStat = newStat() end
    if hadFill and not run.fill and NS.NPCSearchPane.BadgeNote then NS.NPCSearchPane.BadgeNote(nil) end
    if not mode() then
        if run.timer then run.timer:Cancel(); run.timer = nil end
        return
    end
    if run.fill then NS.NPCSearchPane.BadgeNote(left(run.fill)) end
    if not (run.timer or run.waitCombat) then arm() end
end

--- The pass and the memo now, for the diagnostics and the tests: `{ armed, waitingForCombat, npcID,
--- left, view, fill, kept, computed, runs, last, lastFill, uncached, waiting }` (`left` the badges not
--- reached yet, `view` and `fill` each list's, `kept` the memo's answers, `computed` the badges worked
--- out this session, `last` the last pass for the rows in view and `lastFill` the last fill, each
--- `{ frames, badges, ms, largest, parts, uncached }`, `uncached` the badges put off this session
--- because the client had not loaded the item, `waiting` the items asked for and not in yet), a new
--- table.
--- @return table
function NB.State()
    sync()
    local n = 0
    for _ in pairs(waiting) do n = n + 1 end
    return { armed = run.timer ~= nil, waitingForCombat = run.waitCombat, npcID = run.npcID,
        left = left(run.view) + left(run.fill), view = left(run.view), fill = left(run.fill), kept = count,
        computed = stats.computed, runs = stats.runs, last = stats.last, lastFill = stats.lastFill,
        uncached = stats.uncached, waiting = n }
end

--- The window hid (modules/NPCSearchPane.lua's OnHide hook): the pass is canceled and what this show
--- asked the client for is forgotten (THE UNCACHED: once an item a window show).
function NB.Hidden()
    NB.Cancel()
    asked, waiting = {}, {}
end

-- The stand-down cancels the pass and no Want arms one until the stand-up.
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
    NB.Cancel()
    run.down = true
end

NS.STAND_UP[#NS.STAND_UP + 1] = function() run.down = false end

-- PLAYER_REGEN_ENABLED is shared (core/SearchMaster.lua's dispatcher): a pass that waited goes on.
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "PLAYER_REGEN_ENABLED", "OnNPCSearchBadgesRegen" }

function NS.addon.OnNPCSearchBadgesRegen()
    if not run.waitCombat then return end
    run.waitCombat = false
    arm()
end

-- THE UNCACHED: the frame's arrivals, handed to the pane at once while the window still shows the
-- pass's creature.
local function handOn()
    arrival.timer = nil
    local items = arrival.items
    arrival.items = {}
    if run.down or not run.npcID or not showing(run.npcID) then return end
    local n = NS.NPCSearchPane.Arrived(run.npcID, items)
    if n and n > 0 then
        NS.Debug("TIMING", "badge items in: creature %d: %d pending on screen handed back to the badge pass",
            run.npcID, n)
    end
end

-- GET_ITEM_INFO_RECEIVED and ITEM_DATA_LOAD_RESULT are shared (core/SearchMaster.lua's dispatcher): an
-- item this window show asked for came in. Cheap for every other item the client loads: two lookups.
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "GET_ITEM_INFO_RECEIVED", "OnNPCSearchBadgesItem" }
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "ITEM_DATA_LOAD_RESULT", "OnNPCSearchBadgesItem" }

function NS.addon.OnNPCSearchBadgesItem(_, _, itemID, success)
    if success == false or not waiting[itemID] or not run.npcID or run.down then return end
    waiting[itemID] = nil
    arrival.items[itemID] = true
    if arrival.timer then return end
    local timer = C_Timer
    if type(timer) ~= "table" or type(timer.NewTimer) ~= "function" then return end
    arrival.timer = timer.NewTimer(0, handOn)
end
