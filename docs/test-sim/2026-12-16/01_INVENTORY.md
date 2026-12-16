# Test and sim mode re-look 2026-12-16: inventory

Phase 1 of `/dev-copilot:wow-test-sim-mode-data` (dev-copilot 2.31.2), run read-only on addon code on
`feat/2026-12-16-pre-release` at `288b37b`. The third bundle in `docs/test-sim/`; the earlier ones are
`docs/test-sim/2026-12-09/` and `docs/test-sim/2026-12-14/`.

**Why now.** The owner asked, before the next release: "update test/sim mode data (we'll be releasing changes
soon) for all addons that support it". The release carries everything on `master` since the tag
`2.0.0-release` (`git log 2.0.0-release..HEAD`). Its player-visible changes, by feature:

| Feature | Commits | What the player sees | Re-looked in |
|---|---|---|---|
| IS-9, the quest relation (ItemSearch#9) | `f01352d` | Every Quests line labeled *Starts quest*, *Drop for quest*, *Used in quest* or *Reward from*; *Quest item (quest unknown)*; *Hide completed quests* on every line | 2026-12-14 (TS-1, TS-2, TS-4 landed) |
| IS-7, the section heading icons (ItemSearch#7) | `cf7ed70`, `cf30551` | An icon on every tooltip heading and the window's section header, picked per section | 2026-12-14 (TS-3 landed) |
| MIN-IS, the window folds | `746ebd6`, `578bf68`, `b995bac` | The minimize mark folds the window to its title bar | 2026-12-14 (TS-5 landed) |
| RV-IS, test mode never draws the real name (LibKa0s#138) | `0382c32` | No change a player sees in a normal session | 2026-12-14 (pinned, `tests/test_test_mode.lua:477`) |
| **FF-2, the window fade (LibKa0s#98)** | `00ad1b6`, `73f23df`, `9250c81` | The window fades in when it opens and out when it closes; General → Window: *Fade windows and displays*, *Fade-in duration*, *Fade-out duration*; the library's windows (debug console, icon browser, skin picker, waypoint arrow) follow the tab | **this bundle** |
| **FF-3, the folded test-mode word is the fold's marker** | `756d8fd` | Folded in test mode, the title bar shows *Test mode* after the title in the strip's amber (was the suffix *Item Search - Test mode*) | **this bundle** |
| **R8B-GRIP, a locked window hides its grip** | `eefbc0c`, `3bfd482` | A locked window has no corner grip and its corner does not resize; every lock route; through a fold and a close | **this bundle** |
| Re-vendors v1.132.0 to v1.135.0, the Forever quirks restamps, ForeverDB a required relation | `7b90112`, `dececa3`, `bd66f12`, `00ad1b6`, `eefbc0c`, `584ae45` | The library surfaces above; no other test-mode surface moved (LibKa0s CHANGELOG v1.134.0 and v1.135.0, *Preview and simulation re-look: Current*: `W.TestStrip` unchanged; test strips follow their host's fade) | this bundle (checked) |
| TS-1 to TS-6 of 2026-12-14, the R9 and R8B smoke sign-offs | `4012dfc` .. `6168c7f`, `66535e6` | The canned set's twelfth item and Tigerseye's six sections | done |

The inventory below still covers the whole addon, because a gap's fix lands in shared data; the matrix in
`02_COVERAGE.md` carries the rows the three post-2026-12-14 features add and re-checks the earlier rows'
standing.

- **Standard:** v2.134.0 (2026-12-16). Read from the sibling `../WowAddonStandards` checkout, which is clean and
  whose HEAD (`4d318fe`) equals `git ls-remote origin master`. Sections followed from `STANDARDS.md`'s Sections
  list: `preview-mode` (whole), and its neighbors `options-ui`, `launcher`, `slash-commands`, `skinning`,
  `standalone-windows` (notably *Locking*, v2.134.0, and *Fading in and out*, v2.133.0), `frame-layering`,
  `compat`, `clients`, `client-quirks`, `forever-quirks`, `events-frames-taint`, `localization`,
  `savedvariables`, `library-stack`, `testing`, `automated-tests`, `documentation` and `anti-patterns`
  (#134, #135). New since the last bundle's v2.132.0: preview-mode's *A display fades in and out* bullet and
  its *A minimized window keeps a marker* bullet now naming the fold's own marker (both v2.133.0), and
  standalone-windows *Locking* (v2.134.0).
- **Library:** LibKa0s v1.135.0 vendored (`CLAUDE.md` provenance line). `libs/LibKa0s/Sim.lua` is minor 9,
  SimTimeline 3, SimPanel 13, SimPanelRender 8, so the Sim document is `docs/api/Sim/version-9.3.13.8-docs.md`
  at tag `v1.135.0`, read for *Sample characters* only: Item Search has no simulator, so H1 to H10 bind nothing.
- **Clients:** `roster_clients.py ItemSearch` prints `forever`. One column, Forever (clients-§9;
  `tests/client_pin.lua` pins the suite to the Forever kit profile).
- **Register:** `docs/ARCHITECTURE.md` -> `## Documented deviations` holds `launcher-§6` (the run-time
  Ctrl-Alt-S default) and `options-ui-§16` (the badge's per-verdict colors). Neither touches test mode, the
  fade, the fold marker or the grip.
- **Earlier answers.** The newest release answer, `docs/automated-tests/20261210-233442/ANALYSIS.md:97`, is
  *Refreshed* (2026-12-09 bundle). The 2026-12-14 bundle's `04_PLAN.md` landed TS-1 to TS-6 and left two rows
  deferred, its TS-7 (a quest ready to turn in) and TS-8 (the verdict's gear and collectible parts, carried
  from 2026-12-09). Both are carried forward in `03_FIX_LIST.md` with their reasons.
- **Design ruling R7:** "Test mode is the preview; there is no Sim mode" (`docs/scope.md:34`). The owner's
  request names sim mode; in this addon that is test mode only. Every simulator column is `n/a`.

## 1.1 What the addon draws

### Surfaces (whole addon, unchanged list)

The Item Search window (title bar with lock, minimize, settings and close marks; the test strip; the search
box and Matches list; the item header with its heading icon; the tab strip and six section tabs; the verdict
panel; the footer and its corner grip), the item tooltip block (six sections with heading icons, the
test-data line), the sample tooltip test mode puts beside the window, the waypoint arrow, the launcher
tooltip, the settings pages (General: Master controls, **Window** (new), Skin, Keybindings; Item Search:
window, tooltip, contents, section icons), the chat lines. Sources: `docs/module-map.md`, `README.md` Usage,
`modules/ItemSearchWindow.lua`, `modules/ItemSearchTip.lua`, `modules/TestMode.lua`.

### Rows the post-2026-12-14 features add

| Surface | Code | What changed |
|---|---|---|
| The window's show and hide | `modules/ItemSearchWindow.lua:64-70` (header), `:825` (`NS.Fader`), `:1204` (`ShowItem` fades in), `:1263` (`ISW.Open`), `:1278` (`ISW.Close`), `:1246-1248` (`ISW.IsShown`, logical); seam `core/WidgetsSetup.lua` (`NS.RegisterFadeConfig`, `NS.Fader`, `NS.FadeShow`, `NS.FadeHide`, `NS.FadeShown`) | Every open and close fades, at the profile's General → Window durations; a press during a fade-out reverses it; the Master opacity is the resting alpha (`:689`) |
| Test mode's own open and close | `core/ItemSearch.lua:105-114` (`openedForTest`: `NS.Window.Show()` / `NS.Window.Hide()`), `:119-128` (combat start), `modules/Window.lua:37-47` (`W.Show` -> `ISW.Open`, `W.Hide` -> `ISW.Close`) | Test mode opens the window through the fader when it was closed, and its end (its switch, combat start) fades out the window it opened. The off edge (`modules/TestMode.lua:338-343`) clears the canned set and hides the sample tooltip while the window fades |
| General → Window rows | `settings/General.lua:115` (`H.FadeRows{ base = "general" }`), `defaults/Profile.lua` (`general.fade`, `fadeIn`, `fadeOut`) | Three rows; the sliders 0 to 1 in 0.05 steps |
| The folded test-mode word | `modules/ItemSearchWindow.lua:770-777` (`spec.marker`), `:1050-1055` (`paintTitle`, the no-library fallback only), `:1068-1075` (`ISW.Refresh`'s folded branch, `fold:RefreshMarker()`) | Folded in test mode the fold's marker shows `L["Test mode"]` after the title, in the skin's `strip.test` color, repainted on a skin switch; the title text stays bare |
| The locked grip | `modules/ItemSearchWindow.lua:645-668` (`isLocked`, the refused press), `:689-695` (`grip:Sync()` in `applyLook`) | Locked: no grip, the corner refuses a press; through a fold's expand (WidgetsHeader 7), a close and an open, a profile switch |

### States walked per new row

- **Amount, values, variety:** not data-driven; the fade, the marker and the grip draw the same over any item.
- **Time:** a fade at start, mid and end; a fade-out reversed mid-way; 0 s (no fade); the duration's maximum (1 s).
- **Mode:** test mode on and off over a closed window (the fade it starts), over an open one (no fade), test
  mode ended by combat mid-session; folded and expanded in test mode (the marker); a skin switch while folded
  (the marker's color); locked and unlocked, in and out of test mode; test mode turned on over a **folded and
  locked** window (the expand through `ShowTestSet` -> `ShowItem` -> `expand`, which must keep the grip hidden);
  the fade switched off; the addon stood down (the window closes through `ISW.Close`).
- **Client:** Forever only.
- **Combat:** combat start ends test mode and fades out the window it opened; the window has no secure
  children, so its fade runs in combat (standalone-windows, *Fading in and out*, the secure-frame bullet binds
  nothing here); the grip's `SetShown` is legal in combat (LibKa0s v1.135.0, Core 22).

### Event-driven features in the new rows

The fade runs on the player's own opens and closes, and on test mode's edges; the marker on the player's fold
and test mode's edges; the grip on the player's lock. None is a game event a scenario would replay, and Item
Search has no simulator (R7). Test mode shows each as it happens on the real window.

## 1.2 Inventory of test and sim data

Discovery ran the command's two greps over tracked files outside `libs/`, `tests/_kit/` and `docs/`. The file
grep found `modules/TestMode.lua`, the showcase deck under `media/screenshots/` (never shipped, `.pkgmeta`) and
the test doubles under `tests/`. The code grep found the switch, its three surfaces, the strip, the fold's
marker spec and the read paths below. No `Sim`, `NewSeam`, `RunVerb`, `Sim.Sample` or `SampleCrowd` call.

### A. Test mode

- **Switch and handler.** `NS.ToggleTestMode` (`core/ItemSearch.lua:92-116`), three surfaces: the `test` verb
  (`settings/Slash.lua:43`), the Master-controls *Test mode* row (`settings/General.lua`, `state.testMode`,
  session only) and the launcher entry (`core/LauncherSetup.lua:59`). The skin picker enters and leaves it
  through the same handler (`core/SkinSetup.lua:225`).
- **Refusals and ends.** Unchanged: stood down, combat start, the window switched off (`core/ItemSearch.lua:93-104`);
  ended by its own switch, combat (`:119-128`), a stand-down (`modules/TestMode.lua:355-357`) and *Reset all
  settings*. **New in the path, not in the code:** the window it opens or closes now fades (`W.Show` ->
  `ISW.Open` -> `NS.FadeShow`; `W.Hide` -> `ISW.Close` -> `NS.FadeHide`). `openedForTest` reads `NS.Window.IsShown()`,
  which is now the fader's logical state, so test mode turned on during a fade-out counts the window as closed
  and reverses the fade.
- **The data set: one canned reader** (`modules/TestMode.lua`, 362 lines), deterministic (static tables), session
  only; unchanged since `6168c7f` (2026-12-14 TS-6). Twelve real Forever items in four qualities, invented
  `Sample …` creatures and vendors on 990001 on, five objects, one container, eight invented quests and their
  canned states (`log`, `todo`, `done`; no `ready`), `TMODE.Held`, `TMODE.QuestState`, `TMODE.ClientFacts`.
- **The post-2026-12-14 features in the canned set.** None needs data: the fade, the marker and the grip draw on
  the real window whatever it shows.
- **State words.** None: `/is test` takes no argument (the 2026-12-09 call, kept).

### B. The unlock preview

Not used: unlocking draws no placeholder data. The lock now also hides the grip; that is the real window's
chrome, not a preview.

### C. The simulator

None (R7). preview-mode's simulator bullets are a MAY.

### D. One-shot previews and showcases

Unchanged: the skin picker's preview (test mode on while the picker is up); the IconBrowser's and
`O.IconChooser`'s previews inside the settings canvas; the waypoint arrow's sample label; the showcase deck
(not shipped). The skin picker and the icon browser now fade in (LibKa0s v1.134.0, OptionsSkinPicker 14,
IconBrowser 5), the library's own.

### E. Sample people

No named sample person in shipped code. The canned creatures and vendors are invented non-person content named
`Sample …` (`tests/test_test_mode.lua:108`); `tests/test_test_mode.lua:477` pins that test mode never draws the
player's own name or realm. No real realm, no `Name-Realm` pair. Unchanged.

### F. Suites (the post-2026-12-14 rows)

| Case | What it asserts | Goes red if test mode's path stopped reaching it? |
|---|---|---|
| `tests/test_item_search_fade.lua:85` | `ISW.Open` fades in to the opacity, `ISW.Close` fades out, a second press reverses it | Outside test mode only |
| `tests/test_item_search_fade.lua:114, 127, 146` | 0 s and off at once; the opacity as resting alpha; the debug console follows the tab | Outside test mode |
| `tests/test_item_search_fold.lua:227` | Folded in test mode: `fold:MarkerShown()`, the word `L["Test mode"]`, the title bare; expand hides it; test mode off hides it | Yes (FF-3) |
| `tests/test_item_search_fold.lua:258` | Test mode turned on over a folded window expands it under the strip, no folded word | Yes (unlocked only) |
| `tests/test_item_search_grip_lock.lua:449-542` | Locked: no grip, a refused press; every lock route; fold and expand while locked (`W.ToggleFold`); locked while closed; built locked | Outside test mode; the fold case expands by the mark, never by `ShowItem` |
| `tests/test_test_mode.lua:122` | Three surfaces, one handler; combat and a stand-down end it | Runs under the kit's instant fade (`LIBKA0S_FADE_MODE = "instant"`, kit 76), so it cannot see a fade |

No case drives, **with the fade live**: test mode opening the window through the fader, its end (switch or
combat) fading out the window it opened, or what that window shows while it fades out (the strip and the canned
set gone). No case drives test mode turned on over a folded **and locked** window (the `ShowItem` expand path
with the grip lock).

### G. Smoke rows (the post-2026-12-14 rows)

| ID | Line | What it runs | Result |
|---|---|---|---|
| WINDOW-14 | `docs/smoke-tests.md:112` | The folded marker in test mode; test mode over a folded window; the skin picker's preview | pass (owner-marked 2026-12-16) |
| WINDOW-18 to WINDOW-21 | `:136-148` | The fade in and out, the reversal, 0 s, off; all by `/is toggle`, never by test mode | pass (owner-marked 2026-12-16) |
| WINDOW-22 | `:149` | The fold's marker word, color, skin repaint | pass (owner-marked 2026-12-16) |
| WINDOW-23 | `:155` | The grip on every lock route, through a fold and a close; never in test mode | **blank** |
| PANEL-4 | `:474` | General's Window tab | pass (owner-marked 2026-12-16) |
| DIAG-6 | `:522` | The debug console fades | pass (owner-marked 2026-12-16) |

### H. Docs

`README.md` (test mode's paragraph; the fade and lock sentences in Usage); `docs/smoke-tests.md` (the rows above
and the *Pending sign-off* table); `docs/testing.md:45, 46, 50` (`test_item_search_grip_lock`,
`test_item_search_fade`, `test_test_mode`); `docs/scope.md:34` (R7); the header of `modules/TestMode.lua:2-34`
(*THE SWITCH*: "Turning it on ... opens the window", no word of the fade); `docs/ARCHITECTURE.md` registers
`docs/test-sim/` as a repo-own store.

## 1.4 The client split

`forever` only; one column. The post-2026-12-14 features add no game-content id: the fade, the marker and the
grip draw no item, spell or quest. The canned set's ids are as the 2026-12-14 bundle checked them (Wanted Notice
221314 read in game, WINDOW-15 passed; Tigerseye 818 in the shipped Forever recipe table). Currency: current.

## 1.5 Secret values and combat

- Test mode refuses to start in combat and ends at combat start; it shows no combat-only state.
- **Combat start ends test mode and fades out the window it opened** (`core/ItemSearch.lua:119-128`). The
  window is not secure, so the library lets the fade-out run in combat; standalone-windows *Fading in and
  out*'s rule that combat completes every fade-out under way applies to fades already running at the combat
  edge. No case drives this edge with the fade live (`tests/test_test_mode.lua:122` runs instant).
- The fold folds in combat (`tests/test_item_search_fold.lua:205`); the grip's `SetShown` is legal in combat
  (LibKa0s Core 22). Neither reads a client value that could arrive secret.
- The hover path and the quest-state reads are as the 2026-12-14 bundle recorded (`K` with `Kit.secret`).
- No restriction model (no sends, no instance lockdown path).

## 1.7 Baseline

Run through `~/.claude/dev-copilot/bin/ka0s-bounded` on `feat/2026-12-16-pre-release` at `288b37b`, output in
the session scratchpad:

| Gate | Result |
|---|---|
| `luacheck .` | 0 warnings / 0 errors in 111 files |
| `KA0S_KIT_CLIENT=forever lua tests/run.lua` | 591 passed, 0 failed, 1 skipped, 592 total |

The bare run is the same profile (`tests/client_pin.lua`). The one skip is the diagnostics contract's opt-out
case. The baseline is green, so Phase 2 is not blocked.
