Delta: LibKa0s v1.140.0 -> v1.140.1

Item LN-RV2-ItemSearch of Ka0sAddonsCommonTasks `docs/2026-12-23-LOAD_NOTICES/`: the re-vendor that
carries LN-LK-02 into Item Search. That item is the owner's follow-up of 2026-12-23 ("change the
indexing message to just the done message to reduce clutter and spam"). This is a non-interactive run:
no adoption interview was held and no issue was filed. The run is on the branch
`fix/2026-12-23-is-icon-edge`, whose history holds `LN-AD-ItemSearch`.

## Step 0: the newest bundle's base

`docs/revendor/2026-12-23-v1.140.0/01_DELTA.md` line 1 states `v1.139.1 -> v1.140.0`, and the
provenance line at the parent of the v1.140.0 re-vendor named v1.139.1. Result: `ok`, so no base
correction is needed. The check was run for this addon only.

## 3a. Claimed version, and the base

    grep -n '[Bb]undles' CLAUDE.md
    -> 47: Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.140.0 (MIT).

Before the copy, `diff -rq --strip-trailing-cr` against `git archive v1.140.1 LibKa0s testkit` showed
`Stepper.lua` differ, plus `media/sounds/callout` only in the tag (never shipped, because there is no
`LibKa0s sounds:` line). Base: **v1.140.0**.

    git -C ../LibKa0s log --oneline v1.140.0..v1.140.1
    -> 7f201247 LN-LK-REC2: v1.140.1's release record (...)
       b5490300 LN-LK-REL2: v1.140.1
       3283712e LN-LK-02: the load-time notice is the end line alone (Stepper 3)
    git -C ../LibKa0s diff --stat v1.140.0 v1.140.1 -- LibKa0s testkit
    -> LibKa0s/Stepper.lua | 69 ++++------- (1 file changed, 21 insertions, 48 deletions)

The tag is local only: `git ls-remote --tags origin v1.140.1` prints nothing, and v1.140.1 is a new tag
rather than a moved one. That makes this a re-vendor, not a refresh.

## 3b. Actual version

Before the copy, the vendored minors were v1.140.0's (Stepper 2). The provenance line and the bytes
agreed.

## 3c. Per-file minor delta

| File | old | new |
|---|---|---|
| Stepper.lua | `LibKa0s-Stepper-1.0`, 2 | `LibKa0s-Stepper-1.0`, 3 |
| every other file in `LibKa0s.xml` | unchanged | unchanged |

No cross-major skew.

## 3d. Diffs

After the copy, before the prune, `diff -rq --strip-trailing-cr` showed no content difference for
either payload. After the prune, the only remaining lines were `Only in <tag>/media/sounds/callout`.

## 3e. Consumption map

Stepper is looked up by `core/AnnounceSetup.lua` (the Announce host) and by `modules/NPCSearch.lua` /
`modules/ItemSearch.lua` (steppers and the idle queue). The map is unchanged from v1.140.0.

## 3f. Kit revision

`Kit.VERSION = 81` on both sides, and the testkit is byte-identical between the two tags. The pairing
rule is satisfied, because both payloads were copied whole.

## 3g. Contract delta

Stepper 2 -> 3 (`docs/api/Stepper/version-2-docs.md:13-15`, which is now Superseded, and its
"Moving to version 3" section at line 310; `version-3-docs.md:19`, "What changed at this version: the
end line alone"). The announcer prints only `Indexing done: ...`, never `Indexing: ...`.
`ANNOUNCE_STRINGS.ANNOUNCE_START` and the next-frame flush are removed, and the member list is the same
as in members-2. Item Search supplies no `ANNOUNCE_START` locale key, so no host code changes.

**Blockers:** none in host code. The delta does break one pin, which is re-pinned in this commit:
`tests/test_announce.lua`'s idle recipe build case expected one start line (`starts == 1`, loop break at
`#lines >= 2`). It now expects none (`starts == 0`, break at `>= 1`), with `dones == 1` kept, and the
case is renamed to "prints one end line and no start line". The documents that named a start line now
say "one end line": the settings tooltip (`settings/General.lua`, `locales/enUS.lua`),
`docs/settings-panel.md:43`, smoke row DIAG-7 (`docs/smoke-tests.md:1582`), and the
`core/AnnounceSetup.lua` / `tests/run.lua` minor comments. The setting itself is unchanged.

## 3h. Unrecorded vendored tags

None. Every tag vendored since the store's horizon has a bundle.

## 3i. Icon declaration

`LibKa0s icons: all (icon browser).` (CLAUDE.md:48) and `LibKa0s forever: yes.` are kept. The prune
removed the 362 callout sound files the copy brought back and no icons.

## 3j. Whole-icon-folder tests

None new.
