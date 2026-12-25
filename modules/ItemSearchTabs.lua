local _, NS = ...
-- modules/ItemSearchTabs.lua — the Search Master window's tabs, pure (Item Search feedback spec §5.3 to
-- §5.5; mockups V2Window and V2Tabs): which tabs an item has and their labels, each tab's columns
-- (fixed widths and the flex columns that share the rest), its filters and its sorts, and the view of
-- a tab's rows (modules/ItemSearchCells.lua's) under a view state. The frame edge
-- (modules/ItemSearchGrid.lua, modules/ItemSearchWindow.lua) keeps the state and draws the answer.
-- No client call and no setting read here.
--
-- THE TABS (spec §5.3): one per section that has rows, in the order Drops from, Gathered from (round
-- 3 spec §4.3, item 7: the herbs, veins and fishing nodes, apart from the drops), Sold by, Quests,
-- Crafting, Skinned from; each label carries its count, and Crafting's the filtered count with the
-- whole count beside it ("Crafting 12 / 74", spec §4).
--
-- A VIEW STATE is `{ sort = { col, desc }, filters = { [key] = boolean } }`. `col` "best" is the
-- ranking's order ("Best for you", spec §3), the default; a column's click sorts by it, a second
-- click flips it (TABS.NextSort). A filter changes the view only and is never saved (spec §5.5). A
-- filter NARROWS when its value is its `narrows` value (Creatures off, Only my zone on): only then
-- does it drop rows, and the header's funnel is filled while any filter narrows (TABS.Narrowed).
-- Reset (TABS.DefaultState) is shown only while the state is not the default (TABS.IsDefault).
--
-- THE COLUMNS (spec §5.4) are exactly the spec's, less the two the client gives no data for (Sold
-- by's Stock and Requires: LibKa0s-ForeverDB-1.0 reads ForeverDB's vendx for prices only; spec §5.4
-- lets such a column go). A few widths moved a little so Crafting's fixed columns fit the minimum
-- window (Profession 120, Skill 130, Status 120). TABS.Layout gives every fixed column its width and
-- shares the rest among the flex ones, so a wider window truncates less (W8); a narrow one scales the
-- fixed columns down before a flex column falls under FLEX_MIN. The columns start TABS.INSET in from
-- the table's left edge and end TABS.INSET short of its right (round 3 spec §4.1, item 12: the
-- window's body margin, C.WINDOW.INSET), so the first column's text sits off the edge; the row's
-- stripe, hover wash and selection edge still span the whole row.
--
-- ONE COLUMN GRAMMAR (IR-IS-W5, ruling R9, spec §3.5 of Ka0sAddonsCommonTasks
-- docs/2026-12-21-IS_REDESIGN_LK140, canvas board W3), every tab of every mode: the name first (with its
-- icon where it is an item or a spell, its quest mark or recipe glyph before it), then what kind, the
-- level, the zone, the number (chance, price, skill), then For you (the one name for Status, For you
-- and Why), and the pin last on every tab whose rows have a place. TABS.WIDTH holds the shared widths:
-- Level 64, Chance 120, money 84, For you 110, Verdict 76, pin 28. The item Quests tab folds Min into
-- For you ("from level N") and its mark into the Quest cell; Crafting folds Uses into the recipe's
-- hover and its glyph into the Recipe cell, and has no pin (ForeverDB names no trainer for a recipe,
-- so no row has a place); Skinned from reads Zone before Skill, as Drops from does.

NS.ItemSearchTabs = NS.ItemSearchTabs or {}
local TABS = NS.ItemSearchTabs
local L    = NS.L

local floor = math.floor

TABS.ORDER = { "drops", "gathered", "vendors", "quests", "crafting", "skinned" }
TABS.GAP = 6
TABS.INSET = NS.Constants.WINDOW.INSET   -- 6: the columns' margin at each side of the table
TABS.FLEX_MIN = 72

local function col(key, title, w, opts)
    local c = { key = key, title = title }
    if w == "flex" then c.flex = true else c.w = w end
    for k, v in pairs(opts or {}) do c[k] = v end
    if c.sort == nil then c.sort = title ~= nil end
    return c
end

-- THE SHARED WIDTHS (IR-IS-W5, ruling R9, spec §3.5 of Ka0sAddonsCommonTasks
-- docs/2026-12-21-IS_REDESIGN_LK140, board W3): one width per kind of column on every tab of every mode.
TABS.WIDTH = { LEVEL = 64, CHANCE = 120, MONEY = 84, FOR_YOU = 110, VERDICT = 76, PIN = 28 }
local W = TABS.WIDTH

local PIN = col("pin", nil, W.PIN, { kind = "pin", sort = false })

-- Each tab: its title, the header's noun (one, many), its columns and its filters. A filter is
-- `{ key, label, default, narrows, keep(row) }`: while its value is `narrows`, a row stays only when
-- keep(row) answers true.
TABS.DEF = {
    drops = {
        title = L["Drops from"], one = L["source"], many = L["sources"],
        columns = {
            col("source", L["Source"], "flex", { tip = L["the creature, object or container it drops from"] }),
            col("type", L["Type"], 80, { tip = L["Creature, Elite, Rare, Rare Elite, Boss, Object or Container"] }),
            col("level", L["Level"], W.LEVEL, { tip = L["its level, in the color of how hard it is for you"] }),
            col("zone", L["Zone"], "flex", { tip = L["where it stands: your zone first, else where it mostly stands"] }),
            col("chance", L["Chance"], W.CHANCE, { kind = "bar", first = "desc", tip = L["the drop chance ForeverDB recorded"] }),
            PIN,
        },
        filters = {
            { key = "npc", label = L["Creatures"], default = true, narrows = false, keep = function(r) return r.kind ~= "npc" end },
            { key = "object", label = L["Objects"], default = true, narrows = false, keep = function(r) return r.kind ~= "object" end },
            { key = "item", label = L["Containers"], default = true, narrows = false, keep = function(r) return r.kind ~= "item" end },
            { key = "zone", label = L["Only my zone"], default = false, narrows = true, keep = function(r) return r.here == true end },
            { key = "band", label = L["Only my level band"], default = false, narrows = true, keep = function(r) return r.band ~= false end },
        },
    },
    gathered = {
        title = L["Gathered from"], one = L["node"], many = L["nodes"],
        columns = {
            col("node", L["Node"], "flex", { tip = L["the herb, vein or fishing node it is gathered from"] }),
            col("profession", L["Profession"], 90, { tip = L["the gathering profession it takes"] }),
            col("skill", L["Skill"], 64, { tip = L["the skill the node needs, red when above yours; ? when unknown"] }),
            col("zone", L["Zone"], "flex", { tip = L["where it stands: your zone first, else where it mostly stands"] }),
            col("chance", L["Chance"], W.CHANCE, { kind = "bar", first = "desc", tip = L["the chance ForeverDB recorded"] }),
            PIN,
        },
        filters = {
            { key = "herbalism", label = L["Herbalism"], default = true, narrows = false, keep = function(r) return r.gather ~= "herbalism" end },
            { key = "mining", label = L["Mining"], default = true, narrows = false, keep = function(r) return r.gather ~= "mining" end },
            { key = "fishing", label = L["Fishing"], default = true, narrows = false, keep = function(r) return r.gather ~= "fishing" end },
            { key = "mine", label = L["Only my professions"], default = false, narrows = true, keep = function(r) return r.mine end },
            { key = "zone", label = L["Only my zone"], default = false, narrows = true, keep = function(r) return r.here == true end },
        },
    },
    vendors = {
        title = L["Sold by"], one = L["vendor"], many = L["vendors"],
        columns = {
            col("vendor", L["Vendor"], "flex", { tip = L["who sells it; its title on the row's tooltip"] }),
            col("level", L["Level"], W.LEVEL, { tip = L["its level, in the color of how hard it is for you"] }),
            col("zone", L["Zone"], "flex", { tip = L["where it stands: your zone first, else where it mostly stands"] }),
            col("faction", L["Faction"], 90, { tip = L["Alliance, Horde or Both (either faction); red: only the other faction can buy here"] }),
            col("price", L["Price"], W.MONEY, { tip = L["its price at this vendor: the one you saw there, else ForeverDB's"] }),
            PIN,
        },
        filters = {
            { key = "faction", label = L["Only my faction"], default = "faction", narrows = true, keep = function(r) return not r.other end },
        },
    },
    quests = {
        title = L["Quests"], one = L["quest"], many = L["quests"],
        columns = {
            col("quest", L["Quest"], "flex", { tip = L["its title, in the color of how hard it is for you; its mark before it"] }),
            col("role", L["Role"], 110, { tip = L["how the item ties to the quest: it starts it, drops for it, is used in it or is its reward"] }),
            col("level", L["Level"], W.LEVEL, { tip = L["the quest's level, in the color of how hard it is for you"] }),
            col("giver", L["Giver"], "flex", { tip = L["who gives it, and where"] }),
            col("status", L["For you"], W.FOR_YOU, { tip = L["in your log, can pick up, from level N or completed"] }),
            PIN,
        },
        filters = {
            { key = "completed", label = L["Hide completed"], default = false, narrows = true, keep = function(r) return r.state ~= "done" end },
        },
    },
    crafting = {
        title = L["Crafting"], one = L["recipe"], many = L["recipes"], chip = "mine",
        columns = {
            col("recipe", L["Recipe"], "flex", { tip = L["the recipe, with its glyph; white if you know it; how many of this item it uses on its hover"] }),
            col("profession", L["Profession"], 120, { tip = L["the profession it belongs to"] }),
            col("makes", L["Makes"], "flex", { tip = L["what it makes; hover it for the item"] }),
            col("skill", L["Skill"], 130, { kind = "parts", tip = L["where orange, yellow, green and gray start; your band in brackets"] }),
            col("status", L["For you"], W.FOR_YOU, { tip = L["known; else where to learn it (a trainer, or the recipe item's best vendor, quest or drop); or the profession you lack"] }),
        },
        filters = {
            { key = "mine", label = L["Only my professions"], default = "mine", narrows = true, keep = function(r) return r.mine end },
            { key = "known", label = L["Only known"], default = false, narrows = true, keep = function(r) return r.known end },
        },
    },
    skinned = {
        title = L["Skinned from"], one = L["creature"], many = L["creatures"],
        columns = {
            col("creature", L["Creature"], "flex", { tip = L["the creature it is skinned from"] }),
            col("level", L["Level"], W.LEVEL, { tip = L["its level, in the color of how hard it is for you"] }),
            col("zone", L["Zone"], "flex", { tip = L["where it stands: your zone first, else where it mostly stands"] }),
            col("skill", L["Skill"], 64, { tip = L["the Skinning it needs, red when above yours"] }),
            col("chance", L["Chance"], W.CHANCE, { kind = "bar", first = "desc", tip = L["the chance ForeverDB recorded"] }),
            PIN,
        },
        filters = {
            { key = "zone", label = L["Only my zone"], default = false, narrows = true, keep = function(r) return r.here == true end },
        },
    },
}

--- A tab's column by key, or one of its extra sorts (`sorts`: an order with no column of its own,
--- NPC Search's Drops tab's Quality and Quests first), or nil.
--- @param tab string
--- @param key string
--- @return table|nil
function TABS.Column(tab, key)
    local def = TABS.DEF[tab]
    for _, c in ipairs(def and def.columns or {}) do
        if c.key == key then return c end
    end
    for _, c in ipairs(def and def.sorts or {}) do
        if c.key == key then return c end
    end
    return nil
end

--- The columns a tab draws now: its columns less any whose `when()` answers false (no tab sets one
--- since NPC Search's Auction column went, IR-IS-W4; the hook stays). The same table when none is left out.
--- @param tab string
--- @return table
function TABS.Columns(tab)
    local cols = TABS.DEF[tab] and TABS.DEF[tab].columns or {}
    local out, cut = {}, false
    for _, c in ipairs(cols) do
        if c.when == nil or c.when() then out[#out + 1] = c else cut = true end
    end
    return cut and out or cols
end

-- The words for a tab's "best" order: its own (`bestLabel`: NPC Search's Drops says Chance), else
-- Best for you.
local function bestLabel(tab)
    local def = TABS.DEF[tab]
    return def and def.bestLabel or L["Best for you"]
end

-- ── the tab set ─────────────────────────────────────────────────────────────────────────────

--- How many of `rows` are sources: every row but the World drop row, which is not one.
--- @param rows table
--- @return number
function TABS.Count(rows)
    local n = 0
    for _, r in ipairs(rows or {}) do if not r.world then n = n + 1 end end
    return n
end

-- One tab's figures: `rows` (every row, the World drop row too), `total` (its sources) and the count
-- it shows, from its built rows, else from its counts (ISC.Counts' entry), else none.
local function figures(key, rows, c, mine)
    if rows then
        local total = TABS.Count(rows)
        local count = total
        if key == "crafting" and mine then
            count = 0
            for _, r in ipairs(rows) do if r.mine then count = count + 1 end end
        end
        return #rows, total, count
    end
    if not c then return 0, 0, 0 end
    return c.rows, c.total, (key == "crafting" and mine) and c.mine or c.total
end

--- The tabs an item has: `{ { key, title, count, total } }` in TABS.ORDER, a tab with no rows left
--- out (a Drops tab with the World drop row alone still shows). `count` is what the tab shows by
--- default: Crafting's with the profession filter applied when `mine` (spec §4); every other tab's
--- is its total. Neither counts the World drop row (TABS.Count). A tab `built` lacks (not built yet:
--- the window builds each tab on its first pick, IR-IS-W6) takes its figures from `counts`
--- (ISC.Counts' answer), the same figures its rows will give.
--- @param built table ISC.Build's answer, whole or in part
--- @param mine boolean only the professions you know
--- @param counts table|nil ISC.Counts' answer, for the tabs not built
--- @return table
function TABS.Tabs(built, mine, counts)
    local out = {}
    for _, key in ipairs(TABS.ORDER) do
        local n, total, count = figures(key, built[key], counts and counts[key], mine)
        if n > 0 then out[#out + 1] = { key = key, title = TABS.DEF[key].title, count = count, total = total } end
    end
    return out
end

--- The tab to show: `want` when the item has it, else the first; nil for none.
--- @param tabs table TABS.Tabs' answer
--- @param want string|nil
--- @return string|nil
function TABS.Pick(tabs, want)
    for _, t in ipairs(tabs) do if t.key == want then return want end end
    return tabs[1] and tabs[1].key or nil
end

-- ── the view state ──────────────────────────────────────────────────────────────────────────

local function defaultOf(f, opts)
    if f.default == "mine" then return opts.mine == true end
    if f.default == "faction" then return opts.faction == true end
    if f.default == "worldDrops" then return opts.worldDrops == true end
    return f.default
end

--- A tab's default view state: Best for you, every filter at its default (Crafting's "Only my
--- professions" is `opts.mine`, the setting, spec §4; Sold by's "Only my faction" is
--- `opts.faction`, Hide the other faction's vendors, R4-DW-08; a creature's Drops tab's "World drops" is
--- `opts.worldDrops`, creatures.worldDrops, ItemSearch#13).
--- @param tab string
--- @param opts table|nil { mine, faction, worldDrops } (NS.ItemSearch.ViewDefaults' shape)
--- @return table
function TABS.DefaultState(tab, opts)
    opts = opts or {}
    local filters = {}
    for _, f in ipairs(TABS.DEF[tab] and TABS.DEF[tab].filters or {}) do filters[f.key] = defaultOf(f, opts) end
    return { sort = { col = "best", desc = false }, filters = filters }
end

--- Whether `state` is its tab's default: Best for you and no filter moved (Reset hides).
--- @return boolean
function TABS.IsDefault(tab, state, opts)
    if state.sort.col ~= "best" then return false end
    local def = TABS.DefaultState(tab, opts)
    for key, v in pairs(def.filters) do
        if (state.filters[key] == true) ~= v then return false end
    end
    return true
end

--- Whether any filter narrows the rows now: the funnel is filled (spec §5.5). A filter marked
--- `builtOut` (a creature's Drops tab's World drops, ItemSearch#13) decides what is built rather than
--- what is shown, so it narrows only while its build left rows out: `left`, their count (IS13-R: the
--- funnel stays plain on a creature with no world drop to hide).
--- @param tab string
--- @param state table
--- @param left number|nil the rows a `builtOut` filter's build left out
--- @return boolean
function TABS.Narrowed(tab, state, left)
    for _, f in ipairs(TABS.DEF[tab] and TABS.DEF[tab].filters or {}) do
        if (state.filters[f.key] == true) == f.narrows and not (f.builtOut and (left or 0) <= 0) then
            return true
        end
    end
    return false
end

--- The sort after a click on column `key`: the same column flips; another column starts in its
--- first order (`first`, ascending unless it says "desc"); "best" is always Best for you.
--- @param tab string
--- @param sort table { col, desc }
--- @param key string a column key, or "best"
--- @return table a new sort
function TABS.NextSort(tab, sort, key)
    if key == "best" then return { col = "best", desc = false } end
    if sort.col == key then return { col = key, desc = not sort.desc } end
    local c = TABS.Column(tab, key)
    return { col = key, desc = c ~= nil and c.first == "desc" }
end

--- The words the section header says for the sort in force: "Best for you", or the column's title
--- with its direction.
--- @return string
function TABS.SortLabel(tab, sort)
    if sort.col == "best" then return bestLabel(tab) end
    local c = TABS.Column(tab, sort.col)
    local title = c and c.title or sort.col
    return (sort.desc and L["%s, high to low"] or L["%s, low to high"]):format(title)
end

--- The Sort menu's entries: Best for you first (the tab's `bestLabel` where it has one), then each
--- sortable column drawn now, then the tab's extra sorts. `{ { key, label } }`.
--- @param tab string
--- @return table
function TABS.SortChoices(tab)
    local out = { { key = "best", label = bestLabel(tab) } }
    for _, c in ipairs(TABS.Columns(tab)) do
        if c.sort then out[#out + 1] = { key = c.key, label = c.title } end
    end
    for _, c in ipairs(TABS.DEF[tab] and TABS.DEF[tab].sorts or {}) do
        out[#out + 1] = { key = c.key, label = c.title }
    end
    return out
end

-- ── the view ────────────────────────────────────────────────────────────────────────────────

local function passes(row, filters, state)
    if row.world then return true end
    for _, f in ipairs(filters) do
        if (state.filters[f.key] == true) == f.narrows and not f.keep(row) then return false end
    end
    return true
end

-- `a` before `b` on column `key` (nil last in either direction), the ranking breaking a tie.
local function columnBefore(key, desc)
    return function(a, b)
        local x, y = a.sort[key], b.sort[key]
        if x ~= y then
            if x == nil then return false end
            if y == nil then return true end
            if type(x) ~= type(y) then x, y = tostring(x), tostring(y) end
            if desc then return x > y end
            return x < y
        end
        return a.best < b.best
    end
end

--- A tab's rows under `state`: filtered (spec §5.5), then sorted (the ranking for "best", else the
--- column, nil last). The World drop row stays last. A new array, and how many rows the filters
--- left out.
--- @param tab string
--- @param rows table ISC's rows
--- @param state table
--- @return table shown, number hidden
function TABS.View(tab, rows, state)
    local def = TABS.DEF[tab]
    local filters = def and def.filters or {}
    local out, tail, hidden = {}, nil, 0
    for _, r in ipairs(rows or {}) do
        if not passes(r, filters, state) then
            hidden = hidden + 1
        elseif r.world then
            tail = r
        else
            out[#out + 1] = r
        end
    end
    local key = state.sort.col
    if key == "best" then
        table.sort(out, function(a, b) return a.best < b.best end)
    else
        table.sort(out, columnBefore(key, state.sort.desc))
    end
    if tail then out[#out + 1] = tail end
    return out, hidden
end

--- The section header's count: "54 sources", or "12 of 74 recipes" while a filter hides some.
--- @param tab string
--- @param shown number
--- @param total number
--- @return string
function TABS.CountText(tab, shown, total)
    local def = TABS.DEF[tab]
    local noun = total == 1 and def.one or def.many
    if shown < total then return L["%d of %d %s"]:format(shown, total, noun) end
    return L["%d %s"]:format(total, noun)
end

-- ── the layout ──────────────────────────────────────────────────────────────────────────────

-- A flex column's weight (`col(..., "flex", { weight = 3 })`, IR-IS-W4): 1 when it names none.
local function weightOf(c) return type(c.weight) == "number" and c.weight > 0 and c.weight or 1 end

-- The fixed columns' width, the flex columns' summed weight and the lightest flex column's weight.
local function measure(cols)
    local fixed, flex, least = 0, 0, nil
    for _, c in ipairs(cols) do
        if c.flex then
            local wt = weightOf(c)
            flex = flex + wt
            least = least and math.min(least, wt) or wt
        else
            fixed = fixed + c.w
        end
    end
    return fixed, flex, least or 1
end

--- Lay `cols` across `width`: `{ [key] = { x, w } }`, from x = TABS.INSET across
--- `width - 2 * TABS.INSET`. Fixed columns keep their width and the flex ones share the rest in
--- proportion to their weights (`weight`, 1 by default; NPC Drops' Item 3 and Quest 2, spec §3.4),
--- TABS.GAP apart; when that leaves the lightest flex column under TABS.FLEX_MIN, the fixed columns
--- are scaled down (to half at most) until it does not, and no flex column is drawn under it.
--- @param cols table a tab's columns
--- @param width number the table's whole width
--- @return table
function TABS.Layout(cols, width)
    width = width - 2 * TABS.INSET
    local fixed, flex, least = measure(cols)
    local gaps = TABS.GAP * math.max(0, #cols - 1)
    local room = width - gaps - fixed
    local need = flex > 0 and TABS.FLEX_MIN * flex / least or 0   -- the room that keeps the lightest at FLEX_MIN
    local scale = 1
    if flex > 0 and room < need and fixed > 0 then
        scale = math.max(0.5, (width - gaps - need) / fixed)
        room = width - gaps - fixed * scale
    end
    local unit = flex > 0 and room / flex or 0
    local out, x = {}, TABS.INSET
    for _, c in ipairs(cols) do
        local w = c.flex and math.max(TABS.FLEX_MIN, floor(unit * weightOf(c))) or floor(c.w * scale)
        out[c.key] = { x = x, w = w }
        x = x + w + TABS.GAP
    end
    return out
end
