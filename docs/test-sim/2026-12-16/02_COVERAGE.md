# Test and sim mode re-look 2026-12-16: coverage

The matrix for the release since `2.0.0-release`, rows from `01_INVENTORY.md` 1.1, columns from 1.2. One client,
Forever. Marks as the command defines them: `T` test mode draws it, `P` a one-shot preview draws it, `K` only a
headless case covers it, `M:<ID>` a smoke row checks it in game, `—` not covered, `n/a` cannot apply. The unlock
preview and every simulator column are `n/a` for every row (no unlock preview; no simulator, R7), so they are
left out of the tables.

A `K` or `M` beside a `T` is listed for completeness; the cell's coverage is the `T`. For the three
post-2026-12-14 features the canned set is not the question: they draw on the real window whatever it shows. The
question is whether test mode's own edges (it opens, closes, expands the window) reach them, and whether a case
or a smoke row runs them **through test mode**.

## The features re-looked on 2026-12-14 (IS-9, IS-7, MIN-IS): standing

The 2026-12-14 bundle's 34 rows ended at 28 `T`/`P`, 0 `K` only, 0 `—`, 6 `n/a` after TS-1 to TS-6. Re-checked
here against the code at `288b37b`: `modules/TestMode.lua` is unchanged since `6168c7f`, each of those cases is
in the suite and green (`tests/test_test_mode.lua:508, 540, 578, 608`; `tests/test_item_search_fold.lua:258`), and
their smoke rows WINDOW-14 to WINDOW-17 and IS-43 are signed off (owner-marked 2026-12-16). One row moved:

| Row | State | Then | Now |
|---|---|---|---|
| F-2 | Folded in test mode: the strip hides and the title bar carries the word | T, `K:test_item_search_fold:224`, M:WINDOW-14 (the title suffix) | T (the fold's marker, FF-3), `K:test_item_search_fold:227`, M:WINDOW-14, M:WINDOW-22 |

No other row moved; the totals stand.

## FF-2: the window fade

| Row | State | Test mode | Suites | Smoke |
|---|---|---|---|---|
| D-1 | The window fades in on open, to its Master opacity | T (test mode opens a closed window through `W.Show` -> `ISW.Open` -> `NS.FadeShow`) | `K:test_item_search_fade:85`, outside test mode | M:WINDOW-18 (`/is toggle`) |
| D-2 | The window fades out on close | T (test mode's end closes the window it opened through `ISW.Close` -> `NS.FadeHide`) | `K:test_item_search_fade:85`, outside test mode | M:WINDOW-18 (`/is toggle`) |
| D-3 | **Test mode's end fading out the window it opened: the strip and the canned set gone at the start of the fade-out, nothing canned on screen while it fades** | T (drawn) | — (`tests/test_test_mode.lua:122` and `:79` run under the kit's instant fade) | — |
| D-4 | **Combat start ending test mode: the window it opened fades out in combat, no error** | T (drawn) | — (instant fade) | — |
| D-5 | Test mode turned on during a fade-out: `openedForTest` reads the logical state, so the fade reverses and the canned set shows | T (drawn) | — | — |
| D-6 | A press during a fade-out reverses it | T (any open) | `K:test_item_search_fade:85` | M:WINDOW-19 |
| D-7 | 0 s and the fade off: at once | T (any open) | `K:test_item_search_fade:114` | M:WINDOW-20, M:WINDOW-21 |
| D-8 | The opacity is the next fade-in's resting alpha | T | `K:test_item_search_fade:127` | M:WINDOW-18 |
| D-9 | The test strip fades with the window, as one unit | T (the strip is a child of the window; LibKa0s v1.134.0: "test strips follow their host") | — (the library's `tests/test_fade_windows.lua`) | — |
| D-10 | The sample tooltip beside the window | T: a tooltip, left out of the fade by the library (v1.134.0 CHANGELOG, *Left out*: tooltips) | — | — |
| D-11 | General → Window's three rows | n/a: a settings-panel surface, no placeholder data | `K:test_item_search_fade:43, 70` | M:PANEL-4 |
| D-12 | The library's own windows follow the tab (debug console, icon browser, skin picker, waypoint arrow) | n/a: the library's windows; the skin picker's preview is P and fades in by the library (OptionsSkinPicker 14) | `K:test_item_search_fade:146` | M:DIAG-6 |

**Under the matrix:** D-3, D-4 and D-5 are drawn but pinned by nothing, and D-1 and D-2 are pinned only outside
test mode. They matter for the marker rule: preview-mode's *A test mode MUST say so on the display* binds every
moment canned data is visible, and a fade-out that kept the canned rows on screen after the strip went would show
them unmarked for the fade's length. Today the order is right (the off edge clears the canned set in the same
call that starts the fade-out: `core/ItemSearch.lua:107-114`, `modules/TestMode.lua:338-343`), and nothing would
notice if it moved. That is depth (P3): a case with the fade live, and one smoke row that watches it with a 1 s
fade-out.

## FF-3: the folded test-mode word

| Row | State | Test mode | Suites | Smoke |
|---|---|---|---|---|
| M-1 | Folded in test mode: the fold's marker shows `L["Test mode"]` after the title; the strip hidden; the title text bare | T | `K:test_item_search_fold:227` | M:WINDOW-14, M:WINDOW-22 |
| M-2 | Expanded again: the word goes, the strip is back | T | `K:test_item_search_fold:227` | M:WINDOW-14, M:WINDOW-22 |
| M-3 | Test mode off while folded: no word, still folded | T | `K:test_item_search_fold:227` | M:WINDOW-14 |
| M-4 | The word in the skin's `strip.test` color; a skin switch while folded repaints it | T (the picker's preview is the same handler) | the library's `tests/test_header_fold_marker.lua` | M:WINDOW-22 |
| M-5 | Test mode turned on over a folded window: expanded, no folded word | T | `K:test_item_search_fold:258` | M:WINDOW-14 |
| M-6 | No library: the title suffix is the word | n/a in the client (the library always ships) | `K:test_test_mode:418` | — |

All covered.

## R8B-GRIP: the locked grip

| Row | State | Test mode | Suites | Smoke |
|---|---|---|---|---|
| G-1 | Unlocked: the grip shows and sizes | T (the real window in test mode) | `K:test_item_search_grip_lock:437` | M:WINDOW-23 |
| G-2 | Locked (the mark, `/is lock`, Lock frame, the launcher's Locked, a profile switch): no grip, the corner refuses | T (the real window) | `K:test_item_search_grip_lock:449, 465, 482` | M:WINDOW-23 |
| G-3 | Fold and expand by the mark while locked: still no grip | T | `K:test_item_search_grip_lock:496` | M:WINDOW-23 |
| G-4 | Locked while closed, or built locked: opens with no grip | T (test mode opening a closed, locked window) | `K:test_item_search_grip_lock:514, 533`, outside test mode | M:WINDOW-23 (Ctrl-Alt-S) |
| G-5 | **Test mode turned on over a folded, locked window: it expands through `ShowTestSet` -> `ShowItem` -> `expand`, under the strip, and the grip stays hidden** | T (drawn) | — (`:496` expands by the mark; `test_item_search_fold:258` is unlocked) | — |
| G-6 | The strip shown while locked: the body moves down, the footer and its corner unchanged (Widgets 33 gives the corner back while the grip hides) | T | — (the library's `tests/test_widgets_footer.lua`) | — |

**Under the matrix:** G-5 is a second expand route (the one test mode and the Item Search key take) that WidgetsHeader
7 must also keep grip-less, and no case or smoke step runs it. It is the R8B ruling's own *"check this for all ...
windows"* on the path test mode adds. P3.

## Event-driven features with no scenario step

| Feature | Step that would exercise it | Why there is none |
|---|---|---|
| The window fading in or out (D-1 to D-5) | n/a | No simulator (R7). The fade runs on test mode's own edges and the player's opens; test mode shows it as it happens. |
| The folded marker (M-1 to M-5) | n/a | The player's own fold; test mode shows it. |
| The grip on a lock (G-1 to G-5) | n/a | The player's own lock; test mode shows it on the real window. |

## Totals (the post-2026-12-14 rows, Forever)

| | Rows | T / P | K only | — | n/a |
|---|---|---|---|---|---|
| FF-2 (D) | 12 | 10 | 0 | 0 | 2 |
| FF-3 (M) | 6 | 5 | 0 | 0 | 1 |
| R8B-GRIP (G) | 6 | 6 | 0 | 0 | 0 |
| **All** | **24** | **21** | **0** | **0** | **3** |

Every new row is drawn: none of the three features needs test-mode data, because each draws on the real window.
What is thin is the pinning of test mode's own edges through them: D-3, D-4, D-5 and G-5 are drawn with no case and
no smoke step, D-1 and D-2 only outside test mode. After the approved fixes in `03_FIX_LIST.md`, D-1 to D-5 and G-5
each gain a case and a smoke step. Together with the 2026-12-14 rows: 58 rows, 49 `T`/`P`, 0 `K` only, 0 `—`,
9 `n/a`, before and after (the fixes are depth: they pin, they do not add drawing).

## The standards check (v2.134.0)

Each rule cited, never restated.

| Rule | Where | Verdict |
|---|---|---|
| preview-mode, the test mode bullet: its own mode, session only, ended by combat, refused in it, the Master-controls row (options-ui-§15) | `core/ItemSearch.lua:92-128`, `settings/General.lua`, `core/State.lua` | Compliant (unchanged since 2026-12-09) |
| preview-mode, *A display fades in and out* (v2.133.0, from the re-vendor of LibKa0s v1.134.0); standalone-windows, *Fading in and out*: through the library's fader, every show through it, a toggle reads the logical state, the opacity as resting alpha; anti-pattern #134 | `modules/ItemSearchWindow.lua:825, 1204, 1263, 1278, 1247, 689`; test mode's edges reach it through `modules/Window.lua:37-47` | Compliant: test mode's show and hide are the window's own `ISW.Open` / `ISW.Close`; `openedForTest` reads the logical `IsShown`. Pinned outside test mode only (D-1 to D-5, TS-1) |
| standalone-windows, *Fading in and out*: tooltips and strips | the sample tooltip (`modules/TestMode.lua:308-326`), the strip (a child of the window) | Compliant: the tooltip is left out of the fade as a transient companion; the strip fades with its host |
| preview-mode, *A test mode MUST say so on the display*, while the window fades out at test mode's end | the off edge clears the canned set and hides the strip in the call that starts the fade-out | Compliant; not pinned (D-3, TS-1) |
| preview-mode, *A minimized window keeps a marker*, the marker the fold's own from LibKa0s v1.134.0; anti-pattern #97 | `modules/ItemSearchWindow.lua:770-777` (`spec.marker` with `mode`, `word`, `strips`, `parent`) | Compliant; `K:test_item_search_fold:227`, M:WINDOW-22 |
| preview-mode, *One marker per mode on screen* | `paintTitle` (`:1052`) adds the word only with no strip at all; the fold shows its word only while folded | Compliant |
| preview-mode, *Where the strip sits*, in a window under the title bar | `modules/ItemSearchWindow.lua:412-421` (`TestStrip`, `dock = "title"`) | Compliant (unchanged) |
| standalone-windows, *Locking* (v2.134.0, from the re-vendor of LibKa0s v1.135.0); anti-pattern #135 | `modules/ItemSearchWindow.lua:650, 695`; the fold passes no `gripShown` | Compliant; the `ShowItem` expand route under test mode not pinned (G-5, TS-2) |
| preview-mode, *MUST NOT hand an invented game-content id to the client* | The canned set unchanged; the new features read no id | Compliant (as 2026-12-14) |
| preview-mode, *SHOULD feed the preview through the same render path* | `IS.Reader()` switches to the canned reader; the fade, the marker and the grip are the live window's | Compliant |
| preview-mode, the launcher entry and the skin picker drive the same switch (launcher-§2, skinning-§10) | `core/LauncherSetup.lua:59`, `core/SkinSetup.lua:225` | Compliant |
| preview-mode, *The in-game simulator* (MAY), anti-patterns #112, #126 | none | n/a: no simulator (R7, `docs/scope.md:34`) |
| preview-mode, *Sample characters* rules 1 to 6 (anti-pattern #128) | none | n/a: no named sample person; non-person content `Sample …` (`K:test_test_mode:108`) |
| preview-mode, *Placement outranks a visibility rule* (v2.129.0) | the window has no visibility rule | n/a |
| preview-mode, *Kept current at every release*: Coverage | this matrix | Every row drawn; four rows' test-mode edges pinned by nothing (TS-1, TS-2) |
| preview-mode, *Kept current*: Currency | `01_INVENTORY.md` 1.4 | Current; no new id |
| preview-mode, *Kept current*: Fidelity | the canned reader answers every member the views read; no option the set sets has moved (the fade rows are new, the set sets none) | Compliant |
| localization | the fold's word is `L["Test mode"]`; the fade rows' words are the library's `WINDOW_STRINGS` | Compliant |
| savedvariables | the canned set is session only; `general.fade*`, `locked` and `window.minimized` are the player's own settings, written by the player in or out of test mode | Compliant |
| events-frames-taint | the window has no secure children; its fade and the grip's `SetShown` run in combat legally | Compliant |
| testing-§12, testing-§13, testing-§5 | the fix rows' named cases | Each fix names its `-- red under:` |
| documentation-§3, `docs/test-sim/` registered once | `docs/ARCHITECTURE.md` Documentation map | Compliant |
| automated-tests-§5, `## Preview and simulation data` at release | `docs/automated-tests/20261210-233442/ANALYSIS.md:97` | Present for the last release; the next bump asks again, and this bundle with the 2026-12-14 one is its evidence |
