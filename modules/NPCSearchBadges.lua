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
-- THE MEMO keeps each item's badge answer, with the verdict memo's own stale rule: kept under the
-- verdict's generation (IVD.Generation: it moves on a quest log update, a skill change, a recipe
-- learned, and every NS.ItemSearch.Invalidate), until its retry time while the client had not cached
-- the item or Pawn had not scored it, and for gear while your gear's signature stands. A reopen or a
-- repaint of the same creature reads it and works nothing out. At most C.ITEM_SEARCH.BADGE_STEP.MEMO_CAP
-- answers; past that it empties. The creature tooltip's few badges read and fill the same memo.
--
-- THE PASS (NS-FIX-9). The window's show works out at most BADGE_STEP.FIRST badges in its own frame,
-- within SHOW_BUDGET ms (modules/NPCSearch.lua's NPC.Me); every other drop's badge is pending. Each
-- paint of the Drops tab's rows in view (modules/ItemSearchGrid.lua, a scroll's included) hands the
-- pending drops on screen (the grid's buffer rows left out, NS-FIX-9 review), in the view's order,
-- here (NB.Want, from modules/NPCSearchPane.lua). Nothing
-- works out a badge off screen, except while the tab is sorted by Badge (it needs every badge to
-- sort): then the rest are filled after the rows in view. One chain of cancelable next-frame handles
-- (slash-commands-§7) works them out under a HARD AVERAGE CAP measured with the real clock: each frame
-- adds RATE ms of credit (never more than RATE banked) and a badge runs only while the credit is above
-- zero, its real cost taken off it, at most MOST badges a frame. So a badge that costs more than RATE
-- leaves the credit in debt and the next frames idle until it is paid: Item Search's average cost a
-- frame stays at RATE however dear a badge is. The rows in view use VIEW (RATE 6 ms), the fill FILL
-- (RATE 2 ms): at the owner's 19 ms a badge, one badge every three frames for the rows in view and one
-- every ten for the fill. Never in a frame where ForeverDB or ForeverDB_Full loaded (it waits a frame),
-- never in combat (it waits for PLAYER_REGEN_ENABLED, the progress kept). Each frame's badges land in
-- the pane's rows in place and the rows in view repaint (NS.NPCSearchPane.BadgesLanded); while the fill
-- runs, the section header reads "Reading badges: n left", and its end re-sorts once
-- (NS.NPCSearchPane.BadgesIn). The pass is canceled by a stand-down, by the window hiding, and by the
-- window showing another subject.
--
-- [TIMING] (debug logging on): each pass for the rows in view ends with a "badges in view" line, the
-- fill with a "badge fill" line: the badges, the frames, the time and its parts, the largest frame.

NS.NPCSearchBadges = NS.NPCSearchBadges or {}
local NB = NS.NPCSearchBadges
local C = NS.Constants

local K = C.ITEM_SEARCH.BADGE_STEP

local memo, count, generation = {}, 0, nil
local run = { timer = nil, npcID = nil, view = nil, fill = nil, credit = 0, waitCombat = false, down = false }
local stats = { computed = 0, runs = 0, last = nil, lastFill = nil }
-- The parts of the badges worked out (THE BADGE): IVD.PeekJudge adds `read` and `judge` while set.
local parts = { n = 0, total = 0, facts = 0, read = 0, judge = 0 }

local function IVD() return NS.ItemSearchVerdict end

local function clock()
    return type(debugprofilestop) == "function" and debugprofilestop() or nil
end

-- The memo under the verdict's generation now: a move empties it.
local function sync()
    local g = IVD().Generation()
    if g ~= generation then memo, count, generation = {}, 0, g end
end

local function fresh(e)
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

--- The badge for `itemID`: the kept one, else worked out now (see THE BADGE) and kept. `me` is the
--- caller's scratch for the player's ranking context (`me.item`, NS.ItemSearch.Me's, read once).
--- @param itemID number
--- @param me table
--- @return table|nil
function NB.Badge(itemID, me)
    local answer, kept = NB.Peek(itemID)
    if kept then return answer end
    local t0 = clock()
    local IS = NS.ItemSearch
    local facts = IS.BadgeFacts(itemID)
    local t1 = clock()
    local retryAt, gearSig
    if facts and IVD() and IVD().ForBadge then
        me.item = me.item or IS.Me(facts.ranks)
        IVD().SetPartsSink(parts)
        answer, retryAt, gearSig = IVD().ForBadge(itemID, facts, me.item)
        IVD().SetPartsSink(nil)
    end
    if count >= K.MEMO_CAP then memo, count = {}, 0 end
    memo[itemID] = { answer = answer, retryAt = retryAt, gearSig = gearSig }
    count = count + 1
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

local function newStat() return { frames = 0, badges = 0, ms = 0, largest = 0, parts = nil } end

--- Cancel the pass, if any: its pending handle and its lists (the window hid, showed another subject,
--- or the addon stood down).
function NB.Cancel()
    if run.timer then run.timer:Cancel() end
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
        NS.Debug("TIMING", "badges in view: creature %d: %d badges in %d frames, %.1f ms (%s), largest frame %.1f ms",
            run.npcID, st.badges, st.frames, st.ms, partsText(p), st.largest)
        NS.Timing.Note(("badges in view (%d)"):format(st.badges))
    else
        stats.lastFill = st
        NS.Debug("TIMING", "badge fill: creature %d: %d badges in %d frames, %.1f ms in all, %.2f ms a frame (%s), largest frame %.1f ms",
            run.npcID, st.badges, st.frames, st.ms, st.ms / math.max(1, st.frames), partsText(p), st.largest)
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

-- Work out badges from `list` within the credit; answers the ids landed and the badges worked out.
local function work(list, cap)
    local landed, n, scratch = {}, 0, run.me
    while run.credit > 0 and n < cap.MOST do
        local id = nextOf(list)
        if not id then break end
        local answer, kept = NB.Peek(id)
        if not kept then
            local t0 = clock()
            answer = NB.Badge(id, scratch)
            n = n + 1
            if t0 then run.credit = run.credit - ((clock() or t0) - t0) end
        end
        landed[#landed + 1] = { id = id, answer = answer }
    end
    return landed, n
end

-- One frame's work (THE PASS).
tick = function()
    run.timer = nil
    if run.down or not run.npcID then return end
    if not showing(run.npcID) then return NB.Cancel() end
    local IS = NS.ItemSearch
    if IS.LoadPending() or IS.FullPending() or IS.LoadedThisFrame() then return arm() end
    if NS.Compat.InCombatLockdown() then run.waitCombat = true; return end
    local kind, list, cap = mode()
    if not kind then return end
    run.credit = math.min(cap.RATE, run.credit + cap.RATE)
    local t0 = clock()
    NB.TakeParts()
    local landed, n = work(list, cap)
    local ms = t0 and (clock() or t0) - t0 or 0
    local st = kind == "view" and run.viewStat or run.fillStat
    addFrame(st, n, ms)
    addParts(st, NB.TakeParts())
    local npcID = run.npcID
    if #landed > 0 then NS.NPCSearchPane.BadgesLanded(npcID, landed) end
    if not run.npcID then return end   -- the landing's repaint canceled the pass
    if kind == "view" and left(run.view) == 0 then
        report("view", st)
        run.viewStat = newStat()
    end
    if kind == "fill" then
        if left(run.fill) == 0 then
            report("fill", st)
            run.fillStat, run.fill = newStat(), nil
            NS.NPCSearchPane.BadgeNote(nil)
            return NS.NPCSearchPane.BadgesIn(npcID)
        end
        NS.NPCSearchPane.BadgeNote(left(run.fill))
    end
    if mode() then arm() end
end

--- The badges creature `npcID`'s window wants (THE PASS): `view`, the pending drops' item ids in view
--- in the view's order, and `fill`, every pending drop's (only while the Drops tab is sorted by
--- Badge), or nil. Replaces what the pass wanted before; a new creature starts a new pass. Nothing
--- while stood down or where the client has no C_Timer.NewTimer; the work starts the next frame.
--- @param npcID number|nil nil: want nothing (another tab, another subject)
--- @param view table|nil
--- @param fill table|nil
function NB.Want(npcID, view, fill)
    if run.down then return end
    if npcID ~= run.npcID then
        NB.Cancel()
        if not npcID then return end
        run.npcID, run.me, run.credit = npcID, {}, 0
        run.viewStat, run.fillStat = newStat(), newStat()
    end
    run.view = (type(view) == "table" and #view > 0) and { ids = view, at = 1 } or nil
    local hadFill = run.fill ~= nil
    run.fill = (type(fill) == "table" and #fill > 0) and { ids = fill, at = 1 } or nil
    if hadFill and not run.fill and NS.NPCSearchPane.BadgeNote then NS.NPCSearchPane.BadgeNote(nil) end
    if not mode() then
        if run.timer then run.timer:Cancel(); run.timer = nil end
        return
    end
    if run.fill then NS.NPCSearchPane.BadgeNote(left(run.fill)) end
    if not (run.timer or run.waitCombat) then arm() end
end

--- The pass and the memo now, for the diagnostics and the tests: `{ armed, waitingForCombat, npcID,
--- left, view, fill, kept, computed, runs, last, lastFill }` (`left` the badges not reached yet, `view`
--- and `fill` each list's, `kept` the memo's answers, `computed` the badges worked out this session,
--- `last` the last pass for the rows in view and `lastFill` the last fill, each `{ frames, badges, ms,
--- largest, parts }`), a new table.
--- @return table
function NB.State()
    sync()
    return { armed = run.timer ~= nil, waitingForCombat = run.waitCombat, npcID = run.npcID,
        left = left(run.view) + left(run.fill), view = left(run.view), fill = left(run.fill), kept = count,
        computed = stats.computed, runs = stats.runs, last = stats.last, lastFill = stats.lastFill }
end

-- The stand-down cancels the pass and no Want arms one until the stand-up.
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
    NB.Cancel()
    run.down = true
end

NS.STAND_UP[#NS.STAND_UP + 1] = function() run.down = false end

-- PLAYER_REGEN_ENABLED is shared (core/ItemSearch.lua's dispatcher): a pass that waited goes on.
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "PLAYER_REGEN_ENABLED", "OnNPCSearchBadgesRegen" }

function NS.addon.OnNPCSearchBadgesRegen()
    if not run.waitCombat then return end
    run.waitCombat = false
    arm()
end
