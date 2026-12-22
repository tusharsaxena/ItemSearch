Delta: LibKa0s v1.139.0 -> v1.139.1

Item FU-RV2-ItemSearch of Ka0sAddonsCommonTasks `docs/2026-12-22-IR_FOLLOWUPS/`: the re-vendor that
carries FU-LK-SBLOOP (the search box's re-fire loop, from the owner's Forever debug log of 2026-12-22)
into Item Search. A non-interactive run: no interview, no issue filed.

## Step 0: the newest bundle's base

`docs/revendor/2026-12-22-v1.139.0/01_DELTA.md` line 1 states `v1.138.0 -> v1.139.0`; the provenance
line at the parent of the v1.139.0 re-vendor (`41148a0`) named v1.138.0. Result: `ok`. No base
correction.

## 3a. Claimed version, and the base

    grep -n '[Bb]undles' CLAUDE.md
    -> 47: Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.139.0 (MIT).

The last payload commit is `41148a0` (FU-RV-ItemSearch: re-vendor LibKa0s v1.139.0), and its CLAUDE.md
names v1.139.0. Before the copy `diff -rq` against `git archive v1.139.0 LibKa0s testkit` was clean
apart from `media/sounds` (never shipped: no `LibKa0s sounds:` line). Base: **v1.139.0**.

    git -C ../LibKa0s log --oneline v1.139.0..v1.139.1
    -> b3686ebf FU-LK-REL2: v1.139.1's release record (...)
       a8a57746 FU-LK-REL2: v1.139.1
       e6dda225 FU-LK-SBLOOP: the search box never re-fires itself (WidgetsSearchBox 2)
    diff -rq <v1.139.0 extract> <v1.139.1 extract>   # LibKa0s and testkit
    -> LibKa0s/WidgetsSearchBox.lua differ          (nothing else)

The tag is local only (`v1.139.1`, tag object `eeb299d4`, commit `b3686ebf`; not pushed).

## 3b. Actual version

The vendored minors before the copy were v1.139.0's (WidgetsSearchBox 1). Line and bytes agreed.

## 3c. Per-file minor delta

| File | old | new |
|---|---|---|
| `WidgetsSearchBox.lua` | `SEARCH_MINOR = 1` | `SEARCH_MINOR = 2` |

Every other file in `LibKa0s.xml` and `LibKa0sForever.xml` is byte-identical. No cross-major skew. The
Widgets key moves to 35.4.9.19.3.8.9.9.8.2.3.1.1.2.1.1.2.2.

## 3d. Diffs

After the copy, `diff -rq --strip-trailing-cr` of both payloads against the extract: empty. After the
prune the only difference is `media/sounds` (362 files removed, none declared). Icons: `all (icon
browser)`, nothing pruned.

## 3e. Consumption

Item Search builds one `W.SearchBox` (`modules/ItemSearchWindow.lua` `buildSearch`, `debounce = 0`,
`onChange` -> `ISW.SetQuery` / `ISW.Emptied`). This is the box the owner's log showed re-firing once
a frame.

## 3f. Kit revision

81 at both tags; the payloads move together.

## 3g. Contract delta

`docs/api/Widgets/version-35.4.9.19.3.8.9.9.8.2.3.1.1.2.1.1.2.2-docs.md`, *What changed at this
version*: a change that is not typed and carries the text the box already held is inert (a host's
`SetText` of the same text it last handed `onChange` no longer re-runs it). Item Search's three
`searchBox:SetText` sites (`ItemSearchWindow.lua` `/is <text>`, `ItemSearchWindowSearch.lua`
`ShowTestSet` and `Clear`) each apply their own search after the call (`ISW.SearchNow`,
`ISW.Emptied`), so none depends on the box re-firing. **Blockers: none.**

## 3h. Unrecorded tags

None: every tag the addon vendored has a bundle.

## 3i / 3j. Declarations and whole-folder tests

`LibKa0s icons: all (icon browser).` and `LibKa0s forever: yes.` kept. No suite pins `WidgetsSearchBox`
or assumes the whole icon folder (`grep -rn WidgetsSearchBox tests` outside `_kit`: nothing).
