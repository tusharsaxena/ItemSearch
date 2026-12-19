local addonName, NS = ...
-- modules/ItemSearchWindow.lua — the Item Search window (DropWatcher#17, Item Search spec §4.5; Item
-- Search feedback spec §5; mockups V2Window and V2Tabs): the frame edge over the pure halves,
-- modules/ItemSearchView.lua (the search and the header), modules/ItemSearchCells.lua (each tab's
-- rows) and modules/ItemSearchTabs.lua (the tabs, columns, filters and sorts), drawn through
-- modules/ItemSearchGrid.lua's headers, tables and match rows. Moved from Ka0s Drop Watcher
-- (DropWatcher#19); NS.Window (modules/Window.lua) is the one surface every opener calls.
--
-- THE WINDOW (feedback spec §5.1). A non-secure standalone window (standalone-windows): the skin's
-- shell and title band (NS.ApplySkin, NS.Skin.Shell, NS.Skin.Header), the brand as its title in the
-- title font (GameFontNormal through NS.Skin.TitleBar), the title bar's marks lock · minimize · settings ·
-- close (the library's HeaderButtons; the lock is the `locked` Master control, which holds the title-bar
-- drag; the minimize mark folds the window to its title bar, THE FOLD below), the test strip docked under the title bar while test mode is on (the body moves down by
-- its offset, `f.top`), the library's footer with ForeverDB's state alone (no key hint, W2), Escape
-- (UISpecialFrames), raised on a click (SetToplevel), clamped to the screen, at the Master
-- controls' scale and opacity. It is resizable from the footer's corner grip
-- (NS.MakeResizable, W14): C.ITEM_SEARCH.WINDOW's MIN_W x MIN_H at least, the screen at most,
-- WIDTH x HEIGHT by default; the size is saved with the position (window.size, .point)
-- and the panes reflow to it, the tables' flex columns taking the room (spec §5.4). It is NOT a
-- companion (its key opens it on its own and it keeps a saved position), so it carries the gear.
--
-- ONE TABLE FONT (W3). Every row, cell and match is drawn at one row height in the skin's table face
-- (NS.Rows.Metrics, modules/Chrome.lua); the headers' and the column labels' text is
-- GameFontNormalSmall in `list.header.text`; the item header's name is GameFontNormal in the skin's
-- face, its line the small template, never GameFontNormalLarge.
--
-- THE LEFT PANE (spec §5.2). The search box (the library's, NS.MakeSearchBox, or a plain edit box
-- without it) and Clear (a flat button, its label centered: no mark beside it, W6); the matches,
-- run C.ITEM_SEARCH.DEBOUNCE seconds after the last key (Enter shows the first match at once),
-- under a "Matches · n" section header with a Sort mark (Best match, Name, Item id). Each match row
-- is ISG.MatchRow: striped, washed under the pointer, the selected look on the item the right pane
-- shows (W5), its game tooltip on hover, a shift-click linking it (W7). Recent searches are gone
-- (W4): no list, no store, no setting. Under the matches, while you hold the item
-- shown (bags or bank), the verdict panel (modules/ItemSearchVerdictPanel.lua, round 4 addendum A1,
-- R4-DW-11): the tooltip's badge and the score's breakdown; the Matches list shrinks to make room
-- and takes the full height again when it hides.
--
-- THE RIGHT PANE (spec §5.3). The item header (icon, name in its quality color, the line, and a dim
-- "Shift-click the name or icon to link it"): hovering the icon or the name shows the item's game
-- tooltip, a shift-click on either links it in chat (W7; the Link in chat button and its code are
-- gone). The ForeverDB notice while it is not loaded. Then the tab strip: the skin's tab look
-- (NS.Skin.Tab, NS.Skin.SetTabSelection; without the library its own underline), a tab per section with rows in TABS.ORDER, each label with its count (Crafting's
-- filtered count, the whole count dim beside it). The tab shown is the last one picked
-- (window.tab) when the item has it, else the first. Under the strip the tab's section
-- header (its title and count, the sort in force, Filter · Sort · Reset; Crafting's My professions
-- chip) and its table. Each tab's view state (its sort and filters, TABS' state) lives for the
-- session and is never saved (spec §5.5).
--
-- THE FOLD (MIN-IS, the M6 minimize rollout; standalone-windows, WowAddonStandards#31). The stock
-- minimize mark (HeaderButtons `spec.minimize`) and one LibKa0s-Widgets-1.0 `Fold`: folded, the window
-- is its title bar alone (the body, the test strip, the footer and its grip hidden; what was shown comes
-- back on expand). The state is `window.minimized`, stored in the profile like the lock and written here
-- alone; a fold never writes the saved size or point (the fold's own SetHeight, never onResizeStop), and
-- the title bar stays put (the window is pinned by its top-left first). Folded, nothing repaints the
-- hidden body: ISW.Refresh paints nothing, and the search debounce and the retry chain stop; an expand
-- runs a search the fold stopped and repaints. Folded in test mode, the fold's marker (WidgetsHeader 6,
-- `spec.marker`, FF-3) shows the mode's word after the title in the strip's amber, the marker the hidden
-- strip was (preview-mode, *A minimized window keeps a marker*), and keeps the strip hidden; expanded,
-- the word goes and ISW.Refresh shows the strip again. Showing an item or searching for text expands it; a bare
-- open keeps the stored state. No secure children, so it folds in combat. Without the library's Fold
-- (or with no library) there is no mark and the window never folds.
--
-- THE FADE (FF-2, LibKa0s#98; standalone-windows). The window opens and closes through LibKa0s-Widgets-1.0's
-- fader (core/WidgetsSetup.lua NS.FadeShow / NS.FadeHide, this addon's owner): it fades in to its opacity
-- (the `alpha` Master control, the fader's resting alpha, so applyLook tells the fader rather than calling
-- SetAlpha) and out before the real Hide, with the General > Window tab's switch and durations.
-- ISW.IsShown is the logical state, so a toggle during a fade-out reverses it. Escape (UISpecialFrames)
-- still hides at once. Every show of the window goes through NS.FadeShow: a plain Show during a
-- fade-out would be hidden by that fade's end. The fold's body parts are not displays and never fade.
--
-- READS NEVER LOAD (spec §2). Every ForeverDB read goes through NS.ItemSearch.Get or the reader only
-- while NS.ItemSearch.State() is "loaded".
--
-- ONE BROWSER (NPC Search, ItemSearch#10, NS-IS-03; the run's spec §5). The right pane's subject is an
-- item, a creature or a quest (`subject`, `{ kind, id }`; `shownItem` is the item while it is one). Every
-- show is pushed on a session history of 50 (NS.ItemSearchHistory) that the title bar's back and
-- forward marks walk (modules/ItemSearchSubject.lua, which also draws the creature and quest pane).
-- The search box finds items as before, and creatures and quests too (window.searchNPCs,
-- window.searchQuests; modules/ItemSearchBrowse.lua), laid out in groups by modules/ItemSearchGroups.lua.
-- A creature source row (Drops from, Sold by, Skinned from) opens that creature.

NS.ItemSearchWindow = NS.ItemSearchWindow or {}
local ISW  = NS.ItemSearchWindow
local IS   = NS.ItemSearch
local ISV  = NS.ItemSearchView
local ISC  = NS.ItemSearchCells
local TABS = NS.ItemSearchTabs
local ISG  = NS.ItemSearchGrid
local HIST = NS.ItemSearchHistory
local BR   = NS.ItemSearchBrowse
local GR   = NS.ItemSearchGroups
local SP   = NS.ItemSearchSubject
local C    = NS.Constants
local L    = NS.L

local Compat = NS.Compat
local Perf, PerfParent = NS.Perf, NS.PerfParent   -- load-time upvalues (performance-§2; core/PerfSetup.lua)
local WIN = C.ITEM_SEARCH.WINDOW
local K   = C.WINDOW

local frame                 -- built on the first open
local shownItem             -- the item the detail pane shows
local subject               -- what the right pane shows, `{ kind, id }` (ONE BROWSER), or nil
local history = HIST.New()  -- the subjects shown this session, for back and forward
local query = ""            -- the search box's text as last typed
local searchTimer           -- the debounce
local retryTimer            -- an uncached item's next read (retryUncached)
local retries = 0           -- repaints asked for an item the client is still loading
local retryGen = 0          -- moves on each hide, so a retry chain started before it stops (review F-008)
local matches = {}
local matchSort = "best"    -- the matches' Sort (spec §5.2), for the session
local views = {}            -- [tab] = TABS' view state, for the session (spec §5.5: never saved)
local shownTab              -- the tab on screen now
-- The last ISC.Build (the item, its facts and its rows), kept for a VIEW-ONLY repaint: a corner drag,
-- a sort or filter click, Reset or a tab pick changes only how the rows are shown, so it re-lays
-- the table from these rows instead of reading the facts and ranking every section again (the
-- feedback review's resize finding). Every other repaint builds afresh and replaces them.
local lastBuild = { item = nil, facts = nil, rows = nil }
local viewOnly = false      -- the next ISW.Refresh may reuse lastBuild (repaintView sets it)
local pendingSearch = false -- a fold stopped the search debounce: the expand runs it (THE FOLD)
local retryUncached         -- defined under "showing an item"; the expand restarts the chain

local function TM() return NS.TipMarks end
local function VP() return NS.ItemSearchVerdictPanel end
local function WP() return NS.ItemSearchWaypoint end

-- ── settings ────────────────────────────────────────────────────────────────────────────────

local function setting(key, default)
    local v = NS.GetSetting("window." .. key)
    if v == nil then return default end
    return v
end

--- The window's settings, read now (every key under window).
--- @return table { barFromSkin, barClassColor, barColor, pins }
function ISW.Options()
    return {
        barFromSkin = setting("barFromSkin", true) ~= false, barClassColor = setting("barClassColor", false) == true,
        barColor = setting("barColor"),
        pins = setting("pins", true) ~= false,
    }
end

--- Whether the window can open now: WoW Forever, and its switch on.
--- @return boolean
function ISW.Available()
    return IS.Enabled() and NS.GetSetting("window.enabled") ~= false
end

local function geometry()
    local db = NS.db
    local p = db and db.profile
    if type(p) ~= "table" then return {} end
    if type(p.window) ~= "table" then p.window = {} end
    return p.window
end

-- ── the view's context ──────────────────────────────────────────────────────────────────────

local function loadedDB()
    if IS.State() ~= "loaded" then return nil end
    return IS.Reader()
end

-- ForeverDB's state as the window words it: a load that failed because the addon is missing is
-- "missing" (spec §1's line), not "failed".
local function fdbState()
    local state = IS.State()
    if state == "failed" and IS.FailReason() == "missing" then return "missing" end
    return state
end

local function itemOf(id)
    local db = loadedDB()
    local it = db and db.Item(id) or nil
    if type(it) ~= "table" then it = Compat.ItemInfoByID(id) end
    return it
end

-- The cells' context (modules/ItemSearchCells.lua's header): ForeverDB's reads only once loaded.
local function cellsContext()
    local db = loadedDB()
    return {
        spots = db and db.Spots or nil, mapName = Compat.MapName, npc = db and db.NPC or nil,
        object = db and db.Object or nil, quest = db and db.Quest or nil, item = itemOf,
        profession = NS.ItemSearchTip.ProfessionName, coin = Compat.CoinText, dateText = Compat.DateText,
        facts = IS.Get,   -- a not-known recipe's recipe item, for where it is learned (ISR3-DW-08)
    }
end

local function headerContext()
    return { qualityName = Compat.QualityName, classNames = Compat.ItemClassNames }
end

-- ── colors ──────────────────────────────────────────────────────────────────────────────────

-- The drop chance bars (IS-18, options-ui-§17): the player's class color while Use class color is on
-- and it resolves, else the skin's accent while Use the skin's color is on, else the swatch; the
-- swatch's opacity under every mode. One resolver, the library's (NS.FollowColor, core/CoreSetup.lua).
local function barColor(o)
    local stored = type(o.barColor) == "table" and o.barColor or C.TONE.mutedGold
    local r, g, b, a = NS.FollowColor(stored, o.barClassColor, "player", o.barFromSkin, NS.SkinColor, "text.accent")
    return r, g, b, a
end
ISW.BarColor = barColor   -- the creature and quest tabs' bars too (modules/NPCSearchPane.lua)

local function toneRGB(tone)
    local t = C.TONE[tone] or C.TONE.plain
    return t.r, t.g, t.b
end

-- A quest row's mark: the tooltip's own, in the game's style and at its size (round 3 spec §4.2,
-- item 13).
local function questMark(status)
    return NS.ItemSearchTip.QuestMark(status, C.ITEM_SEARCH.MARK_SIZE)
end

-- ── the view states ─────────────────────────────────────────────────────────────────────────

local function stateOf(tab)
    if not views[tab] then views[tab] = TABS.DefaultState(tab, IS.ViewDefaults()) end
    return views[tab]
end

-- Repaint how the rows are shown, from the last build (see lastBuild).
local function repaintView()
    viewOnly = true
    ISW.Refresh()
end

--- A tab's view state now (its sort and filters; the default until a click moves it).
--- @param tab string
--- @return table
function ISW.ViewState(tab) return stateOf(tab) end

--- Sort tab `tab` by column `key` (a click on its label: the same column flips) or "best".
--- @param tab string
--- @param key string
function ISW.SortBy(tab, key)
    local st = stateOf(tab)
    st.sort = TABS.NextSort(tab, st.sort, key)
    repaintView()
end

--- Turn one of tab `tab`'s filters (spec §5.5) on or off (`on` nil flips it). View only, not saved.
--- @param tab string
--- @param key string
--- @param on boolean|nil
function ISW.SetFilter(tab, key, on)
    local st = stateOf(tab)
    if on == nil then on = st.filters[key] ~= true end
    st.filters[key] = on == true
    repaintView()
end

--- Reset tab `tab`: Best for you, every filter at its default.
--- @param tab string
function ISW.ResetView(tab)
    views[tab] = nil
    repaintView()
end

--- The "Only professions you know" setting moved (spec §4: the Crafting tab starts filtered by it):
--- the tab's filter follows the setting again, then the window repaints as for any setting.
function ISW.FollowProfessionsSetting()
    if views.crafting then views.crafting.filters.mine = IS.MyProfessionsOnly() end
    ISW.ApplySettings()
end

--- The "Hide the other faction's vendors" setting moved (R4-DW-08): the Sold by tab's "Only my
--- faction" follows the setting again, then the window repaints as for any setting.
function ISW.FollowFactionSetting()
    if views.vendors then views.vendors.filters.faction = IS.HideOtherFaction() end
    ISW.ApplySettings()
end

--- The tab picked last (kept per profile), or nil.
--- @return string|nil
function ISW.PickedTab() return geometry().tab end

--- Show tab `key` and remember it as the one picked last.
--- @param key string
function ISW.SelectTab(key)
    geometry().tab = key
    repaintView()
end

--- The tab on screen now, or nil.
--- @return string|nil
function ISW.ShownTab() return shownTab end

-- ── building: the title bar ─────────────────────────────────────────────────────────────────

-- The stored fold state (THE FOLD); a profile from before it has none, so it starts expanded.
local function isFolded() return geometry().minimized == true end

-- `v` as a screen coordinate: a finite number that is not a secret, else nil.
local function coord(v)
    if type(issecretvalue) == "function" and issecretvalue(v) then return nil end
    if type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then return nil end
    return v
end

-- Pin the window by its top-left where it already is, so a fold or an expand changes the height under
-- the title bar and never moves it (a centered anchor would). Writes nothing to the profile.
local function pinTopLeft(f)
    local l, t = coord(f:GetLeft()), coord(f:GetTop())
    if not (l and t) then return end
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", l, t)
end

local function savePoint()
    -- Folded, the point is saved by the top-left the player dropped it at, so the expanded window
    -- hangs from the same title bar (an anchor read off the folded height would not).
    if frame._folded then
        local l, t = coord(frame:GetLeft()), coord(frame:GetTop())
        if l and t then
            geometry().point = { "TOPLEFT", "BOTTOMLEFT", l, t }
            return
        end
    end
    local point, _, relativePoint, x, y = frame:GetPoint(1)
    if point then geometry().point = { point, relativePoint, x, y } end
end

local function applyPoint()
    local pt = geometry().point
    frame:ClearAllPoints()
    if type(pt) == "table" and type(pt[1]) == "string" then
        frame:SetPoint(pt[1], UIParent, pt[2] or pt[1], tonumber(pt[3]) or 0, tonumber(pt[4]) or 0)
    else
        frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    end
end

-- The saved size, at least the minimum (no saved size: the default).
local function savedSize()
    local s = geometry().size
    local w = type(s) == "table" and tonumber(s[1]) or WIN.WIDTH
    local h = type(s) == "table" and tonumber(s[2]) or WIN.HEIGHT
    return math.max(WIN.MIN_W, w), math.max(WIN.MIN_H, h)
end

local function applySize()
    local w, h = savedSize()
    frame:SetSize(w, h)
    frame._w, frame._h = w, h
end

-- The window's width now: the frame's, else the size it was given.
local function width()
    local w = frame and frame:GetWidth() or 0
    if type(w) ~= "number" or w <= 0 then w = frame and frame._w or WIN.WIDTH end
    return w
end

-- What a centered title keeps clear of at each edge, the table S.TitleBar's `place` is given.
local TITLE_PLACE = { left = SP.NavWidth(), right = 8 }

--- The header's lock mark: the same seam `/is lock`, `/is unlock` and the launcher's Locked write.
local function toggleLock()
    NS.SetByPath("locked", not NS.GetSetting("locked"))
end

-- The title-bar marks (standalone-windows, *Title-bar controls*): lock · minimize · settings · close, the
-- library's HeaderButtons (the settings mark opens this addon's panel, the launcher's opener; the
-- minimize mark is the stock one, its face read from the stored state and turned by THE FOLD's onFold
-- on a change only). With no library, a plain close through the one wrapper and no other mark.
local function buildMarks(f, bar)
    local hb = NS.Widgets.HeaderButtons(bar, {
        owner = addonName, frame = f, point = "RIGHT", y = 0,
        makeClose = NS.MakeCloseButton, close = function() ISW.Close() end,
        settingsTip = L["Open the settings panel"],
        extras = {
            { key = "lock", icon = "lock", glyph = "L", onClick = toggleLock,
              tip = L["Lock or unlock the window"] },
        },
        minimize = { get = isFolded, onClick = function() ISW.ToggleFold() end },
    })
    if not hb then
        local close = NS.MakeCloseButton(bar, function() ISW.Close() end)
        if close then close:SetPoint("RIGHT", bar, "RIGHT", -6, 0) end
        hb = { close = close, extras = {}, right = {}, order = { "close" } }
    end
    f.headerButtons, f.lockButton, f.closeButton, f.settingsButton = hb, hb.extras.lock, hb.close, hb.settings
    f.minimizeButton = hb.minimize
    local level = f:GetFrameLevel() + C.LAYERS.LEVEL.CHROME
    for _, e in ipairs(hb.right or {}) do e.frame:SetFrameLevel(level) end
end

local function buildTitle(f)
    local bar = CreateFrame("Frame", nil, f)
    bar:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
    bar:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -1)
    bar:SetHeight(K.TITLE_H)
    bar:EnableMouse(true)
    bar:RegisterForDrag("LeftButton")
    -- A locked window does not move (the `locked` setting, the lock mark, `/is lock`).
    bar:SetScript("OnDragStart", function()
        if NS.GetSetting("locked") == true then return end
        f:StartMoving()
    end)
    bar:SetScript("OnDragStop", function()
        f:StopMovingOrSizing()
        savePoint()
    end)
    f.titleBar = bar
    f.title = bar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    f.title:SetPoint("CENTER", bar, "CENTER", 0, 0)
    f.title:SetText(C.BRAND_SHORT)
    NS.Skin.TitleBar(bar, { text = f.title, place = TITLE_PLACE })
    buildMarks(f, bar)
    SP.BuildNav(f, bar, { back = function() ISW.Back() end, forward = function() ISW.Forward() end,
        peek = function(step) return history.list[history.at + step] end })
    -- Where the body starts: directly under the title bar, or under the test strip while it shows
    -- (the strip's BodyOffset, told through onOffset). Every body anchor hangs from it.
    f.top = CreateFrame("Frame", nil, f)
    f.top:SetHeight(1)
    local function placeTop(offset)
        f.top:ClearAllPoints()
        f.top:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", 0, -(offset or 0))
        f.top:SetPoint("TOPRIGHT", bar, "BOTTOMRIGHT", 0, -(offset or 0))
    end
    placeTop(0)
    -- The test-mode marker (preview-mode): a localized text band, readable without hovering, docked
    -- by the library directly under the title bar, full width; its menu ends test mode.
    f.strip = NS.Widgets.TestStrip(f, {
        text  = L["Test mode: the window shows sample items, without ForeverDB."],
        owner = addonName, icon = NS.Icon("info"),
        onEnd = function() NS.ToggleTestMode() end,
        dock = "title", titleBar = bar, window = f,
        onOffset = function(offset) placeTop(offset) end,
    })
    if f.strip then
        f.strip:SetFrameLevel(f:GetFrameLevel() + C.LAYERS.LEVEL.OVERLAY)
        f.strip:Hide()
    end
end

-- ── building: the left pane ─────────────────────────────────────────────────────────────────

local function fallbackBox(parent, w)
    local box = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    box:SetSize(w, K.CONTROL_H)
    box:SetAutoFocus(false)
    box:SetScript("OnTextChanged", function(self) ISW.SetQuery(self:GetText()) end)
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    return box
end

local function buildSearch(f)
    local w = WIN.LEFT_W - 64
    local box = NS.MakeSearchBox(f, w, { hint = L["Item name or id"], onChange = function(t) ISW.SetQuery(t) end })
    box = box or fallbackBox(f, w)
    box:HookScript("OnEnterPressed", function() ISW.ShowFirst() end)
    box:SetPoint("TOPLEFT", f.top, "BOTTOMLEFT", K.INSET, -8)
    f.searchBox = box
    f.clearButton = NS.Chrome.TextButton(f, 56, nil, L["Clear"], function() ISW.Clear() end)
    -- No mark: the label sits in the button's center (W6), not nudged past an empty mark slot.
    NS.Chrome.SetButtonMark(f.clearButton, L["Clear"], nil)
    f.clearButton:SetPoint("LEFT", box, "RIGHT", 6, 0)
    NS.Chrome.AttachTooltip(f.clearButton, function()
        return L["Clear"], TM().Row(L["Empties"], L["the search box and the matches"])
    end, "chrome")
end

local function matchSortRows()
    local rows = {}
    for _, key in ipairs(ISV.MATCH_SORTS) do
        rows[#rows + 1] = { value = key, label = ISV.MATCH_SORT_LABEL[key], radio = true,
            selected = function() return matchSort == key end,
            onClick = function() ISW.SortMatches(key) end }
    end
    return rows
end

local function buildLeft(f)
    f.matchHead = ISG.Header(f, {
        { key = "sort", icon = "ph:arrows-down-up", glyph = "=",
          onClick = function(self) NS.ContextMenu(self, matchSortRows()) end,
          tip = function()
              return L["Sort the matches"], TM().Row(L["Now"], ISV.MATCH_SORT_LABEL[matchSort]),
                  TM().Hint(L["Click: pick an order"])
          end },
    })
    f.matchHead:SetPoint("TOPLEFT", f.searchBox, "BOTTOMLEFT", 0, -8)
    f.matchHead:SetWidth(WIN.LEFT_W)
    f.matchScroll, f.matchContent = ISG.ScrollArea(f)
    f.matchScroll:SetPoint("TOPLEFT", f.matchHead, "BOTTOMLEFT", 0, -2)
    f.matchScroll:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", K.INSET, NS.FooterMetric("HEIGHT") + 4)
    f.matchScroll:SetWidth(WIN.LEFT_W - K.SCROLL_W)
    f.matchPool = NS.Pool.New()
    f.matchNote = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    f.matchNote:SetPoint("TOPLEFT", f.matchHead, "BOTTOMLEFT", 4, -6)
    f.matchNote:SetWidth(WIN.LEFT_W - 8)
    f.matchNote:SetJustifyH("LEFT")
    f.matchNote:SetWordWrap(true)
    NS.Skin.Font(f.matchNote)
    NS.Skin.Text(f.matchNote, "text.muted")
    VP().Build(f)
end

-- ── building: the right pane ────────────────────────────────────────────────────────────────

local function rightX() return WIN.LEFT_W + 2 * K.INSET end

-- The header's icon and name: the item's game tooltip on hover, a shift-click links it (W7).
local function linkable(b)
    b:SetScript("OnEnter", function(self) ISG.ItemTip(self, shownItem) end)
    b:SetScript("OnLeave", ISG.HideTip)
    b:SetScript("OnClick", function() if Compat.ShiftDown() then ISG.LinkItem(shownItem) end end)
end

local function smallText(f, layer, template, token)
    local fs = f:CreateFontString(nil, layer, template)
    fs:SetJustifyH("LEFT")
    NS.Skin.Font(fs)
    if token then NS.Skin.Text(fs, token) end
    return fs
end

local function buildHeader(f)
    f.icon = CreateFrame("Button", nil, f)
    f.icon:SetSize(WIN.ICON, WIN.ICON)
    f.icon:SetPoint("TOPLEFT", f.top, "BOTTOMLEFT", rightX(), -8)
    f.icon.art = f.icon:CreateTexture(nil, "ARTWORK")
    f.icon.art:SetAllPoints(f.icon)
    linkable(f.icon)
    f.name = smallText(f, "OVERLAY", "GameFontNormal")
    f.name:SetPoint("TOPLEFT", f.icon, "TOPRIGHT", 8, -1)
    f.name:SetWordWrap(false)
    f.nameButton = CreateFrame("Button", nil, f)
    f.nameButton:SetAllPoints(f.name)
    linkable(f.nameButton)
    f.line = smallText(f, "OVERLAY", "GameFontHighlightSmall", "text.muted")
    f.line:SetPoint("TOPLEFT", f.name, "BOTTOMLEFT", 0, -3)
    f.linkHint = smallText(f, "OVERLAY", "GameFontHighlightSmall", "is.idle")
    f.linkHint:SetPoint("TOPRIGHT", f.top, "BOTTOMRIGHT", -K.INSET, -12)
    f.linkHint:SetText(L["Shift-click the name or icon to link it"])
    f.notice = smallText(f, "OVERLAY", "GameFontHighlightSmall", "text.muted")
    f.notice:SetPoint("TOPLEFT", f.icon, "BOTTOMLEFT", 0, -8)
    f.notice:SetPoint("RIGHT", f, "RIGHT", -K.INSET, 0)
    f.notice:SetWordWrap(true)
    -- An item ForeverDB (loaded) knows nothing about: this line under the header and no tab strip.
    f.noFacts = smallText(f, "OVERLAY", "GameFontHighlightSmall", "text.muted")
    f.noFacts:SetPoint("TOPLEFT", f.icon, "BOTTOMLEFT", 0, -8)
    f.noFacts:SetText(L["Nothing is known about this item: no drop, vendor, quest, recipe or skinning source."])
    f.noFacts:Hide()
    f.empty = smallText(f, "OVERLAY", "GameFontHighlight", "text.muted")
    f.empty:SetPoint("TOP", f.top, "BOTTOM", WIN.LEFT_W / 2, -120)
    f.empty:SetText(L["Type an item's name or id on the left."])
end

-- One tab of the strip.
local function buildTab(strip, key)
    local tab = CreateFrame("Button", nil, strip)
    tab:SetHeight(K.TAB_H)
    tab.key = key
    tab.label = tab:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    tab.label:SetPoint("CENTER", tab, "CENTER", 0, 0)
    if NS.Skin.IsEnabled() then
        NS.Skin.Tab(tab, { text = tab.label, selected = false })
    else
        tab.underline = tab:CreateTexture(nil, "ARTWORK")
        NS.SkinPaint(tab.underline, function(t) t:SetColorTexture(NS.SkinColor("tab.onLine")) end)
        tab.underline:SetHeight(2)
        tab.underline:SetPoint("BOTTOMLEFT", tab, "BOTTOMLEFT", 8, 0)
        tab.underline:SetPoint("BOTTOMRIGHT", tab, "BOTTOMRIGHT", -8, 0)
    end
    tab:SetScript("OnClick", function() ISW.SelectTab(key) end)
    NS.Chrome.AttachTooltip(tab, function() return ISW.TabTip(key) end, "chrome")
    tab:Hide()
    return tab
end

local function filterRows(tab)
    local rows = {}
    for _, flt in ipairs(TABS.DEF[tab].filters) do
        rows[#rows + 1] = { value = flt.key, label = flt.label, keepOpen = true,
            selected = function() return stateOf(tab).filters[flt.key] == true end,
            onClick = function() ISW.SetFilter(tab, flt.key) end }
    end
    return rows
end

local function sortRows(tab)
    local rows = {}
    for _, ch in ipairs(TABS.SortChoices(tab)) do
        rows[#rows + 1] = { value = ch.key, label = ch.label, radio = true,
            selected = function() return stateOf(tab).sort.col == ch.key end,
            onClick = function()
                if stateOf(tab).sort.col ~= ch.key then ISW.SortBy(tab, ch.key) end
            end }
    end
    return rows
end

local function resetTip()
    return L["Reset"], TM().Row(L["Puts back"], L["Best for you, with no filters"]), TM().Hint(L["Click: reset this tab"])
end

local function buildSection(f)
    f.section = ISG.Header(f, {
        { key = "filter", icon = "ph:funnel", glyph = "Y", tip = function() return ISW.FilterTip(shownTab) end,
          onClick = function(self) if shownTab then NS.ContextMenu(self, filterRows(shownTab)) end end },
        { key = "sort", icon = "ph:arrows-down-up", glyph = "=", tip = function() return ISW.SortTip(shownTab) end,
          onClick = function(self) if shownTab then NS.ContextMenu(self, sortRows(shownTab)) end end },
        { key = "reset", icon = "reset", glyph = "x", tip = resetTip,
          onClick = function() if shownTab then ISW.ResetView(shownTab) end end },
    })
    f.grid = ISG.Table(f)
end

local function buildRight(f)
    buildHeader(f)
    SP.Build(f, rightX(), WIN.ICON)
    f.tabStrip = CreateFrame("Frame", nil, f)
    f.tabStrip:SetPoint("TOPLEFT", f.top, "BOTTOMLEFT", rightX(), -(WIN.ICON + 18))
    f.tabStrip:SetPoint("RIGHT", f, "RIGHT", -K.INSET, 0)
    f.tabStrip:SetHeight(K.TAB_H)
    f.tabs = {}
    for _, key in ipairs(TABS.ORDER) do f.tabs[key] = buildTab(f.tabStrip, key) end
    buildSection(f)
    f.section:SetPoint("TOPLEFT", f.tabStrip, "BOTTOMLEFT", 0, -4)
    f.section:SetPoint("RIGHT", f, "RIGHT", -K.INSET, 0)
    f.grid.frame:SetPoint("TOPLEFT", f.section, "BOTTOMLEFT", 0, -2)
    f.grid.frame:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -K.INSET, NS.FooterMetric("HEIGHT") + 4)
end

-- ── building: the footer, the grip, the frame ───────────────────────────────────────────────

local function buildFooter(f)
    f.foot = NS.MakeFooter(f, { inset = 1, grip = true }) or NS.BareFooter(f, {})
end

local function onResizeStop(f, w, h)
    f._sizing = false
    if type(w) == "number" and type(h) == "number" and w > 0 and h > 0 then
        geometry().size = { math.floor(w + 0.5), math.floor(h + 0.5) }
        f._w, f._h = w, h
    end
    savePoint()
    repaintView()
end

-- One step of a drag (R7-DW-01). The full repaint (sort, every row's text and font, Matches, the
-- verdict, the footer) ran on every OnSizeChanged, so each frame of the drag redrew the whole
-- table. Now a drag only moves things: the verdict panel fits the new height, and the table's
-- columns are laid across a new width for the rows in view. Mouse-up repaints in full.
local function sizeStep(f, w)
    if not f:IsShown() then return end
    local m = NS.Rows.Metrics()
    VP().Fit(f, m.height)
    local tw = math.max(1, w - rightX() - K.INSET - K.SCROLL_W)
    if f.grid and f.grid._w ~= tw then
        f.grid._w = tw
        ISG.Relayout(f.grid, tw, m.height)
    end
    SP.Relayout(f, m.height)
end

local function makeResizable(f)
    local grip = NS.MakeResizable(f, {
        minWidth = WIN.MIN_W, minHeight = WIN.MIN_H, owner = addonName,
        -- R8B-GRIP (Core 22): a locked window hides its grip and refuses a press; the same `locked`
        -- setting the title-bar drag reads. applyLook syncs it on every lock route.
        isLocked = function() return NS.GetSetting("locked") == true end,
        -- In the footer's bottom-right corner (LibKa0s Widgets' Footer, its `grip` corner).
        gripParent = f.foot,
        onResize = function(w, h)
            if f._folded then return end   -- the fold's own height change: nothing to lay out
            if type(w) == "number" and w > 0 then f._w = w end
            if type(h) == "number" and h > 0 then f._h = h end
            if f._sizing then return sizeStep(f, width()) end
            repaintView()
        end,
        -- The anchor is saved with the size: sizing from the corner moves the frame's anchor.
        onResizeStop = function(w, h) onResizeStop(f, w, h) end,
    })
    if grip and grip.HookScript then
        grip:HookScript("OnMouseDown", function(_, button)
            if grip.IsLocked and grip:IsLocked() then return end   -- a refused press starts no drag
            if button == nil or button == "LeftButton" then f._sizing = true end
        end)
    end
end

local function onHide()
    -- a drag that never saw its mouse-up (R7-REV): the next size change paints in full again
    if frame then frame._sizing = false end
    ISG.HideTip()
    NS.CloseMenu()
    if searchTimer then searchTimer:Cancel(); searchTimer = nil end
    if retryTimer then retryTimer:Cancel(); retryTimer = nil end
    retryGen = retryGen + 1
    IS.UnwantFull()
end

-- The Master controls' look: the stored scale, opacity and lock (the lock mark's art follows it).
-- The opacity is the fader's resting alpha (THE FADE): a shown window takes it at once, a fade-in
-- under way ends at it, and a bare SetAlpha would be undone by the next fade.
local function opacity() return NS.GetSetting("alpha") or 1 end

local function applyLook()
    frame:SetScale(NS.GetSetting("scale") or 1)
    if frame.fader then frame.fader:SetRestingAlpha(opacity()) else frame:SetAlpha(opacity()) end
    local locked = NS.GetSetting("locked") == true
    frame:SetMovable(not locked)
    -- The corner grip follows the lock (R8B-GRIP): every lock route reaches here (the mark, the Lock
    -- frame row, /is lock and unlock, the launcher's Locked, a profile switch, Reset all).
    local grip = frame.resizeGrip
    if grip and grip.Sync then grip:Sync() end
    local lock = frame.lockButton
    local face = locked and "lock" or "unlock"
    if lock and type(lock.SetArt) == "function" then
        lock:SetArt(face)   -- the mark's own face swap (WidgetsHeader minor 3)
    elseif lock and lock.icon then
        lock.icon:SetTexture(NS.Icon(face))
    end
end

-- ── the fold (THE FOLD) ─────────────────────────────────────────────────────────────────────

-- What hangs under the title bar. The fold hides the ones shown and gives back exactly those.
local FOLD_BODY = { "strip", "searchBox", "clearButton", "matchHead", "matchScroll", "matchNote", "verdict",
    "icon", "name", "nameButton", "line", "linkHint", "notice", "noFacts", "empty", "tabStrip", "section",
    "subjectPane", "wowheadButton", "foot" }

-- The fold's `body`: one object whose SetShown hides the shown parts and shows them again.
local function foldBody(f)
    local hid
    local function take(part)
        if type(part) == "table" and part:IsShown() then
            hid[#hid + 1] = part
            part:Hide()
        end
    end
    return { SetShown = function(_, on)
        if on then
            for _, part in ipairs(hid or {}) do part:Show() end
            hid = nil
            return
        end
        hid = hid or {}
        for _, key in ipairs(FOLD_BODY) do take(f[key]) end
        take(f.grid and f.grid.frame)
    end }
end

-- After every lay-out: turn the mark's face on a change only; folding stops whatever would repaint
-- the hidden body (an in-progress sizing, the search debounce, the retry chain); expanding runs a
-- search the fold stopped and repaints.
local function onFold(f, down)
    local was = f._folded == true
    f._folded = down
    local mark = f.minimizeButton
    if was ~= down and mark and type(mark.SetMinimized) == "function" then mark:SetMinimized(down) end
    if down then
        f._sizing = false
        ISG.HideTip()
        NS.CloseMenu()
        if searchTimer then searchTimer:Cancel(); searchTimer = nil; pendingSearch = true end
        if retryTimer then retryTimer:Cancel(); retryTimer = nil end
        retryGen = retryGen + 1
        return   -- the fold's lay-out runs its marker next (test mode's word while the strip is hidden)
    end
    if not was then return end
    if pendingSearch then
        pendingSearch = false
        ISW.SearchNow()
    else
        ISW.Refresh()
    end
    if shownItem then
        retries = 0
        retryUncached(shownItem)
    end
end

local function buildFold(f)
    local W = NS.Widgets
    if type(W.Fold) ~= "function" then return end
    f.fold = W.Fold(f, {
        host = f, header = K.TITLE_H + 2, body = foldBody(f), grip = f.resizeGrip,
        get = function() return isFolded() end,
        set = function(_, down) geometry().minimized = down end,
        onFold = onFold,
        -- THE FOLD's mode marker (FF-3): Item Search's own word, in the skin's strip.test color.
        marker = {
            mode  = function() return NS.IsTestMode() and "test" or nil end,
            word  = function() return L["Test mode"] end,
            strips = f.strip, owner = addonName, parent = f.titleBar,   -- after the title, on its bar
        },
    })
end

-- Lay the fold out from the stored state (a settings pass, a profile switch, the build): pinned by
-- the top-left first when it folds.
local function layFold()
    if not frame.fold then return end
    if isFolded() then
        pinTopLeft(frame)
        frame.fold:Apply()
        return
    end
    frame.fold:Apply()
    -- An expand by a settings pass (a profile switch) takes the saved size, never the height the fold
    -- left behind under the other profile.
    applySize()
end

-- Expand a folded window (an item to show, a search to run).
local function expand()
    if frame and frame.fold and frame._folded then
        pinTopLeft(frame)
        frame.fold:Set(false)
    end
end

local function build()
    local f = CreateFrame("Frame", WIN.NAME, UIParent, "BackdropTemplate")
    f:SetFrameStrata(C.LAYERS.STRATA.WINDOW)
    f:SetToplevel(true)
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:Hide()
    frame = f
    applySize()
    applyPoint()
    buildTitle(f)
    buildSearch(f)
    buildLeft(f)
    buildRight(f)
    buildFooter(f)
    makeResizable(f)
    NS.ApplySkin(f)
    NS.Skin.Shell(f, { noTopBar = true })
    NS.Skin.Header(f, { bars = { f.titleBar } })
    if type(UISpecialFrames) == "table" then tinsert(UISpecialFrames, WIN.NAME) end
    f:SetScript("OnHide", onHide)
    f.fader = NS.Fader(f, opacity)   -- THE FADE: before applyLook, which tells it the opacity
    applyLook()
    buildFold(f)
    layFold()
    return f
end

local function ensureFrame()
    return frame or build()
end

-- ── tooltips ────────────────────────────────────────────────────────────────────────────────

--- A tab's tooltip: its title, its rows, Crafting's count in your professions.
--- @param key string
--- @return string title, string... lines
function ISW.TabTip(key)
    local def = TABS.DEF[key]
    local t = frame and frame.tabs[key]
    local out = { def.title, TM().Row(L["Rows"], tostring(t and t._total or 0)) }
    if key == "crafting" and t and t._count ~= t._total then
        out[#out + 1] = TM().Row(L["In your professions"], tostring(t._count))
    end
    out[#out + 1] = TM().Hint(L["Click: show this tab"])
    return unpack(out)
end

--- The Filter mark's tooltip: what narrows the rows now.
--- @param tab string|nil
--- @return string title, string... lines
function ISW.FilterTip(tab)
    if not tab then return end
    local st, on = stateOf(tab), {}
    for _, flt in ipairs(TABS.DEF[tab].filters) do
        if (st.filters[flt.key] == true) == flt.narrows then
            on[#on + 1] = flt.narrows and flt.label or L["no %s"]:format(flt.label:lower())
        end
    end
    local now = #on > 0 and table.concat(on, ", ") or L["everything"]
    return L["Filter"], TM().Row(L["Showing"], now), TM().Hint(L["Click: choose what to show; not saved"])
end

--- The Sort mark's tooltip: the sort in force.
--- @param tab string|nil
--- @return string title, string... lines
function ISW.SortTip(tab)
    if not tab then return end
    return L["Sort"], TM().Row(L["Now"], TABS.SortLabel(tab, stateOf(tab).sort)),
        TM().Hint(L["Click: pick an order; a column's title sorts too"])
end

-- ── painting: the left pane ─────────────────────────────────────────────────────────────────

local function newMatchRow()
    return ISG.MatchRow(frame.matchContent, function(id) ISW.ShowItem(id) end)
end

-- A group's Sort: the items' is the "Matches" header's, the others' are kept by the groups.
local function sortOf(group) return group == "items" and matchSort or GR.SortOf(group) end

-- Show the subject a match or a link names (ONE BROWSER).
local function openSubject(kind, id)
    if kind == "npc" then return ISW.ShowCreature(id) end
    if kind == "quest" then return ISW.ShowQuest(id) end
    return ISW.ShowItem(id)
end

local function paintLeft(m)
    local f = frame
    local total, grouped = GR.Paint(f, ISW.Groups(), { metrics = m, width = WIN.LEFT_W - K.SCROLL_W,
        subject = subject, newItemRow = newMatchRow, open = openSubject, sortOf = sortOf,
        onSort = function(group, mode) ISW.SortMatches(mode, group) end, onChange = function() ISW.Refresh() end })
    -- "No item by that name." says nothing while a creature or quest group lists rows
    local note = not (grouped and matches.note == "none") and ISV.NoteText(matches.note) or nil
    f.matchNote:SetText(note or "")
    f.matchNote:SetShown(note ~= nil)
    ISG.PaintHeader(f.matchHead, { title = L["Matches"], count = total > 0 and tostring(total) or nil,
        note = total > 1 and ISV.MATCH_SORT_LABEL[matchSort] or nil,
        marks = { sort = { shown = total > 1 } } })
end

--- The match rows the list draws now, in order (for the tests).
--- @return table
function ISW.MatchRows()
    local out = {}
    for i, row in ipairs(frame and frame.matchPool.active or {}) do out[i] = row end
    return out
end

-- ── painting: the right pane ────────────────────────────────────────────────────────────────

local function itemHeader(facts)
    local f = frame
    local item = facts and facts.item or { id = shownItem }
    f.icon.art:SetTexture(item.icon or Compat.ItemIcon(item.id) or NS.Icon("gi:help"))
    f.name:SetText(item.name or L["Item %d"]:format(item.id))
    local qr, qg, qb = NS.QualityColor(item.quality)
    if qr == nil then qr, qg, qb = toneRGB("plain") end
    f.name:SetTextColor(qr, qg, qb)
    f.line:SetText(ISV.ItemLine(item, headerContext()))
end

local function tabLabel(t)
    if t.key == "crafting" and t.count ~= t.total then
        local r, g, b = NS.SkinColor("text.muted")
        return ("%s %d %s"):format(t.title, t.count, NS.Colored(("/ %d"):format(t.total), r, g, b))
    end
    return ("%s %d"):format(t.title, t.count)
end

local function selectTab(tab, on)
    if tab.underline then
        NS.Skin.Text(tab.label, on and "accent" or "is.idle")
        tab.underline:SetShown(on)
    else
        NS.Skin.SetTabSelection(tab, on)
    end
end

local function paintTabs(tabs, active)
    local f = frame
    for _, tab in pairs(f.tabs) do tab:Hide() end
    local x = 0
    for _, t in ipairs(tabs) do
        local tab = f.tabs[t.key]
        tab._count, tab._total = t.count, t.total
        tab.label:SetText(tabLabel(t))
        local w = math.max(96, math.floor((tab.label:GetStringWidth() or 0) + 28))
        tab:SetWidth(w)
        tab:ClearAllPoints()
        tab:SetPoint("LEFT", f.tabStrip, "LEFT", x, 0)
        x = x + w + K.TAB_GAP
        selectTab(tab, t.key == active)
        tab:Show()
    end
end

local function chipOf(tab, st)
    if not TABS.DEF[tab].chip then return nil end
    local mine = st.filters.mine == true
    return {
        text = mine and L["My professions"] or L["All professions"],
        onClick = function() ISW.SetFilter(tab, "mine") end,
        tip = function()
            return mine and L["My professions"] or L["All professions"],
                TM().Row(L["Shows"], mine and L["recipes in the professions you know"] or L["every recipe that uses the item"]),
                TM().Hint(L["Click: switch; for this view only, not saved"])
        end,
    }
end

local function paintSection(tab, st, shown, total)
    local def = TABS.DEF[tab]
    ISG.PaintHeader(frame.section, {
        -- The heading's icon is the tooltip's (IS-7, NS.ItemSearchHeadIcons), for parity.
        title = NS.ItemSearchHeadIcons.Title(tab, def.title), count = TABS.CountText(tab, shown, total),
        note = L["sorted: %s"]:format(TABS.SortLabel(tab, st.sort)),
        marks = { filter = { shown = #def.filters > 0, badge = TABS.Narrowed(tab, st) }, sort = { shown = true },
            reset = { shown = not TABS.IsDefault(tab, st, IS.ViewDefaults()) } },
        chip = chipOf(tab, st),
    })
end

local function tableOpts(tab, st, m, o)
    return {
        metrics = m, sort = st.sort, onSort = function(key) ISW.SortBy(tab, key) end,
        barColor = function() return barColor(o) end,
        canPin = function(spot) return o.pins and type(spot.map) == "number" and WP().Method() or nil end,
        questMark = questMark, onPin = function(spot, title) ISW.SetPin(spot, title) end,
        onOpen = function(id) ISW.ShowItem(id) end, onOpenNPC = function(id) ISW.ShowCreature(id) end,
        empty = L["No rows match these filters."],
    }
end

local function showTabs(on)
    local f = frame
    f.tabStrip:SetShown(on)
    f.section:SetShown(on)
    f.grid.frame:SetShown(on)
end

local function paintTab(built, m)
    local f = frame
    local tabs = TABS.Tabs(built, stateOf("crafting").filters.mine == true)
    local key = TABS.Pick(tabs, ISW.PickedTab())
    shownTab = key
    showTabs(key ~= nil)
    f.noFacts:SetShown(key == nil and fdbState() == "loaded")
    if not key then return end
    paintTabs(tabs, key)
    local st = stateOf(key)
    local rows = TABS.View(key, built[key], st)
    paintSection(key, st, TABS.Count(rows), TABS.Count(built[key]))
    local w = width() - rightX() - K.INSET - K.SCROLL_W
    f.grid._w = math.max(1, w)
    ISG.PaintTable(f.grid, key, rows, math.max(1, w), tableOpts(key, st, m, ISW.Options()))
end

local function paintDetail(m, reuse)
    local f = frame
    local has = shownItem ~= nil
    local other = SP.Paint(f, subject, m, reuse) ~= nil   -- a creature or a quest, with its tabs (ONE BROWSER)
    for _, w in ipairs({ f.icon, f.name, f.nameButton, f.line, f.linkHint }) do w:SetShown(has) end
    f.empty:SetShown(not (has or other))
    local notice = ISV.Notice(fdbState())
    f.notice:SetText(notice or "")
    f.notice:SetShown(notice ~= nil)
    if not has then
        shownTab = nil
        showTabs(false)
        f.noFacts:Hide()
        return
    end
    if not (reuse and lastBuild.item == shownItem and lastBuild.rows) then
        local facts = IS.Get(shownItem)
        lastBuild.item, lastBuild.facts = shownItem, facts
        lastBuild.rows = ISC.Build(facts, IS.Me(facts and facts.ranks), cellsContext())
    end
    NS.Timing.Sub("rows")
    itemHeader(lastBuild.facts)
    paintTab(lastBuild.rows, m)
    NS.Timing.Sub("table")
end

local function paintFooter()
    local f = frame
    local st = NS.ForeverDB.Status()
    local meta = IS.State() == "loaded" and IS.Reader().Meta() or nil
    local version = (meta and meta.version) or (type(st) == "table" and st.version) or nil
    local full = IS.State() == "loaded" and NS.ForeverDB.FullStatus() == "loaded"
    f.foot:SetLeft(ISV.FooterText(fdbState(), version, full))
    f.foot:SetRight("")
end

-- The title: the short brand, with test mode's word while test mode is on and there is no strip at
-- all (no library, so no fold either). A folded window's word is the fold's marker (THE FOLD, FF-3).
local function paintTitle()
    local word = NS.IsTestMode() and not frame.strip
    frame.title:SetText(word and L["%s - %s"]:format(C.BRAND_SHORT, L["Test mode"]) or C.BRAND_SHORT)
end

-- The window's paint, under ISW.Refresh's bracket.
local function paint(reuse)
    paintTitle()
    local m = NS.Rows.Metrics()
    VP().Paint(frame, shownItem, m)
    SP.PaintNav(frame, HIST.CanBack(history), HIST.CanForward(history))
    NS.Timing.Sub("panel")   -- a window show's paint parts (NS-DBG-2; nothing outside a show)
    paintLeft(m)
    NS.Timing.Sub("matches")
    paintDetail(m, reuse)
    paintFooter()
    NS.Timing.Sub("footer")
end

--- Repaint the whole window from the current state (a no-op while it is closed).
function ISW.Refresh()
    local reuse = viewOnly
    viewOnly = false
    -- folded: nothing under the title bar to paint, only the fold's test-mode marker (THE FOLD)
    if frame and frame._folded then
        if frame.fold then frame.fold:RefreshMarker() end
        return paintTitle()
    end
    if frame and frame.strip then frame.strip:SetShown(NS.IsTestMode()) end
    if not (frame and frame:IsShown()) then return end
    local t0 = Perf.on and debugprofilestop()
    if not t0 then return paint(reuse) end
    -- the bracket's key is put back to the one it found, on an error too (performance-§3)
    local prev = PerfParent.key
    PerfParent.key = "windowRender"
    local ok, err = pcall(paint, reuse)
    PerfParent.key = prev
    Perf.Note("windowRender", debugprofilestop() - t0)
    if not ok then error(err, 0) end
end

--- The table's rows on screen now (ISG rows: `_tip`, `cells`), for the tests.
--- @return table
function ISW.TableRows()
    if not frame then return {} end
    return ISG.Rows(frame.grid)
end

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

--- The creature indexes' first build ended (modules/NPCSearch.lua): the last search runs again, so its
--- creature and quest groups are read from them; nothing while the box is empty, a search is pending
--- or the window is folded (its expand runs the search). Answers whether it ran (and so repainted).
--- @return boolean
function ISW.SearchAgain()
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
    if frame and frame.searchBox then frame.searchBox:SetText(query) end
    ISW.SearchNow()
    if not (matches.rows and #matches.rows > 0) then
        -- An empty query lists nothing: the canned reader's whole set is the list.
        matches = { rows = {}, note = nil }
        for _, r in ipairs(IS.Reader().SearchItems("", WIN.MATCHES)) do
            matches.rows[#matches.rows + 1] = { id = r.id, name = r.name, quality = r.quality }
        end
    end
    matches.creatures, matches.quests = BR.Everything(IS.Reader(), WIN.MATCHES)   -- the canned creatures and quests
    ISW.ShowItem(itemID)
end

--- Test mode ended: nothing canned stays on screen (the item, the matches, the box).
function ISW.ClearForTest()
    shownItem, subject = nil, nil
    HIST.Clear(history)
    GR.Reset()
    lastBuild.item, lastBuild.facts, lastBuild.rows = nil, nil, nil
    ISW.Clear()
end

--- Clear: empty the box and the matches.
function ISW.Clear()
    query = ""
    if searchTimer then searchTimer:Cancel(); searchTimer = nil end
    matches = {}
    if frame and frame.searchBox then frame.searchBox:SetText("") end
    ISW.Refresh()
end

--- The item matches the list shows now: `{ rows, note }` (a copy of the rows, in the Sort in force).
--- @return table
function ISW.Matches()
    return { rows = ISV.SortMatches(matches.rows or {}, matchSort), note = matches.note }
end

--- Every group the list shows now, `{ items, creatures, quests }`, each a copy in its Sort (ONE BROWSER).
--- @return table
function ISW.Groups()
    local out = {}
    for _, group in ipairs(BR.GROUPS) do
        out[group] = ISV.SortMatches(matches[group == "items" and "rows" or group] or {}, sortOf(group))
    end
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

-- ── showing an item ─────────────────────────────────────────────────────────────────────────

-- An item the client has not cached and ForeverDB does not name reads again shortly. A hide (a
-- close, a stand-down) ends the chain: its one handle is canceled there (slash-commands-§7, IS-26),
-- and each step still checks the generation it started in.
retryUncached = function(id)
    local facts = IS.Get(id)
    if (facts and facts.item.name) or retries >= 4 then return end
    retries = retries + 1
    Compat.RequestItem(id)
    local gen = retryGen
    if retryTimer then retryTimer:Cancel() end
    retryTimer = C_Timer.NewTimer(WIN.LOAD_RETRY, function()
        retryTimer = nil
        if shownItem == id and gen == retryGen then
            ISW.Refresh()
            retryUncached(id)
        end
    end)
end

-- Show subject `s` (opening and expanding the window), pushed on the history unless a back or forward
-- step shows it (ONE BROWSER).
local function show(s, push)
    local t = NS.Timing.Start(("window show %s %s"):format(tostring(s.kind), tostring(s.id)))
    if not ISW.IsShown() then NS.FadeShow(ensureFrame()) end
    expand()
    if push then HIST.Push(history, s) end
    subject = s
    if NS.TestMode and NS.TestMode.OnSubject then NS.TestMode.OnSubject(s) end   -- the canned creature's sample tooltip
    shownItem, retries = s.kind == "item" and s.id or nil, 0
    -- ForeverDB_Full may load now, the session's first open (round 3 spec §4.6, IS.WantFull: its
    -- setting, out of combat, never from the tooltip). Then the window's ask (clients-§11): the
    -- session's first open loads ForeverDB itself, and Full the frame after (IS.TryLoad); the
    -- creature indexes step from the frame after that (NS.NPCSearch.PrepareSoon, NS-FIX-3).
    NS.Timing.Mark(t, "frame")
    IS.WantFull()
    NS.Timing.Mark(t, "ForeverDB_Full")
    IS.Ask()
    NS.Timing.Mark(t, "ForeverDB")
    NS.Timing.Split(t)   -- the paint's parts (NS-DBG-2): NS.Timing.Sub in its steps
    NS.NPCSearch.PrepareSoon()
    ISW.Refresh()
    NS.Timing.Mark(t, "paint")
    if shownItem then retryUncached(shownItem) end
    NS.Timing.Done(t)
    return true
end

--- Show `itemID` in the detail pane (opening the window).
--- @param itemID number
--- @return boolean shown
function ISW.ShowItem(itemID)
    itemID = tonumber(itemID)
    if not (itemID and itemID > 0) or not ISW.Available() then return false end
    return show({ kind = "item", id = itemID }, true)
end

--- Show creature `npcID` in the right pane (opening the window): the creature pane (ONE BROWSER).
--- @param npcID number
--- @return boolean shown
function ISW.ShowCreature(npcID)
    local s = HIST.Subject("npc", npcID)
    if not s or not ISW.Available() then return false end
    return show(s, true)
end

--- Show quest `questID` in the right pane (opening the window): the quest pane (ONE BROWSER).
--- @param questID number
--- @return boolean shown
function ISW.ShowQuest(questID)
    local s = HIST.Subject("quest", questID)
    if not s or not ISW.Available() then return false end
    return show(s, true)
end

--- The back mark: show the subject before this one in the history. Answers whether it moved.
--- @return boolean
function ISW.Back()
    if not (ISW.Available() and HIST.CanBack(history)) then return false end
    return show(HIST.Back(history), false)
end

--- The forward mark: show the subject after this one in the history. Answers whether it moved.
--- @return boolean
function ISW.Forward()
    if not (ISW.Available() and HIST.CanForward(history)) then return false end
    return show(HIST.Forward(history), false)
end

--- What the right pane shows: a copy of the subject `{ kind, id }`, or nil.
--- @return table|nil
function ISW.Subject()
    return subject and { kind = subject.kind, id = subject.id } or nil
end

--- The history now, for the tests: `{ count, at, canBack, canForward }`.
--- @return table
function ISW.History()
    return { count = HIST.Count(history), at = history.at, canBack = HIST.CanBack(history),
        canForward = HIST.CanForward(history) }
end

--- The item the detail pane shows, or nil.
--- @return number|nil
function ISW.ShownItem() return shownItem end

--- A pin's click: set a waypoint at `spot` through NS.ItemSearchWaypoint (TomTom's, or Drop
--- Watcher's arrow; Item Search feedback spec §6), and say so in chat. Answers the method used, or nil.
--- @param spot table|nil { map, x, y }
--- @param title string|nil
--- @return string|nil
function ISW.SetPin(spot, title)
    if type(spot) ~= "table" or type(spot.map) ~= "number" then return nil end
    local zone = Compat.MapName(spot.map) or L["Map %d"]:format(spot.map)
    local how = WP().Set(spot, title, zone)
    if how then
        NS.Print(L["Waypoint set: %s (%s, %.1f, %.1f), shown by %s."]:format(tostring(title or ""), zone,
            spot.x * 100, spot.y * 100, WP().MethodLabel(how)))
    elseif WP().Method() == nil then
        NS.Print(L["No waypoint: TomTom is not loaded and Item Search's arrow is not available."])
    else
        NS.Print(L["No waypoint: this map takes none here."])
    end
    return how
end

-- ── opening and closing ─────────────────────────────────────────────────────────────────────

--- Whether the window is on screen: the LOGICAL state (THE FADE), false from the start of a
--- fade-out, so a toggle pressed while it fades out opens it again (the fade reverses).
--- @return boolean
function ISW.IsShown()
    return frame ~= nil and NS.FadeShown(frame)
end

--- The window's frame (nil before its first open), for the tests and the key.
--- @return table|nil
function ISW.Frame() return frame end

--- Open the window: with `opts.itemID` that item shown, else empty with the search box focused.
--- Refused (false) with the window switched off.
--- @param opts table|nil { itemID }
--- @return boolean
function ISW.Open(opts)
    if not ISW.Available() then return false end
    local f = ensureFrame()
    local id = opts and tonumber(opts.itemID)
    if id then return ISW.ShowItem(id) end
    local t = NS.Timing.Start("window open")
    NS.FadeShow(f)
    IS.WantFull()
    NS.Timing.Mark(t, "ForeverDB_Full")
    IS.Ask()
    NS.Timing.Mark(t, "ForeverDB")
    NS.Timing.Split(t)   -- the paint's parts (NS-DBG-2): NS.Timing.Sub in its steps
    NS.NPCSearch.PrepareSoon()
    ISW.Refresh()
    NS.Timing.Mark(t, "paint")
    NS.Timing.Done(t)
    if f.searchBox and f.searchBox.SetFocus and not f._folded then f.searchBox:SetFocus() end
    return true
end

--- Close the window. The debounce and the retry chain end here as well as on OnHide, so a close
--- (and the stand-down, which closes) leaves no timer behind whatever the frame's scripts did.
function ISW.Close()
    if searchTimer then searchTimer:Cancel(); searchTimer = nil end
    if retryTimer then retryTimer:Cancel(); retryTimer = nil end
    retryGen = retryGen + 1
    IS.UnwantFull()
    if frame then NS.FadeHide(frame) end
end

--- The Show window toggle (`/is toggle`, the launcher's Show window, the key bindings): open (search
--- focused) or close.
--- @return boolean shown
function ISW.Toggle()
    if ISW.IsShown() then
        ISW.Close()
        return false
    end
    if not ISW.Available() then
        NS.Print(L["Item Search's window is switched off."])
        return false
    end
    return ISW.Open()
end

--- `/is search [name|id]`: open the window, and with text search for it now (an id is shown at
--- once). Answers whether the window opened.
--- @param rest string|nil
--- @return boolean
function ISW.SlashSearch(rest)
    if not ISW.Available() then
        NS.Print(L["Item Search's window is switched off."])
        return false
    end
    local t = (tostring(rest or ""):gsub("^%s+", ""):gsub("%s+$", ""))
    if t == "" then return ISW.Open() end
    local q = ISV.Classify(t)
    if q.kind == "id" then return ISW.ShowItem(q.id) end
    ISW.Open()
    expand()
    query = t
    if frame.searchBox then frame.searchBox:SetText(t) end
    ISW.SearchNow()
    return true
end

--- Settings moved (a window setting, a Master control, a profile switch): put the frame at its saved
--- size, point, scale, opacity and lock, and repaint an open window.
function ISW.ApplySettings()
    if frame then
        applySize()
        applyPoint()
        applyLook()
        layFold()
    end
    ISW.Refresh()
end

--- The minimize mark's click: fold the window to its title bar, or expand it (THE FOLD). Answers
--- false where there is no window or no fold.
--- @return boolean
function ISW.ToggleFold()
    if not (frame and frame.fold) then return false end
    pinTopLeft(frame)
    return frame.fold:Toggle()
end

--- Whether the window is folded to its title bar now.
--- @return boolean
function ISW.IsFolded() return frame ~= nil and frame._folded == true end

--- Master controls' Reset position: the window back to the screen's center (its size is kept).
function ISW.ResetPosition()
    geometry().point = nil
    if frame then
        applySize()
        applyPoint()
        layFold()
    end
end

-- A skin switch repaints an open window: every row's text and glyph takes the new skin's face
-- (NS.Rows reads it again once the skin's generation moved; modules/Chrome.lua's listener runs first).
if NS.Skin and NS.Skin.OnLooksChanged then NS.Skin.OnLooksChanged(function() ISW.Refresh() end) end

-- A stand-down closes the window.
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function() ISW.Close() end
