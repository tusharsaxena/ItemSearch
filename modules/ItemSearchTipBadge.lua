local _, NS = ...
-- modules/ItemSearchTipBadge.lua — the verdict badge's look and frames: the Keep / Hold / Auction /
-- Vendor / Toss pill the item tooltip hangs on its label line (modules/ItemSearchTip.lua) and the
-- Item Search window's verdict panel shows above its breakdown (modules/ItemSearchVerdictPanel.lua).
-- One builder, so both draw the same pill (R4-DW-11). Moved out of modules/ItemSearchTip.lua when the
-- badge's look became settings (the owner, 2026-11-28: "the badge font is not very readable - give it
-- an outline (make this text configurable - font color, font flags, background colors per verdict
-- type, etc)"), which kept that file under the layout cap.
--
-- THE LOOK (settings/ItemSearchRows.lua, Item tooltip > Badge), read when a badge's parts are built
-- (IST.Badge, memoized until a badge setting or the skin moves: the rows' onChange empties the memo
-- through IST.ForgetLooks):
--   * tooltip.badgeSize    the text's size in points, C.ITEM_SEARCH.BADGE.SIZE.MIN to MAX (10);
--   * tooltip.badgeFlags   the text's font flags: "" (none), "OUTLINE" (the default, the
--                          readability fix) or "THICKOUTLINE";
--   * tooltip.badgeColorsFromSkin  on (the default): each look's fill is its tone (C.TONE, the
--                          skin's), its icon and text that tone times C.ITEM_SEARCH.BADGE.INK, the
--                          look the badge always had; off: the swatches below;
--   * tooltip.badgeColors.<look>.text / .background  each look's text (and icon) color and fill.
-- The pill's width estimate and its height follow the size and the flags (ISTB.Width, ISTB.Height),
-- so the room the tooltip reserves fits the text, and the fill is hung again when the height moves.
--
-- THE FRAMES (round 4 R4-DW-07; one rounded pill since R5-DW-02). One pill like ItemTree's: the
-- verdict's icon and "<Verdict> <score>" in its ink on a fill. The fill is LibKa0s' rounded `Ka0s
-- Glass` background (32 px art, an anti-aliased radius of 8: its corner cells are the art's outer
-- quarter) cut by texture coordinates into four corners RADIUS square, two edges and a middle, so its
-- corners are smooth at any size, the owner's "rough edged" square boxes gone; the client's plain
-- white square without the library. The text is in the skin's body face at the badge's size and
-- flags with no shadow, on a font object of its own where the client makes one (a 12.0.7 client draws
-- only a font object's shadow). Laid out by anchors alone (R5-DW-01): the caller hangs it by its left
-- (ISTB.Place, the text hanging from the icon) or by its right (ISTB.PlaceRight, the icon hanging
-- from the text), the text sizes itself, and the fill's pieces hang from the icon's left and the
-- text's right, so the post call measures nothing and the label never runs under the pill.
--
-- LOAD-BEARING: takes NS.Constants at load; NS.GetSetting, NS.SkinPaint, NS.SkinBodyFont and
-- NS.MediaBackground are read at call time. Before modules/ItemSearchTip.lua, which takes it at load.

NS.ItemSearchTipBadge = NS.ItemSearchTipBadge or {}
local ISTB = NS.ItemSearchTipBadge
local C = NS.Constants

-- ── the look ────────────────────────────────────────────────────────────────────────────────

local FLAGS = { [""] = true, OUTLINE = true, THICKOUTLINE = true }

local function tipDefault(key) return NS.defaults.profile.tooltip[key] end

--- The badge's text size and font flags, read now: a whole number of points in
--- C.ITEM_SEARCH.BADGE.SIZE's range, and "", "OUTLINE" or "THICKOUTLINE"; a stored value out of
--- shape reads as its default.
--- @return number size
--- @return string flags
function ISTB.Style()
    local S = C.ITEM_SEARCH.BADGE.SIZE
    local size = NS.GetSetting("tooltip.badgeSize")
    if type(size) ~= "number" or size ~= size then size = tipDefault("badgeSize") end
    size = math.min(S.MAX, math.max(S.MIN, math.floor(size + 0.5)))
    local flags = NS.GetSetting("tooltip.badgeFlags")
    if not FLAGS[flags] then flags = tipDefault("badgeFlags") end
    return size, flags
end

--- The room the tooltip reserves for a badge reading `text` at `size` and `flags`: GAP, PAD either
--- side, the icon and its gap, EM a character at the size, and what the outline adds.
--- @param text string
--- @param size number
--- @param flags string
--- @return number
function ISTB.Width(text, size, flags)
    local B = C.ITEM_SEARCH.BADGE
    return B.GAP + 2 * B.PAD + B.ICON + B.ICON_GAP + math.ceil(#text * size * B.EM) + (B.FLAG_PAD[flags] or 0)
end

--- The pill's height for text at `size`: HEIGHT, or the size and TEXT_PAD when that is more.
--- @param size number
--- @return number
function ISTB.Height(size)
    local B = C.ITEM_SEARCH.BADGE
    return math.max(B.HEIGHT, size + B.TEXT_PAD)
end

-- A stored color's r, g, b (keyed or positional), or nil for anything else.
local function decode(c)
    if type(c) ~= "table" then return nil end
    local r, g, b = c.r or c[1], c.g or c[2], c.b or c[3]
    if type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number" then return nil end
    return r, g, b
end

local function stored(look, part)
    local r, g, b = decode(NS.GetSetting("tooltip.badgeColors." .. look .. "." .. part))
    if r then return { r, g, b } end
    local d = tipDefault("badgeColors")[look][part]
    return { d.r, d.g, d.b }
end

--- A look's fill and ink (its icon's and text's color), each `{ r, g, b }`, read now: from the tone
--- `r`, `g`, `b` while the badge's colors follow the skin (the ink INK times the tone), else the
--- look's stored background and text colors.
--- @param look string a C.ITEM_SEARCH.BADGE.LOOKS key
--- @param r number
--- @param g number
--- @param b number
--- @return table fill
--- @return table ink
function ISTB.Colors(look, r, g, b)
    if NS.GetSetting("tooltip.badgeColorsFromSkin") ~= false then
        local k = C.ITEM_SEARCH.BADGE.INK
        return { r, g, b }, { r * k, g * k, b * k }
    end
    return stored(look, "background"), stored(look, "text")
end

-- ── the frames ──────────────────────────────────────────────────────────────────────────────

local Q = 0.25
local PIECES = {
    { "tl", 0, Q, 0, Q }, { "tr", 1 - Q, 1, 0, Q }, { "bl", 0, Q, 1 - Q, 1 }, { "br", 1 - Q, 1, 1 - Q, 1 },
    { "l", 0, Q, Q, 1 - Q }, { "r", 1 - Q, 1, Q, 1 - Q }, { "c", Q, 1 - Q, 0, 1 },
}

--- The pill's fill art: LibKa0s' `Ka0s Glass` background, else the client's plain white square.
--- @return string
function ISTB.Art()
    return NS.MediaBackground and NS.MediaBackground("Ka0s Glass") or NS.ItemSearchTip.RULE_TEXTURE
end

local function showBadge(st, on)
    for _, r in ipairs(st.regions) do
        if on and (r ~= st.icon or st.iconOn) then r:Show() else r:Hide() end
    end
end

-- The text's face: the skin's body font at the badge's size and flags (ISTB.Style, read now);
-- repainted on a skin switch (NS.SkinPaint) and when a badge's parts name another size or flags
-- (applyFace). The badge never draws a shadow (ink on the pill's own fill), so the shadow is taken off
-- once, when the text is made, and no switch moves it.
local function paintFace(f)
    local face = NS.SkinBodyFont and NS.SkinBodyFont() or nil
    if type(face) ~= "string" and type(f.GetFont) == "function" then face = f:GetFont() end
    if type(face) ~= "string" then face = STANDARD_TEXT_FONT end
    -- The ink the badge drew stays: a new face never puts back the template's color.
    local r, g, b, a
    if type(f.GetTextColor) == "function" then r, g, b, a = f:GetTextColor() end
    local size, flags = ISTB.Style()
    if type(face) == "string" then f:SetFont(face, size, flags) end
    if type(r) == "number" and type(f.SetTextColor) == "function" then f:SetTextColor(r, g, b, a) end
end

local function noShadow(f)
    if type(f.SetShadowOffset) == "function" then f:SetShadowOffset(0, 0) end
end

local fontObject   -- nil: not made yet; false: the client makes none
local objectFace   -- the size and flags the font object was last painted at
local function badgeFont(fs)
    if fontObject == nil then
        fontObject = false
        if type(CreateFont) == "function" then
            local obj = CreateFont("ItemSearchBadgeFont")
            if type(obj) == "table" then
                noShadow(obj)
                fontObject = NS.SkinPaint(obj, paintFace)
            end
        end
    end
    if fontObject then
        fs:SetFontObject(fontObject)
    else
        noShadow(fs)
        NS.SkinPaint(fs, paintFace)
    end
end

-- Paint the text again when `badge` names another size or flags than the face it has: the shared
-- font object once, or the badge's own string where the client makes no font object.
local function applyFace(st, badge)
    local key = badge.size .. "|" .. badge.flags
    if fontObject then
        if objectFace ~= key then paintFace(fontObject); objectFace = key end
    elseif st.face ~= key then
        paintFace(st.text)
    end
    st.face = key
end

-- The fill's seven pieces hung for a pill `h` tall: the corners on the icon's left and the text's
-- right, the edges and the middle between them.
local function hangFill(st, h)
    local B, P = C.ITEM_SEARCH.BADGE, st.piece
    for _, k in ipairs({ "tl", "tr", "bl", "br" }) do P[k]:ClearAllPoints() end
    P.tl:SetPoint("TOPLEFT", st.icon, "LEFT", -B.PAD, h / 2)
    P.bl:SetPoint("BOTTOMLEFT", st.icon, "LEFT", -B.PAD, -h / 2)
    P.tr:SetPoint("TOPRIGHT", st.text, "RIGHT", B.PAD, h / 2)
    P.br:SetPoint("BOTTOMRIGHT", st.text, "RIGHT", B.PAD, -h / 2)
    st.height = h
end

-- The fill's seven pieces on `parent`, onto `st`, hung from the icon's left and the text's right.
local function makeFill(parent, st)
    local B = C.ITEM_SEARCH.BADGE
    local art, R = ISTB.Art(), B.RADIUS
    local P = {}
    for _, p in ipairs(PIECES) do
        local t = parent:CreateTexture(nil, "ARTWORK")
        if type(t) ~= "table" then return false end
        t:SetTexture(art)
        if type(t.SetTexCoord) == "function" then t:SetTexCoord(p[2], p[3], p[4], p[5]) end
        P[p[1]] = t
        st.regions[#st.regions + 1] = t
    end
    for _, k in ipairs({ "tl", "tr", "bl", "br" }) do P[k]:SetSize(R, R) end
    st.piece = P
    hangFill(st, B.HEIGHT)
    P.l:SetPoint("TOPLEFT", P.tl, "BOTTOMLEFT"); P.l:SetPoint("BOTTOMRIGHT", P.bl, "TOPRIGHT")
    P.r:SetPoint("TOPLEFT", P.tr, "BOTTOMLEFT"); P.r:SetPoint("BOTTOMRIGHT", P.br, "TOPRIGHT")
    P.c:SetPoint("TOPLEFT", P.tl, "TOPRIGHT"); P.c:SetPoint("BOTTOMRIGHT", P.br, "BOTTOMLEFT")
    return true
end

--- The verdict badge's regions on `parent` (a tooltip, or the Item Search window's verdict panel):
--- `{ icon, text, piece, regions }`, `piece` the fill's seven textures by name (tl, tr, bl, br, l, r,
--- c), hidden. The caller hangs it with ISTB.Place and fills it with ISTB.Fill. Nil for a parent
--- that makes no texture or font string.
--- @param parent table
--- @return table|nil
function ISTB.Make(parent)
    if type(parent.CreateTexture) ~= "function" or type(parent.CreateFontString) ~= "function" then return nil end
    local B = C.ITEM_SEARCH.BADGE
    local mark = parent:CreateTexture(nil, "OVERLAY")
    local text = parent:CreateFontString(nil, "OVERLAY", "GameTooltipText")
    if type(mark) ~= "table" or type(text) ~= "table" then return nil end
    mark:SetSize(B.ICON, B.ICON)
    text:SetPoint("LEFT", mark, "RIGHT", B.ICON_GAP, 0)
    if type(text.SetWordWrap) == "function" then text:SetWordWrap(false) end
    badgeFont(text)
    local st = { icon = mark, text = text, regions = { mark, text } }
    if not makeFill(parent, st) then return nil end
    showBadge(st, false)
    return st
end

--- Hang a badge (ISTB.Make's) with its left edge at `x`, `y` from `relPoint` of `rel`: the icon's
--- left is PAD further in, and everything else follows it.
--- @param st table
--- @param rel table
--- @param relPoint string
--- @param x number
--- @param y number|nil
function ISTB.Place(st, rel, relPoint, x, y)
    local B = C.ITEM_SEARCH.BADGE
    st.icon:ClearAllPoints()
    st.icon:SetPoint("LEFT", rel, relPoint, x + B.PAD, y or 0)
    st.text:ClearAllPoints()
    st.text:SetPoint("LEFT", st.icon, "RIGHT", B.ICON_GAP, 0)
end

--- Hang a badge (ISTB.Make's) with its right edge at `x`, `y` from `relPoint` of `rel`: the text's
--- right is PAD further in, the icon ICON_GAP before the text (R5-DW-12, the tooltip's right side).
--- @param st table
--- @param rel table
--- @param relPoint string
--- @param x number
--- @param y number|nil
function ISTB.PlaceRight(st, rel, relPoint, x, y)
    local B = C.ITEM_SEARCH.BADGE
    st.text:ClearAllPoints()
    st.text:SetPoint("RIGHT", rel, relPoint, x - B.PAD, y or 0)
    st.icon:ClearAllPoints()
    st.icon:SetPoint("RIGHT", st.text, "LEFT", -B.ICON_GAP, 0)
end

--- Show or hide a badge's regions (ISTB.Make's).
--- @param st table
--- @param on boolean
function ISTB.Show(st, on)
    showBadge(st, on)
end

--- Draw `badge` (IST.Badge's parts) on `st` (ISTB.Make's regions): the fill in its `fill`, the icon
--- and "<Verdict> <score>" in its `ink`, the text at its size and flags, the pill as tall as its
--- `height`. Sets nothing when `st` already shows those parts (they are memoized, so a warm hover
--- sets nothing). Answers the room the tooltip reserves for it (`badge.width`, GAP included).
--- @param st table
--- @param badge table
--- @return number
function ISTB.Fill(st, badge)
    if st.badge == badge then return badge.width end
    local ink, fill = badge.ink, badge.fill
    applyFace(st, badge)
    if st.height ~= badge.height then hangFill(st, badge.height) end
    st.iconOn = badge.icon ~= nil
    if badge.icon then
        st.icon:SetTexture(badge.icon)
        st.icon:SetVertexColor(ink[1], ink[2], ink[3])
    end
    st.icon:SetWidth(badge.icon and C.ITEM_SEARCH.BADGE.ICON or 1)
    st.text:SetText(badge.text)
    st.text:SetTextColor(ink[1], ink[2], ink[3])
    for _, t in pairs(st.piece) do t:SetVertexColor(fill[1], fill[2], fill[3]) end
    st.badge = badge
    return badge.width
end
