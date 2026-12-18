-- LibKa0s-ForeverDB-1.0 -- ForeverDBCreatures.lua: what ForeverDB knows about a creature, and the
-- quest, vendor and trainer facts a creature view reads.
--
-- -- WHY IT IS A FILE OF ITS OWN AND NOT MORE OF ForeverDB.lua -------------------------------------
--
-- NPC Search (ItemSearch#10, Ka0sAddonsCommonTasks docs/2026-12-18-NPC_SEARCH/) asks the database
-- the item lookups' questions the other way round: not "who drops this item" but "what does this
-- creature drop", what quests it gives, ends or is killed for, what it sells, trains and skins into,
-- what a kill is worth. ForeverDB.lua's band disposition (docs/automated-tests/RESULTS.md) re-checks
-- that file at the next minor that adds a public member, so the members live here, a secondary file
-- on the same major paired on the shell's minor the way CalloutRoute.lua is on Callout's: a lookup
-- from one vendored copy never pairs with a shell from another without saying so.
--
-- WHAT CROSSES THE CUT. ForeverDB.lua (minor 7 or later) publishes `lib.__fdbKit`, its private
-- readers: the guarded table and row reads, the Full-first row read, the flat pair reader, the
-- chance order, the search matcher and the `qx` positions by name. This file reads ForeverDB only
-- through them, so the shell's six rules hold here unchanged (the first lookup loads through
-- Available(), Forever only, bare call-time globals, no pcall, fresh tables, plain-number ids) and
-- the positions of the tables the shell reads stay named in one place. The tables only this file
-- reads (`nsvc`, `gold`, `iprice`, `rarenpc`, `trainer`, `recipe`, `spell`, `qflag`, `qgone`, `qrw`,
-- `vlim`) are named here. It sets `lib.__resetCreatures`, which the shell's `__reset` calls.
--
-- -- THE REVERSE INDEXES ------------------------------------------------------------------------
--
-- ForeverDB keys its source tables by item (`drop[item] = { npc, chance, ... }`), so "what does this
-- creature drop" is a scan of the whole table. Each such question has an index, built ONCE, on the
-- first call that needs it, and kept with the identity of every table it was built from: a database
-- the client swapped in, or ForeverDB_Full loaded (whose rows the source indexes prefer, as the
-- shell's lookups do from its minor 5), builds it afresh at the next call. A build is NEVER made in
-- a combat lockdown: a call that would build one in combat answers as if ForeverDB were unavailable
-- (an empty list, its origin nil) and builds nothing, so the next call out of combat builds it. An
-- index already built answers in combat. PrepareIndexes() builds every one at a moment the host
-- chooses (never inside a tooltip's post call), and IndexStatus() answers what each build cost.
--
-- Depends on the ForeverDB shell (ForeverDB.lua minor 7's `lib.__fdbKit`) and on nothing else; a
-- payload without this file has the shell's members and none of these. `debugprofilestop` is read
-- bare at call time, only to measure a build.

local lib = LibStub and LibStub("LibKa0s-ForeverDB-1.0", true)
if not lib or type(lib.__fdbKit) ~= "table" then return end

local CREATURES_MINOR = 1
-- Minor 1: DropsOf, QuestsOf, SearchNPCs, SearchQuests, VendorItems, Services, Rare, Money,
-- ItemPrice, Trains, SkinsInto, QuestInfo, PrepareIndexes and IndexStatus (NS-LK-01, ItemSearch#10).
-- Paired on the SHELL's minor as well as this file's own, as CalloutRoute.lua is.
if lib.__creaturesMinor and lib.__creaturesMinor >= CREATURES_MINOR
  and lib.__creaturesShellMinor == lib.MINOR then return end
lib.__creaturesMinor      = CREATURES_MINOR
lib.__creaturesShellMinor = lib.MINOR

lib.MODULES = lib.MODULES or {}
lib.MODULES.ForeverDBCreatures = CREATURES_MINOR

local kit = lib.__fdbKit
local num, str, id, copper, mask = kit.num, kit.str, kit.id, kit.copper, kit.mask
local tbl, row, fullTbl, fullLoaded = kit.tbl, kit.row, kit.fullTbl, kit.fullLoaded
local sourceRow, vendorEntry, eachPair, byChance = kit.sourceRow, kit.vendorEntry, kit.eachPair, kit.byChance
local QX = kit.QX

-- -- plain reads --------------------------------------------------------------------------------

--- `fn` over each id a list holds, in order, once each; a value that is not an id is skipped.
local function eachId(list, fn)
  if type(list) ~= "table" then return end
  local seen = {}
  for _, v in ipairs(list) do
    v = id(v)
    if v and not seen[v] then seen[v] = true; fn(v) end
  end
end

--- A string value of table `name` at `key`: ForeverDB_Full's when `full` and it has a string there,
--- else the base's; nil when neither is a non-empty string.
local function letters(name, key, full)
  local F = full and fullTbl(name)
  local v = F and F[key]
  if str(v) then return v end
  local t = tbl(name)
  v = t and t[key]
  return str(v)
end

--- An item's `{ name, quality }` off the base `item` table, each nil when unknown.
local function itemFacts(itemID)
  local r = row("item", itemID)
  return r and str(r[1]) or nil, r and num(r[2]) or nil
end

local function npcName(npcID)
  local r = row("npc", npcID)
  return r and str(r[1]) or nil
end

local function objectName(objectID)
  local r = row("obj", objectID)
  return r and str(r[1]) or nil
end

-- -- the reverse indexes -------------------------------------------------------------------------

local built = {}   -- [index name] = { keys = { table identities }, data = the index }
local costs = {}   -- [index name] = { ms, kb, rows, origin } of the build that made it

function lib.__resetCreatures()
  built, costs = {}, {}
end

--- Whether two key lists name the same tables (false stands for an absent one).
local function sameKeys(a, b)
  if #a ~= #b then return false end
  for i = 1, #a do
    if a[i] ~= b[i] then return false end
  end
  return true
end

--- The tables a source index reads: the base table `name` and, while Full is loaded, Full's.
local function sourceKeys(name)
  local full = fullLoaded() and fullTbl(name) or false
  return { tbl(name) or false, full }
end

--- `{ npc = { item, chance, fromFull, item, chance, fromFull, ... } }` from a flat pair table
--- (`drop`, `skin`), Full's row for an item where Full has one, else the base's: the shell's
--- ItemSources rule, the other way round. Flat triples, not a table per entry, because `drop` holds
--- some 185,000 pairs (an unknown chance is stored as false); `eachEntry` reads them back.
local function reversePairs(keys)
  local base, full = keys[1], keys[2]
  local by, rows = {}, 0
  local function add(itemID, list, fromFull)
    eachPair(list, function(npcID, chance)
      local flat = by[npcID] or {}
      by[npcID] = flat
      local n = #flat
      flat[n + 1], flat[n + 2], flat[n + 3] = itemID, chance or false, fromFull
      rows = rows + 1
    end)
  end
  for itemID, list in pairs(full or {}) do
    if id(itemID) and type(list) == "table" then add(itemID, list, true) end
  end
  for itemID, list in pairs(base or {}) do
    if id(itemID) and type(list) == "table" and not (full and type(full[itemID]) == "table") then
      add(itemID, list, false)
    end
  end
  return by, rows
end

--- `{ npc = { [item] = fromFull } }` from `vend[item] = { npc, ... }`, Full's row first.
local function reverseVend(keys)
  local base, full = keys[1], keys[2]
  local by, rows = {}, 0
  local function add(itemID, list, fromFull)
    eachId(list, function(npcID)
      local items = by[npcID] or {}
      by[npcID] = items
      if items[itemID] == nil then rows = rows + 1 end
      items[itemID] = fromFull
    end)
  end
  for itemID, list in pairs(full or {}) do
    if id(itemID) and type(list) == "table" then add(itemID, list, true) end
  end
  for itemID, list in pairs(base or {}) do
    if id(itemID) and type(list) == "table" and not (full and type(full[itemID]) == "table") then
      add(itemID, list, false)
    end
  end
  return by, rows
end

--- `{ gives, ends, kill }`, each `{ [npc] = { questID, ... } }` ascending: `qg` and `qe` read through
--- the shell's actor reader, `qx` position 8 the creature objectives.
local function reverseQuests(keys)
  local out, rows = { gives = {}, ends = {}, kill = {} }, 0
  local function add(rel, npcID, questID)
    local list = out[rel][npcID] or {}
    out[rel][npcID] = list
    if list[#list] ~= questID then list[#list + 1] = questID; rows = rows + 1 end
  end
  for at, rel in ipairs({ "gives", "ends" }) do
    local name = at == 1 and "qg" or "qe"
    for questID in pairs(keys[at] or {}) do
      if id(questID) then
        for _, a in ipairs(kit.actors(name, questID)) do
          if a.kind == "npc" then add(rel, a.id, questID) end
        end
      end
    end
  end
  for questID, r in pairs(keys[3] or {}) do
    if id(questID) and type(r) == "table" then
      eachId(r[QX.CREATURES], function(npcID) add("kill", npcID, questID) end)
    end
  end
  for _, byNpc in pairs(out) do
    for _, list in pairs(byNpc) do table.sort(list) end
  end
  return out, rows
end

--- A name index in the shell's search shape: ids in id order, lower-cased names, name lengths.
local function nameIndex(t)
  local order = {}
  for k, r in pairs(t or {}) do
    if id(k) and type(r) == "table" and str(r[1]) then order[#order + 1] = k end
  end
  table.sort(order)
  local names, lens = {}, {}
  for i, k in ipairs(order) do
    local name = t[k][1]
    names[i], lens[i] = name:lower(), #name
  end
  return { ids = order, names = names, lens = lens }, #order
end

--- `fn(item, chance, fromFull)` over one creature's flat triples (reversePairs), `chance` nil for unknown.
local function eachEntry(flat, fn)
  for i = 1, #flat - 2, 3 do fn(flat[i], flat[i + 1] or nil, flat[i + 2]) end
end

local INDEXES = {
  drops = { keys = function() return sourceKeys("drop") end, build = reversePairs },
  skins = { keys = function() return sourceKeys("skin") end, build = reversePairs },
  vendors = { keys = function() return sourceKeys("vend") end, build = reverseVend },
  quests = { keys = function() return { tbl("qg") or false, tbl("qe") or false, tbl("qx") or false } end,
    build = reverseQuests },
  npcNames = { keys = function() return { tbl("npc") or false } end,
    build = function(keys) return nameIndex(keys[1]) end },
  questTitles = { keys = function() return { tbl("quest") or false } end,
    build = function(keys) return nameIndex(keys[1]) end },
}
local INDEX_ORDER = { "drops", "skins", "vendors", "quests", "npcNames", "questTitles" }

--- Whether any of an index's tables is there.
local function anyTable(keys)
  for i = 1, #keys do
    if keys[i] ~= false then return true end
  end
  return false
end

--- Build index `name` from `keys` now, measured, and keep it with them.
local function build(name, keys)
  local clock = debugprofilestop
  local kb0, t0 = collectgarbage("count"), type(clock) == "function" and clock() or nil
  local data, rows = INDEXES[name].build(keys)
  built[name] = { keys = keys, data = data }
  local source = name == "drops" or name == "skins" or name == "vendors"
  costs[name] = {
    ms = t0 and clock() - t0 or nil, kb = math.max(0, collectgarbage("count") - kb0), rows = rows,
    origin = (source and keys[2]) and "full" or "base",
  }
  return data
end

--- Index `name`, built now when it is not built for the tables it reads, or nil: ForeverDB is
--- unavailable, none of its tables is there, or a build would run in a combat lockdown.
local function indexFor(name)
  if not lib.Available() then return nil end
  local keys = INDEXES[name].keys()
  if not anyTable(keys) then return nil end
  local have = built[name]
  if have and sameKeys(have.keys, keys) then return have.data end
  if kit.inCombat() then return nil end
  return build(name, keys)
end

--- Build every index now, outside combat: `ok, reason` (exactly two values).
---
--- `false, <Available()'s reason>` when ForeverDB cannot be read (this call may load it, as any lookup
--- does); `false, "combat"` while InCombatLockdown() answers true (nothing is built or kept, so a
--- later call tries again); else `true, nil` once each index is built (one with none of its tables
--- there is left unbuilt) and the shell's item -> quests index with them. A host calls it where the
--- player asked for the feature or the frame after ForeverDB loaded, so no hover pays for a build.
---
--- @return boolean ok, string|nil reason
function lib.PrepareIndexes()
  local ok, reason = lib.Available()
  if not ok then return false, reason end
  if kit.inCombat() then return false, "combat" end
  for _, name in ipairs(INDEX_ORDER) do indexFor(name) end
  kit.questIndexFor()
  return true, nil
end

--- What each index build cost: a new `{ [name] = { built, ms, kb, rows, origin } }` with one entry
--- per index (`drops`, `skins`, `vendors`, `quests`, `npcNames`, `questTitles`), for a host's
--- diagnostics. `built` is whether it is built now; `ms` (when the client has debugprofilestop),
--- `kb` (the Lua heap it added) and `rows` are its last build's, nil before one; `origin` is
--- `"full"` when that build read ForeverDB_Full's table, else `"base"`. Never loads or builds.
---
--- @return table
function lib.IndexStatus()
  local out = {}
  for _, name in ipairs(INDEX_ORDER) do
    local c = costs[name]
    out[name] = {
      built = built[name] ~= nil, ms = c and c.ms, kb = c and c.kb, rows = c and c.rows,
      origin = c and c.origin,
    }
  end
  return out
end

-- -- drops, skins and stock ------------------------------------------------------------------------

--- `rows, origin` from a reversed pair index for one creature.
local function reversedRows(name, npcID)
  npcID = id(npcID)
  if not npcID then return {}, nil end
  local index = indexFor(name)
  if not index then return {}, nil end
  local out, fromFull = {}, false
  eachEntry(index[npcID] or {}, function(itemID, chance, f)
    local itemName, quality = itemFacts(itemID)
    out[#out + 1] = { id = itemID, chance = chance, name = itemName, quality = quality }
    fromFull = fromFull or f
  end)
  table.sort(out, byChance)
  return out, fromFull and "full" or "base"
end

--- What a creature drops: a new array of new `{ id, chance, name, quality }`, most likely first (an
--- unknown rate last, then item id), and `origin` (`"full"` when any row came from ForeverDB_Full's
--- `drop`, else `"base"`). `{}, nil` when ForeverDB is unavailable, the id is bad, or the index
--- would be built in combat; `{}, "base"` when the creature drops nothing.
---
--- From the reversed `drop[item] = { npcId, chancePer10000, ... }`: `chance` on 0..1 (nil where the
--- database says 0), `name` and `quality` the item's. Full's row for an item replaces the base's.
---
--- @param npcID number
--- @return table rows, string|nil origin
function lib.DropsOf(npcID)
  return reversedRows("drops", npcID)
end

--- What a creature is skinned into: as DropsOf, from the reversed `skin` table. `{ id, chance, name,
--- quality }` rows and `origin`.
---
--- @param npcID number
--- @return table rows, string|nil origin
function lib.SkinsInto(npcID)
  return reversedRows("skins", npcID)
end

--- A stock row's price and the table it came from: VendorPriceAt's (`vendx`, then `vp`), else
--- `iprice`'s buy price.
local function stockPrice(x, npcID, itemID, full)
  local price, origin = kit.priceFrom(x, npcID, itemID, full)
  if price then return price, origin end
  local ip = sourceRow("iprice", itemID, full)
  price = ip and copper(ip[1])
  if price then return price, "iprice" end
  return nil, nil
end

--- One stock row: the item's facts, its price and its limit.
local function stockRow(npcID, itemID, full)
  local name, quality = itemFacts(itemID)
  local x = vendorEntry("vendx", npcID, itemID, full)
  local price, origin = stockPrice(x, npcID, itemID, full)
  local vp = vendorEntry("vp", npcID, itemID, full)
  local stack = (x and num(x.s)) or (vp and num(vp[2]))
  local lim = vendorEntry("vlim", npcID, itemID, full)
  local count = lim and num(lim[1])
  if not (count and count >= 1) then count = nil end
  return {
    id = itemID, name = name, quality = quality, price = price, priceOrigin = origin,
    stack = (stack and stack >= 1) and stack or nil, limited = count ~= nil, stock = count,
    restock = count and num(lim[2]) or nil,
  }
end

--- What a vendor sells: a new array of new `{ id, name, quality, price, priceOrigin, stack, limited,
--- stock, restock }` by item id, and `origin` (`"full"` when any `vend` row came from ForeverDB_Full,
--- else `"base"`). `{}, nil` as DropsOf.
---
--- The items are the reversed `vend` table's, with every item the vendor's own `vp`, `vendx` and
--- `vlim` rows name. `price` is VendorPriceAt's (`vendx`, then `vp`; `priceOrigin` names the table),
--- else `iprice`'s buy price (`"iprice"`), else nil. `stack` is `vendx`'s `s`, else `vp`'s second
--- field, when 1 or more. `stock` is `vlim[npc][item]`'s count when 1 or more, `limited` whether there
--- is one, and `restock` its seconds.
---
--- @param npcID number
--- @return table rows, string|nil origin
function lib.VendorItems(npcID)
  npcID = id(npcID)
  if not npcID then return {}, nil end
  local index = indexFor("vendors")
  if not index then return {}, nil end
  local full = fullLoaded()
  local items, fromFull = {}, false
  for itemID, f in pairs(index[npcID] or {}) do
    items[itemID] = true
    fromFull = fromFull or f
  end
  for _, name in ipairs({ "vp", "vendx", "vlim" }) do
    local r = sourceRow(name, npcID, full)
    for itemID in pairs(r or {}) do
      if id(itemID) then items[itemID] = true end
    end
  end
  local order = {}
  for itemID in pairs(items) do order[#order + 1] = itemID end
  table.sort(order)
  local out = {}
  for i, itemID in ipairs(order) do out[i] = stockRow(npcID, itemID, full) end
  return out, fromFull and "full" or "base"
end

-- -- one creature's own rows -----------------------------------------------------------------------

local SERVICE = {
  v = "vendor", r = "repair", i = "innkeeper", t = "trainer", b = "banker", a = "auctioneer",
  s = "stable", f = "flight", q = "questgiver",
}

--- What a creature offers: a new `{ letters, vendor, repair, innkeeper, trainer, banker, auctioneer,
--- stable, flight, questgiver }` (each a boolean), or nil when `nsvc` names nothing for it.
---
--- From `nsvc[npc]`, a string of letters: v vendor, r repairs, i innkeeper, t trainer, b banker,
--- a auctioneer, s stable master, f flight master, q quest giver; a letter not in that list is kept in
--- `letters` and otherwise skipped. ForeverDB_Full's row while it is loaded and has one.
---
--- @param npcID number
--- @return table|nil
function lib.Services(npcID)
  npcID = id(npcID)
  if not npcID then return nil end
  local s = letters("nsvc", npcID, fullLoaded())
  if not s then return nil end
  local out = { letters = s }
  for _, key in pairs(SERVICE) do out[key] = false end
  for c in s:gmatch(".") do
    if SERVICE[c] then out[SERVICE[c]] = true end
  end
  return out
end

--- A rare creature's row: a new `{ rank, minLevel, maxLevel, zones, spawns, sightings, gap, items }`,
--- or nil when `rarenpc` has none.
---
--- From `rarenpc[npc] = { r, lv = { min, max }, z = { [uiMap] = spawns }, n, gap, i = { item, ... } }`:
--- `rank` is `r` (2 rare elite, 4 rare), `zones` a new `{ [uiMapID] = spawns }`, `spawns` their sum,
--- `sightings` is `n`, `gap` the seconds between sightings, `items` a new array of item ids.
--- ForeverDB_Full's row while it is loaded and has one.
---
--- @param npcID number
--- @return table|nil
function lib.Rare(npcID)
  npcID = id(npcID)
  if not npcID then return nil end
  local r = sourceRow("rarenpc", npcID, fullLoaded())
  if not r then return nil end
  local lv = type(r.lv) == "table" and r.lv or {}
  local zones, spawns = {}, 0
  for mapID, n in pairs(type(r.z) == "table" and r.z or {}) do
    n = num(n)
    if id(mapID) and n and n >= 0 then zones[mapID], spawns = n, spawns + n end
  end
  local items = {}
  eachId(r.i, function(itemID) items[#items + 1] = itemID end)
  return {
    rank = num(r.r), minLevel = num(lv[1]), maxLevel = num(lv[2]), zones = zones, spawns = spawns,
    sightings = num(r.n), gap = num(r.gap), items = items,
  }
end

--- What a kill is worth in money: a new `{ average, smallest, largest, kills }` (copper, and the
--- kills seen), or nil when `gold` has no row or none of its four fields reads.
---
--- From `gold[npc] = { average, smallest, largest, kills }`. A field that is not a number, or a copper
--- figure below 0, reads nil. ForeverDB_Full's row while it is loaded and has one.
---
--- @param npcID number
--- @return table|nil
function lib.Money(npcID)
  npcID = id(npcID)
  if not npcID then return nil end
  local r = sourceRow("gold", npcID, fullLoaded())
  if not r then return nil end
  local out = { average = copper(r[1]), smallest = copper(r[2]), largest = copper(r[3]), kills = copper(r[4]) }
  if not (out.average or out.smallest or out.largest or out.kills) then return nil end
  return out
end

--- What an item costs from a vendor and sells for: a new `{ buy, sell }` (copper), or nil when
--- `iprice` has no row or neither reads.
---
--- From `iprice[item] = { buy, sell }`. A figure that is not a number, or is below 0, reads nil.
--- ForeverDB_Full's row while it is loaded and has one (the base carries a slice).
---
--- @param itemID number
--- @return table|nil
function lib.ItemPrice(itemID)
  itemID = id(itemID)
  if not itemID then return nil end
  local r = sourceRow("iprice", itemID, fullLoaded())
  if not r then return nil end
  local buy, sell = copper(r[1]), copper(r[2])
  if not (buy or sell) then return nil end
  return { buy = buy, sell = sell }
end

-- -- what a trainer teaches ----------------------------------------------------------------------

local TRAINER_KIND = { [0] = "class", [1] = "mounts", [2] = "professions", [3] = "pets" }

local function spellOrder(a, b)
  if (a.level or 0) ~= (b.level or 0) then return (a.level or 0) < (b.level or 0) end
  if (a.skill or 0) ~= (b.skill or 0) then return (a.skill or 0) < (b.skill or 0) end
  if a.id and b.id then return a.id < b.id end
  return (a.name or "") < (b.name or "")
end

--- A skill line or value, nil for 0 (none) or anything that is not a positive number.
local function positive(v)
  v = num(v)
  if v and v > 0 then return v end
  return nil
end

--- One `trainer` spell row with its recipe's made item and the spell's name.
local function trainerSpell(spellID, r, full)
  local recipe = row("recipe", spellID)
  local makes = recipe and id(recipe.m) or nil
  local spell = sourceRow("spell", spellID, full)
  local name = spell and str(spell.n) or nil
  if not name and makes then name = (itemFacts(makes)) end
  return {
    id = spellID, cost = copper(r[1]), skillLine = positive(r[2]), skill = positive(r[3]),
    level = num(r[4]), makes = makes, name = name,
  }
end

--- The `trn` fallback: TrainerSpells' answer as rows.
local function trnRows(npcID)
  local spells = lib.TrainerSpells(npcID)
  if not spells then return nil end
  local out = {}
  for name, s in pairs(spells) do out[#out + 1] = { name = name, cost = s.cost, level = s.level } end
  table.sort(out, spellOrder)
  return { origin = "trn", spells = out }
end

--- What a trainer teaches: a new `{ kind, class, need, origin, spells }`, or nil when ForeverDB
--- names nothing for that creature.
---
--- From `trainer[npc] = { t, cl, need, s = { [spellId] = { cost, skillLine, skillValue, level } } }`
--- (`origin` `"trainer"`): `kind` is `"class"` (t 0), `"mounts"` (1), `"professions"` (2) or
--- `"pets"` (3), `class` the class id, `need` the spell the player must know first; `spells` a new
--- array of new `{ id, cost, skillLine, skill, level, makes, name }` by level, then skill, then id.
--- `skillLine` and `skill` are nil where the row says 0. `makes` is `recipe[spell].m`, the item the
--- recipe makes; `name` is ForeverDB_Full's `spell[id].n` while Full is loaded, else the made
--- item's name, else nil. When `trainer` has no row, `trn`'s (TrainerSpells) answers with `origin`
--- `"trn"` and spells `{ name, cost, level }` (no id), by level then name.
---
--- @param npcID number
--- @return table|nil
function lib.Trains(npcID)
  npcID = id(npcID)
  if not npcID then return nil end
  local full = fullLoaded()
  local r = sourceRow("trainer", npcID, full)
  if not r then return trnRows(npcID) end
  local spells = {}
  for spellID, s in pairs(type(r.s) == "table" and r.s or {}) do
    if id(spellID) and type(s) == "table" then spells[#spells + 1] = trainerSpell(spellID, s, full) end
  end
  table.sort(spells, spellOrder)
  local t = num(r.t)
  return {
    kind = t and TRAINER_KIND[t] or nil, class = id(r.cl), need = id(r.need), origin = "trainer",
    spells = spells,
  }
end

-- -- quests --------------------------------------------------------------------------------------

local FLAG = {
  b = "breadcrumb", x = "exclusive", u = "unobtainable", n = "noKnownStart", e = "eventOnly",
  c = "classOnly", A = "allianceOnly", H = "hordeOnly", p = "repeatable",
}

--- A quest's flags: a new `{ letters, gone, <one boolean per known letter> }`.
local function flagsOf(questID, full)
  local s = letters("qflag", questID, full) or ""
  local out = { letters = s }
  for _, key in pairs(FLAG) do out[key] = false end
  for c in s:gmatch(".") do
    if FLAG[c] then out[FLAG[c]] = true end
  end
  local gone = tbl("qgone")
  out.gone = gone ~= nil and gone[questID] ~= nil and gone[questID] ~= false
  return out
end

local RELATION = { gives = 1, ends = 2, kill = 3, drop = 4 }

--- One QuestsOf row.
local function questRow(questID, relation, items, full)
  local q, x = row("quest", questID), row("qx", questID)
  return {
    id = questID, title = q and str(q[1]) or nil, level = q and num(q[2]) or nil,
    minLevel = q and num(q[3]) or nil, races = x and mask(x[QX.RACES]) or nil,
    classes = x and mask(x[QX.CLASSES]) or nil, preQuests = x and kit.preQuests(x) or {},
    flags = flagsOf(questID, full), relation = relation, items = items or {},
  }
end

local function byQuestThenRelation(a, b)
  if a.id ~= b.id then return a.id < b.id end
  return RELATION[a.relation] < RELATION[b.relation]
end

--- The `drop` relation's quests for a creature: `{ [quest] = { { id, chance }, ... } }` and their order.
local function dropQuests(drops, items)
  local byQuest, order = {}, {}
  eachEntry(drops, function(itemID, chance)
    for _, questID in ipairs(items.byItem[itemID] or {}) do
      if not byQuest[questID] then byQuest[questID], order[#order + 1] = {}, questID end
      local list = byQuest[questID]
      list[#list + 1] = { id = itemID, chance = chance }
    end
  end)
  return byQuest, order
end

--- The quests a creature belongs to: a new array of new rows `{ id, title, level, minLevel, races,
--- classes, preQuests, flags, relation, items }`, one per quest and relation, by quest id and then
--- relation (`gives`, `ends`, `kill`, `drop`); `{}` when there are none, ForeverDB is unavailable,
--- the id is bad, or an index it reads would be built in combat.
---
--- `relation` is `"gives"` (`qg` names the creature), `"ends"` (`qe`), `"kill"` (the creature is one
--- of the quest's creature objectives, `qx` position 8) or `"drop"` (the creature drops an item that
--- is one of the quest's item objectives, `qx` position 10). `items` is, for `"drop"`, a new array of
--- `{ id, chance }` for those items, most likely first; `{}` otherwise. `title`, `level`, `minLevel`
--- are `quest`'s; `races`, `classes` (nil = any) and `preQuests` are `qx`'s as QuestsForItem reads
--- them; `flags` is `{ letters, gone, breadcrumb, exclusive, unobtainable, noKnownStart, eventOnly,
--- classOnly, allianceOnly, hordeOnly, repeatable }` from `qflag` (letters) and `qgone`. The library
--- answers the facts; whether the player can take the quest is the host's call.
---
--- @param npcID number
--- @return table
function lib.QuestsOf(npcID)
  npcID = id(npcID)
  if not npcID then return {} end
  local quests, drops = indexFor("quests"), indexFor("drops")
  if not (quests and drops) then return {} end
  local items = kit.questIndexFor(kit.inCombat())
  if not items then return {} end
  local full, out = fullLoaded(), {}
  for _, rel in ipairs({ "gives", "ends", "kill" }) do
    for _, questID in ipairs(quests[rel][npcID] or {}) do out[#out + 1] = questRow(questID, rel, nil, full) end
  end
  local byQuest, order = dropQuests(drops[npcID] or {}, items)
  for _, questID in ipairs(order) do
    table.sort(byQuest[questID], byChance)
    out[#out + 1] = questRow(questID, "drop", byQuest[questID], full)
  end
  table.sort(out, byQuestThenRelation)
  return out
end

--- `{ id, name }` rows for a list of ids, named by `nameOf`; ids in order, once each.
local function named(list, nameOf)
  local out = {}
  eachId(list, function(n) out[#out + 1] = { id = n, name = nameOf(n) } end)
  return out
end

local function itemName(itemID) return (itemFacts(itemID)) end

--- `qrw`'s row as a new `{ money, xp, choice, fixed }`, or nil.
local function rewardsOf(questID, full)
  local r = sourceRow("qrw", questID, full)
  if not r then return nil end
  return {
    money = copper(r[1]), xp = copper(r[2]), choice = named(r[3], itemName), fixed = named(r[4], itemName),
  }
end

--- One quest in full: Quest()'s new `{ id, title, level, minLevel, givers, enders }` with `races`,
--- `classes`, `preQuests`, `flags`, `objectives` and `rewards`; nil when Quest() answers nil.
---
--- `races`, `classes` and `preQuests` are `qx`'s, read as QuestsForItem reads them, and `flags` as
--- QuestsOf's. `objectives` is a new `{ creatures, objects, items }`, each an array of new `{ id,
--- name }` from `qx` positions 8, 9 and 10 in order (a repeat or a bad id skipped; `name` the
--- creature's, object's or item's, nil when unknown). `rewards` is a new `{ money, xp, choice, fixed
--- }` from `qrw[quest] = { money, xp, { choice item, ... }, { fixed item, ... } }`, `choice` and
--- `fixed` arrays of new `{ id, name }`, or nil when `qrw` has no row; ForeverDB_Full's row while it
--- is loaded and has one.
---
--- @param questID number
--- @return table|nil
function lib.QuestInfo(questID)
  local q = lib.Quest(questID)
  if not q then return nil end
  local full, x = fullLoaded(), row("qx", q.id) or {}
  q.races, q.classes, q.preQuests = mask(x[QX.RACES]), mask(x[QX.CLASSES]), kit.preQuests(x)
  q.flags = flagsOf(q.id, full)
  q.objectives = {
    creatures = named(x[QX.CREATURES], npcName), objects = named(x[QX.OBJECTS], objectName),
    items = named(x[QX.ITEMS], itemName),
  }
  q.rewards = rewardsOf(q.id, full)
  return q
end

-- -- search --------------------------------------------------------------------------------------

--- The shell's SearchItems over another name index: a digits-only query's id row first (answered
--- even when the index is not built), then the index's matches up to `limit`.
local function search(query, limit, indexName, rowOf)
  local out = {}
  if type(query) ~= "string" then return out end
  query = query:match("^%s*(.-)%s*$")
  if #query < kit.SEARCH_MIN or not lib.Available() then return out end
  limit = kit.searchLimit(limit)
  local exact = query:find("^%d+$") and id(tonumber(query)) or nil
  local first = exact and rowOf(exact)
  if first then out[1] = first end
  local index = indexFor(indexName)
  if not index then return out end
  for _, i in ipairs(kit.matches(index, query:lower())) do
    if #out >= limit then break end
    local k = index.ids[i]
    if k ~= exact then out[#out + 1] = rowOf(k) end
  end
  return out
end

local function npcSearchRow(npcID)
  local r = row("npc", npcID)
  if not (r and str(r[1])) then return nil end
  return {
    id = npcID, name = r[1], subname = str(r[2]), minLevel = num(r[3]), maxLevel = num(r[4]),
    rank = num(r[5]),
  }
end

local function questSearchRow(questID)
  local r = row("quest", questID)
  if not (r and str(r[1])) then return nil end
  return { id = questID, title = r[1], level = num(r[2]), minLevel = num(r[3]) }
end

--- Creatures whose name contains `query`: a new array of at most `limit` (default 50) new rows
--- `{ id, name, subname, minLevel, maxLevel, rank }`; `{}` when nothing matches, ForeverDB is
--- unavailable, or the name index would be built in combat.
---
--- SearchItems' rules over `npc` names: plain, case-insensitive, trimmed, two characters or more;
--- prefix matches first, then shorter names, then id; a query of digits alone also matches the
--- creature with that id, first, and that row is answered even before the index is built.
---
--- @param query string
--- @param limit number|nil
--- @return table
function lib.SearchNPCs(query, limit)
  return search(query, limit, "npcNames", npcSearchRow)
end

--- Quests whose title contains `query`: a new array of at most `limit` (default 50) new rows
--- `{ id, title, level, minLevel }`, by SearchNPCs' rules over `quest` titles.
---
--- @param query string
--- @param limit number|nil
--- @return table
function lib.SearchQuests(query, limit)
  return search(query, limit, "questTitles", questSearchRow)
end
