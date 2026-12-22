local _, NS = ...
-- modules/ItemSearchTipIcons.lua — the creature tooltip's item icons (IR-IS-T3, ruling R4;
-- Ka0sAddonsCommonTasks docs/2026-12-21-IS_REDESIGN_LK140/03_SPEC.md §2.3): every Top drops and Still
-- need row starts with the item's own icon, cropped 0.08 (LibKa0s-Core's SetIcon, skinning-§11), with
-- a 1 px edge in the verdict's tone (Keep green, Hold yellow, Vendor amber, Auction blue, Toss red;
-- C.ITEM_SEARCH.BADGE.TONE). Still need's rows take Keep's tone (a collectible you lack), and no check
-- mark. With the badge off (tooltip.badge), or a drop with no verdict yet, the edge is neutral.
--
-- WHY A HUNG FRAME. Inline texture markup cannot draw a border, so each icon is a small frame of the
-- tooltip's own (the edge a WHITE8X8 fill in the tone, the art inset one physical pixel over it) that
-- the shared block hangs on its line (block:Hang, LibKa0s-TooltipBlock-1.0) INDENT units in from the
-- left, and the line's text starts with a transparent spacer as wide as the icon (IST.Blank), so the
-- client lays the line and the tooltip's width out around it. Kept like the
-- crafting columns: made once per tooltip and slot, claimed again by every paint, the slots past this
-- paint's hidden at once, the rest swept by the block on the next frame when nothing claims them.
-- The spec named S.IconBorder for the edge; its edge is the skin's `icon.outline` and takes no tone, so
-- the edge is this frame's own fill and the crop goes through LibKa0s-Core's SetIcon (skinning-§11).
-- The hang is within the tooltip budget (tests/perf_budgets.lua's npcHoverIcons*), so the spec's
-- fallback (a tinted square glyph after the name) is not used.
--
-- A WARM PAINT SETS NOTHING: each frame's size, inset, tone and art are set again only when they moved,
-- and the spaced text is kept on the cached line per size and asked width.
--
-- THE ROOM IS MEASURED (FU-IS-GAP2). The client draws the spacer escape narrower than its asked width:
-- the owner's screenshot (2026-12-22, Forever) has the line at x=13, the hung icon at x=20..36 where it
-- was asked, and the name at x=36 where 13 + INDENT + icon + GAP = 39 was asked, about 12% short, and
-- FU-IS-GAP's one-unit-tall spacer did not change it (that commit read the loss as the tall escape's;
-- the theory did not hold). So the spacer's drawn width is measured: a hidden probe FontString on the
-- tooltip (ISTI.Probe), set to the line's own font as drawn (its face, height and flags, read off the
-- line's left font string after the role font is on it), measures the escape asked at the wanted width
-- W = INDENT + size + GAP; the width asked is then ISTI.Correct(W, drawn) = ceil(W * W / drawn), one
-- step, never below W nor above twice W. Kept per tooltip, face, height, flags and icon size, so a
-- warm paint measures nothing and a new font (EllesmereUI's re-font, a skin or size switch) measures
-- again on its next paint. A line written before its font was known is written again in place
-- (ISTI.Fit). No width from the probe (none made, or 0): W is asked, as before, tried again on the
-- next PROBE_TRIES paints and then kept.

NS.ItemSearchTipIcons = NS.ItemSearchTipIcons or {}
local ISTI = NS.ItemSearchTipIcons
local C = NS.Constants
local Compat = NS.Compat

local Core = LibStub and LibStub("LibKa0s-Core-1.0", true)
local K = C.ITEM_SEARCH.TIP_ICON
local TONE = C.ITEM_SEARCH.BADGE.TONE
local WHITE = "Interface\\Buttons\\WHITE8X8"
local AT = { point = "LEFT", x = K.INDENT }

local slots = setmetatable({}, { __mode = "k" })   -- tooltip -> { [k] = { frame, edge, art, ... } }
local iconMemo = {}                                  -- item id -> its icon (the client's answer)
local probes = setmetatable({}, { __mode = "k" })   -- tooltip -> its hidden probe FontString
local rooms = setmetatable({}, { __mode = "k" })    -- tooltip -> { last = { [size] = asked }, face -> px -> flags -> size -> room }

--- Item `id`'s icon: the client's (NS.Compat.ItemIcon, which needs no item cache), kept per id; the
--- media fallback (C.ITEM_SEARCH.TIP_ICON.FALLBACK) when the client has none. Nil without either.
--- @param id number
--- @return number|string|nil
function ISTI.Icon(id)
    local icon = iconMemo[id]
    if icon == nil and id ~= nil then
        icon = NS.Compat.ItemIcon(id)
        if icon ~= nil then iconMemo[id] = icon end
    end
    return icon or NS.Icon(K.FALLBACK)
end

--- The edge's tone for a verdict answer (NS.ItemSearchAuction.Look's look, C.ITEM_SEARCH.BADGE.TONE),
--- or the neutral tone for none.
--- @param v table|nil
--- @return string
function ISTI.ToneOf(v)
    if type(v) ~= "table" then return K.NEUTRAL end
    return TONE[NS.ItemSearchAuction.Look(v)] or K.NEUTRAL
end

--- The icon's side for body text of `body` points: the line's height (C.ITEM_SEARCH.TIP_ICON.PAD more).
--- @param body number
--- @return number
function ISTI.Size(body)
    return (tonumber(body) or 11) + K.PAD
end

--- `line`'s text after the icon's room (a transparent spacer `asked` units wide, INDENT + size + GAP
--- when not given), kept on the line per size and asked width, so a warm paint builds no string. The
--- same room starts a row's sub-line (line.underIcon, the "for <quest>" line), so its text starts where
--- the name does (FU-IS-GAP, F1). The spacer is one unit tall; the hung icon gives the line its height.
--- The asked width is ISTI.Asked's, corrected by measure (FU-IS-GAP2, ISTI.Fit).
--- @param line table
--- @param size number
--- @param asked number|nil
--- @return string
function ISTI.Spaced(line, size, asked)
    asked = asked or (K.INDENT + size + K.GAP)
    if line.spacedSize ~= size or line.spacedAsk ~= asked then
        line.spaced = NS.ItemSearchTip.Blank(asked, 1) .. line.text
        line.spacedSize, line.spacedAsk = size, asked
    end
    return line.spaced
end

--- The width to ask an escape for so it is drawn `wanted` wide, when asked at `wanted` it was drawn
--- `drawn` wide: ceil(wanted * wanted / drawn), one corrective step, never below `wanted` and never
--- above C.ITEM_SEARCH.TIP_ICON.STRETCH times it. `wanted` itself for no measure (nil, 0, NaN) or one
--- at least as wide as asked (FU-IS-GAP2).
--- @param wanted number
--- @param drawn number|nil
--- @return number
function ISTI.Correct(wanted, drawn)
    if type(drawn) ~= "number" or drawn ~= drawn or drawn <= 0 or drawn >= wanted then return wanted end
    return math.min(math.ceil(wanted * wanted / drawn), K.STRETCH * wanted)
end

--- `tip`'s hidden probe FontString (made on first ask; nil when the tooltip cannot make one), on the
--- tooltip itself so it measures at the tooltip's own scale. Also the tests' handle on the measure.
--- @param tip table
--- @return table|nil
function ISTI.Probe(tip)
    local fs = probes[tip]
    if fs ~= nil then return fs or nil end
    fs = type(tip) == "table" and type(tip.CreateFontString) == "function" and tip:CreateFontString(nil, "BACKGROUND") or nil
    if fs and type(fs.Hide) == "function" then fs:Hide() end
    probes[tip] = fs or false
    return fs
end

-- `tip`'s rooms, made on first use.
local function roomsOf(tip)
    local r = rooms[tip]
    if not r then
        r = { last = {} }
        rooms[tip] = r
    end
    return r
end

-- A branch of `t` under `key`, made on first use.
local function under(t, key)
    local b = t[key]
    if not b then b = {}; t[key] = b end
    return b
end

-- The escape asked at `wanted`, measured on `tip`'s probe in face `face` at `px` with `flags`: the
-- drawn width, or nil when there is none to read.
local function measure(tip, wanted, face, px, flags)
    local probe = ISTI.Probe(tip)
    if not (probe and type(probe.SetFont) == "function" and type(probe.GetStringWidth) == "function") then return nil end
    probe:SetFont(face, px, flags)
    probe:SetText(NS.ItemSearchTip.Blank(wanted, 1))
    local w = probe:GetStringWidth()
    if Compat.IsSecret(w) or type(w) ~= "number" then return nil end
    return w
end

-- The room for icon `size` on `tip` in the font face/px/flags: `{ asked, done, tries }`, measured
-- while not done (FU-IS-GAP2).
local function roomFor(tip, face, px, flags, size)
    local r = roomsOf(tip)
    local bySize = under(under(under(r, face), px), flags)
    local room = bySize[size]
    if room and room.done then return room end
    if not room then
        room = { asked = K.INDENT + size + K.GAP, done = false, tries = 0 }
        bySize[size] = room
    end
    local wanted = K.INDENT + size + K.GAP
    local drawn = measure(tip, wanted, face, px, flags)
    if drawn and drawn > 0 then
        room.asked, room.done = ISTI.Correct(wanted, drawn), true
        NS.Debug("TIP", "tip icon room: asked %d, drawn %.1f, now asking %d (font %s %d)", wanted, drawn, room.asked,
            face, math.floor(px + 0.5))
    else
        room.tries = room.tries + 1
        room.asked, room.done = wanted, room.tries >= K.PROBE_TRIES
    end
    return room
end

--- The width a creature row's spacer asks before its line's font is known: the last room fitted on
--- `tip` for icon `size`, else the wanted INDENT + size + GAP (FU-IS-GAP2).
--- @param tip table
--- @param size number
--- @return number
function ISTI.Asked(tip, size)
    local r = rooms[tip]
    return r and r.last[size] or (K.INDENT + size + K.GAP)
end

--- After `line` was written on `tip` and its role font put on its left font string `fs`: the room
--- measured for that font (ISTI.Correct, once per tooltip, face, height, flags and icon `size`), and the
--- line written again in place when it asked another width. A warm paint reads the font and nothing
--- more. Nothing without a plain font (FU-IS-GAP2).
--- @param tip table
--- @param line table
--- @param size number
--- @param fs table|nil
function ISTI.Fit(tip, line, size, fs)
    local face, px, flags = NS.ItemSearchTipFonts.PlainFont(fs)
    if not face then return end
    local asked = roomFor(tip, face, px, flags, size).asked
    rooms[tip].last[size] = asked
    if line.spacedAsk == asked and line.spacedSize == size then return end
    local text = ISTI.Spaced(line, size, asked)
    if type(fs.SetText) == "function" then fs:SetText(text) end
end

-- The k-th slot on `tip`, made on first use: the frame, its edge fill under the art.
local function slotOf(tip, k)
    local list = slots[tip]
    if not list then
        list = {}
        slots[tip] = list
    end
    local s = list[k]
    if s then return s end
    if type(CreateFrame) ~= "function" then return nil end
    local f = CreateFrame("Frame", nil, tip)
    if type(f) ~= "table" or type(f.CreateTexture) ~= "function" then return nil end
    local edge = f:CreateTexture(nil, "BACKGROUND")
    edge:SetTexture(WHITE)
    edge:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
    edge:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
    s = { frame = f, edge = edge, art = f:CreateTexture(nil, "ARTWORK") }
    f:Hide()
    list[k] = s
    return s
end

-- The art one physical pixel in from the frame's edge (LibKa0s-Core's PixelSize), anchored again only
-- when that moved.
local function inset(s)
    local e = Core and type(Core.PixelSize) == "function" and Core.PixelSize(s.frame, 1) or 1
    if s.inset == e then return end
    s.art:ClearAllPoints()
    s.art:SetPoint("TOPLEFT", s.frame, "TOPLEFT", e, -e)
    s.art:SetPoint("BOTTOMRIGHT", s.frame, "BOTTOMRIGHT", -e, e)
    s.inset = e
end

local function setArt(art, icon)
    if Core and type(Core.SetIcon) == "function" then
        Core.SetIcon(art, icon)
    else
        art:SetTexture(icon)
    end
end

--- Claim slot `k` on `tip` for line `n` (the block's line index): `icon` at `size` with its edge in
--- `tone`, hung by `block` (IST.Block) INDENT units in from the line's left. Each part is set again
--- only when it moved. Hidden when the line cannot be hung.
--- @param tip table
--- @param block table
--- @param k number
--- @param n number|nil
--- @param icon number|string|nil
--- @param tone string
--- @param size number
function ISTI.Claim(tip, block, k, n, icon, tone, size)
    local s = slotOf(tip, k)
    if not s then return end
    if not (n and block:Hang(tip, n, s.frame, AT)) then s.frame:Hide(); return end
    if s.size ~= size then s.frame:SetSize(size, size); s.size = size end
    inset(s)
    local looks = NS.ItemSearchTip.LooksGeneration()
    if s.tone ~= tone or s.looks ~= looks then
        s.edge:SetVertexColor(NS.ItemSearchTip.Parts.rgb(tone))
        s.tone, s.looks = tone, looks
    end
    if s.icon ~= icon then setArt(s.art, icon); s.icon = icon end
end

--- After a paint that claimed `k` slots on `tip`: the rest come down now (as the crafting columns').
--- @param tip table
--- @param k number
function ISTI.Settle(tip, k)
    local list = slots[tip]
    if not list then return end
    for i = k + 1, #list do list[i].frame:Hide() end
end

--- `tip`'s slots `{ frame, edge, art, icon, tone, size }` (for the tests and diagnostics), or nil.
--- @param tip table
--- @return table|nil
function ISTI.Of(tip)
    return slots[tip]
end
