# 04 — Technical design: Ka0s Item Search (2026-12-08)

How to close each open root in `02_DEVIATIONS.md`, keyed by ID. Two are code (IS-26, IS-27), one is a
client measurement before any code (IS-28), the rest are config and docs. No change touches `libs/` or
`tests/_kit/`.

## IS-26 (+ IS-26.1): cancelable timers for the seven one-shots

**Shape.** One handle per call site, owned by the module that arms it, canceled in that module's
existing `STAND_DOWN` step. The window already shows the pattern for its search debounce
(`searchTimer`, `modules/ItemSearchWindow.lua:931`, canceled in `ISW.Close`).

| Site | Today | Change |
|---|---|---|
| `modules/ItemSearch.lua:128`, `:130` (`warmIndexes`) | two nested `C_Timer.After(0, …)` | one local `warmTimer`; each step `C_Timer.NewTimer(0, …)` assigned to it; the `STAND_DOWN` step at `:429` cancels it |
| `modules/ItemSearch.lua:151` (`TryFull` next frame) | `C_Timer.After(0, IS.TryFull)` | `fullTimer = C_Timer.NewTimer(0, IS.TryFull)`, canceled in the same step (and gated by IS-27's fix) |
| `modules/ItemSearch.lua:244` (hover's deferred load) | `C_Timer.After(0, deferredLoad)` | `deferTimer = C_Timer.NewTimer(0, deferredLoad)`; the step already clears `load.deferred`, so it also cancels the handle |
| `modules/ItemSearchVerdictPanel.lua:290` (retry), `:405` (throttle) | two `C_Timer.After` | one module-level `panelTimer` each (`retryTimer`, `throttleTimer`); a new `NS.STAND_DOWN` row in the panel cancels both and resets `pending` |
| `modules/ItemSearchWindow.lua:1005` (uncached retry) | `C_Timer.After` + generation check | `retryTimer = C_Timer.NewTimer(…)`; `ISW.Close` cancels it beside `searchTimer`; the generation check can go |

`NS.addon:ScheduleTimer` is the alternative: `CancelAllTimers` (`core/ItemSearch.lua:143`) takes it with
no per-module step. Either is compliant; prefer `NewTimer` where the module already keeps a handle,
so each module's teardown stays visible in its own step.

**Suite (IS-26.1).** In `tests/test_disabled.lua` step 1 and step 4, arm the real timers before the
disable — `NS.ItemSearch.Ask(true)` for the deferred load, `NS.addon.OnItemSearchPanelEvent()` with the
window showing an item, `NS.ItemSearchWindow.ShowItem(<uncached id>)` — and assert the count of armed
kit timers is non-zero before and zero after. The kit's mock records `C_Timer.NewTimer`; whether it
records `C_Timer.After` should be checked before relying on it (if it does not, that is a kit item for
LibKa0s, not a local mock). Add `-- red under: a C_Timer.After at modules/… (no handle to cancel)`.

**Risk.** The retry chains change from "each step checks state" to "the stand-down cancels"; keep the
state checks in the bodies anyway, since a close that is not a stand-down still needs them.

## IS-27: `ForeverDB_Full` only from the open that asked

**Shape.** The Full request belongs to a window open, not to the session.

1. In `IS.TryLoad` (`modules/ItemSearch.lua:150-151`), schedule `TryFull` only while the window is
   shown: `if full.asked and NS.ItemSearchWindow and NS.ItemSearchWindow.IsShown() then …`. A base load
   that comes from a hover with the window closed then never reaches `LoadFull()`.
2. Clear `full.asked` when the window closes (`ISW.Close`, or a new `IS.ForgetFullAsk()` it calls) and
   in the `STAND_DOWN` step (`:429-432`). The next open sets it again through `IS.WantFull`.
3. Keep the combat retry exactly as it is: `full.waitCombat` is set only by an open's `TryFull` in
   combat, and `OnItemSearchRegen` (`:421`) retries once, which `clients-§11` allows.

**Suite.** A case in `tests/test_item_search.lua` (or `test_no_foreverdb.lua`): with ForeverDB and
ForeverDB_Full mocked available, open the window in test mode, turn test mode off (the window closes),
hover an item, run the next frame's timers, and assert the base loaded and `LoadFull` was not called;
then open the window and assert `LoadFull` was called once. `-- red under: IS.TryLoad scheduling
TryFull while the window is closed`.

**Docs.** `docs/data-flow.md` and `docs/performance.md`'s Full paragraph already say "the window's
first open"; check them against the new wording once the case is green.

## IS-28: the chat link, measured first

No code until the owner measures it. Smoke check (add as IS-26 or the next free number in
`docs/smoke-tests.md`): with no chat box open, shift-click a row in the Item Search window, so the box
opens with the link; then in that box type `/target player` and press Enter, out of combat and again in
combat. Expected: no `ADDON_ACTION_BLOCKED` and no "Interface action failed because of an AddOn".

- **Clean:** record the measurement, build and date in `docs/forever-quirks.md`'s own section (a
  Forever witness that `ChatFrameUtil.OpenChat` from addon code leaves the box usable), and close
  IS-28 at the next audit with that citation.
- **Blocked:** change `Compat.LinkInChat` (`core/Compat.lua:136-147`) to insert only into an already
  open box (`ChatFrameUtil.InsertLink`), and otherwise print one line ("Open chat first, then
  shift-click the row") instead of opening the box; update the README's window paragraph.

## IS-29: `.pkgmeta`

Add, after `.gitattributes` (`.pkgmeta:9`):

```
  - CLAUDE.md        # contributor brief (documentation-§2): developer documentation, not for players
  - DEPENDENCIES.md  # toolchain contract (documentation-§7): developer documentation, not for players
```

## IS-30: `.luacheckrc`

Delete `.luacheckrc:7`. Either add the two stanzas

```lua
files["core/Database.lua"]   = { ignore = { "212/self" } }   -- NS:InitDB / NS:RunMigrations keep the method form
files["core/ItemSearch.lua"] = { ignore = { "212/self" } }   -- addon:OnEnterCombat, :OnInitialize, :OnEnable
```

or change the five definitions (`core/Database.lua:16,20`, `core/ItemSearch.lua:108,172,193`) to drop the
unused receiver where nothing calls them with `:`. Then `luacheck .` must read 0/0 again.

## IS-31: `docs/forever-probes.md`

New file, one entry per open probe, in documentation-§3's shape:

- **Auction deposits.** What to run: list an item on the Auction House for each duration and read the
  deposit the client charges. What to read: the deposit against the vendor price. Safe default: 5% /
  20% / 60% (`C.ITEM_SEARCH.AUCTION.DEPOSIT`, read in `modules/ItemSearchAuction.lua:65`). `Result:` (owner only, date and build).
- **Localized node names.** What to run: on a non-English client, hover an herb from a node. What to
  read: whether the skill reads "?" (smoke IS-16). Safe default: "?" for an unknown name. `Result:`.

Record IS-4's answer in the own section of `docs/forever-quirks.md` (the load raised no
`ADDON_ACTION_BLOCKED`, owner sign-off 2026-11-28, ItemSearch#5); if the one-frame cost is still wanted,
keep it as a third probe on the sheet. Replace the inline list (`docs/forever-quirks.md:322-334`) with
one sentence citing the sheet. Add `| forever-probes.md | Present | Clients is Forever and two probes are
unanswered |` to the hub's Conditional table. Nothing inside the vendored markers changes.

## IS-32: retire two register rows

Delete `docs/ARCHITECTURE.md:232` (R-2) and `:233` (R-3). Add one sentence under the register's
existing "Settled upstream" paragraph: v2.124.0 named the size-only font row (options-ui-§16) and ruled
the reversible size-only resize of `GameTooltip` lines not a restyle (skinning-§7), so the badge's and
the block's text-size rows and the line resize need no row (WowAddonStandards#24, #25). If the owner
reads the badge's per-verdict colors as its font's color rather than a palette, keep a narrowed R-2 for
that part instead of deleting it.

## IS-33, IS-34: process notes

No file changes (the stores are frozen). The next `docs/superpowers/` pair is written as
`specs/<date>-<topic>-design.md` with its plan under the same topic, in US spelling.

## IS-23: at the release

`bash tests/_kit/run-automated-tests.sh --release 0.1.0` from a clean tree; then rule on
`tests/test_item_search_tip.lua`'s band row and replace ItemSearchTip's "peel next" disposition.

## IS-35, IS-36: upstream notes

For the next WowAddonStandards harvest, not for this repo: name the AceDB profile callbacks as setup that
stays registered under slash-commands-§7's callback bullet; align AUDIT.md step 4 (c)'s "both rows carry
`classColorSource`" with options-ui-§17's "declared on the row".

## Ordering constraints

- IS-27 before IS-26's `TryFull` row (the gate and the handle land together in one function).
- IS-26.1's suite change after IS-26, so its red-under can be checked against the fixed code.
- IS-28's code, if any, only after the owner's smoke result.
- IS-29 and IS-30 are independent and safe first.
