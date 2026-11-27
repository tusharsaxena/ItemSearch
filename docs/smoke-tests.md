# Smoke tests — Ka0s Item Search

The in-client checks the headless suite cannot make, run on **WoW Forever** (the only client the
addon ships on). Run them after a clean `/reload`, with debug logging off unless a check says to turn
it on. Record each result on its check's `Result:` line (the date, the client version and build, and
pass or what you saw); an agent never marks one passed. IDs are stable: a new check takes the next
free number in its theme, and a retired number is never reused.

## Index

| ID range | Theme | What it covers |
|---|---|---|
| INSTALL-1..3 | Install | Load on Forever, absent on Retail, the first-run skin picker |
| SLASH-1..2 | Slash | `/is` and `/itemsearch`, help, the bare command |
| WINDOW-1..5 | Window | Toggle, drag and lock, test mode, the key binding, the title-bar marks' tooltips |
| PANEL-1..2 | Panel | The landing page, General's tabs, the Minimap button row |
| PROFILE-1 | Profile | A profile switch re-applies the window |
| STATE-1 | State | Disable and enable |
| COMBAT-1 | Combat | Combat ends test mode; the panel refuses in combat |
| DIAG-1..2 | Diagnostics | The report, the perf workflow |
| DEGRADED-1 | Degraded | A library-absent install |
| LOC-1 | Non-English client | What the addon reads that a translation could break |

## Before you start

- A WoW Forever client (1.60.x) with only Ka0s Item Search enabled, on a character whose
  `ItemSearchDB` is deleted (a fresh install), unless a check says otherwise.
- For INSTALL-2, a Retail client with the same addon folder installed.

## Install

- **INSTALL-1. Loads on Forever.** Log in on Forever and open the AddOns list → Ka0s Item Search is
  listed with its logo; no Lua error at login. Result:
- **INSTALL-2. Absent on Retail.** On a Retail client open the AddOns list → Ka0s Item Search is
  **not listed** (the `ExcludeLoadGameType: standard` gate, clients-§9). Failure: it is listed, or
  listed as out of date. Result:
- **INSTALL-3. First-run skin picker.** On a fresh profile the skin picker opens once, the Item
  Search window behind it in test mode; it defaults to WoW Forever. Apply or close it → it does not
  open again on that profile. Result:

## Slash

- **SLASH-1. Help.** `/is help` and `/itemsearch help` → the same command list, headed by the version;
  `/is version` prints it. Result:
- **SLASH-2. Bare command.** `/is` with nothing after it → the settings panel opens on the landing
  page. Result:

## Window

- **WINDOW-1. Toggle.** `/is toggle` → the window titled Ka0s Item Search opens with "No item shown.";
  Escape hides it, and so does its close mark. Result:
- **WINDOW-2. Drag and lock.** Drag the window, `/reload`, `/is show` → it reopens where it was
  dropped. Click its lock mark → the mark turns to the lock, the window no longer drags, and
  `/is get locked` says true. Result:
- **WINDOW-3. Test mode.** `/is test` → the window opens with an amber band under the title bar saying
  it shows sample content, and the sample line in the body; `/is test` again → band and window gone.
  Result:
- **WINDOW-4. Key binding.** Options → Keybindings → Ka0s Item Search lists *Toggle Item Search
  window*, with no key; bind one → it toggles the window. The same row is on General → Keybindings.
  Result:
- **WINDOW-5. Title-bar tooltips.** Move the window to each screen edge in turn and hover the lock,
  settings and close marks → each tooltip opens attached and centered above its mark (below it only
  where the top edge leaves no room), never on the cursor. Result:

## Panel

- **PANEL-1. Pages.** Settings → AddOns → Ka0s Item Search: the landing page shows the logo and the
  slash commands; General has the Master controls, Skin and Keybindings tabs; Profiles works. Result:
- **PANEL-2. Minimap button.** Uncheck Minimap button → the button hides; Reset all settings does not
  bring it back. Hovering the button (checked again) shows the status tooltip; right-click shows
  Enabled, Locked, Test mode, Show window. Result:

## Profile

- **PROFILE-1. Switch.** Create a second profile, set Master scale to 1.5 in it, switch back → the
  window returns to the first profile's scale. Result:

## State

- **STATE-1. Disabled means off.** `/is disable` → the window hides, `/is toggle` answers one disabled
  line, the key binding prints that line and does nothing, the right-click menu grays all but
  Enabled. `/is enable` restores it. Result:

## Combat

- **COMBAT-1. Combat.** Turn test mode on, then enter combat → the band and test mode end. In combat,
  `/is config` → a gray refusal, the panel stays closed. Result:

## Diagnostics

- **DIAG-1. Report.** `/is diagnostics` → the debug console holds the report, both markers naming
  Ka0s Item Search, with the identity, settings, state, skin and rejected sections. Result:
- **DIAG-2. Perf.** `/is perf` prints the workflow; a capture stands the addon down (feature verbs
  answer "Not available during a performance capture.") and finishing it stands it back up. Result:

## Degraded

- **DEGRADED-1. No LibKa0s.** Rename `libs/LibKa0s` and `/reload` → one line names the missing
  library; `/is help` still answers, `/is toggle` still opens a plain window, no Lua error. Restore the
  folder. Result:

## Non-English client

- **LOC-1. deDE / frFR client.** The scaffold reads no localized global, parses no tooltip line and
  keys nothing off a display string; its only localized text is its own `NS.L` strings, which fall
  back to English. On a deDE or frFR client, run WINDOW-1 and DIAG-1 → the window and the report read
  in English with no stray `%s` or `%d`. Failure: a raw key with a format artifact, or an error.
  English-client stand-ins: `test_loadorder` and `test_diagnostics` cover the same paths headless, and
  INSTALL-1 plus WINDOW-1 on English are sufficient until the Item Search port adds tooltip and
  ForeverDB reads, when this check must be redone on a non-English client. Result:

## Pending sign-off

| ID | Origin | Why it is owed |
|---|---|---|
| INSTALL-1 .. LOC-1 | the v0.1.0 scaffold | no client run has been recorded yet |
