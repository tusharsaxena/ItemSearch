# Architecture — Ka0s Item Search

The engineer brief and the hub of the doc set (documentation-§3). Topic detail lives in the pages the
Documentation map lists; this file keeps a summary and one link per topic.

## Overview

Ka0s Item Search answers "what is this item and should I keep it?" for any item on WoW Forever: an
item-tooltip block with a Keep / Hold / Auction / Vendor / Toss badge, and the Item Search window
(where the item drops, how it is crafted or gathered, who sells it, recorded vendor and Auctionator
prices, map waypoints, and your upgrade verdict). It began inside Ka0s Drop Watcher (DropWatcher#17)
and was split out as its own addon (DropWatcher#19, design
`DropWatcher/docs/superpowers/specs/2026-11-27-itemsearch-split-design.md`). The "is this an upgrade
for me" engine is `LibKa0s-Verdict-1.0`, shared with Drop Watcher, never copied.

**Clients: WoW Forever only, by owner decision (2026-11-27, clients-§2, clients-§9).** The data
source, the ForeverDB addon, exists only on WoW Forever, so the addon's core has nothing to read on
Retail. The TOC carries `## Interface: 16001` with `## AllowLoadGameType: camelot` and
`## ExcludeLoadGameType: standard`. Retail support is tracked in ItemSearch#1 (transferred from
DropWatcher#18).

v0.1.0's first commits are the born-compliant scaffold: the Ace3 substrate, the LibKa0s setup files
(one descriptor and one degradation stub each), the Item Search window with its test mode, title-bar
marks and key binding, skins, the settings panel, the launcher and the diagnostics dump. The Item
Search feature itself (the tooltip block, the search, the verdict) is ported onto this scaffold next.

No data is migrated from Drop Watcher: `library-stack-§6` forbids reading another addon's
SavedVariables, so players start fresh (design ruling R5).

## Module Map

Every file, its responsibility and why the TOC orders it as it does: [module-map.md](module-map.md).
In short: `core/` holds the identity, the constants, the one setup file per LibKa0s major (Media,
Env, Core, Skin, Bus, Widgets, Lifecycle, Perf, DebugLog, Launcher), the AceAddon entry
(`core/ItemSearch.lua`) and the store (`core/Database.lua`); `defaults/Profile.lua` is the defaults
tree; `modules/` holds the Item Search window and the diagnostics sections; `settings/` holds the
schema, the slash table and the settings pages.

Libraries (`library-stack-§3`, vendored under `libs/`): Ace3 (AceAddon, AceEvent, AceTimer, AceDB,
AceDBOptions, AceConsole, AceGUI, AceConfig), LibStub, CallbackHandler-1.0, LibSharedMedia-3.0,
LibDataBroker-1.1 and LibDBIcon-1.0 (the launcher), and LibKa0s v1.119.0, whole apart from the declared
icon subset. The addon wires Core, Env, Media, Skin, Bus, Schema, Widgets, Lifecycle, Perf, DebugLog,
Slash, Options and Launcher; the other majors (`LibKa0s-Verdict-1.0` and `LibKa0s-ForeverDB-1.0` among
them) are vendored, not yet wired.

### Per-client features

Every feature serves WoW Forever; the addon is Forever-only by owner decision and carries no
`clients` declaration (clients-§4, clients-§9).

## Settings Schema

One schema (`settings/Schema.lua`, on LibKa0s-Schema-1.0) drives the panel, the CLI and resets; the
single write seam is `NS.SetByPath`. Profile rows live under `ItemSearchDB.profiles.<name>`, the
installation's rows under `ItemSearchDB.global`. Every row, default and migration:
[schema.md](schema.md).

Named non-setting state (architecture-§5): `profile.window.point`, the Item Search window's drop
point, is geometry only a drag sets. Its one owner is `modules/Window.lua`; its writers are
`savePoint` (on `OnDragStop`) and `W.ResetPosition` (the Master-controls Reset position button).
LibDBIcon also writes its own `minimapPos` into `global.minimap`, the table the Minimap button row
shares.

No structural registry exists yet.

## Message Bus

One message, declared once in `core/Bus.lua` as `NS.MSG.<KEY>` through LibKa0s-Bus-1.0's strict
catalog, so a misspelled constant raises.

| Constant | Wire name | Sender | Payload | Consumers |
|---|---|---|---|---|
| `TEST_MODE_CHANGED` | `Ka0s_ItemSearch_TestModeChanged` | `core/ItemSearch.lua` (`NS.ToggleTestMode`, `OnEnterCombat`) | on (boolean) | `modules/Window.lua` (re-renders the body and the strip) |

## Slash Commands

`/is` and `/itemsearch`, one LibKa0s-Slash-1.0 dispatcher over `NS.COMMANDS` (`settings/Slash.lua`):
`help`, `config`, `skin`, `show`, `hide`, `toggle`, `lock`, `unlock`, `test`, `enable`, `disable`,
`list`, `get`, `set`, `reset`, `resetall`, `debug`, `diagnostics`, `perf`, `version`. The bare
command opens the settings panel. While disabled, every verb but the library's live set refuses on
one line. The table with each verb's handler and refusal: [slash-dispatch.md](slash-dispatch.md).

## Event Subscriptions

| Event | Registered by | Handler | Why |
|---|---|---|---|
| `PLAYER_REGEN_DISABLED` | `NS.RegisterRuntime` (`core/ItemSearch.lua`) | `addon:OnEnterCombat` | combat ends test mode (preview-mode) |

Every registration goes through `NS.SafeRegisterEvent` (events-frames-taint-§1); a refused name
lands in `NS.rejectedEvents`, which the `[Init]` summary and the diagnostics report print. The stand-
down unregisters every event and message and cancels every timer; the stand-up re-registers from
current state.

## Taint Notes

Nothing in the scaffold touches a protected function or a secure frame. The window is a plain frame
and the key binding clicks a plain, non-secure button. The settings panel never opens in combat (the
library refuses, options-ui-§2).

## Known Limitations

- WoW Forever only: Retail does not list the addon (ItemSearch#1 tracks a Retail data source).
- No settings, recorded prices or key binding carry over from Drop Watcher's Item Search: the
  addon starts fresh (library-stack-§6).
- The scaffold's window shows only an empty state (and test mode's sample line): the search, the
  tooltip block and the verdict arrive with the Item Search port.

## Documentation map

### Required (documentation-§3, Tier 1)

| Doc | Covers |
|---|---|
| `ARCHITECTURE.md` | This file — the hub: overview, module map summary, schema, bus, slash, events, taint, limitations, this map, deviations |
| `scope.md` | What Item Search answers, and what it deliberately leaves to the game and to other addons |
| `module-map.md` | Every non-vendored file, its responsibility and the TOC's load order |
| `schema.md` | The SavedVariables shape, every default and the migration path |
| `settings-panel.md` | The `Page \| Covers` table and the page → tab → row tree |
| `data-flow.md` | Lifecycle, events, the stand-down, test mode, what the window draws |
| `common-tasks.md` | Recipes: add a setting, a slash verb, a message, a locale string, a perf bucket |

### Conditional (documentation-§3, Tier 2)

| Doc | Status | Trigger |
|---|---|---|
| `slash-dispatch.md` | Present | 20 commands in `NS.COMMANDS` |
| `forever-quirks.md` | Present | Clients is `Forever` (forever-quirks-§1); holds the vendored Forever catalog |
| `debug.md` | Present | The diagnostics dump is a debug surface beyond the default console (debug-logging-§14) |
| `profiles.md` | Present | The Profiles page ships in the options UI |
| `perf-analysis/README.md` | Present | The performance harness is wired (`core/PerfSetup.lua`) |
| `midnight-quirks.md` | Not applicable | Clients is `Forever`: the Retail catalog is carried only where Clients includes Retail, and the name is retired in a Forever addon |
| `compat-layer.md` | Not applicable | No `core/Compat.lua`: the scaffold makes no deprecated or version-variant client call outside LibKa0s's majors (compat's applicability condition) |
| `message-bus.md` | Not applicable | One message, not more than ten |
| `known-limitations.md` | Not applicable | Known Limitations is under 60 lines |
| `taint.md` | Not applicable | Taint Notes is under 60 lines |

### Verification and record (documentation-§3)

| Doc | Covers |
|---|---|
| `testing.md` | How to run the harness and lint under the Forever profile; the green commit gate |
| `smoke-tests.md` | The in-game smoke-test suite, on WoW Forever |
| `test-cases.md` | The generated case inventory (authoritative pass count) |
| `performance.md` | The addon performance page: buckets, brackets, the capture workflow |
| `automated-tests/README.md` | What the automated-test record is and how to produce it |
| `automated-tests/RESULTS.md` | One row per run; generated by the runner, never hand-edited apart from the watch list's `Disposition` column (automated-tests-§4) |

### Addon-specific (documentation-§3, Tier 3)

None yet.

Frozen and generated material is out of the map and named once per directory (documentation-§3):
`docs/audits/`, `docs/reviews/`, `docs/automated-tests/<run>/`, `docs/perf-analysis/<run>/`,
`docs/revendor/<date>-v<tag>/`, `docs/superpowers/` and `docs/investigations/`. Only
`docs/automated-tests/<run>/` exists today; the split's design, plan and research live in
Drop Watcher's `docs/superpowers/`.

## Documented deviations

None.

### Files over the 1500-line cap

Nothing is over the cap today.
