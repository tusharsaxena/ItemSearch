-- core/DebugTiming.lua — timing lines in the debug console, while debug logging is on (NS-DBG-1).
--
-- The owner's in-game report (2026-12-18): a freeze on a creature hover and on Ctrl-Alt-S that
-- offline measurement does not reproduce. `/sm perf` times only the tooltip and window buckets, so
-- these lines time the rest: a hover's parts, the key's parts, the ForeverDB loads, the stepped
-- index build, and every frame that runs long.
--
--   * NS.Timing.Start(label) answers a timer, or nil while debug logging is off (so every call below
--     is one nil test when off). T.Mark(t, part) closes a part; T.Done(t, extra) writes one
--     "[TIMING] <label>: <ms> ms (<part ms>, ...) heap <+MB>" line, with the counters added meanwhile.
--   * T.Split(t) opens sub-parts in timer `t`'s next part (NS-DBG-2: the window show's paint, whose
--     code sits in other modules): NS.Timing.Sub(part) closes one wherever it is called, a nil test
--     while no timer is split, and the next T.Mark(t, part) writes "<part> <ms> (<sub ms>, ..., rest
--     <ms>)", `rest` the time no sub-part covers. T.Done ends a split its timer left open.
--   * NS.Timing.Count(key, t0) adds one call (started at T.Clock's t0) to a named counter the next Done prints and
--     empties ("judge 12x 340.2 ms"): the per-item costs inside a hover.
--   * NS.Timing.Note(what) remembers the last thing Search Master did, for the hitch watch.
--   * THE HITCH WATCH. While debug logging is on, one OnUpdate logs every frame longer than
--     HITCH_MS with the last thing Search Master did and how long before. A long frame whose Search
--     Master work is small is someone else's (another addon's, or the client's). The line also says how
--     the Lua heap moved across the frame (read at each OnUpdate, so from the frame before to this one):
--     a drop of GC_DROP_MB or more says the collector ran in it, so a GC pause reads apart from the
--     client's own layout or render (NS-FIX-9). The OnUpdate is set only while logging is on
--     (performance: nothing per frame when off).
--   * THE FIRST BLOCK'S FRAMES (FU-IS-STUT2). NS.Timing.TraceFrames(label), called as the session's
--     first item block and first creature block return, has the watch log the next TRACE_FRAMES frames
--     whatever their length (the hitch watch logs only those past HITCH_MS), with every NS.Timing.Note
--     made meanwhile: "[TIMING] <label>: the next frames <ms>, <ms> ms (Search Master work meanwhile: ...;
--     heap <+MB>)". Two frames, since the watch's OnUpdate may run in the hover's own frame first. A
--     long frame whose list holds only small Search Master work is the client's or another addon's.

local _, NS = ...

local T = {}
NS.Timing = T

local HITCH_MS = 100
local GC_DROP_MB = 1
local TRACE_FRAMES = 2
local TRACE_WORK = 8   -- at most this many notes kept in a trace

local counters, last = {}, nil
local split   -- the timer T.Split opened sub-parts in (NS-DBG-2), until its next Mark or its Done
local watcher
local frameKB   -- the heap at the last OnUpdate (the hitch watch's)
local trace     -- TraceFrames' frames to log: { label, kb, work = {}, frames = {} }, or nil

local function on() return NS.State ~= nil and NS.State.debug == true end
local function clock() return debugprofilestop() end
local function heapKB() return collectgarbage("count") end

--- A timer for `label`, or nil while debug logging is off.
--- @param label string
--- @return table|nil
function T.Start(label)
    if not on() then return nil end
    local now = clock()
    counters, split = {}, nil   -- a split an error left open ends here
    return { label = label, t0 = now, at = now, kb = heapKB(), parts = {} }
end

-- The sub-parts of a split part, then `rest`, as "a 1.0, b 2.0, rest 0.3".
local function subText(t, total)
    local covered = 0
    for _, s in ipairs(t.subs) do covered = covered + s.ms end
    local out = {}
    for _, s in ipairs(t.subs) do out[#out + 1] = ("%s %.1f"):format(s.part, s.ms) end
    out[#out + 1] = ("rest %.1f"):format(math.max(0, total - covered))
    return table.concat(out, ", ")
end

--- Close the part `part` of timer `t` (nil: nothing), with its sub-parts when `t` was split.
--- @param t table|nil
--- @param part string
function T.Mark(t, part)
    if not t then return end
    local now = clock()
    local ms = now - t.at
    if split == t then
        t.parts[#t.parts + 1] = ("%s %.1f (%s)"):format(part, ms, subText(t, ms))
        split, t.subs = nil, nil
    else
        t.parts[#t.parts + 1] = ("%s %.1f"):format(part, ms)
    end
    t.at = now
end

--- Open sub-parts in timer `t`'s next part (nil: nothing): each NS.Timing.Sub closes one, from the
--- last Sub (or this call) on, until the next T.Mark(t, ...).
--- @param t table|nil
function T.Split(t)
    if not t then return end
    split, t.subs, t.subAt = t, {}, clock()
end

--- Close the sub-part `part` of the split timer, if any (one nil test otherwise).
--- @param part string
function T.Sub(part)
    local t = split
    if not t then return end
    local now = clock()
    t.subs[#t.subs + 1] = { part = part, ms = now - t.subAt }
    t.subAt = now
end

--- The clock now, or nil while debug logging is off (a hot path's start mark for T.Count).
--- @return number|nil
function T.Clock()
    if not on() then return nil end
    return clock()
end

--- Add one call, started at `t0` (T.Clock's; nil: nothing), to the counter `key`.
--- @param key string
--- @param t0 number|nil
function T.Count(key, t0)
    if not t0 then return end
    local ms = clock() - t0
    local c = counters[key]
    if not c then c = { n = 0, ms = 0 }; counters[key] = c end
    c.n, c.ms = c.n + 1, c.ms + ms
end

--- Write timer `t`'s line (nil: nothing) and remember it for the hitch watch.
--- @param t table|nil
--- @param extra string|nil
function T.Done(t, extra)
    if not t then return end
    if split == t then split = nil end
    local ms = clock() - t.t0
    local keys = {}
    for key in pairs(counters) do keys[#keys + 1] = key end
    table.sort(keys)
    for _, key in ipairs(keys) do
        local c = counters[key]
        t.parts[#t.parts + 1] = ("%s %dx %.1f"):format(key, c.n, c.ms)
    end
    counters = {}
    NS.Debug("TIMING", "%s: %.1f ms (%s) heap %+.1f MB%s", t.label, ms, table.concat(t.parts, ", "),
        (heapKB() - t.kb) / 1024, extra and (" " .. extra) or "")
    T.Note(("%s (%.0f ms)"):format(t.label, ms))
end

--- Remember `what` as the last thing Search Master did (the hitch watch names it).
--- @param what string
function T.Note(what)
    if not on() then return end
    last = { what = what, at = clock() }
    local tr = trace
    if tr and #tr.work < TRACE_WORK then tr.work[#tr.work + 1] = what end
end

--- Have the watch log the next TRACE_FRAMES frames' lengths, whatever they are, with the notes made
--- meanwhile (the session's first item and creature blocks). Nothing while debug logging is off.
--- @param label string
function T.TraceFrames(label)
    if not on() then return end
    trace = { label = label, kb = heapKB(), work = {}, frames = {} }
end

-- One frame of a trace: its length kept; the line once TRACE_FRAMES are in.
local function traceFrame(ms, kb)
    local tr = trace
    tr.frames[#tr.frames + 1] = ("%.0f"):format(ms)
    if #tr.frames < TRACE_FRAMES then return end
    trace = nil
    NS.Debug("TIMING", "%s: the next frames %s ms (Search Master work meanwhile: %s; heap %+.1f MB)", tr.label,
        table.concat(tr.frames, ", "), #tr.work > 0 and table.concat(tr.work, ", ") or "none", (kb - tr.kb) / 1024)
end

-- The heap's move across the frame, for the long-frame line ("" before the first read).
local function heapMove(kb, before)
    if not before then return "" end
    local mb = (kb - before) / 1024
    return (", heap %+.1f MB%s"):format(mb, mb <= -GC_DROP_MB and ": the collector ran" or "")
end

local function onUpdate(_, elapsed)
    local kb, before = heapKB(), frameKB
    frameKB = kb
    local ms = (elapsed or 0) * 1000
    if trace then traceFrame(ms, kb) end
    if ms < HITCH_MS then return end
    local since = last and ("last Search Master work: %s, %.0f ms before the frame ended"):format(last.what, clock() - last.at)
        or "no Search Master work this session"
    NS.Debug("TIMING", "long frame: %.0f ms (%s%s)", ms, since, heapMove(kb, before))
end

--- Start or stop the hitch watch (debug logging switched on or off).
--- @param enabled boolean
function T.Watch(enabled)
    if enabled and not watcher then
        if type(CreateFrame) ~= "function" then return end
        watcher = CreateFrame("Frame")
    end
    if not watcher then return end
    frameKB = nil
    watcher:SetScript("OnUpdate", enabled and onUpdate or nil)
end

--- The hitch watch's frame (nil before the first Watch(true)), for the tests.
--- @return table|nil
function T.Watcher() return watcher end

--- The hitch threshold, for the tests.
T.HITCH_MS = HITCH_MS
T.TRACE_FRAMES = TRACE_FRAMES
