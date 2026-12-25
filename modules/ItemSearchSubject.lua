local _, NS = ...
-- modules/ItemSearchSubject.lua — the window as one browser (NPC Search, ItemSearch#10; the run's spec,
-- Ka0sAddonsCommonTasks docs/2026-12-18-NPC_SEARCH/03_SPEC.md §5, mockup boards NPCWindow and NPCTabs):
-- the frame edge of what is not the item, the header's back and forward marks and the right pane while
-- it shows a creature or a quest. modules/ItemSearchWindow.lua keeps the subject and the history
-- (NS.ItemSearchHistory); the item's own pane is still its.
--
-- BACK AND FORWARD. Two marks at the title bar's left, a chevron each, in `icon.tint` and lit
-- `text.link` under the pointer, dim and inert where the history has nothing that way; their tooltips
-- name the subject a click shows. 50 subjects, the session only (NS.ItemSearchHistory).
--
-- THE CREATURE AND QUEST PANE. While the subject is a creature or a quest, the item's header, its tabs
-- and its tables hide, and this pane shows: an icon (a paw print, a scroll), the name (a creature's in
-- its con color for your level, ISC.LevelTone over its lowest level; a quest in your log in the in-log
-- token, is.inLog), the line (level, rank, Hostile or Friendly, its main zone, spawns, id; a quest's
-- level, minimum level, one faction, your status, id), and under it the creature's tabs or the quest
-- view (modules/NPCSearchPane.lua, NS-IS-04). A creature's line carries its Worth per kill, whose hover
-- lists the parts (IR-IS-W5, spec §3.5: icon, name and one facts line; the buttons alone on the right).
-- The Wowhead button (modules/Wowhead.lua) is built and placed from here for every subject, an item
-- too: beside Nearest spawn on a creature, at the header's top right otherwise.
-- The facts come from NS.NPCSearch (NPC.Get, NPC.Quest), read only once ForeverDB is loaded: before
-- it, the pane names the subject by its id, shows no tabs, and the window's ForeverDB notice says why.

NS.ItemSearchSubject = NS.ItemSearchSubject or {}
local SP  = NS.ItemSearchSubject
local B   = NS.ItemSearchBrowse
local NP  = NS.NPCSearchPane
local NC  = NS.NPCSearchCells
local C   = NS.Constants
local L   = NS.L

SP.NAV_SIZE = 16     -- each mark's size
SP.NAV_GAP = 4       -- the gap between the two
SP.ICON = { npc = "ph:paw-print", quest = "ph:scroll" }
SP.REST, SP.HOT = "icon.tint", "text.link"
SP.DIM_ALPHA = 0.35  -- a mark with nowhere to go

local function TM() return NS.TipMarks end

-- ── back and forward ────────────────────────────────────────────────────────────────────────

local function paintNav(b)
    local r, g, bl = NS.SkinColor(b._hot and b._can and SP.HOT or SP.REST)
    b.art:SetVertexColor(r, g, bl, b._can and 1 or SP.DIM_ALPHA)
end

local function navButton(bar, icon, onClick, tip)
    local b = CreateFrame("Button", nil, bar)
    b:SetSize(SP.NAV_SIZE, SP.NAV_SIZE)
    b.art = b:CreateTexture(nil, "ARTWORK")
    b.art:SetAllPoints(b)
    b.art:SetTexture(NS.Icon(icon))
    b._can = false
    NS.SkinPaint(b.art, function() paintNav(b) end)
    b:SetScript("OnClick", function(self) if self._can then onClick() end end)
    b:SetScript("OnEnter", function(self) self._hot = true; paintNav(self) end)
    b:SetScript("OnLeave", function(self) self._hot = false; paintNav(self) end)
    NS.Chrome.AttachTooltip(b, tip, "chrome")
    return b
end

--- The subject's name for a tooltip line: the item's, the creature's or the quest's, else its stand-in.
--- @param s table|nil a subject
--- @return string|nil
function SP.SubjectName(s)
    if type(s) ~= "table" then return nil end
    if s.kind == "item" then
        local facts = NS.ItemSearch.Get(s.id)
        local it = facts and facts.item or NS.Compat.ItemInfoByID(s.id)
        return type(it) == "table" and it.name or L["Item %d"]:format(s.id)
    end
    if s.kind == "quest" then
        local q = NS.NPCSearch.Quest(s.id)
        return q and q.title or L["Quest %d"]:format(s.id)
    end
    local facts = NS.NPCSearch.Kept(s.id)
    local n = facts and facts.npc
    return n and n.name or L["Creature %d"]:format(s.id)
end

--- Build the back and forward marks on the title bar `bar` (`f.backButton`, `f.forwardButton`).
--- `o`: `{ back(), forward(), peek(step) -> the subject a step of -1 or 1 would show }`.
--- @param f table the window
--- @param bar table its title bar
--- @param o table
function SP.BuildNav(f, bar, o)
    local function tip(word, step, hint)
        return function()
            local name = SP.SubjectName(o.peek(step))
            if not name then return word, TM().Hint(L["Nothing to show that way yet"]) end
            return word, TM().Row(L["Shows"], name), TM().Hint(hint)
        end
    end
    f.backButton = navButton(bar, "chevron-left", o.back, tip(L["Back"], -1, L["Click: show the one before"]))
    f.backButton:SetPoint("LEFT", bar, "LEFT", 6, 0)
    f.forwardButton = navButton(bar, "chevron-right", o.forward, tip(L["Forward"], 1, L["Click: show the next one"]))
    f.forwardButton:SetPoint("LEFT", f.backButton, "RIGHT", SP.NAV_GAP, 0)
    local level = f:GetFrameLevel() + C.LAYERS.LEVEL.CHROME
    f.backButton:SetFrameLevel(level)
    f.forwardButton:SetFrameLevel(level)
end

--- What the title keeps clear of at its left: the two marks and their gaps.
--- @return number
function SP.NavWidth() return 6 + 2 * SP.NAV_SIZE + SP.NAV_GAP + 8 end

--- Turn the marks on or off for where the history can go.
--- @param f table
--- @param canBack boolean
--- @param canForward boolean
function SP.PaintNav(f, canBack, canForward)
    if not f.backButton then return end
    f.backButton._can, f.forwardButton._can = canBack == true, canForward == true
    paintNav(f.backButton)
    paintNav(f.forwardButton)
end

-- ── the creature and quest pane ─────────────────────────────────────────────────────────────

local function text(p, template, token)
    local fs = p:CreateFontString(nil, "OVERLAY", template)
    fs:SetJustifyH("LEFT")
    NS.Skin.Font(fs)
    if token then NS.Skin.Text(fs, token) end
    return fs
end

--- What the name and the line keep clear of at the header's right: Nearest spawn and the Wowhead
--- button beside it.
--- @return number
function SP.RightW() return NP.NEAREST_W + 4 + NS.Wowhead.BUTTON_W + 8 end

--- Build the pane under `top` at `x` from the window's left down to the footer (`f.subjectPane`),
--- with its tabs (NS.NPCSearchPane), hidden.
--- @param f table the window
--- @param x number
--- @param iconSize number
function SP.Build(f, x, iconSize)
    local p = CreateFrame("Frame", nil, f)
    p:SetPoint("TOPLEFT", f.top, "BOTTOMLEFT", x, -8)
    p:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -C.WINDOW.INSET, NS.FooterMetric("HEIGHT") + 4)
    p.icon = p:CreateTexture(nil, "ARTWORK")
    p.icon:SetSize(iconSize, iconSize)
    p.icon:SetPoint("TOPLEFT", p, "TOPLEFT", 0, 0)
    NS.SkinPaint(p.icon, function(t) t:SetVertexColor(NS.SkinColor("icon.tint")) end)
    p.name = text(p, "GameFontNormal")
    p.name:SetPoint("TOPLEFT", p.icon, "TOPRIGHT", 8, -1)
    p.name:SetPoint("RIGHT", p, "RIGHT", -SP.RightW(), 0)
    p.name:SetWordWrap(false)
    p.line = text(p, "GameFontHighlightSmall", "text.muted")
    p.line:SetPoint("TOPLEFT", p.name, "BOTTOMLEFT", 0, -3)
    p.line:SetPoint("RIGHT", p, "RIGHT", -SP.RightW(), 0)
    p.line:SetWordWrap(false)
    NP.Build(f, p)
    NS.Wowhead.BuildButton(f, p)
    p:Hide()
    f.subjectPane = p
end

-- The creature's name in its con color for the player's level; the title color while either level
-- is unknown (text.heading: the skin has no "title" text token).
local function paintName(p, n)
    local tone = NS.ItemSearchCells.LevelTone(n.minLevel, NS.Compat.UnitLevel("player"))
    if tone == "plain" then return NS.Skin.Text(p.name, "text.heading") end
    local c = C.TONE[tone]
    p.name:SetTextColor(c.r, c.g, c.b)
end

local function creature(p, id, reuse)
    local facts = reuse and NP.Kept({ kind = "npc", id = id }) or NP.CreatureFacts(id)
    NS.Timing.Sub("facts")   -- the window show's paint parts (NS-DBG-2); the first badges in it
    facts = facts or { id = id }
    local n = type(facts.npc) == "table" and facts.npc or {}
    p.name:SetText(n.name or L["Creature %d"]:format(id))
    paintName(p, n)
    local me = { mapID = (NS.Compat.PlayerZone()), faction = NS.Compat.PlayerFactionLetter() }
    p.line:SetText(B.CreatureLine(facts, { reaction = NC.Reaction(facts.npc, me),
        zone = NC.MainZone(facts.zones, me, NS.Compat.MapName), worth = NP.WorthText(facts) }))
    return facts
end

local function quest(p, id)
    local q = NS.ItemSearch.State() == "loaded" and NS.NPCSearch.Quest(id) or nil
    q = q or { id = id }
    p.name:SetText(q.title or L["Quest %d"]:format(id))
    NS.Skin.Text(p.name, q.inLog and "is.inLog" or "text.heading")
    p.line:SetText(B.QuestLine(q))
    return q
end

--- Show the pane for `subject` (a creature or a quest) with its tabs, or hide it (an item, or nil).
--- Answers the facts it drew (NPC.Get's or NPC.Quest's, or `{ id }` before ForeverDB), or nil when
--- hidden. `m` is NS.Rows.Metrics' (the window's paint passes it); `reuse` a view-only repaint.
--- @param f table the window
--- @param subject table|nil
--- @param m table|nil
--- @param reuse boolean|nil
--- @return table|nil
function SP.Paint(f, subject, m, reuse)
    local p = f.subjectPane
    if not p then return nil end
    local kind = type(subject) == "table" and subject.kind or nil
    -- another subject than a creature ends a creature's badge run (NS-FIX-8)
    if kind ~= "npc" then NS.NPCSearchBadges.Cancel() end
    if kind ~= "npc" and kind ~= "quest" then
        p:Hide()
        NS.Wowhead.PaintButton(f, subject)
        return nil
    end
    reuse = reuse or NP.ReusePending()
    p.icon:SetTexture(NS.Icon(SP.ICON[kind]))
    local facts = kind == "npc" and creature(p, subject.id, reuse) or quest(p, subject.id)
    p:Show()
    NS.Timing.Sub("subject")
    NP.Paint(p, subject, facts, m or NS.Rows.Metrics(), reuse)
    NS.Wowhead.PaintButton(f, subject)
    return facts
end

--- While the window is being sized: the pane's table follows the new width (NS.NPCSearchPane).
--- @param f table the window
--- @param rowH number
function SP.Relayout(f, rowH)
    NP.Relayout(f.subjectPane, rowH)
end

-- ── the slash verb ──────────────────────────────────────────────────────────────────────────

--- `/sm npc <name or id>` (settings/Slash.lua): an id shows that creature; a name runs the window's
--- search with it and shows its first creature, the search's other groups listed beside it; nothing
--- opens the window. Answers whether the window shows. The window switched off says so once.
--- @param rest string|nil
--- @return boolean
function SP.SlashNPC(rest)
    local W = NS.ItemSearchWindow
    if not W.Available() then
        NS.Print(L["Search Master's window is switched off."])
        return false
    end
    local t = (tostring(rest or ""):gsub("^%s+", ""):gsub("%s+$", ""))
    if t == "" then return W.Open() end
    local q = NS.ItemSearchView.Classify(t)
    if q.kind == "id" then return W.ShowCreature(q.id) end
    W.SlashSearch(t)
    local first = W.Groups().creatures[1]
    if first then return W.ShowCreature(first.id) end
    return W.IsShown()
end
