# Data flow — Ka0s Item Search

What runs, and when, in the scaffold. The Item Search pipeline (a hovered or searched item read
through ForeverDB and the client, judged by `LibKa0s-Verdict-1.0`, drawn in the tooltip block and
the window) is added by the port and documented here then.

```
login ──► OnInitialize ──► OnEnable ──► (player) /is toggle, the key, the launcher ──► the window
                                 │
PLAYER_REGEN_DISABLED ───────────┴──► OnEnterCombat ──► test mode ends ──► TEST_MODE_CHANGED ──► window re-renders
```

- `OnInitialize` builds the store, runs migrations, applies the skin, registers the slash commands
  and the settings category.
- `OnEnable` registers the launcher, moves the `disabled` hold to match `enabled`, registers
  `PLAYER_REGEN_DISABLED` (combat ends test mode) and shows the first-run skin picker once per profile.
- The window renders its empty state, or test mode's sample line under the test strip, on show and
  on every `TEST_MODE_CHANGED`.
- `enabled = false` (or a perf capture) stands the addon down through the one latch: the window
  hides, every event and message is unregistered and every timer canceled; standing up re-registers
  from current state.

The README's `## How it works` is the player-facing version of this page.
