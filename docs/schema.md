# Schema — Ka0s Item Search

## SavedVariables

Exactly two (savedvariables-§4, toc-file-§2):

- `ItemSearchDB` — AceDB-3.0, defaults from `defaults/Profile.lua`.
- `ItemSearchPerfDB` — LibKa0s-Perf-1.0's capture ring, outside the profile tree (performance-§5).

Nothing is read from any other addon's SavedVariables; Drop Watcher's Item Search data is not
migrated (library-stack-§6).

## Shape and defaults

```
ItemSearchDB
  global
    schemaVersion = 0            -- default 0; the runner raises it to NS.SCHEMA_VERSION (1)
    minimap = { hide = false }   -- LibDBIcon's own table (launcher-§3); LibDBIcon adds minimapPos
  profiles.<name>
    enabled = true               -- Enable Ka0s Item Search; /is enable, /is disable
    scale   = 1                  -- Master scale (0.5 .. 2)
    alpha   = 1                  -- Master opacity (0 .. 1)
    locked  = false              -- Lock frame; /is lock, /is unlock
    window  = { point = false }  -- drop point, written only by modules/Window.lua
    skin = {
      source = "ka0s", skin = <library default: WoW Forever>,
      ignorePanel = true, ignoreFonts = false,
      font = "", texture = "", outline = "hud",
      pickerSeen = false,
    }
```

Session-only rows (never stored): `state.debugConsole` (the console checkbox) and `state.testMode`.
The Minimap button row's path is `global.minimap.shown`; its get/set invert onto `global.minimap.hide`.

## Writers

Every row goes through `NS.SetByPath` (`settings/Schema.lua`). The named non-setting state and its
writers: `profile.window.point`, owned by `modules/Window.lua` (`savePoint` on drag stop,
`W.ResetPosition`); `global.minimap.minimapPos`, LibDBIcon's own.

## Migrations

| Version | Step | What it does |
|---|---|---|
| 0 → 1 | pre-versioning | nothing to reshape; the stamp itself |

A new step is appended to `STEPS` in `core/Database.lua` with `to = N`, and `NS.SCHEMA_VERSION` is
raised to `N` in the same change. A profile-scoped step sets `perProfile = true`.
