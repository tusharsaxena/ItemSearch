# Data flow — Ka0s Item Search

What runs, and when.

```
login ──► OnInitialize ──► OnEnable ──► dispatcher registers NS.FEATURE_EVENTS; NS.STAND_UP runs
                              │            (the verdict engine stands up and reads your gear)
                              └──► the tooltip block's post call is hooked (LibKa0s-TooltipBlock-1.0's
                                   HookType; a stand-down unhooks it, a stand-up hooks it again)

PLAYER_ENTERING_WORLD (first) ──► the Item Search key's one-time Ctrl-Alt-S default (out of combat);
                                  ForeverDB is not loaded here (clients-§11)

first use ──► IS.Ask ──► out of combat: ForeverDB loads (the library's Available()); in combat: waits
              │          for PLAYER_REGEN_ENABLED; then the two session indexes, one per frame
              ├── the first item hover (no block yet): deferred to the next frame
              └── the window's first open (`/is search`, the key, the launcher): at once

ADDON_LOADED "ForeverDB_Full" (another addon's load), the base's own load, a stand-up ──► IS.NoticeFull:
              Full already in ──► the per-item cache and the spot memo emptied once (never a load)

item hover ──► TooltipDataProcessor post call ──► IS.Get(itemID) (cached static facts + live reads)
           ──► IVD.For: the badge (its memo; the gear part from NS.VerdictEngine:Judge)
           ──► ISC.Lines: the tooltip's kept lines when nothing they read moved, else IST.Lines
               built and kept (modules/ItemSearchTipCache.lua, one entry per tooltip)
           ──► the block's lines and the pill, written into the tooltip (each row under the reasons'
               bullet; the label, headings and body at tooltip.labelSize / headingSize / bodySize,
               read per paint; the clear and the hide put every changed font back; the pill from
               modules/ItemSearchTipBadge.lua, its size, flags and colors from tooltip.badge*)

/is toggle, the keys, the launcher ──► NS.Window ──► the Item Search window
    search box ──► 0.25 s debounce ──► ForeverDB's SearchItems (only once loaded) ──► matches
    a match ──► IS.Get ──► ItemSearchCells' rows per tab ──► the grid; the verdict panel if you hold it
    first open of a session ──► ForeverDB_Full may load (its setting, out of combat, while it stays open)
    open and close ──► LibKa0s-Widgets-1.0's fader (NS.FadeShow / NS.FadeHide; general.fade*, FF-2)
    the minimize mark ──► the fold (window.minimized): body and grip hidden, the search and retry
                          timers stopped until the expand (MIN-IS); a locked window has no grip

MERCHANT_SHOW / MERCHANT_UPDATE ──► the prices it shows recorded (global.prices)
TRADE_SKILL_SHOW ──► the profession window's recipes the shipped table lacks, learned
gear, bags, talents ──► NS.VerdictEngine (0.5 s throttle) ──► onChange("gear") ──► GEAR_CHANGED
                                                         ──► the verdict panel repaints
quests, skills, levels, collections ──► the badge memo goes stale (IVD.Bump)
```

- **The reads never load.** Every ForeverDB read goes through `NS.ItemSearch.Get` or the reader only
  while `NS.ItemSearch.State()` is `loaded`; a tooltip or a window never asks for the 12 MB load.
- **Test mode** swaps the reader (`IS.Reader`) for modules/TestMode.lua's canned one and answers
  `loaded`: the window opens on the canned set, the sample tooltip shows the canned block, and its end
  (or combat, or a stand-down) clears both and empties the cache. While it is on, every tooltip block
  (the sample and any item hovered, all answered from the canned reader) carries the line *Test data:
  these sources are made up* under its label, the block's own marker (preview-mode, v2.86.0), since
  the window's strip does not reach a tooltip. With the window switched off (`window.enabled`) test
  mode does not start: `NS.ToggleTestMode` prints the window's own refusal (*Item Search's window is
  switched off.*) once and answers false before anything flips, so the `test` verb, the launcher's
  Test mode entry and the Master-controls box refuse alike and the box re-reads unticked (review
  F-008). Switching the window off while test mode is on leaves test mode on until it ends. Three
  more answers stand in for the client while it is on, for canned ids only (TS-1, TS-2 of
  docs/test-sim/2026-12-09): `NS.TestMode.Held` gives the count the verdict panel reads, so the panel
  shows; `NS.TestMode.QuestState` gives each canned quest's state to the quest-state reader in
  modules/ItemSearch.lua; and `NS.TestMode.ClientFacts` gives the sell price, bind type and auction
  price `IVD.ClientFacts` reads. So the five badge words come out the same on every character, and
  `IS.Verdict` stays pure.
- **The verdict engine** is LibKa0s-Verdict-1.0's instance (`core/VerdictSetup.lua`, `client =
  "forever"`): its events are rows of the one dispatcher, its config the six `comparison.*` values
  read per judgment.
- `enabled = false` (or a perf capture) stands the addon down through the one latch: every
  `NS.STAND_DOWN` step runs (the window closes, a load waiting for combat is dropped, the engine drops its
  timers and caches, test mode ends, the tooltip hook comes off and the block releases what it hung), every event and message is unregistered and every timer
  canceled; standing up re-registers from current state and runs `NS.STAND_UP`. A step that raises
  is logged on the `Init` debug category and the rest still run, the teardown included, and the first
  error is raised once the edge's work is done (IS-40), so one broken step cannot strand the addon
  half torn down.

The README's `## How the search and the badge work` is the player-facing version of this page.
