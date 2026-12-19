local addonName, NS = ...
-- modules/Wowhead.lua — the Wowhead link (the owner's request of 2026-12-19): the address of an item,
-- a creature or a quest on WoW Forever's Wowhead pages, shown in a small copy window to copy from. The
-- game cannot open a web page, so the address sits selected in a box: Ctrl+C, then a paste in a
-- browser.
--
-- THE ADDRESS. C.ITEM_SEARCH.WOWHEAD.BASE .. "item=" .. id (also "npc=" and "quest="), the id a
-- positive whole number no larger than 2^31 - 1 (WH.MAX_ID: "%d" garbles a larger one on Lua 5.1);
-- any other kind or id answers nil and shows nothing.
--
-- THE WINDOW. LibKa0s-Widgets-1.0's CopyWindow (the collection's copy window: skinned by its owner,
-- fading in and out, Escape through UISpecialFrames and the box, resizable), one handle for the
-- session, built on the first show, titled "Wowhead Link" (window titles: the bare name). Item Search
-- adds a line under the title bar ("Press Ctrl+C to copy, then paste the link into your browser.") and
-- a Close button under the box, and puts the address back when a key is typed into the box. Opening it
-- again replaces the address in the same frame; every show selects the whole address and focuses the
-- box (CopyWindow's order). It opens over the Item Search window when that is shown. It is a plain
-- frame with no secure child, so it opens in combat, as the Item Search window does. Without the
-- library the address is printed in chat instead.
--
-- THREE WAYS IN:
--   * the Wowhead key (Bindings.xml's third row, `CLICK ItemSearchWowheadKey:LeftButton`, its button
--     made in modules/Window.lua; Ctrl-Alt-W set once per character by modules/ItemSearchKey.lua while
--     free): WH.Press reads what is under the pointer (WH.Hovered) and shows its address. Over nothing
--     it does nothing and prints nothing (the Item Search key prints nothing either); stood down it
--     refuses on the one refusal line, as the Item Search key does;
--   * the Wowhead button in the window's subject header (WH.BuildButton, WH.PaintButton, called by
--     modules/ItemSearchSubject.lua): at the header's top right for an item or a quest, beside
--     Nearest spawn on a creature while that shows. The item header's "Shift-click" hint moves to its
--     left. It hides with the fold (the window's FOLD_BODY lists `wowheadButton`);
--   * `/is wowhead [item|npc|quest] <id>` (settings/Slash.lua, WH.Slash): a bare number is an item;
--     no argument links what the open window shows; nothing shown, or anything else, prints the usage.
--
-- WHAT IS UNDER THE POINTER (WH.Hovered), first that answers:
--   1. a row of the Item Search window under the mouse (Compat.MouseFocus, walked up to the row
--      marked `tipRow`, which must sit inside the window): a table row's item, creature or quest
--      (`_item`, `_npc`, `_quest`), an item overlay's item, a match row's item, a group row's creature
--      or quest;
--   2. an item tooltip (NS.ItemSearchKey.HoveredItem: GameTooltip and its comparisons, never a pinned
--      chat link);
--   3. a creature's unit tooltip (NS.ItemSearchKey.HoveredCreature);
--   4. a quest: GameTooltip's own data when the client names it a Quest (Compat.TooltipQuestID), else
--      a quest log entry under the mouse (Compat.QuestOfFrame: a `questID` on the entry, or the
--      1.12-style QuestLogTitle button's log index).
-- A forbidden frame (Compat.IsForbiddenFrame) is never read: the row walk stops at one, and
-- Compat.QuestOfFrame answers nil for one.

NS.Wowhead = NS.Wowhead or {}
local WH = NS.Wowhead
local C, L = NS.Constants, NS.L
local K = C.ITEM_SEARCH.WOWHEAD

local Compat = NS.Compat

WH.FRAME_NAME = "ItemSearchWowheadWindow"   -- the UISpecialFrames entry
WH.SCROLL_NAME = "ItemSearchWowheadScroll"
WH.WIDTH, WH.HEIGHT = 460, 150
WH.BUTTON_W = 90                             -- the header button's width
WH.KINDS = { item = true, npc = true, quest = true }
WH.USAGE = "/is wowhead [item|npc|quest] <id>"
WH.MAX_ID = 2 ^ 31 - 1                       -- the largest id an address carries
WH.NAME_GAP = 8                              -- the item name's gap before the Shift-click hint

local TITLE_H = 30      -- CopyWindow's title bar
local ROW_DEPTH = 4     -- how far up from the mouse's frame a row is looked for
local WINDOW_DEPTH = 12 -- how far up from that row the Item Search window is looked for

local win        -- the copy window's handle, made on first use
local shownURL   -- the address in the box

local function ISW() return NS.ItemSearchWindow end
local function IK() return NS.ItemSearchKey end

-- A positive whole number no larger than WH.MAX_ID (a number, or a string of digits), or nil.
local function idOf(v)
    if type(v) == "string" then v = v:match("^%d+$") and tonumber(v) or nil end
    if Compat.IsSecret(v) or type(v) ~= "number" or v ~= v or v <= 0 or v > WH.MAX_ID or v % 1 ~= 0 then
        return nil
    end
    return v
end

--- The Wowhead address of `kind` ("item", "npc", "quest") `id`, or nil.
--- @param kind string
--- @param id number|string
--- @return string|nil
function WH.URL(kind, id)
    id = idOf(id)
    if not (id and WH.KINDS[kind]) then return nil end
    return ("%s%s=%d"):format(K.BASE, kind, id)
end

-- ── the window ──────────────────────────────────────────────────────────────────────────────

--- The copy window's handle (LibKa0s-Widgets-1.0's CopyWindow), made once; nil without the library.
--- @return table|nil
function WH.Window()
    if win then return win end
    local Widgets = LibStub and LibStub("LibKa0s-Widgets-1.0", true)
    if not (Widgets and type(Widgets.CopyWindow) == "function") then return nil end
    win = Widgets.CopyWindow({
        addonName = addonName, name = WH.FRAME_NAME, scrollName = WH.SCROLL_NAME,
        title = L["Wowhead Link"], width = WH.WIDTH, height = WH.HEIGHT,
        font = C.FONT_MONO, fontSize = 12,
        anchorTo = function() return ISW().Frame() end,
    })
    return win
end

-- Item Search's parts on the copy window: the line, the Close button, the box between them, and the
-- address put back over a typed key.
local function decorate(f)
    local hint = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    NS.Skin.Font(hint)
    NS.Skin.Text(hint, "text.muted")
    hint:SetJustifyH("LEFT")
    hint:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -(TITLE_H + 8))
    hint:SetPoint("RIGHT", f, "RIGHT", -12, 0)
    hint:SetText(L["Press Ctrl+C to copy, then paste the link into your browser."])
    f.hint = hint
    f.closeBottom = NS.Chrome.TextButton(f, 80, nil, L["Close"], function() WH.Hide() end)
    f.closeBottom:SetPoint("BOTTOM", f, "BOTTOM", 0, 14)
    f.scroll:ClearAllPoints()
    f.scroll:SetPoint("TOPLEFT", f, "TOPLEFT", 8, -(TITLE_H + 28))
    f.scroll:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -28, 14 + C.WINDOW.CONTROL_H + 8)
    f.edit:HookScript("OnTextChanged", function(self, user)
        if user and shownURL and self:GetText() ~= shownURL then
            self:SetText(shownURL)
            self:HighlightText()
        end
    end)
end

--- The window's frame (built and dressed on first use), or nil without the library.
--- @return table|nil
function WH.Frame()
    local w = WH.Window()
    if not w then return nil end
    local f = w:GetFrame()
    if not f.hint then decorate(f) end
    return f
end

--- Show the address of `kind` `id` in the window (the same frame each time, the address replaced,
--- selected and focused). Answers false when there is no address; without the library the address
--- goes to chat.
--- @param kind string
--- @param id number|string
--- @return boolean
function WH.Show(kind, id)
    local url = WH.URL(kind, id)
    if not url then return false end
    local f = WH.Frame()
    if not f then
        NS.Print(url)
        return true
    end
    shownURL = url
    win:Show(url)
    NS.Debug("SEARCH", "wowhead link %s", url)
    return true
end

function WH.Hide()
    if win then win:Hide() end
end

--- Whether the window is shown (the logical state: false from the start of a fade-out).
--- @return boolean
function WH.IsShown()
    local f = win and win:GetFrame()
    return f ~= nil and NS.FadeShown(f)
end

--- The box's text (the tests), or nil before the first show.
--- @return string|nil
function WH.Text()
    return win and win:GetText() or nil
end

-- ── what is under the pointer ───────────────────────────────────────────────────────────────

local function parentOf(f)
    if type(f) ~= "table" or type(f.GetParent) ~= "function" then return nil end
    local ok, p = pcall(f.GetParent, f)
    return ok and type(p) == "table" and p or nil
end

local function inWindow(f)
    local frame = ISW().Frame()
    if not frame then return false end
    for _ = 1, WINDOW_DEPTH do
        if f == nil then return false end
        if f == frame then return true end
        f = parentOf(f)
    end
    return false
end

-- A marked row's subject: its own item, creature or quest; a match row's item; a group row's.
local function subjectOfRow(row, focus)
    if focus ~= row and idOf(rawget(focus, "itemID")) then return "item", rawget(focus, "itemID") end
    local item, npc, quest = idOf(rawget(row, "_item")), idOf(rawget(row, "_npc")), idOf(rawget(row, "_quest"))
    if item then return "item", item end
    if npc then return "npc", npc end
    if quest then return "quest", quest end
    local group, id = rawget(row, "group"), idOf(rawget(row, "subjectID"))
    local kind = group and NS.ItemSearchBrowse.KIND[group]
    if kind and id then return kind, id end
    item = idOf(rawget(row, "itemID"))
    if item then return "item", item end
    return nil
end

--- The subject of the Item Search window's row under the mouse (`focus`, the mouse's frame), or nil.
--- @param focus table|nil
--- @return string|nil kind, number|nil id
function WH.RowSubject(focus)
    local f = focus
    for _ = 1, ROW_DEPTH do
        if type(f) ~= "table" or Compat.IsForbiddenFrame(f) then return nil end
        if rawget(f, "tipRow") == true then
            if not inWindow(f) then return nil end
            return subjectOfRow(f, focus)
        end
        f = parentOf(f)
    end
    return nil
end

--- What is under the pointer (see the header), or nil.
--- @return string|nil kind, number|nil id
function WH.Hovered()
    local focus = Compat.MouseFocus()
    local kind, id = WH.RowSubject(focus)
    if kind then return kind, id end
    id = idOf(IK().HoveredItem())
    if id then return "item", id end
    id = idOf(IK().HoveredCreature())
    if id then return "npc", id end
    id = idOf(Compat.TooltipQuestID(_G.GameTooltip) or Compat.QuestOfFrame(focus))
    if id then return "quest", id end
    return nil
end

--- The Wowhead key's press (the binding button's click). Answers "refused", "none" (nothing under
--- the pointer: nothing done, nothing printed) or the kind it showed.
--- @return string
function WH.Press()
    local line = NS.StoodDownRefusal()
    if line then
        NS.Print(line)
        return "refused"
    end
    local t = NS.Timing.Start("wowhead key")
    local kind, id = WH.Hovered()
    NS.Timing.Mark(t, "decide")
    local act = kind and WH.Show(kind, id) and kind or "none"
    NS.Timing.Done(t, kind and ("act=%s=%d"):format(kind, id) or "act=none")
    return act
end

-- ── the header button ───────────────────────────────────────────────────────────────────────

local function buttonTip()
    local s = ISW().Subject()
    local url = s and WH.URL(s.kind, s.id)
    if not url then return end
    return L["Wowhead link"], NS.TipMarks.Row(L["Shows"], url), NS.TipMarks.Hint(L["Click: show the link to copy"])
end

--- Build the Wowhead button on window `f` (`f.wowheadButton`), hidden; the subject pane `p` is
--- modules/ItemSearchSubject.lua's, whose top right it sits at.
--- @param f table the window
--- @param p table the subject pane
function WH.BuildButton(f, p)
    local b = NS.Chrome.TextButton(f, WH.BUTTON_W, "ph:link", L["Wowhead"], function()
        local s = ISW().Subject()
        if s then WH.Show(s.kind, s.id) end
    end)
    b:SetFrameLevel(p:GetFrameLevel() + 2)
    NS.Chrome.AttachTooltip(b, buttonTip, "chrome")
    b:SetPoint("TOPRIGHT", p, "TOPRIGHT", 0, 0)
    b:Hide()
    f.wowheadButton = b
    -- the item header's hint stands left of the button, and the item's name stops short of the hint
    -- (one line as before, a long name truncated there rather than run under the hint)
    f.linkHint:ClearAllPoints()
    f.linkHint:SetPoint("RIGHT", b, "LEFT", -8, 0)
    f.name:SetPoint("RIGHT", f.linkHint, "LEFT", -WH.NAME_GAP, 0)
    -- the name's hover and Shift-click area is the name as drawn, not the space after a short one
    -- (IS13-R2): sized each time the name is set (its one set-name path, SetText) or the window resizes
    local nb, setText = f.nameButton, f.name.SetText
    nb:ClearAllPoints()
    nb:SetPoint("TOPLEFT", f.name, "TOPLEFT", 0, 0)
    nb:SetPoint("BOTTOMLEFT", f.name, "BOTTOMLEFT", 0, 0)
    f.name.SetText = function(fs, ...)
        setText(fs, ...)
        WH.SizeName(f)
    end
    f:HookScript("OnSizeChanged", function() WH.SizeName(f) end)
end

--- Size the item name's button (`f.nameButton`) to the name as drawn: its string width, capped at the
--- name's own width (its points end at the link hint, where a long name truncates).
--- @param f table the window
function WH.SizeName(f)
    local w, cap = f.name:GetStringWidth() or 0, f.name:GetWidth() or 0
    if cap > 0 and w > cap then w = cap end
    f.nameButton:SetWidth(math.max(1, w))
end

--- Place and show the button for `subject` (nil, an item, a creature or a quest): beside Nearest spawn
--- on a creature while that shows, else at the header's top right; hidden with no subject.
--- @param f table the window
--- @param subject table|nil
function WH.PaintButton(f, subject)
    local b, p = f.wowheadButton, f.subjectPane
    if not b then return end
    local on = type(subject) == "table" and WH.URL(subject.kind, subject.id) ~= nil
    b:SetShown(on)
    if not on then return end
    b:ClearAllPoints()
    if subject.kind == "npc" and p.nearest and p.nearest:IsShown() then
        b:SetPoint("TOPRIGHT", p.nearest, "TOPLEFT", -4, 0)
    else
        b:SetPoint("TOPRIGHT", p, "TOPRIGHT", 0, 0)
    end
end

-- ── the slash verb ──────────────────────────────────────────────────────────────────────────

local function usage()
    NS.Print(L["Usage: %s"]:format(WH.USAGE))
    return false
end

-- The kind and id `rest` names (see the header), or nil.
local function parse(rest)
    local words = {}
    for w in tostring(rest or ""):gmatch("%S+") do words[#words + 1] = w end
    if #words == 1 then return "item", idOf(words[1]) end
    if #words == 2 then
        local kind = words[1]:lower()
        if WH.KINDS[kind] then return kind, idOf(words[2]) end
    end
    return nil
end

--- `/is wowhead [item|npc|quest] <id>` (settings/Slash.lua). Answers whether a link shows.
--- @param rest string|nil
--- @return boolean
function WH.Slash(rest)
    if tostring(rest or ""):match("^%s*$") then
        local s = ISW().IsShown() and ISW().Subject() or nil
        if not s then return usage() end
        return WH.Show(s.kind, s.id)
    end
    local kind, id = parse(rest)
    if not (kind and id) then return usage() end
    return WH.Show(kind, id)
end

-- The stand-down: the window comes down with the addon (slash-commands-§7).
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function() WH.Hide() end
