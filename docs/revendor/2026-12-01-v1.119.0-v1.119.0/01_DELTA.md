Delta: LibKa0s v1.119.0 -> v1.119.0 (span: v1.119.0)

A back-fill span, written by `RV124-IS` (Step 3h of `/dev-copilot:wow-revendor-libka0s`) beside
`docs/revendor/2026-12-01-v1.124.0/`. The store's first bundle, `2026-11-28-v1.120.0`, records v1.120.0
and names v1.119.0 only as its base. v1.119.0 was vendored at the addon's birth and never had a
bundle of its own, so the audit's re-vendor walk reports it as unrecorded.

## The listing

The vendored walk (from the store's horizon, 2026-11-28; payload commits plus `CLAUDE.md` commits that
roll the provenance line, each read for the tag its `CLAUDE.md` names):

```
git log --since="2026-11-28 00:00" --format=%H -- libs/LibKa0s tests/_kit
git log --since="2026-11-28 00:00" --format=%H -- CLAUDE.md   # kept where the provenance line rolled
```

```
vendored: v1.119.0 v1.120.0
recorded: v1.120.0
unrecorded: v1.119.0
```

The commits that carry v1.119.0:

```
58e7d55 IS-C2: scaffold Ka0s Item Search (NEW_ADDON steps 1-5, 6a; Forever-only)
2d18b9a IS-C3.1: Item Search's code, the verdict seam and the model's suites
d6e0364 IS-F1: re-vendor LibKa0s branch HEAD
```

`d6e0364` took a pre-tag branch HEAD under the v1.119.0 line (the `2026-11-28-v1.120.0` bundle's
*Base* section). It is not a tag of its own.
