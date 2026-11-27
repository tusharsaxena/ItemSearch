# Ka0s Item Search

![WoW](https://img.shields.io/badge/WoW-Forever_1.60.1-purple)
![License](https://img.shields.io/badge/License-MIT-orange)
![Standard](https://img.shields.io/badge/Ka0s-WoW_Addon_Standard-yellow)
![Tests](https://img.shields.io/badge/Tests-131%2F131_passing-green)

WoW Forever only. It reads its item, drop and quest data from the ForeverDB addon, which exists only on WoW Forever, so there is nothing for it to read on Retail.

Ka0s Item Search looks up any item for you: where it drops, how it is crafted or gathered, who sells it, what it fetches at a vendor or on the auction house, and whether it would be an upgrade for your character. It used to be a part of Ka0s Drop Watcher and now stands on its own, so you don't need Drop Watcher installed to use it.

This first build is only the frame: the window, test mode, skins, settings, the minimap button and a key binding. The search, the tooltip badge and the upgrade verdict are being moved over from Drop Watcher next. Settings live under the game's Settings, AddOns, Ka0s Item Search, and `/is` (or `/itemsearch`) opens them.

## Usage

Type `/is toggle` to open or close the Item Search window. You can also bind a key to it: open the game's Options, then Keybindings, and look under Ka0s Item Search, or use the Keybindings tab on Item Search's own General page. There is no key bound until you pick one. Or use the minimap button. Left-click opens the settings; right-click gives you a small menu with Enabled, Locked, Test mode and Show window.

Drag the window anywhere. It remembers the spot. The lock mark at the top right stops it moving; click it again to free it. `/is lock` and `/is unlock` do the same, and so does Lock frame on the General page. Next to the lock are the settings mark, which opens this addon's settings, and the close mark. Escape closes the window too.

Test mode fills the window with sample content, which is handy for placing it before you have anything real to show. Turn it on with `/is test`, the Test mode checkbox on the General page, or the minimap menu. An amber band under the title says you are looking at sample content, and entering combat turns test mode off.

`/is skin` opens the skin picker. While it is up the window shows in test mode, so you can see each skin on it as you hover or select one; Apply saves your pick, and closing without it puts everything back.

For every setting, open Settings, AddOns, Ka0s Item Search; `/is help` lists the slash commands.

## How it works

- Item Search keeps its own settings, separate from every other addon. Nothing is copied over from Drop Watcher, so you start fresh.
- The window only draws when you open it or switch test mode, and the addon watches no game event apart from entering combat, which ends test mode.
- When you disable the addon (`/is disable`, or Enabled in the minimap menu), it stops completely: the window closes and nothing runs until you enable it again with `/is enable`.

## FAQ

| Question | Answer |
|---|---|
| Does it work on Retail? | No. It reads ForeverDB, which only exists on WoW Forever, so the game does not list it on Retail. |
| Do I need Drop Watcher? | No. Item Search is its own addon now and runs without it. |
| Will my Item Search settings from Drop Watcher carry over? | No. Item Search keeps its own settings and starts fresh. |
| Why is the window empty? | This build is the frame only. The search arrives in the next builds; `/is test` shows sample content meanwhile. |

## Troubleshooting

| Symptom | Fix |
|---|---|
| The window won't move | It is locked. Click the lock mark at its top right, or type `/is unlock`. |
| The key does nothing | No key is bound by default. Bind one under Options, Keybindings, Ka0s Item Search. |
| Every command says the addon is disabled | Type `/is enable`. |
| The minimap button is gone | Tick Minimap button on the General page. |
| Something looks wrong and I want to report it | Follow [Reporting a bug](#reporting-a-bug) below. |

## Reporting a bug

- Type `/is debug on` and reproduce the bug.
- Type `/is diagnostics`.
- If the debug window isn't open, open it with `/is debug`. Press **Copy**, copy the entire output, and include it with your bug report.

The report is added after the debug trace in the same window, so one copy carries both.

## Issues and feature requests

Ideas and problems go on the GitHub issues page, https://github.com/tusharsaxena/ItemSearch/issues. That list is what the work gets planned from, so please file there rather than in comments.

## Version History

| Version | Date | Highlights |
|---|---|---|
| 0.1.0 | unreleased | - Ka0s Item Search's first build: the Item Search window with test mode, skins, the settings panel, the minimap button and a key binding |

## Credits

- Icons from [Open Iconic](https://github.com/iconic/open-iconic) by Waybury, MIT license.
