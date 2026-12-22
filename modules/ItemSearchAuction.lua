local _, NS = ...
-- modules/ItemSearchAuction.lua — a Sell verdict's Auction or Vendor answer (R5-DW-13..16, the
-- owner: "if auction price (plus auction house cut) > vendor price by X% then give an AUCTION
-- verdict, else give a VENDOR verdict"). Its constants are C.ITEM_SEARCH.AUCTION (WoW Forever's
-- auction lengths and deposits).
--
-- THE RULE (IAU.Via, pure: every input is an argument). Per unit, from the client's facts the
-- verdict reads (`item.sellPrice`, the vendor's price; `item.bindType`; `item.stackCount`) and the
-- price Auctionator last saw (`item.auctionPrice`, NS.Compat.AuctionPrice's, the edge's read):
--   net = price x (1 - cut / 100) - deposit
--   deposit = max(vendor x C.ITEM_SEARCH.AUCTION.DEPOSIT[duration], MIN_DEPOSIT / stackCount)
-- The deposit counts as a cost: it is lost when the auction does not sell, so the cautious
-- reading charges it. Auction when net > vendor x (1 + margin / 100), else Vendor. A bound item
-- (C.ITEM_SEARCH.AUCTION.BOUND), no price (Auctionator absent, not loaded, or no scan of the item)
-- or the comparison switched off answers Vendor. `rule` is IAU.Rule's: { on, duration, cut,
-- margin }, the settings `auction.*` read and bounded. The verdict asks it for an item no
-- vendor buys as well (R6-DW-06, the owner: an item Auctionator prices should not say Toss): with a
-- vendor price of 0 the deposit is MIN_DEPOSIT over the stack and any net over 0 is Auction.
--
-- THE WORDS. The verdict key stays "sell" (the use value bands, sorting and every reader of it unchanged);
-- `sellVia` ("auction" | "vendor") is the sub-answer, with the prices used. IAU.Look names the
-- badge's look key (keep, hold, auction, vendor, toss), IAU.Word its word, IAU.PriceLines the
-- reason's price lines ("Vendor: 80s", then "Auction: ~1g 20s"), IAU.Money the score's money part
-- (R6-DW-07) and IAU.MoneyLine its panel line (R6-DW-08), IAU.HelpLines and IAU.ScoreHelp the (?)
-- help's lines, from the live settings. IAU.Stamp is the auction scan stamp (IR-IS-T4).

NS.ItemSearchAuction = NS.ItemSearchAuction or {}
local IAU = NS.ItemSearchAuction
local C = NS.Constants
local L = NS.L

local A = C.ITEM_SEARCH.AUCTION
local floor, max = math.floor, math.max

local function num(v)
    if type(v) == "number" and v == v then return v end
    return nil
end

-- ── the rule ────────────────────────────────────────────────────────────────────────────────

--- Whether an auction takes an item of bind type `bindType` (C.ITEM_SEARCH.AUCTION.BOUND's are
--- never auctioned; an unknown bind type is not held against it).
--- @param bindType number|nil
--- @return boolean
function IAU.Auctionable(bindType)
    return not A.BOUND[bindType or 0]
end

--- Whether `hours` is one of this client's auction lengths (C.ITEM_SEARCH.AUCTION.DURATIONS).
--- @param hours any
--- @return boolean
function IAU.ValidDuration(hours)
    return A.DEPOSIT[hours] ~= nil
end

--- The deposit a unit pays, in copper (see the header): the vendor price's share by the auction's
--- length (an unknown length reads the default one), at least MIN_DEPOSIT over a stack of
--- `stackCount` (1 when unknown).
--- @param vendor number
--- @param hours number
--- @param stackCount number|nil
--- @return number
function IAU.Deposit(vendor, hours, stackCount)
    local rate = A.DEPOSIT[hours] or A.DEPOSIT[A.DURATION]
    local stack = max(1, num(stackCount) or 1)
    return max(vendor * rate, A.MIN_DEPOSIT / stack)
end

--- What a unit's auction brings after the house's cut and the deposit, in copper (may be negative).
--- @param price number Auctionator's price a unit
--- @param vendor number the vendor's price a unit
--- @param rule table IAU.Rule's
--- @param stackCount number|nil
--- @return number
function IAU.Net(price, vendor, rule, stackCount)
    return price * (1 - rule.cut / 100) - IAU.Deposit(vendor, rule.duration, stackCount)
end

--- A Sell verdict's answer: "auction" or "vendor", and the net and the price it was judged on (nil
--- each when there was no comparison: the switch off, a bound item, no price). Pure.
--- @param item table the client's facts (sellPrice, bindType, stackCount, auctionPrice)
--- @param rule table|nil IAU.Rule's; nil compares nothing
--- @return string via, number|nil net, number|nil price
function IAU.Via(item, rule)
    local vendor = num(item.sellPrice) or 0
    if not (rule and rule.on) or not IAU.Auctionable(item.bindType) then return "vendor", nil, nil end
    local price = num(item.auctionPrice)
    if not price or price <= 0 then return "vendor", nil, nil end
    local net = IAU.Net(price, vendor, rule, item.stackCount)
    if net > vendor * (1 + rule.margin / 100) then return "auction", net, price end
    return "vendor", net, price
end

local function part(x)
    if x < 0 then return 0 end
    if x > 1 then return 1 end
    return x
end

--- How clearly the money points at a disposal's word (R6-DW-07, the score's money part,
--- C.ITEM_SEARCH.VERDICT.SURE): 0 (a near tie) to 1 (clear), and why, a key IAU.MoneyLine words:
--- "beat" (an auction price compared: `ratio` the net over the vendor price), "noVendor" (an
--- Auction no vendor buys), "worthless" (no vendor, and an auction brings nothing), "bound",
--- "noPrice" (Auctionator loaded, no price for it), "absent" (Auctionator not loaded) or "off" (the
--- comparison off). Pure: `item` the client's facts (sellPrice, bindType, auctionRule, auctionator:
--- whether Auctionator was loaded when they were read), `net` IAU.Via's for this item.
--- @param look string "auction", "vendor" or "toss"
--- @param item table
--- @param net number|nil
--- @return number money, string key, number|nil ratio
function IAU.Money(look, item, net)
    local S = C.ITEM_SEARCH.VERDICT.SURE
    local rule = type(item.auctionRule) == "table" and item.auctionRule or nil
    local vendor = num(item.sellPrice) or 0
    local bar = 1 + (rule and rule.margin or A.MARGIN) / 100
    if look == "auction" then
        if vendor <= 0 or not net then return 1, "noVendor" end
        local ratio = net / vendor
        return part((ratio - bar) / (S.MONEY_FULL / 100)), "beat", ratio
    end
    if not IAU.Auctionable(item.bindType) then return S.BOUND, "bound" end
    if net then
        if vendor <= 0 then return 1, "worthless" end
        local ratio = net / vendor
        return part((bar - ratio) / bar), "beat", ratio
    end
    if not (rule and rule.on) then return S.ABSENT, "off" end
    if item.auctionator then return S.NO_PRICE, "noPrice" end
    return S.ABSENT, "absent"
end

-- A whole number setting within lo..hi, else `default`.
local function within(v, lo, hi, default)
    v = num(v)
    if not v or v < lo or v > hi then return default end
    return v
end

local rule = {}

--- The comparison's settings now, bounded (`auction.*`: on, duration, cut, margin): one
--- table, filled again on each call (read, never kept by a caller past its own work).
--- @return table
function IAU.Rule()
    local S = NS.GetSetting
    rule.on = S("auction.enabled") ~= false
    local hours = S("auction.duration")
    rule.duration = IAU.ValidDuration(hours) and hours or A.DURATION
    rule.cut = within(S("auction.cut"), 0, A.CUT_MAX, A.CUT)
    rule.margin = within(S("auction.margin"), 0, A.MARGIN_MAX, A.MARGIN)
    return rule
end

-- ── the scan stamp ──────────────────────────────────────────────────────────────────────────

-- Moves each time Auctionator's prices can have moved (R5, IR-IS-T4): the auction house shutting,
-- its scans done (Forever's Auctionator has no database-update callback), and each time the rule
-- they are judged by moves (IAU.Restamp, FU-IS-WORTH). What a creature's kept static facts priced
-- at Auctionator's (the worth per kill, NS.NPCSearch's NPC.Static) is worked out again under a new
-- stamp.
local stamp = 0

--- The auction scan stamp: kept answers priced at Auctionator's are stale under another one.
--- @return number
function IAU.Stamp()
    return stamp
end

--- Move the stamp (ItemSearchVerdict's AUCTION_HOUSE_CLOSED handler): only while Auctionator is
--- loaded, so without it nothing priced is worked out again for nothing.
function IAU.Touch()
    if NS.Compat.AuctionatorLoaded() then stamp = stamp + 1 end
end

--- Move the stamp whatever is loaded (FU-IS-WORTH, owner call C4): the Prices tab's settings (the
--- comparison's switch, the length, the cut and the margin) decide what a drop's worth per kill
--- counts, so a change to one prices every kept creature again on its next ask.
function IAU.Restamp()
    stamp = stamp + 1
end

-- ── the words ───────────────────────────────────────────────────────────────────────────────

--- The badge's look key for a verdict answer: "auction" or "vendor" for a Sell, else its verdict.
--- @param v table
--- @return string
function IAU.Look(v)
    if v.verdict ~= "sell" then return v.verdict or "hold" end
    return v.sellVia == "auction" and "auction" or "vendor"
end

--- A Sell's word: "Auction" or "Vendor".
--- @param via string|nil
--- @return string
function IAU.Word(via)
    if via == "auction" then return L["Auction"] end
    return L["Vendor"]
end

local function money(copper)
    copper = floor(max(0, copper) + 0.5)
    return NS.Compat.CoinText(copper) or tostring(copper)
end

--- A Sell's price lines onto `out`, one price a line and no commentary (the owner, 2026-11-28:
--- "line 1: vendor price x line 2: auction price y", the cut and deposit left to the help):
--- "Vendor: <price>" when a vendor buys it (none for an item no vendor buys, R6-DW-06), then
--- "Auction: ~<net>" when an auction price was compared (a loss reads as nothing). The same for an
--- Auction and a Vendor answer: the badge's word says which won. Answers how many it added (0..2),
--- so the reason cap can count the pair as one reason.
--- @param vendor number
--- @param net number|nil
--- @param out table
--- @return number
function IAU.PriceLines(vendor, net, out)
    local n = 0
    if (vendor or 0) > 0 then
        n = n + 1
        out[#out + 1] = L["Vendor: %s"]:format(money(vendor))
    end
    if net then
        n = n + 1
        out[#out + 1] = L["Auction: ~%s"]:format(money(net))
    end
    return n
end

--- The verdict panel's right-hand auction figure: "~<net>" (a loss reads as nothing), the price
--- line's money part.
--- @param net number
--- @return string
function IAU.NetText(net)
    return L["~%s"]:format(money(net))
end

--- The verdict panel's money line under How sure (R6-DW-08), by IAU.Money's key: how far an
--- auction beats the vendor, or falls short, against the margin ("Auction beats vendor by 283%
--- (needs over 10%)"), or why no price was compared. The rule wants the net OVER the margin, so
--- the rounded percent stays on the word's side of it (R6-REV): an Auction's past the margin, a
--- Vendor's at it at most, never a Vendor that reads as the margin beaten.
--- @param key string IAU.Money's
--- @param ratio number|nil IAU.Money's: the net over the vendor price
--- @param margin number the rule's margin, in percent
--- @param via string|nil the Sell's answer ("auction" or "vendor"; nil for a Toss)
--- @return string
function IAU.MoneyLine(key, ratio, margin, via)
    if key == "beat" then
        local by = floor((ratio - 1) * 100 + 0.5)
        if via == "auction" then by = max(by, floor(margin) + 1) elseif by > margin then by = floor(margin) end
        if by >= 0 then return L["Auction beats vendor by %d%% (needs over %d%%)"]:format(by, margin) end
        return L["Auction trails vendor by %d%% (needs to beat it by %d%%)"]:format(-by, margin)
    end
    if key == "noVendor" then return L["No vendor buys it"] end
    if key == "worthless" then return L["No vendor buys it, and an auction brings nothing"] end
    if key == "bound" then return L["Bound: no auction takes it"] end
    if key == "noPrice" then return L["Auctionator has no price for it"] end
    if key == "off" then return L["Compare with Auctionator prices is off"] end
    return L["Auctionator is not loaded"]
end

--- The (?) help's lines on Auction and Vendor, from the live settings (IAU.Rule) and whether
--- Auctionator is loaded: a new list each call (a hover's).
--- @param bar number the use value under which a verdict sells
--- @return table
function IAU.HelpLines(bar)
    local r = IAU.Rule()
    local out = { L["A use value under %d: Auction or Vendor when a vendor buys it. When none does, Auction if an auction brings anything after the cut and deposit, else Toss."]:format(bar) }
    if not r.on then
        out[#out + 1] = L["Compare with Auctionator prices is off: a sale is always Vendor."]
    elseif not NS.Compat.AuctionatorLoaded() then
        out[#out + 1] = L["Auctionator is not loaded: a sale is always Vendor."]
    else
        local rate = floor((A.DEPOSIT[r.duration] or 0) * 100 + 0.5)
        out[#out + 1] = L["Auction when Auctionator's price, less the %d%% cut and the %d-hour deposit (%d%% of the vendor price), beats the vendor by over %d%%; else Vendor. A bound item, or one with no price, is Vendor."]
            :format(r.cut, r.duration, rate, r.margin)
    end
    return out
end

--- The (?) help's line on the score's money part (R6-DW-08), from the live margin
--- (C.ITEM_SEARCH.VERDICT.SURE's money constants).
--- @return string
function IAU.ScoreHelp()
    local S = C.ITEM_SEARCH.VERDICT.SURE
    local margin = IAU.Rule().margin
    return L["Money: an Auction is 100%% when it beats the vendor by %d%% or more (it needs over %d%%); a Vendor is 100%% when an auction brings nothing; with no auction price %d%% while Auctionator is loaded, %d%% without it; bound, 100%%."]
        :format(margin + S.MONEY_FULL, margin, floor(S.NO_PRICE * 100 + 0.5), floor(S.ABSENT * 100 + 0.5))
end
