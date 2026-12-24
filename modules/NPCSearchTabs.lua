local _, NS = ...
-- modules/NPCSearchTabs.lua — the creature's and the quest's tabs, pure (NPC Search, ItemSearch#10,
-- NS-IS-04; the run's spec, Ka0sAddonsCommonTasks docs/2026-12-18-NPC_SEARCH/03_SPEC.md §5, mockup
-- boards NPCWindow and NPCTabs). The item's tabs are modules/ItemSearchTabs.lua's; these are the
-- same kind of definition, registered in TABS.DEF under keys of their own, so the tabs' view state,
-- the sorts, the filters, the layout and the grid (modules/ItemSearchGrid.lua) serve both. No client
-- call and no setting read here.
--
-- THE CREATURE'S TABS, each present only with rows, in this order: Drops (Item with its icon, flex
-- weight 3; Chance 120; Quest, flex weight 2; Verdict 76; Value 84; the pin last, IR-IS-W4, ruling R8,
-- spec §3.4 of Ka0sAddonsCommonTasks docs/2026-12-21-IS_REDESIGN_LK140: Vendor, Auction and Per kill
-- folded into Value, a drop's per kill at its vendor price or its auction net (FU-IS-WORTH), whose hover names
-- both prices, the chance and the sum; the column keys stay `badge` and `perKill`, so the badge pass
-- and window.dropsSort's "value" are unchanged. "best" is NPC.LiveDrops' order, the quest drops for
-- your log first and then by chance, so the Sort mark calls it Chance; Quality, Value and Quests
-- first are the other orders; filters Quest drops only, Hide gray and World drops, ItemSearch#13: off
-- by default, creatures.worldDrops its default, and the rows it hides are never built, so the tab is
-- kept with no row while it hides some), Quests (Quest with its mark, Need, Level, Given by, For you,
-- the pin to the giver's spawn; the other faction's quests and the common turn-ins, ItemSearch#15,
-- behind the filter), Where (Zone, Spawns,
-- Nearest, pin), Related (Creature, Level, Why, Detail, pin), Sells (Item, Price, Stack, Stock, For
-- you), Trains (Spell, Level, Skill, Cost, For you) and Skinned into (Item, Skill, Chance, Verdict):
-- the one column grammar of modules/ItemSearchTabs.lua (IR-IS-W5, ruling R9, spec §3.5, board W3).
-- Need says what the creature is to the quest in the tooltip's words (NS.NPCSearchTip.QuestNeed:
-- "loot 3/10", "kill · level 45").
--
-- THE QUEST'S TABS (the quest view under its header), in the same grammar: Start and end (Name, Role,
-- Zone, pin: who gives it and takes it in), Objectives (Name, Kind, Dropped by, Chance: the creatures to
-- kill, the items with their best dropper and its chance, the objects) and Rewards (Reward, Kind,
-- Verdict: money, experience, the choice and the fixed items, an item with its verdict). The mockup drew the
-- quest view as stacked sections; here each is a tab of the window's own kind, so a row's click, its
-- tooltip and its pin behave as everywhere else in the window (a call recorded with the run).

NS.NPCSearchTabs = NS.NPCSearchTabs or {}
local NT   = NS.NPCSearchTabs
local TABS = NS.ItemSearchTabs
local L    = NS.L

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

local W = TABS.WIDTH   -- the shared widths (IR-IS-W5, ruling R9)
local PIN = col("pin", nil, W.PIN, { kind = "pin", sort = false })

NT.DEF = {
    npcDrops = {
        title = L["Drops"], one = L["item"], many = L["items"], bestLabel = L["Chance"],
        columns = {
            col("item", L["Item"], "flex", { weight = 3, tip = L["the item; hover it for the item, click it to show the item"] }),
            col("chance", L["Chance"], W.CHANCE, { kind = "bar", first = "desc", tip = L["the drop chance ForeverDB recorded"] }),
            col("quest", L["Quest"], "flex", { weight = 2, tip = L["the quest it is an objective of; orange while that quest is in your log"] }),
            col("badge", L["Verdict"], W.VERDICT, { tip = L["the item's verdict for you, as on its tooltip"] }),
            col("perKill", L["Value"], W.MONEY, { first = "desc", tip = L["chance x the vendor price, or the auction price after the cut and deposit when the Keep or Sell comparison says Auction: what it adds to a kill on average; hover a value for both prices"] }),
            PIN,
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
            col("quest", L["Quest"], "flex", { tip = L["its title, in the color of how hard it is for you; its mark before it"] }),
            col("need", L["Need"], 130, { tip = L["what this creature is to the quest, in the tooltip's words: loot, kill, starts or ends, and your progress while it is in your log"] }),
            col("level", L["Level"], W.LEVEL, { tip = L["the quest's level, in the color of how hard it is for you"] }),
            col("giver", L["Given by"], "flex", { tip = L["who gives the quest"] }),
            col("status", L["For you"], W.FOR_YOU, { tip = L["in your log, available, too high or done; repeatables grouped"] }),
            PIN,
        },
        filters = {
            { key = "other", label = L["Other faction's quests"], default = false, narrows = false,
              keep = function(r) return not r.other end },
            -- the quests the creature tooltip leaves out (ItemSearch#15, IS15-3: the common turn-ins and
            -- Always hide's), behind the filter as the other faction's are
            { key = "common", label = L["Common turn-ins"], default = false, narrows = false,
              keep = function(r) return not r.common end },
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
            col("creature", L["Creature"], "flex", { tip = L["the creature; click it to show it"] }),
            col("level", L["Level"], W.LEVEL, { tip = L["its level, in the color of how hard it is for you"] }),
            col("why", L["Why"], 140, { tip = L["drops your quest items too, the same family in its zones, or the same name at other levels"] }),
            col("detail", L["Detail"], "flex", { tip = L["the quest item it drops, and its chance"] }),
            PIN,
        },
        filters = {},
    },
    npcSells = {
        title = L["Sells"], one = L["item"], many = L["items"],
        columns = {
            col("item", L["Item"], "flex", { tip = L["the item; hover it for the item, click it to show the item"] }),
            col("price", L["Price"], W.MONEY, { tip = L["its price here"] }),
            col("stack", L["Stack"], 56, { tip = L["how many one purchase gives"] }),
            col("stock", L["Stock"], 110, { tip = L["limited stock, and how long it takes to come back"] }),
            col("forYou", L["For you"], W.FOR_YOU, { tip = L["a recipe you lack, a reagent of your recipes, or a supply for your level"] }),
        },
        filters = {},
    },
    npcTrains = {
        title = L["Trains"], one = L["spell"], many = L["spells"],
        columns = {
            col("spell", L["Spell"], "flex", { tip = L["what it teaches; a recipe's made item on its hover"] }),
            col("level", L["Level"], W.LEVEL, { tip = L["the level it needs, in the color of how hard it is for you"] }),
            col("skill", L["Skill"], 64, { tip = L["the skill it needs, red when above yours"] }),
            col("cost", L["Cost"], W.MONEY, { tip = L["what it costs to learn"] }),
            col("status", L["For you"], W.FOR_YOU, { tip = L["known, learn now, or what you still need"] }),
        },
        filters = {},
    },
    npcSkins = {
        title = L["Skinned into"], one = L["item"], many = L["items"],
        columns = {
            col("item", L["Item"], "flex", { tip = L["the item; hover it for the item, click it to show the item"] }),
            col("skill", L["Skill"], 110, { tip = L["the Skinning it needs, red when above yours"] }),
            col("chance", L["Chance"], W.CHANCE, { kind = "bar", first = "desc", tip = L["the chance ForeverDB recorded"] }),
            col("badge", L["Verdict"], W.VERDICT, { tip = L["the item's verdict for you, as on its tooltip"] }),
        },
        filters = {},
    },
    questPeople = {
        title = L["Start and end"], one = L["person"], many = L["people"],
        columns = {
            col("name", L["Name"], "flex", { tip = L["the creature or object; click a creature to show it"] }),
            col("role", L["Role"], 110, { tip = L["gives the quest, or takes it in"] }),
            col("zone", L["Zone"], "flex", { tip = L["where it stands: your zone first, else where it mostly stands"] }),
            PIN,
        },
        filters = {},
    },
    questObjectives = {
        title = L["Objectives"], one = L["objective"], many = L["objectives"],
        columns = {
            col("name", L["Name"], "flex", { tip = L["the objective; click it to show it"] }),
            col("kind", L["Kind"], 80, { tip = L["kill a creature, collect an item or use an object"] }),
            col("dropper", L["Dropped by"], "flex", { tip = L["the creature most likely to drop it; every dropper on the row's hover"] }),
            col("chance", L["Chance"], W.CHANCE, { kind = "bar", first = "desc", tip = L["that creature's drop chance"] }),
        },
        filters = {},
    },
    questRewards = {
        title = L["Rewards"], one = L["reward"], many = L["rewards"],
        columns = {
            col("reward", L["Reward"], "flex", { tip = L["the reward; click an item to show it"] }),
            col("kind", L["Kind"], 110, { tip = L["money, experience, an item you choose or an item you get"] }),
            col("badge", L["Verdict"], W.VERDICT, { tip = L["an item reward's verdict for you, as on its tooltip"] }),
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
