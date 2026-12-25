# Slash dispatch — Ka0s Search Master

`/sm` and `/searchmaster` reach one LibKa0s-Slash-1.0 dispatcher over `NS.COMMANDS`
(`settings/Slash.lua`). The bare command opens the settings panel; `options` is an alias of
`config`. The dispatcher's own refusals are `[Cmd]` lines in the debug console.

| Verb | Handler | While disabled |
|---|---|---|
| `help` | the library's help | answers |
| `config` | `NS.OpenOptionsPanel` | answers |
| `skin` | `NS.RunSkinVerb` → `O.SkinVerb` | refused (one line) |
| `show` / `hide` / `toggle` | `NS.Window.Show` / `Hide` / `Toggle` | refused |
| `search` | `NS.ItemSearchWindow.SlashSearch` (the rest of the line is the name or the item id) | refused |
| `npc` | `NS.ItemSearchSubject.SlashNPC` (an id shows that creature; a name runs the search and shows its first creature) | refused |
| `wowhead` | `NS.Wowhead.Slash`: `[item\|npc\|quest] <id>` shows that address in the Wowhead link window; a bare number is an item; no argument links what the open window shows; nothing shown, or anything else, prints the usage line; in test mode a canned creature or quest prints "<name> is test data and has no Wowhead page" and opens nothing | refused |
| `lock` / `unlock` | `NS.SetByPath("locked", ...)` then the stored echo | refused |
| `test` | `NS.ToggleTestMode` | refused |
| `enable` / `disable` | `NS.SetByPath("enabled", ...)` then the echo | answers |
| `list` / `get` / `set` / `reset` | the library's schema CLI | answers |
| `resetall` | the confirmation popup, then the profile reset | answers |
| `debug` | `DebugVerb` (`diagnostics`, `on`, `off`), else the console toggle | answers |
| `diagnostics` | `NS.DebugLog:RunDiagnostics` | answers |
| `perf` | `NS.Perf.OnCommand` | answers |
| `version` | the library's version line | answers |

Under the `perf` hold alone, a feature verb answers "Not available during a performance capture."
(slash-commands-§7): the dispatcher refuses it before its handler runs, through the descriptor's
`isPerfHeld` (LibKa0s-Slash-1.0 minor 24), so `/sm lock` and `/sm unlock` write nothing during a
capture and `/sm hide` says why it did nothing. The disabled line wins when both holds are taken. On a library-absent load the host's minimal router answers, and `enable` /
`disable` still write through the schema's `writeThrough` list.
