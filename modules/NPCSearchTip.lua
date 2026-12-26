local _, NS = ...
-- modules/NPCSearchTip.lua — NPC Search's block on creature tooltips (ItemSearch#10, NS-IS-02; the run's
-- spec, Ka0sAddonsCommonTasks docs/2026-12-18-NPC_SEARCH/03_SPEC.md §4, mockup board NPCTooltip).
--
-- THE HOOK. A second LibKa0s-TooltipBlock-1.0 HookType, for the Unit data type, beside the item
-- block's Item hook (modules/ItemSearchTip.lua), installed at OnEnable, unhooked by a stand-down and
-- hooked again by a stand-up. It writes through the item block's own block (IST.Block): one
-- separator, one set of line fonts, one re-entry guard and one ReleaseAll for both, and IST.Paint
-- draws its lines, so both blocks look alike. Its never-twice mark is the creature id NEGATED
-- (`-npcID`), so it never reads as an item id's mark.
--
-- THE GATES, cheapest first (the item block's, plus the modifier): the addon up, the tooltip block's
-- switch (tooltip.enabled) and the creature block's own (creatures.enabled) on, ForeverDB LOADED, the
-- tooltip writable, the unit a creature (its GUID's id: NS.Compat.TooltipUnitGUID read through
-- NS.Compat.CreatureIDFromGUID, which checks IsSecret before any string work, so a secret GUID, a
-- player and a pet get no block), the modifier the "show it" setting names held (creatures.modifier:
-- always, shift, ctrl or alt), and the block not already on this tooltip for this creature.
--
-- NEVER A LOAD, NEVER A BUILD IN THE POST CALL. The first creature hover while ForeverDB's load is
-- unanswered asks the scheduler for it (IS.Ask: a later frame), as the item hover does, and arms the creature
-- indexes' stepper (NS.NPCSearch.PrepareSoon), whose first step runs the frame after the load. A hover
-- before any index build ended draws nothing and arms the stepper; once a build ended the block
-- shows, from the indexes built so far while a rebuild (ForeverDB_Full's) still steps. A reader with
-- no indexes to build (test mode's canned one) needs none.
--
-- WHAT IT WRITES (NT.Lines, pure over NS.NPCSearch.Live's facts; spec §4's order, each section
-- switched by creatures.sections and capped at tooltip.rows with "and N more"):
--   * the separator and the label line "Search Master", whose right side carries the facts: "Level a-b
--     · <rank> · N spawns" (the spawns with the Rare and spawn count switch);
--   * In your log (ItemSearch#17, IS17-1, the owner's rulings of 2026-12-24): every quest in your log,
--     ready to turn in too, each a block: the title line (the in-log `?` and the title in is.inLog, the
--     green `?` and the good tone once ready; no level, nothing on the right), then one objective
--     sub-line per objective this creature answers (NPC.QuestProgress): a loot one "3/10 Okra (48%)" with
--     the creature's drop chance for that item ("(?)" unknown), a kill one "4/20 Harvest Golem slain";
--     each in its progress tone (objTodo 0/Y, objProgress X/Y or unknown, objDone Y/Y; option A). A ready
--     quest has one "turn in" sub-line (objTurnIn), a quest it only gives or takes in one muted relation
--     sub-line ("starts here", "ends here"). A sub-line starts under the title's first letter: the title's
--     lead (indent, mark, space) is measured at paint (THE LEAD, NS.ItemSearchTipIcons). The cap and
--     "and N more" count quests, not lines;
--   * Quests: every other row (to pick up, too low, done while Hide completed quests is off) with its
--     mark and "<why> · level N"; grouped repeatables last ("repeatable (N)");
--   * Top drops, in creatures.order (chance by default; the order word on the heading's right), the
--     creature's own drops unless creatures.worldDrops is on (ItemSearch#13: a drop with no chance or one
--     under 0.1% that no quest wants is a world drop, left out of Top drops): the
--     item's own icon (IR-IS-T3, R4; NS.ItemSearchTipIcons), its 1 px edge always neutral (FU-IS-EDGE:
--     a verdict-toned edge read as a wrong quality color, the owner 2026-12-23), no quest mark (a drop for a quest in your log is orange, with
--     "for <quest> (in your log)" under it, starting where the name does: FU-IS-GAP, in the progress tone of
--     that quest's objective for the item, ItemSearch#17), the name in its quality color,
--     C.ITEM_SEARCH.TIP_ICON.GAP past the icon;
--   * Still need: the recipes, companion pets, mounts and toys you lack past the shown drops
--     (NS.NPCSearch.StillNeed, ItemSearch#16, IS-TOY-2), the item's icon edge neutral, the name in its quality
--     color, no check mark (it read as a completed quest's); the world drops' finds stay in it whatever
--     creatures.worldDrops says (IS13-7, the owner's ruling), but a world-drop recipe (20 or more
--     creatures drop it) only with creatures.stillNeedWorld on (IS16-2), within the same scan of at most
--     C.ITEM_SEARCH.STILL_NEED_SCAN candidates; an uncached one it judged is asked of the client and the
--     tooltip refreshed when it arrives (THE REFRESH, IS16-3);
--   * Worth per kill: drops (chance x the vendor price, or the auction net when the verdict's rule
--     says Auction, FU-IS-WORTH) plus money's
--     average, with the two parts under it;
--   * Sells N: the vendor's stock, best for you first, its price, limited stock marked;
--   * Trains N: how many you can learn now and the next one;
--   * Skinned into: what it skins into, with the skill it needs on the heading's right (red above
--     your rank);
--   * the item block's key hint.
-- A creature with no row in any switched-on section gets no block at all.
--
-- THE ROLES AND RULES (IR-IS-T5, LibKa0s#142, spec §2.5). Every line names a LibKa0s-TooltipBlock-1.0
-- line role: a section heading `heading`, a quest, drop, vendor, trainer or skin row `row`, the line
-- under a row ("for <quest>", Worth's two parts) `subrow`, "and N more" `note`, the key hint
-- `hint-action` with the key in `hint-key`. A side with no tone takes its role's color (IST.Paint);
-- a meaning keeps its own tone and wins (in your log orange, done green, too low red, a quest's level
-- color, a dim qualifier, an item's quality color in its name). The label line is the addon's own,
-- not a role. The sizes stay the block's settings (label, heading, body), a note and the hint a step
-- under the body (NS.ItemSearchTipFonts). The Separator line setting draws the separator above the
-- label alone, as on the item block: no rule lies between the sections (FU-IS-HEADGAP3, the owner
-- 2026-12-23: "make npc tooltips also like item tooltips"; IR-IS-T5's rules are gone). Under every
-- heading with rows a gap line (P.gap, C.ITEM_SEARCH.TIP_HEAD_GAP points; FU-IS-HEADGAP), and above
-- every heading the same gap line (P.above; FU-IS-HEADGAP2): the item block's spacing exactly.
--
-- THE LINES ARE KEPT per tooltip (NS.NPCSearchTipCache, modules/NPCSearchTipCache.lua), so a refill
-- of a held creature paints the kept lines without NPC.Live or NT.Lines.
--
-- THE REFRESH (ItemSearch#16, IS16-3). The tooltip and creature of the last block a unit hover wrote are
-- kept, so once Still need's uncached candidates come in (NS.NPCSearch's THE FEW) NT.RefreshOpen refills
-- that tooltip from its own data (NS.Compat.RefreshTooltip): only out of combat, never while stood down,
-- and only while it is still shown on that creature. It runs from a next-frame handle, never inside a
-- post call.

NS.NPCSearchTip = NS.NPCSearchTip or {}
local NT  = NS.NPCSearchTip
local IST = NS.ItemSearchTip
local IS  = NS.ItemSearch
local NPC = NS.NPCSearch
local C   = NS.Constants
local L   = NS.L

local Compat = NS.Compat
local Perf, PerfParent = NS.Perf, NS.PerfParent   -- load-time upvalues (performance-§2; core/PerfSetup.lua)
local P = IST.Parts

local TipBlock = LibStub and LibStub("LibKa0s-TooltipBlock-1.0", true)
local block = IST.Block

--- The sections in the order they are written by default (spec §4; creatures.sectionOrder's default,
--- the Contents tab's drag list moves them, FU-IS-SECTLIST), and which are on by default; `rare` is the
--- label line's rank and spawn count, never ordered.
--- In your log first, before Quests (ItemSearch#17, IS17-1).
NT.ORDER = { "inLog", "quests", "drops", "stillNeed", "worth", "vendor", "trainer", "skins" }
NT.SECTIONS = { inLog = true, quests = true, drops = true, stillNeed = true, worth = true, vendor = true,
    trainer = true, skins = true, rare = true }
--- The "show it" setting's values (creatures.modifier).
NT.MODIFIERS = { "always", "shift", "ctrl", "alt" }

-- Each section's heading icon: the item block's section whose icon it shares (NS.ItemSearchHeadIcons);
-- none for a section with no item twin.
local HEAD_ICON = { inLog = "quests", quests = "quests", drops = "drops", vendor = "vendors", trainer = "crafting",
    skins = "skinned" }

-- A quest's short verb for this creature (IR-IS-T2, ruling R2): it is an objective to kill, it drops
-- an objective's item, it starts or it ends the quest.
local RELATION = { kill = L["kill"], drop = L["loot"], gives = L["starts"], ends = L["ends"] }
-- An In your log quest's one muted sub-line when no objective of its is this creature's (IS17-1).
local RELATION_HERE = { kill = L["kill"], drop = L["loot"], gives = L["starts here"], ends = L["ends here"] }
local ORDER_WORD = { chance = L["by chance"], quality = L["by quality"], value = L["by value"],
    quests = L["quests first"] }

-- ── small parts ─────────────────────────────────────────────────────────────────────────────

local function qualityName(name, quality)
    local r, g, b = NS.QualityColor(quality)
    if r then return NS.Colored(name, r, g, b) end
    return name
end

local function itemName(row)
    return row.name or L["Item %d"]:format(row.id)
end

-- The verdict badge's glyph on a drop row: the verdict's icon in its tone at the glyph size (the badge's
-- first letter without the media library), then a space; "" for no badge. Kept per look until the
-- skin's looks change (IST.LooksGeneration).
local glyphMemo, glyphLooks = {}, nil

function NT.BadgeGlyph(v)
    if type(v) ~= "table" then return "" end
    local looks = IST.LooksGeneration()
    if glyphLooks ~= looks then glyphMemo, glyphLooks = {}, looks end
    local key = NS.ItemSearchAuction.Look(v)
    local look = P.verdictLook[key] or P.verdictLook.hold
    local out = glyphMemo[key]
    if out then return out end
    local path = NS.Icon(look.icon)
    if path then
        local r, g, b = P.rgb(look.tone)
        out = NS.TipMarks.Escape(path, r, g, b, C.ITEM_SEARCH.GLYPH_SIZE) .. " "
    else
        out = P.colored(tostring(key):sub(1, 1):upper(), look.tone) .. " "
    end
    glyphMemo[key] = out
    return out
end

-- ── the sections ────────────────────────────────────────────────────────────────────────────

-- A section's heading (the library's heading role, through P.heading): the item block's gap line
-- above it (FU-IS-HEADGAP2) and under it (FU-IS-HEADGAP), no rule (FU-IS-HEADGAP3).
local function heading(out, text, key, o, right, rightTone)
    local line = P.heading(out, text, HEAD_ICON[key] or key, o)
    line.right, line.rightTone = right, rightTone
end

-- A row in the library's `role` (IR-IS-T5): a side with no tone takes the role's color.
local function add(out, text, tone, right, rightTone, role)
    P.add(out, text, tone, right, rightTone, role or "row")
end

-- A quest status' mark in the game's convention (IR-IS-T1, R1), through the window's own map
-- (NS.NPCSearchCells.MARK, read at call time: it loads after this file): in your log the `?`, ready the
-- green `?`, completed the green check, to pick up the `!`, too low the dim `!`.
local function markOf(status)
    local NC = NS.NPCSearchCells
    return IST.QuestMark(NC and NC.MARK[status] or "can")
end

local function questMarkOf(q) return markOf(q.status) end

-- A quest in your log's progress from this creature (NPC.QuestProgress): "<verb> a/b" per objective it
-- answers, joined by " · ", a finished one green; the whole in green once every one is. Nil for none.
local function progressRight(progress)
    if type(progress) ~= "table" or #progress == 0 then return nil end
    local parts, open = {}, false
    for i, p in ipairs(progress) do
        local verb = RELATION[p.relation] or ""
        parts[i] = (p.have and p.need) and L["%s %d/%d"]:format(verb, p.have, p.need) or verb
        open = open or not p.finished
    end
    if open then
        for i, p in ipairs(progress) do
            if p.finished then parts[i] = P.colored(parts[i], "good") end
        end
    end
    return table.concat(parts, " · "), open and "inLog" or "good"
end

local function questRight(q)
    local why = RELATION[q.relation] or ""
    if q.status == "ready" then return L["%s · turn in"]:format(why), "good" end
    if q.inLog then
        local text, tone = progressRight(q.progress)
        if text then return text, tone end
        return L["%s · in your log"]:format(why), "inLog"
    end
    if q.grouped and (q.count or 0) > 1 then return L["repeatable (%d)"]:format(q.count), "muted" end
    if q.status == "later" and q.minLevel then return L["%s · from level %d"]:format(why, q.minLevel), "muted" end
    if q.level then return L["%s · level %d"]:format(why, q.level), "muted" end
    return why, "muted"
end

--- A creature's quest row's right side, in the tooltip's words (IR-IS-T2, ruling R2): "loot 3/10",
--- "kill · level 45", "starts · turn in", and its tone. The window's Need column says the same
--- (IR-IS-W5, spec §3.5).
--- @param q table a NPC.LiveQuests row
--- @return string text, string tone
NT.QuestNeed = questRight

-- Quests keeps every row not in your log (In your log has those, ItemSearch#17, IS17-1).
local function questLines(f, o, _, out, me)
    local rows = {}
    for _, q in ipairs(f.quests or {}) do
        if not q.inLog and not (o.hideCompleted and q.status == "done") then rows[#rows + 1] = q end
    end
    if #rows == 0 then return end
    heading(out, L["Quests"], "quests", o)
    local shown, rest = P.capped(rows, o.rows)
    for i = 1, shown do
        local q = rows[i]
        local text = P.indent .. questMarkOf(q) .. " " .. (q.title or L["Quest %d"]:format(q.id))
        local tone = q.inLog and "inLog" or NS.ItemSearchCells.LevelTone(q.level, me and me.level)
        local right, rightTone = questRight(q)
        add(out, text, tone, right, rightTone)
    end
    P.more(out, rest)   -- no dot in Quests (the owner, 2026-12-23)
end

-- ── In your log (ItemSearch#17, IS17-1) ─────────────────────────────────────────────────────

--- An objective's progress tone (the owner's option A, 2026-12-24): done (finished, or have at need)
--- objDone, none yet (0/Y) objTodo, else objProgress, which an unknown count takes too.
--- @param p table a NPC.QuestProgress entry
--- @return string a C.TONE key
function NT.ProgressTone(p)
    local have, need = p.have, p.need
    if p.finished or (have and need and have >= need) then return "objDone" end
    if have == 0 and need then return "objTodo" end
    return "objProgress"
end

local function chanceOf(f, itemID)
    for _, d in ipairs(f.drops or {}) do
        if d.id == itemID then return d.chance end
    end
    return nil
end

-- An objective's words: "have/need <item> (<chance>)" for a loot one, "have/need <text>" for a kill one;
-- without a count, the item and its chance or the text alone.
local function objectiveText(f, p)
    local what
    if p.relation == "drop" then
        local name = p.name or (p.itemID and L["Item %d"]:format(p.itemID)) or ""
        what = L["%s (%s)"]:format(name, IS.Percent(chanceOf(f, p.itemID)) or P.unknownRate)
    else
        what = p.name or RELATION[p.relation] or ""
    end
    if p.have and p.need then return L["%d/%d %s"]:format(p.have, p.need, what) end
    return what
end

-- A sub-line under a title whose lead (indent, mark, space) is `lead`: it starts under the title's first
-- letter, the lead's width measured at paint (IST.Paint, NS.ItemSearchTipIcons' THE LEAD).
local function subLine(out, text, tone, lead)
    add(out, text, tone, nil, nil, "subrow")
    out[#out].underMark = lead
end

local function inLogQuest(f, out, q)
    local lead = P.indent .. questMarkOf(q) .. " "
    local ready = q.status == "ready"
    add(out, lead .. (q.title or L["Quest %d"]:format(q.id)), ready and "good" or "inLog")
    if ready then return subLine(out, L["turn in"], "objTurnIn", lead) end
    local progress = type(q.progress) == "table" and q.progress or {}
    for _, p in ipairs(progress) do subLine(out, objectiveText(f, p), NT.ProgressTone(p), lead) end
    if #progress == 0 then subLine(out, RELATION_HERE[q.relation] or L["in your log"], "muted", lead) end
end

local function inLogLines(f, o, _, out)
    local rows = {}
    for _, q in ipairs(f.quests or {}) do
        if q.inLog then rows[#rows + 1] = q end
    end
    if #rows == 0 then return end   -- an empty section draws no heading
    heading(out, L["In your log"], "inLog", o)
    local shown, rest = P.capped(rows, o.rows)   -- quests, not lines
    for i = 1, shown do inLogQuest(f, out, rows[i]) end
    P.more(out, rest)
end

-- The tone of Top drops' "for <quest> (in your log)" line (IS17-1, the owner: "Keep the words"): the
-- progress tone of that quest's objective for the item; a ready quest's objectives are done; none
-- matching, the in-progress tone.
local function forQuestTone(f, d)
    local fq = d.forQuest
    if fq.status == "ready" then return "objDone" end
    for _, q in ipairs(f.quests or {}) do
        if q.id == fq.id then
            for _, p in ipairs(type(q.progress) == "table" and q.progress or {}) do
                if p.relation == "drop" and p.itemID == d.id then return NT.ProgressTone(p) end
            end
            break
        end
    end
    return "objProgress"
end

-- An item row (Top drops, Still need): the item's icon first (IR-IS-T3, R4), hung by IST.Paint with no
-- border (NS.ItemSearchTipIcons, FU-IS-NOEDGE), then the name; the chance on the right. `tone` nil: the
-- row role's colors (IR-IS-T5); an unknown chance dim.
local function itemRow(out, d, name, tone)
    add(out, name, tone, IS.Percent(d.chance) or P.unknownRate, not d.chance and "muted" or tone)
    out[#out].icon = NS.ItemSearchTipIcons.Icon(d.id)
end

-- A drop row (IR-IS-T3, R4): the item's icon, no border (FU-IS-NOEDGE),
-- no quest mark (a quest drop in your log says so on its "for <quest>" line), the name in its quality
-- color, or orange for an in-log quest's drop.
local function dropLine(out, d, f)
    local name = itemName(d)
    if not d.forQuest then name = qualityName(name, d.quality) end
    local tone = d.forQuest and "inLog" or nil
    itemRow(out, d, name, tone)
    if d.forQuest then
        -- its sub-line starts where the name does: the icon's room, laid at paint (FU-IS-GAP, F1)
        add(out, L["for %s (in your log)"]:format(d.forQuest.title or L["Quest %d"]:format(d.forQuest.id)),
            forQuestTone(f, d), nil, nil, "subrow")
        out[#out].underIcon = true
    end
end

local function dropsLines(f, o, co, out)
    local rows = f.drops or {}
    if #rows == 0 then return end
    heading(out, L["Top drops"], "drops", o, ORDER_WORD[co.order] or ORDER_WORD.chance, "muted")
    local shown, rest = P.capped(rows, o.rows)
    for i = 1, shown do dropLine(out, rows[i], f) end
    P.more(out, rest)   -- no dot, as Quests' (FU-IS-MOREBULLET)
end

local function stillNeedLines(f, o, _, out)
    local rows = f.stillNeed or {}
    if #rows == 0 then return end
    heading(out, L["Still need"], "stillNeed", o)
    local shown, rest = P.capped(rows, o.rows)
    for i = 1, shown do
        local d = rows[i]
        -- a collectible you lack: no border (FU-IS-NOEDGE), no check mark (IR-IS-T3, R4)
        itemRow(out, d, qualityName(itemName(d), d.quality), nil)
    end
    P.more(out, rest)   -- no dot, as Quests' (FU-IS-MOREBULLET)
end

local function worthLines(f, _o, _, out)
    local w = f.worth
    if type(w) ~= "table" or (w.total or 0) <= 0 then return end
    P.above(out)   -- the gap above, as every heading's (FU-IS-HEADGAP2)
    add(out, L["Worth per kill"], nil, Compat.CoinText(w.total), nil, "heading")
    out[#out].heading = true
    if (w.drops or 0) > 0 and (w.money or 0) > 0 then
        P.gap(out)   -- the gap under a heading with lines under it (FU-IS-HEADGAP); none under a lone total
        -- an auction net counted for a drop (FU-IS-WORTH): the sum takes auction prices in, and says so
        local word = w.best and L["in drops (with auction)"] or L["in drops"]
        add(out, P.indent .. word, nil, Compat.CoinText(w.drops), nil, "subrow")
        add(out, P.indent .. L["money (average)"], nil, Compat.CoinText(w.money), nil, "subrow")
    end
end

local function vendorRight(v)
    local right = type(v.price) == "number" and Compat.CoinText(v.price) or nil
    if v.limited then right = right and (right .. " " .. L["(limited)"]) or L["(limited)"] end
    return right
end

local function vendorLines(f, o, _, out)
    local v = f.vendorLive
    if type(v) ~= "table" or (v.count or 0) == 0 then return end
    heading(out, L["Sells %d"]:format(v.count), "vendor", o)
    local shown, rest = P.capped(v.rows, o.rows)
    for i = 1, shown do
        local row = v.rows[i]
        add(out, P.bullet() .. qualityName(itemName(row), row.quality), nil, vendorRight(row))
    end
    P.more(out, rest)   -- no dot, as Quests' (FU-IS-MOREBULLET)
end

local function trainerLines(f, o, _, out)
    local t = f.trainer
    if type(t) ~= "table" then return end
    heading(out, L["Trains %d"]:format(t.total), "trainer", o)
    add(out, P.bullet() .. L["%d you can learn now"]:format(t.now), t.now > 0 and "good" or "muted")
    local n = t.next
    if type(n) == "table" then
        local need = n.level and L["level %d"]:format(n.level) or n.skill and L["skill %d"]:format(n.skill) or nil
        add(out, P.bullet() .. L["Next: %s"]:format(n.name or L["Spell %d"]:format(n.id or 0)), "muted", need, "muted")
    end
end

local function skinsLines(f, o, _, out)
    local rows = f.skins or {}
    if #rows == 0 then return end
    local sk, right, tone = f.skinning, nil, nil
    if type(sk) == "table" and sk.need then
        right = L["Skinning %d"]:format(sk.need)
        if sk.yours then right = right .. L[" (you %d)"]:format(sk.yours) end
        tone = (sk.yours or 0) < sk.need and "red" or nil
    end
    heading(out, L["Skinned into"], "skins", o, right, tone)
    local shown, rest = P.capped(rows, o.rows)
    for i = 1, shown do
        local s = rows[i]
        add(out, P.bullet() .. itemName(s), nil, IS.Percent(s.chance) or P.unknownRate, not s.chance and "muted" or nil)
    end
    P.more(out, rest)   -- no dot, as Quests' (FU-IS-MOREBULLET)
end

local SECTION = { inLog = inLogLines, quests = questLines, drops = dropsLines, stillNeed = stillNeedLines, worth = worthLines,
    vendor = vendorLines, trainer = trainerLines, skins = skinsLines }

-- ── the lines ───────────────────────────────────────────────────────────────────────────────

--- The label line's facts: "Level a-b · <rank> · N spawns", the spawns only with `co.sections.rare`.
--- @param f table NS.NPCSearch.Live's facts
--- @param co table NT.Options' answer
--- @return string
function NT.Facts(f, co)
    local n = f.npc or {}
    local parts = {}
    if n.minLevel and n.maxLevel and n.maxLevel ~= n.minLevel then
        parts[1] = L["Level %d-%d"]:format(n.minLevel, n.maxLevel)
    elseif n.minLevel then
        parts[1] = L["Level %d"]:format(n.minLevel)
    end
    parts[#parts + 1] = f.rankWord or L["Normal"]
    if co.sections.rare and (f.spawns or 0) > 0 then parts[#parts + 1] = L["%d spawns"]:format(f.spawns) end
    return table.concat(parts, " · ")
end

local function head(f, o, co)
    local out = {}
    if o.header then out[1] = { text = " ", rule = true } end
    P.add(out, L["Search Master"], "mutedGold", NT.Facts(f, co), "muted")
    out[#out].label = true
    if o.test then P.add(out, L["Test data: these sources are made up"], "warn") end
    return out
end

--- The creature block's lines for `facts` (NS.NPCSearch.Live's) under the item block's options `o`
--- (IST.Options': header, hint, rows, hideCompleted, icons, test) and the creature options `co`
--- (NT.Options'), the bound key's text (nil: unbound) and the live context `me` (NS.NPCSearch.Me's).
--- `{}` when no switched-on section has a row: no block at all. Lines in IST.Lines' shape.
--- @param facts table
--- @param o table
--- @param co table
--- @param keyText string|nil
--- @param me table|nil
--- @return table
function NT.Lines(facts, o, co, keyText, me)
    local body = {}
    for _, key in ipairs(co.sectionOrder or NT.ORDER) do
        if co.sections[key] then SECTION[key](facts, o, co, body, me) end
    end
    if #body == 0 then return body end
    local out = head(facts, o, co)
    for _, line in ipairs(body) do out[#out + 1] = line end
    if o.hint and keyText then P.hint(out, keyText) end
    return out
end

-- ── the options ─────────────────────────────────────────────────────────────────────────────

local function setting(key, default)
    local v = NS.GetSetting("creatures." .. key)
    if v == nil then return default end
    return v
end

local VALID_ORDER, VALID_MODIFIER = {}, {}
for _, k in ipairs(NPC.DROP_ORDERS) do VALID_ORDER[k] = true end
for _, k in ipairs(NT.MODIFIERS) do VALID_MODIFIER[k] = true end

-- The one table NT.Options answers, refilled per call (its sections table too).
local co = { sections = {} }

-- The last stored section order (a copy) and its answer: Options runs on every hover, so an unchanged
-- order answers the same table again (the lines cache compares it by identity, NPCSearchTipCache).
local lastOrder = { stored = nil, out = nil }

local function sameOrder(stored)
    local copy = lastOrder.stored
    if not copy or #copy ~= #stored then return false end
    for i = 1, #stored do
        if copy[i] ~= stored[i] then return false end
    end
    return true
end

-- The order as stored (creatures.sectionOrder), known sections once each, then any missing section in
-- the default order (NT.ORDER); NT.ORDER itself for no stored list. A missing In your log goes just before
-- Quests (ItemSearch#17, IS17-1: core/Database.lua's v6 step writes it there in the store).
local function sectionOrderOf(stored)
    if type(stored) ~= "table" then return NT.ORDER end
    if sameOrder(stored) then return lastOrder.out end
    local out, seen = {}, {}
    for _, key in ipairs(stored) do
        if SECTION[key] and not seen[key] then seen[key] = true; out[#out + 1] = key end
    end
    for _, key in ipairs(NT.ORDER) do
        if not seen[key] and key ~= "inLog" then out[#out + 1] = key end
    end
    if not seen.inLog then
        for i, key in ipairs(out) do
            if key == "quests" then table.insert(out, i, "inLog"); break end
        end
    end
    local copy = {}
    for i, key in ipairs(stored) do copy[i] = key end
    lastOrder.stored, lastOrder.out = copy, out
    return out
end

-- A stored quest id list (creatures.questHide, creatures.questShow, ItemSearch#15) as a set, kept per
-- stored table: every write stores a new list (settings/CreaturePage.lua's writers, the seam's map rows),
-- so an unchanged list answers the same set again and the lines cache compares it by identity.
local NO_QUESTS = {}
local setsOf = setmetatable({}, { __mode = "k" })

local function questSet(stored)
    if type(stored) ~= "table" or #stored == 0 then return NO_QUESTS end
    local set = setsOf[stored]
    if set then return set end
    set = {}
    for _, id in ipairs(stored) do if type(id) == "number" then set[id] = true end end
    setsOf[stored] = set
    return set
end

--- The creature block's settings, read now (every key under creatures): `{ enabled, modifier, order,
--- hideGray, otherFaction, groupRepeat, worldDrops, hideCommon, questHide, questShow, stillNeedWorld, sections,
--- sectionOrder }` (`sectionOrder`: the order the sections are written in, FU-IS-SECTLIST; `questHide`
--- and `questShow` the lists as sets, ItemSearch#15, IS15-2). `otherFaction` is creatures.hideOther's
--- opposite (NS.NPCSearch.Me's word). ONE TABLE, REFILLED, as IST.Options: read it within the call.
--- @return table
function NT.Options()
    co.enabled = setting("enabled", true) == true
    local modifier, order = setting("modifier", "always"), setting("order", "chance")
    co.modifier = VALID_MODIFIER[modifier] and modifier or "always"
    co.order = VALID_ORDER[order] and order or "chance"
    co.hideGray, co.otherFaction = setting("hideGray", false) == true, setting("hideOther", true) ~= true
    co.groupRepeat = setting("groupRepeat", true) ~= false
    co.worldDrops = setting("worldDrops", false) == true
    co.hideCommon = setting("hideCommon", true) ~= false
    co.stillNeedWorld = setting("stillNeedWorld", false) == true
    co.questHide, co.questShow = questSet(setting("questHide")), questSet(setting("questShow"))
    co.sectionOrder = sectionOrderOf(setting("sectionOrder"))
    local stored = setting("sections")
    for key, on in pairs(NT.SECTIONS) do
        local v
        if type(stored) == "table" then v = stored[key] end
        if v == nil then co.sections[key] = on else co.sections[key] = v == true end
    end
    return co
end

-- ── the hook ────────────────────────────────────────────────────────────────────────────────

--- The creature a unit tooltip shows, or nil (a player, a pet, a secret or no GUID).
--- @param tip table
--- @param data table|nil
--- @return number|nil
function NT.CreatureOf(tip, data)
    return Compat.CreatureIDFromGUID(Compat.TooltipUnitGUID(tip, data))
end

-- Whether the creature lookups have indexes to answer from: an index build ended this session (the
-- stepper's, NS.NPCSearch; current or not: while ForeverDB_Full's rebuild steps, the lookups answer
-- from the base's, and no lookup ever builds), or the reader has no indexes to build (test mode's
-- canned one). Never a build here.
local function indexesReady()
    if NPC.Prepared() then return true end
    local db = IS.Reader()
    return type(db) == "table" and type(db.PrepareIndexes) ~= "function"
end

local function stoodDown() return NS.IsStoodDown ~= nil and NS.IsStoodDown() end

-- The first creature hover's ask for ForeverDB (clients-§11), as the item hover's: deferred a frame.
local function askOnHover(tip, data, o)
    if not o.enabled or IS.PeekState() ~= "loading" or NS.GetSetting("tooltip.enabled") ~= true then return false end
    if stoodDown() or not TipBlock.Writable(tip) then return false end
    if not NT.CreatureOf(tip, data) or not Compat.ModifierDown(o.modifier) then return false end
    IS.Ask(true)
    NPC.PrepareSoon()
    return false
end

-- ItemSearch#14 (PL-IS-14). The session's first creature block names its parts while debug logging is
-- on: the item info it read and asked for, the block's Show and layout (IST.Paint), and how long after
-- the hover returned the next frame began (the client's own drawing and every other addon's hook on
-- that hover). A cold hover's facts are followed by one collector step on the next frame. Both one-shots
-- are cancelable handles (the stand-down cancels them).
local firstBlock = true
local nextTimer, gcTimer
-- THE REFRESH: the tooltip and creature of the last block a unit hover wrote.
local open = { tip = nil, npc = nil }

local function cancelHoverTimers()
    if nextTimer then nextTimer:Cancel(); nextTimer = nil end
    if gcTimer then gcTimer:Cancel(); gcTimer = nil end
end

-- The item reads `fn` makes, counted (Compat's item reads wrapped for the call): `info` the client
-- item info reads (each a GetItemInfo), `unloaded` those that found the item not loaded (on WoW
-- Forever each made the client load it and fire GET_ITEM_INFO_RECEIVED), `ask` the load requests and
-- `skipped` the non-loading reads (Compat.LoadedItemInfo) that left an unloaded item alone (FU-IS-FLOOD:
-- the first block's line counted only its own paint's reads, so a cold facts' 750 loads went unseen).
local function countItemReads(fn)
    local info, ask, loaded = Compat.ItemInfoByID, Compat.RequestItem, Compat.LoadedItemInfo
    local n = { info = 0, unloaded = 0, ask = 0, skipped = 0 }
    Compat.ItemInfoByID = function(...)
        n.info = n.info + 1
        local it = info(...)
        if it == nil then n.unloaded = n.unloaded + 1 end
        return it
    end
    Compat.RequestItem = function(...) n.ask = n.ask + 1; return ask(...) end
    Compat.LoadedItemInfo = function(id)
        local it = loaded(id)
        if it == nil and Compat.ItemLoaded(id) ~= true then n.skipped = n.skipped + 1 end
        return it
    end
    local ok, out = pcall(fn)
    Compat.ItemInfoByID, Compat.RequestItem, Compat.LoadedItemInfo = info, ask, loaded
    if not ok then error(out, 0) end
    return out, n
end

-- With debug logging on it says what it cost and notes itself, so a long frame after it names it
-- (FU-IS-STUT2: on a 323 MB heap offline one step(256) averaged 0.19 ms and reached 22.5 ms when it
-- landed on a large table; the collector's own steps reached 37 ms without it).
local function gcStep()
    gcTimer = nil
    local t0 = NS.Timing.Clock()
    local kb = t0 and collectgarbage("count")
    collectgarbage("step", C.ITEM_SEARCH.GC_STEP_KB)
    if not t0 then return end
    local ms = (NS.Timing.Clock() or t0) - t0
    NS.Debug("TIMING", "gc step after a cold creature hover: %.1f ms, heap %+.1f MB", ms,
        (collectgarbage("count") - kb) / 1024)
    NS.Timing.Note(("gc step (%.1f ms)"):format(ms))
end

-- The frame after the first block: when it began, from the hover's return (debugprofilestop).
local function afterFirst(t0)
    nextTimer = nil
    local t1 = NS.Timing.Clock()
    if t0 and t1 then
        NS.Debug("TIMING", "first creature block: the next frame began %.0f ms after the hover returned", t1 - t0)
    end
end

-- The creature's static facts, its item reads counted when `count` (a cold read on a timed hover).
local function readStatic(npcID, count)
    if count then return countItemReads(function() return NPC.Static(npcID) end) end
    return NPC.Static(npcID), nil
end

-- The block's lines, their item reads counted when `count` (the session's first timed block).
local function readLines(tip, npcID, static, o, count)
    if count then
        return countItemReads(function() return NS.NPCSearchTipCache.Lines(tip, npcID, static, IST.Options(), o) end)
    end
    return NS.NPCSearchTipCache.Lines(tip, npcID, static, IST.Options(), o), nil
end

-- The timed hover's closing note: the drops, a cold read's item reads, the first block's reads and paint.
local function hoverNote(static, factReads, reads, p0)
    local extra = ("drops=%d"):format(#(static.drops or {}))
    if factReads then
        extra = extra .. (" cold facts: item info %d reads (%d not loaded), %d skipped"):format(factReads.info,
            factReads.unloaded, factReads.skipped)
    end
    if reads then
        extra = extra .. (" first block: item info %d reads %d asks, Show and layout %.1f ms"):format(reads.info,
            reads.ask, (NS.Timing.Clock() or p0) - p0)
    end
    return extra
end

-- After a block: the session's first one (timed) traces the next frame's start and the frames; a cold
-- read arms the kept facts' trim.
local function afterHover(first, cached)
    if firstBlock then
        firstBlock = false
        if first then
            local t0 = NS.Timing.Clock()
            nextTimer = C_Timer.NewTimer(0, function() afterFirst(t0) end)
            NS.Timing.TraceFrames("first creature block")
        end
    end
    if not cached and not gcTimer then gcTimer = C_Timer.NewTimer(0, gcStep) end
end

-- The creature this unit tooltip may take a block for: a writable tooltip, a creature not marked on it
-- yet, the modifier held. Nil otherwise.
local function creatureFor(tip, data, o)
    if not TipBlock.Writable(tip) then return nil end
    local npcID = NT.CreatureOf(tip, data)
    if not npcID or block:Marked(tip, -npcID) then return nil end
    if not Compat.ModifierDown(o.modifier) then return nil end
    return npcID
end

local function onUnit(tip, data)
    local o = NT.Options()
    if not (o.enabled and IST.Active()) then return askOnHover(tip, data, o) end
    local npcID = creatureFor(tip, data, o)
    if not npcID then return false end
    local t = NS.Timing.Start(("creature hover %d"):format(npcID))
    if not indexesReady() then
        NPC.PrepareSoon()
        NS.Timing.Done(t, "(indexes not built yet: no block, stepper asked)")
        return false
    end
    local cached = NPC.Kept(npcID) ~= nil
    local static, factReads = readStatic(npcID, not cached and t ~= nil)
    NS.Timing.Mark(t, cached and "facts(cached)" or "facts(cold)")
    if not static then NS.Timing.Done(t, "(no facts)"); return false end
    local first = firstBlock and t ~= nil
    local lines, reads = readLines(tip, npcID, static, o, first)
    NS.Timing.Mark(t, "lines")
    if #lines == 0 then NS.Timing.Done(t, "(no rows: no block)"); return false end
    block:Mark(tip, -npcID)
    open.tip, open.npc = tip, npcID
    local p0 = first and NS.Timing.Clock()
    IST.Paint(tip, lines, true, -npcID)
    NS.Timing.Mark(t, "paint")
    NS.Timing.Done(t, hoverNote(static, factReads, first and reads, p0))
    afterHover(first, cached)
    return true
end

--- The unit tooltip post call (see the header). Answers whether it wrote a block, for the tests.
--- Under the item block's re-entry guard (block:Guard), its perf bucket and the observed parent.
--- @param tip table
--- @param data table|nil the post call's tooltip data
--- @return boolean
function NT.OnTooltip(tip, data)
    if not block then return false end
    local prev = PerfParent.key
    if Perf.on then PerfParent.key = "tooltipBlock" end
    local ok, wrote = pcall(block.Guard, block, onUnit, tip, data)
    PerfParent.key = prev
    if not ok then error(wrote, 0) end
    return wrote
end

--- Refill the open creature tooltip (THE REFRESH): the tooltip of the last block a unit hover wrote, while
--- it is shown on that creature, out of combat and not stood down. Answers whether it asked the client.
--- @return boolean
function NT.RefreshOpen()
    local tip, npcID = open.tip, open.npc
    if not tip or stoodDown() or Compat.InCombatLockdown() then return false end
    if type(tip.IsShown) ~= "function" or not tip:IsShown() then return false end
    if NT.CreatureOf(tip) ~= npcID then return false end
    return Compat.RefreshTooltip(tip)
end

-- The sample's body: the unit hover's gates less the unit, the modifier and the index build (test mode's
-- canned reader has none to build).
local function sample(tip, npcID)
    local o = NT.Options()
    if not (o.enabled and IST.Active()) or not TipBlock.Writable(tip) or block:Marked(tip, -npcID) then return false end
    local static = NPC.Static(npcID)
    if not static then return false end
    local lines = NS.NPCSearchTipCache.Lines(tip, npcID, static, IST.Options(), o)
    if #lines == 0 then return false end
    block:Mark(tip, -npcID)
    IST.Paint(tip, lines, false, -npcID)
    return true
end

--- Write creature `npcID`'s block straight onto `tip`, with no unit behind it: test mode's sample
--- tooltip (modules/TestModeCreatures.lua), whose canned creatures have no unit to hover. The same
--- lines, cache, guard and perf bucket as a hover; the switches still decide. Answers whether it wrote.
--- @param tip table
--- @param npcID number
--- @return boolean
function NT.Sample(tip, npcID)
    if not block or type(npcID) ~= "number" then return false end
    local prev = PerfParent.key
    if Perf.on then PerfParent.key = "tooltipBlock" end
    local ok, wrote = pcall(block.Guard, block, sample, tip, npcID)
    PerfParent.key = prev
    if not ok then error(wrote, 0) end
    return wrote
end

local function postCall(tip, data) NT.OnTooltip(tip, data) end
local installed = false

--- Register the Unit post call (core/SearchMaster.lua's OnEnable, beside IST.Install): hooked while the
--- addon stands up, unhooked by a stand-down. Answers whether the hook is in.
--- @return boolean
function NT.Install()
    if installed or not (TipBlock and block) then return installed end
    installed = TipBlock.HookType("Unit", postCall)
    if installed and stoodDown() then TipBlock.UnhookType("Unit", postCall) end
    return installed
end

-- The stand-down: the Unit hook comes out (the item block's stand-down releases the shared block).
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
    if TipBlock then TipBlock.UnhookType("Unit", postCall) end
    cancelHoverTimers()
end
NS.STAND_UP[#NS.STAND_UP + 1] = function()
    if installed then TipBlock.HookType("Unit", postCall) end
end
