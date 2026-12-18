# Candidates: LibKa0s v1.135.0 -> v1.136.0

Source: the `## v1.136.0 — 2026-12-18` block of the tag's `CHANGELOG.md` and
`docs/api/ForeverDB/version-7.1-docs.md`.

## A. Delivered on the copy (no host change)

- None visible to the player. ForeverDB minor 7 moves no answer.

## B. Host change required

- **B1. The creature lookups (ForeverDBCreatures 1, key 7.1).** `DropsOf`, `SkinsInto`, `VendorItems`,
  `QuestsOf`, `SearchNPCs`, `SearchQuests`, `Services`, `Rare`, `Money`, `ItemPrice`, `Trains`,
  `QuestInfo`, `PrepareIndexes`, `IndexStatus`. They are the data NPC Search (ItemSearch#10) is built on: the
  creature model, the NPC tooltip and the NPC window's search.
