local _, NS = ...
-- modules/ItemSearchWindowSearch.lua — the Item Search window's search (the left pane's matches),
-- moved out of modules/ItemSearchWindow.lua so the window stays under the 1500-line cap (PL-R-ItemSearch,
-- the perf and loads run). The window's header names what the search does (THE LEFT PANE); this file
-- holds its state: the box's text, the debounce, the matches and the items' Sort.
--
-- THE SEARCH. The matches run C.ITEM_SEARCH.DEBOUNCE seconds after the last key (ISW.SetQuery); Enter
-- runs them at once (ISW.SearchNow, ISW.ShowFirst); an emptied box empties them at once (ISW.Emptied).
-- Three groups are read: items (ISV.Matches over the reader's SearchItems), creatures and quests
-- (modules/ItemSearchBrowse.lua). The reads never load ForeverDB: ISV.Matches and BR read the reader
-- only while NS.ItemSearch.State() is "loaded".
--
-- The window reads this file's state through NS.ItemSearchWindowSearch (WS) at call time: the
-- note under the matches, the items' Sort, whether a debounce is pending (the fold stops it and its
-- expand runs the search; a close cancels it).

NS.ItemSearchWindow = NS.ItemSearchWindow or {}
NS.ItemSearchWindowSearch = NS.ItemSearchWindowSearch or {}
local ISW = NS.ItemSearchWindow
local WS  = NS.ItemSearchWindowSearch
local IS  = NS.ItemSearch
local ISV = NS.ItemSearchView
local BR  = NS.ItemSearchBrowse
local GR  = NS.ItemSearchGroups
local C   = NS.Constants

local Compat = NS.Compat
local WIN = C.ITEM_SEARCH.WINDOW

local query = ""            -- the search box's text as last typed
local searchTimer           -- the debounce
local matches = {}
local matchSort = "best"    -- the matches' Sort (spec §5.2), for the session
local groupsMemo = {}       -- ISW.Groups' sorted copies: { of = the matches, sorts, n, out }

local function setting(key, default)
    local v = NS.GetSetting("window." .. key)
    if v == nil then return default end
    return v
end

local function loadedDB()
    if IS.State() ~= "loaded" then return nil end
    return IS.Reader()
end

-- ForeverDB's state as the window words it (modules/ItemSearchWindow.lua's fdbState).
local function fdbState()
    local state = IS.State()
    if state == "failed" and IS.FailReason() == "missing" then return "missing" end
    return state
end

-- ── the window's reads (WS) ─────────────────────────────────────────────────────────────────

--- The box's text as last typed.
--- @return string
function WS.Query() return query end

--- Set the box's text without searching (`/is search <text>` sets it, then runs the search now).
--- @param t string|nil
function WS.SetText(t) query = type(t) == "string" and t or "" end

--- The note under the matches ("loading", "none", ...), or nil.
--- @return string|nil
function WS.Note() return matches.note end

--- The items' Sort ("best", "name" or "id").
--- @return string
function WS.SortMode() return matchSort end

--- A group's Sort: the items' is the "Matches" header's, the others' are kept by the groups.
--- @param group string
--- @return string
function WS.SortOf(group) return group == "items" and matchSort or GR.SortOf(group) end

--- Stop a pending debounce (a fold, a close, a hide). Answers whether one was pending.
--- @return boolean
function WS.Stop()
    if not searchTimer then return false end
    searchTimer:Cancel()
    searchTimer = nil
    return true
end

--- Whether a debounce is pending.
--- @return boolean
function WS.Pending() return searchTimer ~= nil end

-- Show the subject a match names (ONE BROWSER).
local function openSubject(kind, id)
    if kind == "npc" then return ISW.ShowCreature(id) end
    if kind == "quest" then return ISW.ShowQuest(id) end
    return ISW.ShowItem(id)
end
WS.Open = openSubject

-- ── the search ──────────────────────────────────────────────────────────────────────────────

local function runSearch()
    searchTimer = nil
    local db = loadedDB()
    local rows, note = {}, nil   -- window.searchItems off: the box lists no item (the Creatures page)
    if setting("searchItems", true) ~= false then
        rows, note = ISV.Matches(query, { state = fdbState(), db = db, clientItem = Compat.ItemInfoByID,
            limit = WIN.MATCHES })
    end
    local ctx = { state = fdbState(), db = db, limit = WIN.MATCHES, on = setting("searchNPCs", true) ~= false }
    local creatures = BR.Creatures(query, ctx)
    ctx.on = setting("searchQuests", true) ~= false
    matches = { rows = rows, note = note, creatures = creatures, quests = BR.Quests(query, ctx) }
    local q = ISV.Classify(query)
    if q.kind == "id" and not (rows[1] and rows[1].name) then Compat.RequestItem(q.id) end
    ISW.Refresh()
end

--- The search box's text changed: run the search DEBOUNCE seconds after the last change.
--- @param t string|nil
function ISW.SetQuery(t)
    query = type(t) == "string" and t or ""
    if searchTimer then searchTimer:Cancel() end
    searchTimer = C_Timer.NewTimer(C.ITEM_SEARCH.DEBOUNCE, runSearch)
end

--- Run the pending search now (Enter, the slash verb).
function ISW.SearchNow()
    if searchTimer then searchTimer:Cancel() end
    runSearch()
end

--- Run the pending search on the next frame (a cancelable handle, the debounce's own): the expand of a
--- folded window that stopped a search, so the unfold's frame never pays for it (PL-R-ItemSearch).
function ISW.SearchSoon()
    if searchTimer then searchTimer:Cancel() end
    searchTimer = C_Timer.NewTimer(0, runSearch)
end

--- The creature indexes' first build ended (modules/NPCSearch.lua): the last search runs again, so its
--- creature and quest groups are read from them; nothing while the box is empty, a search is pending
--- or the window is folded (its expand runs the search). Answers whether it ran (and so repainted).
--- @return boolean
function ISW.SearchAgain()
    local frame = ISW.Frame()
    if searchTimer or query == "" or (frame and frame._folded) then return false end
    runSearch()
    return true
end

--- Enter: run the search now and show its first match (in the Sort in force): the first item, else
--- the first creature, else the first quest.
function ISW.ShowFirst()
    ISW.SearchNow()
    local groups = ISW.Groups()
    for _, group in ipairs(BR.GROUPS) do
        local first = groups[group][1]
        if first then return openSubject(BR.KIND[group], first.id) end
    end
end

--- Test mode's set (modules/TestMode.lua): search `text` now (the canned reader's matches) and
--- show `itemID`.
--- @param text string
--- @param itemID number
function ISW.ShowTestSet(text, itemID)
    query = text or ""
    local frame = ISW.Frame()
    if frame and frame.searchBox then frame.searchBox:SetText(query) end
    ISW.SearchNow()
    if not (matches.rows and #matches.rows > 0) then
        -- An empty query lists nothing: the canned reader's whole set is the list.
        matches = { rows = {}, note = nil }
        for _, r in ipairs(IS.Reader().SearchItems("", WIN.MATCHES)) do
            matches.rows[#matches.rows + 1] = { id = r.id, name = r.name, quality = r.quality }
        end
    end
    matches.creatures, matches.quests = BR.Everything(IS.Reader(), WIN.MATCHES)
    groupsMemo.of = nil   -- filled in place: the sorted copies are made afresh   -- the canned creatures and quests
    ISW.ShowItem(itemID)
end

--- The box emptied (its clear mark, the last key deleted): the matches go at once, no debounce.
function ISW.Emptied()
    query = ""
    if searchTimer then searchTimer:Cancel(); searchTimer = nil end
    matches = {}
    ISW.Refresh()
end

--- Clear: empty the box and the matches (test mode's end).
function ISW.Clear()
    local frame = ISW.Frame()
    if frame and frame.searchBox then frame.searchBox:SetText("") end
    ISW.Emptied()
end

--- The item matches the list shows now: `{ rows, note }` (a copy of the rows, in the Sort in force).
--- @return table
function ISW.Matches()
    return { rows = ISV.SortMatches(matches.rows or {}, matchSort), note = matches.note }
end

--- Every group the list shows now, `{ items, creatures, quests }`, each a copy in its Sort (ONE BROWSER).
--- @return table
function ISW.Groups()
    local sorts = WS.SortOf("items") .. "|" .. WS.SortOf("creatures") .. "|" .. WS.SortOf("quests")
    -- the sorted copies kept until the matches or a group's sort change (a repaint sorts nothing)
    if groupsMemo.of == matches and groupsMemo.sorts == sorts and groupsMemo.n == #(matches.rows or {}) then
        return groupsMemo.out
    end
    local out = {}
    for _, group in ipairs(BR.GROUPS) do
        out[group] = ISV.SortMatches(matches[group == "items" and "rows" or group] or {}, WS.SortOf(group))
    end
    groupsMemo.of, groupsMemo.sorts, groupsMemo.n, groupsMemo.out = matches, sorts, #(matches.rows or {}), out
    return out
end

--- Sort the matches (spec §5.2): "best", "name" or "id"; for the session. `group` ("items", "creatures"
--- or "quests") sorts that group alone; nil (the "Matches" header's mark) sorts them all.
--- @param mode string
--- @param group string|nil
function ISW.SortMatches(mode, group)
    mode = ISV.MATCH_SORT_LABEL[mode] and mode or "best"
    if group == nil or group == "items" then matchSort = mode end
    if group ~= "items" then
        for _, g in ipairs({ "creatures", "quests" }) do
            if group == nil or group == g then GR.SetSort(g, mode) end
        end
    end
    ISW.Refresh()
end
