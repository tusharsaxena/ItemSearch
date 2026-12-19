local _, NS = ...
-- modules/ItemSearchHistory.lua — the window's history of subjects (NPC Search, ItemSearch#10; the run's
-- spec, Ka0sAddonsCommonTasks docs/2026-12-18-NPC_SEARCH/03_SPEC.md §5, mockup board NPCWindow): the
-- back and forward walk over what the right pane showed. Pure: no client call, no setting, no store.
--
-- A SUBJECT is `{ kind, id }`: kind "item", "npc" (a creature) or "quest", id a positive whole number.
-- A HISTORY is a list of subjects and a place in it. Showing a new subject drops everything after the
-- place (a browser's rule: a walk back and then a new link forgets the old forward) and appends it; a
-- subject equal to the one at the place is not appended twice. The list keeps H.LIMIT (50) subjects,
-- the oldest dropped first. It lives for the session only: the window keeps one in a local and never
-- saves it (spec §5: "the session only").

NS.ItemSearchHistory = NS.ItemSearchHistory or {}
local H = NS.ItemSearchHistory

--- The most subjects a history keeps.
H.LIMIT = 50

--- The subject kinds, in the order the window's left pane groups them.
H.KINDS = { "item", "npc", "quest" }
local KIND = { item = true, npc = true, quest = true }

--- A subject `{ kind, id }`, a new table, or nil when `kind` is not a subject kind or `id` is not a
--- positive whole number.
--- @param kind string
--- @param id number
--- @return table|nil
function H.Subject(kind, id)
    id = tonumber(id)
    if not (KIND[kind] and id and id > 0 and id == math.floor(id)) then return nil end
    return { kind = kind, id = id }
end

--- Whether two subjects name the same thing (nil is never the same as anything).
--- @param a table|nil
--- @param b table|nil
--- @return boolean
function H.Same(a, b)
    return type(a) == "table" and type(b) == "table" and a.kind == b.kind and a.id == b.id
end

--- A new, empty history keeping at most `limit` subjects (H.LIMIT by default).
--- @param limit number|nil
--- @return table
function H.New(limit)
    return { list = {}, at = 0, limit = tonumber(limit) or H.LIMIT }
end

--- The subject at the history's place, or nil while it is empty.
--- @param h table
--- @return table|nil
function H.Current(h)
    return h.list[h.at]
end

--- Show `subject`: everything after the place is dropped, the subject appended (unless it is the one
--- at the place) and the oldest dropped past the limit. Answers whether the list moved.
--- @param h table
--- @param subject table|nil
--- @return boolean
function H.Push(h, subject)
    if type(subject) ~= "table" or H.Same(H.Current(h), subject) then return false end
    for i = #h.list, h.at + 1, -1 do h.list[i] = nil end
    h.list[#h.list + 1] = { kind = subject.kind, id = subject.id }
    while #h.list > h.limit do table.remove(h.list, 1) end
    h.at = #h.list
    return true
end

--- Whether there is a subject before the place.
--- @param h table
--- @return boolean
function H.CanBack(h) return h.at > 1 end

--- Whether there is a subject after the place.
--- @param h table
--- @return boolean
function H.CanForward(h) return h.at < #h.list end

--- Step back: the subject before the place, now the place, or nil at the start.
--- @param h table
--- @return table|nil
function H.Back(h)
    if not H.CanBack(h) then return nil end
    h.at = h.at - 1
    return h.list[h.at]
end

--- Step forward: the subject after the place, now the place, or nil at the end.
--- @param h table
--- @return table|nil
function H.Forward(h)
    if not H.CanForward(h) then return nil end
    h.at = h.at + 1
    return h.list[h.at]
end

--- Forget every subject.
--- @param h table
function H.Clear(h)
    h.list, h.at = {}, 0
end

--- How many subjects the history keeps now.
--- @param h table
--- @return number
function H.Count(h) return #h.list end
