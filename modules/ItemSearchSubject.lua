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
-- and its tables hide, and this pane shows: an icon (a paw print, a scroll), the name (a quest in your
-- log in the in-log token, is.inLog), the line (level, rank, spawns, id; a quest's level, minimum
-- level, in your log, id) and a summary line of what the creature's tabs will hold, or who gives and
-- takes the quest. NS-IS-04 puts the creature's tabs and the quest view under the same header. The
-- facts come from NS.NPCSearch (NPC.Get, NPC.Quest), read only once ForeverDB is loaded: before it, the
-- pane names the subject by its id and the window's ForeverDB notice says why.

NS.ItemSearchSubject = NS.ItemSearchSubject or {}
local SP  = NS.ItemSearchSubject
local B   = NS.ItemSearchBrowse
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

--- Build the pane under `top` at `x` from the window's left (`f.subjectPane`), hidden.
--- @param f table the window
--- @param x number
--- @param iconSize number
function SP.Build(f, x, iconSize)
    local p = CreateFrame("Frame", nil, f)
    p:SetPoint("TOPLEFT", f.top, "BOTTOMLEFT", x, -8)
    p:SetPoint("RIGHT", f, "RIGHT", -C.WINDOW.INSET, 0)
    p:SetHeight(iconSize + 40)
    p.icon = p:CreateTexture(nil, "ARTWORK")
    p.icon:SetSize(iconSize, iconSize)
    p.icon:SetPoint("TOPLEFT", p, "TOPLEFT", 0, 0)
    NS.SkinPaint(p.icon, function(t) t:SetVertexColor(NS.SkinColor("icon.tint")) end)
    p.name = text(p, "GameFontNormal")
    p.name:SetPoint("TOPLEFT", p.icon, "TOPRIGHT", 8, -1)
    p.name:SetWordWrap(false)
    p.line = text(p, "GameFontHighlightSmall", "text.muted")
    p.line:SetPoint("TOPLEFT", p.name, "BOTTOMLEFT", 0, -3)
    p.summary = text(p, "GameFontHighlightSmall", "text.muted")
    p.summary:SetPoint("TOPLEFT", p.icon, "BOTTOMLEFT", 0, -26)
    p.summary:SetPoint("RIGHT", p, "RIGHT", 0, 0)
    p.summary:SetWordWrap(true)
    p:Hide()
    f.subjectPane = p
end

local function creature(p, id)
    local facts = NS.ItemSearch.State() == "loaded" and NS.NPCSearch.Get(id, { badge = false }) or nil
    facts = facts or { id = id }
    local n = type(facts.npc) == "table" and facts.npc or {}
    p.name:SetText(n.name or L["Creature %d"]:format(id))
    NS.Skin.Text(p.name, "text.title")
    p.line:SetText(B.CreatureLine(facts))
    p.summary:SetText(B.CreatureSummary(facts) or "")
    return facts
end

local function quest(p, id)
    local q = NS.ItemSearch.State() == "loaded" and NS.NPCSearch.Quest(id) or nil
    q = q or { id = id }
    p.name:SetText(q.title or L["Quest %d"]:format(id))
    NS.Skin.Text(p.name, q.inLog and "is.inLog" or "text.title")
    p.line:SetText(B.QuestLine(q))
    p.summary:SetText(B.QuestSummary(q) or "")
    return q
end

--- Show the pane for `subject` (a creature or a quest), or hide it (an item, or nil). Answers the
--- facts it drew (NPC.Get's or NPC.Quest's, or `{ id }` before ForeverDB), or nil when hidden.
--- @param f table the window
--- @param subject table|nil
--- @return table|nil
function SP.Paint(f, subject)
    local p = f.subjectPane
    if not p then return nil end
    local kind = type(subject) == "table" and subject.kind or nil
    if kind ~= "npc" and kind ~= "quest" then
        p:Hide()
        return nil
    end
    p.icon:SetTexture(NS.Icon(SP.ICON[kind]))
    local facts = kind == "npc" and creature(p, subject.id) or quest(p, subject.id)
    p.summary:SetShown(p.summary:GetText() ~= "")
    p:Show()
    return facts
end
