# Seed validation — Ka0s Item Search

The seed-validation contract `/dev-copilot:validate-seeds ItemSearch forever` runs. The command
supplies the loop (clean tree, one date, status, derive, apply, gate, hand-back) and its standing
rules; this file supplies Item Search's procedure. The headings below are the interface the command
reads, so keep their names.

Item Search has one generated seed and one hand-curated list, both moved from Ka0s Drop Watcher with
Item Search (DropWatcher#19):

- **Recipe reagents**, `core/RecipeReagentsForever.lua`: generated whole by `tools/seeds/recipes.py`
  (driven by `tools/seeds/seeds.py recipes`) from the WoW Forever client's own DB2 on wago.tools,
  with no candidates and no rulings. Its section, `## Recipe reagents`, holds its facts.
- **Gathering nodes**, `core/GatherNodes.lua`: hand-curated, with no tool. `## Gathering nodes` says
  how it is kept.

Nothing else in `core/` or `modules/` is a seed: the class lists, slots and item enums the verdict
reads are LibKa0s-Verdict-1.0's (validated in LibKa0s), and `modules/TestMode.lua`'s canned set is
invented test data, not game ids beyond four real item ids it names for their icons.

## Flavors

| Flavor | Source | Seed files | Tools |
| --- | --- | --- | --- |
| `forever` | wago.tools product `wowf` (WoW Forever), always with `?build=` (clients-§10) | `core/RecipeReagentsForever.lua` (generated whole) | `tools/seeds/seeds.py recipes` (`tools/seeds/recipes.py`) |

There is no `retail` flavor: the addon is Forever-only (clients-§9).

## Flavor: forever

### Status

```sh
python3 tools/seeds/seeds.py recipes status
```

Compares the live `wowf` build with the newest `docs/seed-research/<date>-forever-recipes*` bundle.

### Freeze and derive

```sh
python3 tools/seeds/seeds.py recipes derive --bundle docs/seed-research/<date>-forever-recipes --date <date> --build <build>
```

Downloads the seven tables whole into `tools/seeds/.cache/` (git-ignored), runs the coverage gate and
freezes the extract into the bundle's `raw/` with `MANIFEST.json` and `SOURCES.md`. `--replay`
re-derives from `raw/` with no network.

### Apply

```sh
python3 tools/seeds/seeds.py recipes apply --bundle docs/seed-research/<date>-forever-recipes
```

Regenerates `core/RecipeReagentsForever.lua` whole (CRLF), its header naming the bundle, the build,
the date and the extract's digest. Nothing is ruled: the file is the build's.

### After

Run the gate below, then the gathering nodes' build check when the ForeverDB build moved.

## Recipe reagents

WoW Forever's recipe-reagent table, the lookup Item Search makes from a reagent to the recipes that
use it (the 2026-11-25 Item Search spec §4.2). ForeverDB has no reagent lists, so the table is the
client's own DB2. It is generated, so the precedent rules above have nothing to rule here.

- **The join.** `SkillLineAbility` (`Spell`, `SkillLine`, `MinSkillLineRank`,
  `TrivialSkillLineRankLow` as yellow, `TrivialSkillLineRankHigh` as gray), `SpellReagents` (up to
  eight reagents and counts), `SpellEffect` effect 24 `CREATE_ITEM` (`EffectItemType`, the item
  made, when there is one) and `SpellName` (the recipe's name). `SkillLine` names the professions for
  the coverage gate.
- **The teaching item** (ISR3-DW-08: the window's Crafting tab says where a recipe you don't know is
  learned). The build has no `ItemEffect.ParentItemID`: `ItemXItemEffect` maps an `ItemEffectID` to
  its `ItemID`. An item teaches a recipe when one of its `ItemEffect` rows has `TriggerType` 6
  (`LEARN_SPELL_ID`) and `SpellID` the recipe spell, or (any trigger) a `SpellID` whose `SpellEffect`
  effect 36 `LEARN_SPELL` has `EffectTriggerSpell` the recipe spell: an item that teaches several
  recipes at once. A `TriggerType` 0 row whose `SpellID` is the recipe itself (an item that casts it on
  use, 180 on 1.60.1.70938) teaches nothing. On 1.60.1.70938, 1,975 of the 2,493 recipes (79.2%) have a
  teaching item, 43 of them more than one; the 3 items that teach several recipes at once (effect 36)
  add 2 recipes the direct rule misses. The other 518 are a trainer's. Every
  `ItemEffect` row with a teaching `SpellID` has an `ItemXItemEffect` row.
- **Coverage by profession** (teaching item / recipes, 1.60.1.70938): Alchemy 150/196,
  Blacksmithing 416/506, Enchanting 195/262, Engineering 202/275, Leatherworking 498/592, Tailoring
  369/470, Cooking 119/133, First Aid 17/32; the gathering lines (round 4) Herbalism 2/3, Mining 3/18,
  Fishing 2/3, Skinning 2/3.
- **The professions.** Alchemy 171, Blacksmithing 164, Enchanting 333, Engineering 202,
  Leatherworking 165, Tailoring 197, Cooking 185 and First Aid 129, plus Jewelcrafting 755 if the
  build has it, and (round 4, R4-DW-03) the gathering lines Herbalism 182, Mining 186 (its smelting),
  Fishing 356 and Skinning 393 when the build has them: WoW Forever gives each a few craftable recipes
  (Incense Candle is Herbalism's). Their gathering spells have no reagent row, so only the recipes
  arrive. On 1.60.1.70938 all twelve are present and Jewelcrafting is absent.
- **What is left out.** A spell of those lines with no `SpellReagents` row: on 1.60.1.70938, 171 of
  2,664, the profession ranks and specializations among them, and some recipes the client's DB2 does
  not carry (they have no `SpellName` row either). Item Search's profession-window fallback learns
  such a recipe in game (spec §4.2 B); with no skill levels, its Skill cell reads "?" and its row
  tooltip says the levels are unknown (round 4).
- **Shape.** `NS.RecipeReagents.Get()` answers `{ build, recipes, byReagent }`:
  `recipes[spell] = { skillLine, min, yellow, gray, made, name, taught, reagents = { [item] = count } }`
  (`made` and `name` nil when the build has none, `taught` the teaching item of the lowest id, nil for
  a trainer's recipe), plus `skillLines` on the one recipe two professions teach, `taughtBy` (every
  teaching item, ascending) on a recipe more than one item teaches, and
  `byReagent[item] = { spell, ... }`, built from the rows in the file's order. The rows sit in a
  builder run on the first `Get()`, which then lets the builder go. The addon loads on WoW Forever
  alone, so the generated file carries no client gate (Ka0s Drop Watcher's did: it loaded on Retail
  too).
- **The header** records the build, the date, the sha256 of the bundle's frozen extract (`Inputs:`)
  and the bundle. The whole tables' sha256s and row counts as served are in the bundle's
  `SOURCES.md` and `MANIFEST.json`.
- **The bundle** keeps the extract only (about 130 KB gzipped): the seven tables' headers and the
  professions' rows (and the teaching items' `ItemEffect`, `ItemXItemEffect` and effect 36 rows).
  `docs/seed-research/2026-11-26-forever-recipes-gathering/` is the one this repo carries, copied
  frozen from Ka0s Drop Watcher at the move (DropWatcher#19): its `SOURCES.md` and `ANALYSIS.md`
  still say Drop Watcher, as they did when they were written. Drop Watcher's two older bundles no
  longer regenerate the file and stay there. At the move the generator's template lost its client
  gate, so the file was regenerated from this bundle: the same rows, a new header and builder line.
  `recipes derive --replay` re-derives the manifest from it offline.
- **The 1500-line cap binds the file** (layout-§1): it is TOC-loaded, so the generated-data
  carve-out does not exempt it. The generator packs its rows (`recipes.WRAP`) to stay under it.

### The gate test

`tools/seeds/test_recipes.py`'s `TestGate` regenerates the file from the bundle its header names and
requires the shipped bytes to equal the output, and the header's build, date and `Inputs:` digest to
equal the bundle's. A hand edit of the file or of the bundle's `raw/` turns `python3 -m pytest -q
tools/seeds` red (mutation-checked 2026-11-25, in Drop Watcher). The headless suite's
`tests/test_recipe_reagents.lua` pins the load: built once, with every reagent indexed.

### The ForeverDB cross-check

Yellow and gray are expected to match ForeverDB's `sla[spell]` positions 3 and 4 (position 1 the
skill line, 2 the minimum rank). ForeverDB is GPL-3.0 evidence, so the check runs at dev time only
and records counts, never a value (clients-§10):

```sh
python3 tools/seeds/seeds.py recipes crosscheck --bundle docs/seed-research/<date>-forever-recipes --foreverdb <cache>/foreverdb.json
```

`<cache>` is the folder dev-copilot's `scripts/foreverdb.py fetch` prints. A disagreement is
reported by spell id and goes to the owner; the DB2 value ships either way, because DB2 is the
source and ForeverDB the witness.

| Date | Build | ForeverDB | Recipes | In `sla` | Yellow and gray agree | Minimum agrees | Disagree |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 2026-11-25 | 1.60.1.70938 | v2026.11.24.46 (6e0a34b) | 2,466 | 2,466 | 2,466 | 2,466 | 0 |
| 2026-11-26 | 1.60.1.70938 (with the gathering lines) | v2026.11.24.46 | 2,493 | 2,493 | 2,493 | 2,493 | 0 |

The spec (§4.2) asks for a sample; the whole table was checked, since that costs the same.

## Gathering nodes

`core/GatherNodes.lua` (Item Search round 3 spec §4.3, ISR3-DW-03) is `NS.GatherNodes[name] =
{ prof = "herbalism" | "mining", skill = n }`: the herb, vein and deposit nodes the Gathered from tab
and tooltip section name a minimum skill for. It is **hand-curated**, with no tool, no candidates and
no rulings file:

- **Provenance.** Each value is the client's own "Requires Herbalism N" or "Requires Mining N" line on
  the live node's tooltip, typed in from the classic values. It is a game fact, not a ForeverDB row:
  ForeverDB's object rows carry a name and no skill (its `oskill` and `fish` tables are empty), and
  its data is GPL-3.0 evidence that is never copied (clients-§10). **Verify in game**: smoke row
  IS-16 checks the values on WoW Forever.
- **What it holds** (2026-11-26): 28 herbs, 15 veins and deposits, and the 6 "Ooze Covered" variants
  the build has, each at its base vein's value. Fishing has no per-node skill on this client, so no
  fishing node is listed and the Skill cell is a dim dash.
- **The build check.** Every name was checked against the objects ForeverDB v2026.11.25.48 has, by
  counts only, with a scratch script in no repo: every listed name is an object that drops something;
  9 Ooze Covered names the spec listed are no object in the build and were left out; 6 object names
  the classification catches (four Thorium or Iron variants and two herbs this client adds) are not in
  the list and show "?". Repeat the check when a ForeverDB build adds nodes, and add a node only with
  its in-game value.
- **The classification** is not data: `NS.ItemSearch.GatherKind` (`modules/ItemSearchModel.lua`) files
  an object as fishing, mining or herbalism by its name, and only the herbs need this list.

## Gate

```sh
lua tests/run.lua
KA0S_KIT_CLIENT=forever lua tests/run.lua
~/.claude/dev-copilot/bin/ka0s-bounded luacheck .
python3 -m pytest -q tools/seeds
```

luacheck must report 0 warnings and 0 errors, and every suite 0 failed (the first two are the same
run: `tests/client_pin.lua` pins the Forever profile). Without pytest,
`python3 -m unittest discover -s tools/seeds` runs the same cases. The pytest run includes the recipe
reagents' gate test, which needs no network: it reads the bundle's frozen extract.

## Notes

- **Privacy.** No player name, realm or GUID goes into a bundle or a commit.
- **ForeverDB is evidence, never a source.** Its data is GPL-3.0: the cross-check records counts,
  and no ForeverDB row is copied into a seed or a test (the suites' ForeverDB values are the kit
  fake's invented data).
