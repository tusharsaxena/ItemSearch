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
-- client lays the line and the tooltip's width out around it: nothing is measured. Kept like the
-- crafting columns: made once per tooltip and slot, claimed again by every paint, the slots past this
-- paint's hidden at once, the rest swept by the block on the next frame when nothing claims them.
-- The spec named S.IconBorder for the edge; its edge is the skin's `icon.outline` and takes no tone, so
-- the edge is this frame's own fill and the crop goes through LibKa0s-Core's SetIcon (skinning-§11).
-- The hang is within the tooltip budget (tests/perf_budgets.lua's npcHoverIcons*), so the spec's
-- fallback (a tinted square glyph after the name) is not used.
--
-- A WARM PAINT SETS NOTHING: each frame's size, inset, tone and art are set again only when they moved,
-- and the spaced text is kept on the cached line per size.

NS.ItemSearchTipIcons = NS.ItemSearchTipIcons or {}
local ISTI = NS.ItemSearchTipIcons
local C = NS.Constants

local Core = LibStub and LibStub("LibKa0s-Core-1.0", true)
local K = C.ITEM_SEARCH.TIP_ICON
local TONE = C.ITEM_SEARCH.BADGE.TONE
local WHITE = "Interface\\Buttons\\WHITE8X8"
local AT = { point = "LEFT", x = K.INDENT }

local slots = setmetatable({}, { __mode = "k" })   -- tooltip -> { [k] = { frame, edge, art, ... } }
local iconMemo = {}                                  -- item id -> its icon (the client's answer)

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

--- `line`'s text after the icon's room (a transparent spacer INDENT + size + GAP wide), kept on the
--- line per size, so a warm paint builds no string. The same room starts a row's sub-line
--- (line.underIcon, the "for <quest>" line), so its text starts where the name does (FU-IS-GAP, F1).
--- The spacer is one unit tall, never the icon's height: an escape taller than the line's text is drawn
--- narrower than asked, which took the GAP back and left the name touching the icon (the owner's
--- screenshot, 2026-12-22). One unit tall, its width is the asked width, as the crafting column's room.
--- @param line table
--- @param size number
--- @return string
function ISTI.Spaced(line, size)
    if line.spacedSize ~= size then
        line.spaced = NS.ItemSearchTip.Blank(K.INDENT + size + K.GAP, 1) .. line.text
        line.spacedSize = size
    end
    return line.spaced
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
