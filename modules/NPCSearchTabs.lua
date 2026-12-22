local _, NS = ...
-- modules/NPCSearchTabs.lua — the creature's and the quest's tabs, pure (NPC Search, ItemSearch#10,
-- NS-IS-04; the run's spec, Ka0sAddonsCommonTasks docs/2026-12-18-NPC_SEARCH/03_SPEC.md §5, mockup
-- boards NPCWindow and NPCTabs). The item's tabs are modules/ItemSearchTabs.lua's; these are the
-- same kind of definition, registered in TABS.DEF under keys of their own, so the tabs' view state,
-- the sorts, the filters, the layout and the grid (modules/ItemSearchGrid.lua) serve both. No client
-- call and no setting read here: the Auction column's `when` reads NT.auction, which the frame edge
-- (modules/NPCSearchPane.lua) sets from whether Auctionator is loaded and its setting.
--
-- THE CREATURE'S TABS, each present only with rows, in this order: Drops (pin, Item, Chance, Quest,
-- Badge, Vendor, Auction, Per kill; "best" is NPC.LiveDrops' order, the quest drops for your log first
-- and then by chance, so the Sort mark calls it Chance; Quality, Value (the Per kill column) and Quests
-- first are the other orders; filters Quest drops only, Hide gray and World drops, ItemSearch#13: off
-- by default, creatures.worldDrops its default, and the rows it hides are never built, so the tab is
-- kept with no row while it hides some), Quests (mark, Quest, Level, Why
-- this creature, Given by, For you; the other faction's quests behind a filter), Where (Zone, Spawns,
-- Nearest, pin), Related (Why, Creature, Level, Detail), Sells, Trains and Skinned into.
--
-- THE QUEST'S TABS (the quest view under its header): Start and end (who gives it and takes it in,
-- with a pin), Objectives (the creatures to kill, the items with their best dropper and its chance,
-- the objects) and Rewards (money, experience, the choice and the fixed items). The mockup drew the
-- quest view as stacked sections; here each is a tab of the window's own kind, so a row's click, its
-- tooltip and its pin behave as everywhere else in the window (a call recorded with the run).

NS.NPCSearchTabs = NS.NPCSearchTabs or {}
local NT   = NS.NPCSearchTabs
local TABS = NS.ItemSearchTabs
local L    = NS.L

--- Whether the Drops tab draws its Auction column (Auctionator loaded and the column's setting on);
--- the frame edge sets it before each paint.
NT.auction = false

--- The tabs in order, by subject kind.
NT.ORDER = {
    npc = { "npcDrops", "npcQuests", "npcWhere", "npcRelated", "npcSells", "npcTrains", "npcSkins" },
    quest = { "questPeople", "questObjectives", "questRewards" },
}

local function col(key, title, w, opts)
    local c = { key = key, title = title }
    if w == "flex" then c.flex = true else c.w = w end
    for k, v in pairs(opts or {}) do c[k] = v end
    if c.sort == nil then c.sort = title ~= nil end
    return c
end

local PIN = col("pin", nil, 28, { kind = "pin", sort = false })
local function auctionShown() return NT.auction == true end

NT.DEF = {
    npcDrops = {
        title = L["Drops"], one = L["item"], many = L["items"], bestLabel = L["Chance"],
        columns = {
            PIN,
            col("item", L["Item"], "flex", { tip = L["the item; hover it for the item, click it to show the item"] }),
            col("chance", L["Chance"], 130, { kind = "bar", first = "desc", tip = L["the drop chance ForeverDB recorded"] }),
            col("quest", L["Quest"], "flex", { tip = L["the quest it is an objective of; orange while that quest is in your log"] }),
            col("badge", L["Badge"], 80, { tip = L["the item's verdict for you, as on its tooltip"] }),
            col("vendor", L["Vendor"], 80, { first = "desc", tip = L["what a vendor pays for one"] }),
            col("auction", L["Auction"], 80, { first = "desc", when = auctionShown,
                tip = L["the price Auctionator last saw for one"] }),
            col("perKill", L["Per kill"], 80, { first = "desc", tip = L["chance x the best of the vendor and auction prices: what it adds to a kill on average"] }),
        },
        sorts = {
            col("quality", L["Quality"], nil, { first = "desc" }),
            col("quests", L["Quests first"], nil, { first = "desc" }),
        },
        filters = {
            { key = "questOnly", label = L["Quest drops only"], default = false, narrows = true,
              keep = function(r) return r.questDrop == true end },
            { key = "gray", label = L["Hide gray"], default = false, narrows = true,
              keep = function(r) return r.quality ~= 0 end },
            -- on shows the world drops (ItemSearch#13); off, NS.NPCSearchPane builds no row for one, and
            -- `keep` only guards a row built with them shown; `builtOut`: the funnel fills only while
            -- the build left some out (TABS.Narrowed, IS13-R)
            { key = "world", label = L["World drops"], default = "worldDrops", narrows = false, builtOut = true,
              keep = function(r) return r.worldDrop ~= true end },
        },
    },
    npcQuests = {
        title = L["Quests"], one = L["quest"], many = L["quests"],
        columns = {
            col("mark", nil, 24, { kind = "mark", sort = false, justify = "CENTER" }),
            col("quest", L["Quest"], "flex", { tip = L["its title, in the color of how hard it is for you"] }),
            col("level", L["Level"], 56, { tip = L["the quest's level"] }),
            col("why", L["Why this creature"], 150, { tip = L["what the creature is to the quest: you kill it, it drops an objective, it gives or takes the quest"] }),
            col("giver", L["Given by"], "flex", { tip = L["who gives the quest"] }),
            col("status", L["For you"], 130, { tip = L["in your log, available, too high or done; repeatables grouped"] }),
        },
        filters = {
            { key = "other", label = L["Other faction's quests"], default = false, narrows = false,
              keep = function(r) return not r.other end },
        },
    },
    npcWhere = {
        title = L["Where"], one = L["zone"], many = L["zones"],
        columns = {
            col("zone", L["Zone"], "flex", { tip = L["a map it spawns on"] }),
            col("spawns", L["Spawns"], 80, { first = "desc", tip = L["how many spawn points ForeverDB knows there"] }),
            col("nearest", L["Nearest"], 130, { tip = L["how far its nearest spawn there is from you"] }),
            PIN,
        },
        filters = {},
    },
    npcRelated = {
        title = L["Related"], one = L["creature"], many = L["creatures"],
        columns = {
            col("why", L["Why"], 160, { tip = L["drops your quest items too, the same family in its zones, or the same name at other levels"] }),
            col("creature", L["Creature"], "flex", { tip = L["the creature; click it to show it"] }),
            col("level", L["Level"], 64, { tip = L["its level, in the color of how hard it is for you"] }),
            col("detail", L["Detail"], "flex", { tip = L["the quest item it drops, and its chance"] }),
        },
        filters = {},
    },
    npcSells = {
        title = L["Sells"], one = L["item"], many = L["items"],
        columns = {
            col("item", L["Item"], "flex", { tip = L["the item; hover it for the item, click it to show the item"] }),
            col("price", L["Price"], 110, { tip = L["its price here"] }),
            col("stack", L["Stack"], 56, { tip = L["how many one purchase gives"] }),
            col("stock", L["Stock"], 110, { tip = L["limited stock, and how long it takes to come back"] }),
            col("forYou", L["For you"], "flex", { tip = L["a recipe you lack, a reagent of your recipes, or a supply for your level"] }),
        },
        filters = {},
    },
    npcTrains = {
        title = L["Trains"], one = L["spell"], many = L["spells"],
        columns = {
            col("spell", L["Spell"], "flex", { tip = L["what it teaches; a recipe's made item on its hover"] }),
            col("level", L["Level"], 56, { tip = L["the level it needs"] }),
            col("skill", L["Skill"], 64, { tip = L["the skill it needs, red when above yours"] }),
            col("cost", L["Cost"], 110, { tip = L["what it costs to learn"] }),
            col("status", L["Status"], 120, { tip = L["known, learn now, or what you still need"] }),
        },
        filters = {},
    },
    npcSkins = {
        title = L["Skinned into"], one = L["item"], many = L["items"],
        columns = {
            col("item", L["Item"], "flex", { tip = L["the item; hover it for the item, click it to show the item"] }),
            col("chance", L["Chance"], 150, { kind = "bar", first = "desc", tip = L["the chance ForeverDB recorded"] }),
            col("skill", L["Skill"], 110, { tip = L["the Skinning it needs, red when above yours"] }),
        },
        filters = {},
    },
    questPeople = {
        title = L["Start and end"], one = L["person"], many = L["people"],
        columns = {
            col("role", L["Role"], 110, { tip = L["gives the quest, or takes it in"] }),
            col("name", L["Name"], "flex", { tip = L["the creature or object; click a creature to show it"] }),
            col("zone", L["Zone"], "flex", { tip = L["where it stands: your zone first, else where it mostly stands"] }),
            PIN,
        },
        filters = {},
    },
    questObjectives = {
        title = L["Objectives"], one = L["objective"], many = L["objectives"],
        columns = {
            col("kind", L["Kind"], 80, { tip = L["kill a creature, collect an item or use an object"] }),
            col("name", L["Name"], "flex", { tip = L["the objective; click it to show it"] }),
            col("dropper", L["Dropped by"], "flex", { tip = L["the creature most likely to drop it; every dropper on the row's hover"] }),
            col("chance", L["Chance"], 130, { kind = "bar", first = "desc", tip = L["that creature's drop chance"] }),
        },
        filters = {},
    },
    questRewards = {
        title = L["Rewards"], one = L["reward"], many = L["rewards"],
        columns = {
            col("kind", L["Kind"], 110, { tip = L["money, experience, an item you choose or an item you get"] }),
            col("reward", L["Reward"], "flex", { tip = L["the reward; click an item to show it"] }),
        },
        filters = {},
    },
}

for key, def in pairs(NT.DEF) do TABS.DEF[key] = def end

--- Put tab `key` into `tabs` (NT.Tabs' answer) in its order place, marked `pending` (its count not read
--- yet: the label reads "<title> ..."), unless it is there already. Answers `tabs`.
--- @param tabs table
--- @param key string
--- @return table
local rank   -- [tab key] = its place in NT.ORDER.npc, made on first use
function NT.PendingTab(tabs, key)
    for _, t in ipairs(tabs) do if t.key == key then t.pending = true; return tabs end end
    if not rank then
        rank = {}
        for i, k in ipairs(NT.ORDER.npc or {}) do rank[k] = i end
    end
    local at = #tabs + 1
    for i, t in ipairs(tabs) do
        if (rank[t.key] or 0) > (rank[key] or 0) then at = i; break end
    end
    table.insert(tabs, at, { key = key, title = NT.DEF[key].title, count = 0, total = 0, pending = true })
    return tabs
end

--- The tabs a subject has: `{ { key, title, count, total } }` in NT.ORDER[kind], a tab with no rows
--- left out unless `hidden` counts rows its build left out (the Drops tab's world drops, ItemSearch#13:
--- the tab stays, so its filter can show them). `count` is the tab's rows: `built[key]`'s length when
--- it is the rows, or the number itself (NS.NPCSearchCells.CreatureCounts', IS13-8: a tab not built yet).
--- @param built table `{ [tab key] = rows | n }`
--- @param kind string "npc" or "quest"
--- @param hidden table|nil `{ [tab key] = n }`
--- @return table
function NT.Tabs(built, kind, hidden)
    local out = {}
    for _, key in ipairs(NT.ORDER[kind] or {}) do
        local v = built[key]
        local n = type(v) == "table" and #v or tonumber(v) or 0
        if n > 0 or (hidden and (hidden[key] or 0) > 0) then
            out[#out + 1] = { key = key, title = NT.DEF[key].title, count = n, total = n }
        end
    end
    return out
end
