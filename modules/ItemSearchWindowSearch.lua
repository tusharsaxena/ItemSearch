local _, NS = ...
-- modules/ItemSearchWindowSearch.lua — the Item Search window's search (the left pane's matches),
-- moved out of modules/ItemSearchWindow.lua so the window stays under the 1500-line cap (PL-R-ItemSearch,
-- the perf and loads run). The window's header names what the search does (THE LEFT PANE); this file
-- holds its state: the box's text, the debounce, the matches and the items' Sort.
--
-- THE SEARCH. The matches run C.ITEM_SEARCH.DEBOUNCE seconds after the last key (ISW.SetQuery); Enter
-- runs them at once (ISW.SearchNow, ISW.ShowFirst); an emptied box empties them at once (ISW.Emptied).
-- Three groups are read, one per search tab (R6, LibKa0s#156; Ka0sAddonsCommonTasks
-- docs/2026-12-21-IS_REDESIGN_LK140/03_SPEC.md §3.2): items (ISV.Matches over the reader's SearchItems),
-- creatures and quests (modules/ItemSearchBrowse.lua). The reads never load ForeverDB: ISV.Matches and
-- BR read the reader only while NS.ItemSearch.State() is "loaded".
--
-- ONE TAB A KEYSTROKE. A typed search (the debounce, the fold's kept search, the index's search again)
-- runs the open tab's search alone in its frame; the other tabs' searches follow, one a frame (a
-- cancelable next-frame handle), so a keystroke's frame stays inside the 16 ms budget, and each fills
-- its tab's count. A deliberate search (Enter, `/is search`, a Search finds switch) runs all three at
-- once. A click on a tab whose search has not run yet runs it then.
--
-- WHICH TAB (NS.ItemSearchBrowse.PickTab). On a new query the open tab stays while it has rows (or
-- while its index is still building), else the first tab in order with rows opens, once the searches
-- before it ran. A tab the player clicks holds for that query. The open tab is kept for the session
-- (NS.ItemSearchGroups.OpenTab).
--
-- INDEXING. Once Item Search steps ForeverDB's indexes, a search typed before its tab's index is built
-- finds nothing yet: the list says "Indexing..." (the library's IndexReady answers `false, "pending"`)
-- and the creature stepper (modules/NPCSearch.lua) runs the search again once the index is ready
-- (WS.IndexStep), while the window is shown; an index ready while it was closed is searched on the
-- next open, the frame after (WS.Shown).
--
-- The window reads this file's state through NS.ItemSearchWindowSearch (WS) at call time: the
-- notes under the matches, the tabs' counts, each tab's Sort, whether a search is pending (the fold
-- stops it and its expand runs the search; a close cancels it).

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
local deferTimer            -- the other tabs' searches, one a frame (ONE TAB A KEYSTROKE)
local pickedFor             -- the query the open tab was picked for (WHICH TAB)
local matches = {}          -- { query, rows, note, creatures, quests, ran = {}, notes = {} }
local matchSort = "best"    -- the matches' Sort (spec §5.2), for the session
local groupsMemo = {}       -- ISW.Groups' sorted copies: { of = the matches, sorts, n, out }

-- Each group's Search finds switch (the Creatures page).
local SWITCH = { items = "searchItems", creatures = "searchNPCs", quests = "searchQuests" }

local function setting(key, default)
    local v = NS.GetSetting("window." .. key)
    if v == nil then return default end
    return v
end

local function on(group) return setting(SWITCH[group], true) ~= false end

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

--- The items' note ("loading", "none", "indexing", ...), or nil.
--- @return string|nil
function WS.Note() return matches.note end

local function rowsOf(group) return matches[group == "items" and "rows" or group] end

--- A tab's note under the matches (ISV.NoteText's words), or nil.
--- @param group string
--- @return string|nil
function WS.NoteOf(group)
    if group == "items" then return matches.note end
    return matches.notes and matches.notes[group] or nil
end

--- Each tab's count for the strip: its rows once its search ran, nil before (and while the box is empty
--- and it lists nothing), false while its Search finds switch is off.
--- @return table
function WS.Counts()
    local out, ran = {}, matches.ran or {}
    for _, group in ipairs(BR.GROUPS) do
        if not on(group) then
            out[group] = false
        elseif ran[group] then
            local n = #(rowsOf(group) or {})
            if n > 0 or query ~= "" then out[group] = n end
        end
    end
    return out
end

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
    local had = searchTimer ~= nil or deferTimer ~= nil
    if searchTimer then searchTimer:Cancel(); searchTimer = nil end
    if deferTimer then deferTimer:Cancel(); deferTimer = nil end
    return had
end

--- Whether a debounce, or a tab's later search, is pending.
--- @return boolean
function WS.Pending() return searchTimer ~= nil or deferTimer ~= nil end

-- Show the subject a match names (ONE BROWSER).
local function openSubject(kind, id)
    if kind == "npc" then return ISW.ShowCreature(id) end
    if kind == "quest" then return ISW.ShowQuest(id) end
    return ISW.ShowItem(id)
end
WS.Open = openSubject

-- ── the search ──────────────────────────────────────────────────────────────────────────────

-- One group's search into `m` (a matches table being built): its rows and its note.
local function searchGroup(m, group)
    local db, state = loadedDB(), fdbState()
    m.ran[group] = true
    if group == "items" then
        local rows, note = {}, nil   -- window.searchItems off: the box lists no item (the Creatures page)
        if on("items") then
            rows, note = ISV.Matches(query, { state = state, db = db, clientItem = Compat.ItemInfoByID,
                limit = WIN.MATCHES })
            if note == "none" and BR.Indexing(db, "items") then note = "indexing" end
        end
        m.rows, m.note = rows, note
        local q = ISV.Classify(query)
        if q.kind == "id" and not (rows[1] and rows[1].name) then Compat.RequestItem(q.id) end
        return
    end
    local ctx = { state = state, db = db, limit = WIN.MATCHES, on = on(group) }
    local rows = group == "creatures" and BR.Creatures(query, ctx) or BR.Quests(query, ctx)
    m[group] = rows
    ctx.indexing = #rows == 0 and BR.Indexing(db, group)
    m.notes[group] = BR.GroupNote(group, rows, query, ctx)
end

-- A copy of the matches to fill one more group into (a new table: ISW.Groups' memo and the left
-- pane's stamp see a change by identity).
local function copyMatches()
    local m = { ran = {}, notes = {} }
    for k, v in pairs(matches) do m[k] = v end
    m.ran, m.notes = {}, {}
    for k, v in pairs(matches.ran or {}) do m.ran[k] = v end
    for k, v in pairs(matches.notes or {}) do m.notes[k] = v end
    return m
end

-- WHICH TAB: on a new query, open the tab NS.ItemSearchBrowse.PickTab names, once it can say.
local function pick()
    if query == "" or pickedFor == query then return end
    local holding = {}
    for _, group in ipairs(BR.GROUPS) do holding[group] = WS.NoteOf(group) == "indexing" end
    local tab = BR.PickTab(GR.OpenTab(), WS.Counts(), holding)
    if tab then
        GR.SetOpenTab(tab)
        pickedFor = query
    end
end

-- The next group whose search has not run (switched-off groups never run).
local function nextGroup()
    local ran = matches.ran or {}
    for _, group in ipairs(BR.GROUPS) do
        if on(group) and not ran[group] then return group end
    end
end

local deferStep
local function armDefer()
    if deferTimer then deferTimer:Cancel() end
    deferTimer = nextGroup() and C_Timer.NewTimer(0, deferStep) or nil
end

-- One later tab's search (ONE TAB A KEYSTROKE), then the next frame's.
deferStep = function()
    deferTimer = nil
    local group = nextGroup()
    if not group then return end
    local open = GR.OpenTab()
    local m = copyMatches()
    searchGroup(m, group)
    matches = m
    pick()
    armDefer()
    -- a tab out of view: its count alone moves (the list is the open tab's, unchanged)
    local f = ISW.Frame()
    if group ~= open and GR.OpenTab() == open and f and f:IsShown() and not f._folded then
        return GR.PaintTabs(f, WS.Counts())
    end
    ISW.RefreshMatches()
end

-- Run the search: the open tab's alone (the other tabs' follow, a frame each), or `all` at once.
local function runSearch(all)
    searchTimer = nil
    if deferTimer then deferTimer:Cancel(); deferTimer = nil end
    matches = { query = query, ran = {}, notes = {} }
    if not on(GR.OpenTab()) then   -- the open tab's search switched off: the first tab still on opens
        for _, group in ipairs(BR.GROUPS) do
            if on(group) then GR.SetOpenTab(group); break end
        end
    end
    if all then
        for _, group in ipairs(BR.GROUPS) do searchGroup(matches, group) end
    else
        searchGroup(matches, GR.OpenTab())
    end
    pick()
    if not all then armDefer() end
    local open = GR.OpenTab()
    local frame = ISW.Frame()
    NS.Debug("SEARCH", "search %q (%s): open tab %s, %d row(s), note %s; window %s", query,
        all and "every tab" or "open tab", tostring(open), #(rowsOf(open) or {}), tostring(WS.NoteOf(open)),
        not frame and "not built" or frame._folded and "folded" or frame:IsShown() and "shown" or "hidden")
    ISW.RefreshMatches()
end

--- The search box's text changed: run the search DEBOUNCE seconds after the last change. The last
--- query's later tab searches are dropped: they would search the new text into the old text's matches
--- and pick the new query's tab from them (IR-IS-REV).
--- @param t string|nil
function ISW.SetQuery(t)
    query = type(t) == "string" and t or ""
    if searchTimer then searchTimer:Cancel() end
    if deferTimer then deferTimer:Cancel(); deferTimer = nil end
    searchTimer = C_Timer.NewTimer(C.ITEM_SEARCH.DEBOUNCE, function() runSearch(false) end)
    NS.Debug("SEARCH", "typed %q: its search runs in %.2f s", query, C.ITEM_SEARCH.DEBOUNCE)
end

--- Run the pending search now, every tab's (Enter, the slash verb, a Search finds switch).
function ISW.SearchNow()
    if searchTimer then searchTimer:Cancel() end
    runSearch(true)
end

--- Run the pending search on the next frame (a cancelable handle, the debounce's own): the expand of a
--- folded window that stopped a search, so the unfold's frame never pays for it (PL-R-ItemSearch).
function ISW.SearchSoon()
    if searchTimer then searchTimer:Cancel() end
    searchTimer = C_Timer.NewTimer(0, function() runSearch(false) end)
end

--- The creature indexes' first build ended (modules/NPCSearch.lua), or the index a tab waits on is
--- ready (WS.IndexStep): the last search runs again, so its tabs are read from the indexes; nothing
--- while the box is empty, a search is pending or the window is folded (its expand runs the search).
--- Answers whether it ran (and so repainted).
--- @return boolean
function ISW.SearchAgain()
    local frame = ISW.Frame()
    if searchTimer or query == "" or (frame and frame._folded) then return false end
    runSearch(false)
    return true
end

--- After each step of the stepped index build (modules/NPCSearch.lua): a tab that said "Indexing..."
--- whose index is now ready runs the search again (INDEXING). Answers whether it ran. A plain read
--- unless a tab waits. Nothing while the window is closed (stepped work stops with it): the next open
--- runs the search (WS.Shown).
--- @return boolean
function WS.IndexStep()
    if not ISW.IsShown() then return false end
    local db
    for _, group in ipairs(BR.GROUPS) do
        if WS.NoteOf(group) == "indexing" then
            db = db or loadedDB()
            if not BR.Indexing(db, group) then return ISW.SearchAgain() end
        end
    end
    return false
end

--- The window opened (ISW.Open, a subject's show): a tab that said "Indexing..." whose index was built
--- while the window was closed searches again, the frame after (ISW.SearchSoon). A plain read unless a
--- tab waits. Answers whether a search was armed.
--- @return boolean
function WS.Shown()
    if searchTimer or query == "" then return false end
    local db
    for _, group in ipairs(BR.GROUPS) do
        if WS.NoteOf(group) == "indexing" then
            db = db or loadedDB()
            if not BR.Indexing(db, group) then
                ISW.SearchSoon()
                return true
            end
        end
    end
    return false
end

--- A search tab's click: open it for the session (it holds for this query), its search run now if it
--- has not run.
--- @param group string
function WS.OpenTab(group)
    if not BR.KIND[group] then return end
    GR.SetOpenTab(group)
    if query ~= "" then pickedFor = query end
    if query ~= "" and matches.ran and not matches.ran[group] and on(group) and not searchTimer then
        local m = copyMatches()
        searchGroup(m, group)
        matches = m
        armDefer()
    end
    ISW.RefreshMatches()
end

--- Enter: run the search now and show the first row of the open tab (in its Sort), the tab a new
--- query picks (WHICH TAB).
function ISW.ShowFirst()
    ISW.SearchNow()
    local group = GR.OpenTab()
    local first = ISW.Groups()[group][1]
    if first then return openSubject(BR.KIND[group], first.id) end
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
        matches.rows, matches.note = {}, nil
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
    WS.Stop()
    pickedFor = nil
    matches = {}
    ISW.RefreshMatches()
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

--- Every group's matches now, `{ items, creatures, quests }`, each a copy in its Sort (ONE BROWSER); the
--- list shows the open tab's.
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
--- or "quests", the "Matches" header's mark passes the open tab) sorts that group alone; nil sorts them all.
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
