local _, NS = ...
-- modules/NPCSearchBadges.lua — a creature's drop badges: the memo, and the window's badge stepper
-- (NS-FIX-8, the owner's [TIMING] log of 2026-12-19: Ctrl-Alt-S over creature 7045 froze the game for
-- 11.7 s, of it 11.2 s working out the verdict badge of each of its 540 drops in the window's frame).
--
-- THE BADGE is the item tooltip's verdict (NS.ItemSearchVerdict's IVD.ForBadge) over the facts a
-- verdict reads (NS.ItemSearch.BadgeFacts: IS.Get's when its cache keeps the item, else the lighter
-- IS.BadgeStatic, with no drop, reward or skinning rows, whose description was most of a cold
-- badge's cost). The verdict engine's judge is read without its side effects (IVD.PeekJudge): no
-- item load, no entry in the engine's item-facts cache (512, least recently used first; a creature's
-- 600 drops emptied it for every hover after), no score retry.
--
-- THE MEMO keeps each item's badge answer, with the verdict memo's own stale rule: kept under the
-- verdict's generation (IVD.Generation: it moves on a quest log update, a skill change, a recipe
-- learned, and every NS.ItemSearch.Invalidate, a ForeverDB_Full load among them), until its retry time
-- while the client had not cached the item or Pawn had not scored it, and for gear while your gear's
-- signature stands. A reopen or a repaint of the same creature reads it and works nothing out. At most
-- C.ITEM_SEARCH.BADGE_STEP.MEMO_CAP answers; past that it empties. The creature tooltip's few badges
-- read and fill the same memo.
--
-- THE STEPPER. The window's creature view works out C.ITEM_SEARCH.BADGE_STEP.FIRST badges in its own
-- frame (the rows a window shows first; modules/NPCSearchModel.lua's LiveDrops marks the rest
-- `badgePending`) and hands the rest here (NB.Start). One step a frame, a chain of cancelable
-- next-frame handles (slash-commands-§7, the NS-FIX-3 index stepper's pattern): each step works out
-- badges until BUDGET ms are spent or MOST are done (always one), never in a frame where ForeverDB or
-- ForeverDB_Full loaded (it waits a frame), never in combat (it waits for PLAYER_REGEN_ENABLED, the
-- progress kept). When the last is in, the window repaints once: the pane's built rows take the kept
-- badges in place and repaint view only (NS.NPCSearchPane.BadgesIn), no rebuild of the creature's
-- rows. The run is canceled by a stand-down, by the window hiding, and by the window showing another
-- subject (a new creature's run replaces it). While debug logging is on, its end writes one [TIMING]
-- line: the badges, the steps, the time in all and the largest step.

NS.NPCSearchBadges = NS.NPCSearchBadges or {}
local NB = NS.NPCSearchBadges
local C = NS.Constants

local K = C.ITEM_SEARCH.BADGE_STEP

local memo, count, generation = {}, 0, nil
local run = { timer = nil, npcID = nil, ids = nil, at = 1, me = nil, waitCombat = false, down = false }
local stats = { computed = 0, runs = 0, last = nil }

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
    local t0 = NS.Timing.Clock()
    local IS = NS.ItemSearch
    local facts = IS.BadgeFacts(itemID)
    local retryAt, gearSig
    if facts and IVD() and IVD().ForBadge then
        me.item = me.item or IS.Me(facts.ranks)
        answer, retryAt, gearSig = IVD().ForBadge(itemID, facts, me.item)
    end
    if count >= K.MEMO_CAP then memo, count = {}, 0 end
    memo[itemID] = { answer = answer, retryAt = retryAt, gearSig = gearSig }
    count = count + 1
    stats.computed = stats.computed + 1
    NS.Timing.Count("badge", t0)
    return answer
end

-- ── the stepper ─────────────────────────────────────────────────────────────────────────────

local tick

local function arm()
    local timer = C_Timer
    if type(timer) ~= "table" or type(timer.NewTimer) ~= "function" then return end
    if run.timer then run.timer:Cancel() end
    run.timer = timer.NewTimer(0, tick)
end

--- Cancel the run, if any: its pending handle and its list (the window hid, showed another subject,
--- or the addon stood down).
function NB.Cancel()
    if run.timer then run.timer:Cancel() end
    run.timer, run.npcID, run.ids, run.at, run.me, run.waitCombat = nil, nil, nil, 1, nil, false
end

-- Whether the window still shows creature `npcID`.
local function showing(npcID)
    local W = NS.ItemSearchWindow
    if not (W and W.IsShown()) then return false end
    local s = W.Subject()
    return s ~= nil and s.kind == "npc" and s.id == npcID
end

local function finish()
    local r = run.stat
    stats.runs = stats.runs + 1
    stats.last = r
    NS.Debug("TIMING", "badge steps: creature %d: %d badges in %d steps, %.1f ms in all, largest step %.1f ms",
        run.npcID, r.badges, r.steps, r.ms, r.largest)
    NS.Timing.Note(("badge steps (%d)"):format(r.steps))
    local npcID = run.npcID
    NB.Cancel()
    NS.NPCSearchPane.BadgesIn(npcID)
end

-- One frame's step (THE STEPPER).
tick = function()
    run.timer = nil
    if run.down or not run.ids then return end
    if not showing(run.npcID) then return NB.Cancel() end
    local IS = NS.ItemSearch
    if IS.LoadPending() or IS.FullPending() or IS.LoadedThisFrame() then return arm() end
    if NS.Compat.InCombatLockdown() then run.waitCombat = true; return end
    local t0, n = clock(), 0
    local ids = run.ids
    while run.at <= #ids do
        local id = ids[run.at]
        run.at = run.at + 1
        local _, kept = NB.Peek(id)
        if not kept then
            NB.Badge(id, run.me)
            n = n + 1
            if n >= K.MOST or (t0 and (clock() or t0) - t0 >= K.BUDGET) then break end
        end
    end
    local r = run.stat
    local ms = t0 and (clock() or t0) - t0 or 0
    r.steps, r.badges, r.ms, r.largest = r.steps + 1, r.badges + n, r.ms + ms, math.max(r.largest, ms)
    if run.at > #ids then return finish() end
    arm()
end

--- Work out the badges of `ids` (item ids, in the order to fill them) for creature `npcID`, one step a
--- frame from the next frame (THE STEPPER); a run already under way is canceled first. Nothing for no
--- ids, while stood down, or where the client has no C_Timer.NewTimer.
--- @param npcID number
--- @param ids table
function NB.Start(npcID, ids)
    NB.Cancel()
    if run.down or type(ids) ~= "table" or #ids == 0 then return end
    run.npcID, run.ids, run.at, run.me = npcID, ids, 1, {}
    run.stat = { steps = 0, badges = 0, ms = 0, largest = 0 }
    arm()
end

--- The stepper and the memo now, for the diagnostics and the tests: `{ armed, waitingForCombat, npcID,
--- left, kept, computed, runs, last }` (`left` the ids not reached yet, `kept` the memo's answers,
--- `computed` the badges worked out this session, `last` the last finished run's `{ steps, badges, ms,
--- largest }`), a new table.
--- @return table
function NB.State()
    sync()
    return { armed = run.timer ~= nil, waitingForCombat = run.waitCombat, npcID = run.npcID,
        left = run.ids and (#run.ids - run.at + 1) or 0, kept = count, computed = stats.computed, runs = stats.runs,
        last = stats.last }
end

-- The stand-down cancels the run and no Start arms one until the stand-up.
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
    NB.Cancel()
    run.down = true
end

NS.STAND_UP[#NS.STAND_UP + 1] = function() run.down = false end

-- PLAYER_REGEN_ENABLED is shared (core/ItemSearch.lua's dispatcher): a run that waited goes on.
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "PLAYER_REGEN_ENABLED", "OnNPCSearchBadgesRegen" }

function NS.addon.OnNPCSearchBadgesRegen()
    if not run.waitCombat then return end
    run.waitCombat = false
    arm()
end
