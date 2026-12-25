# Forever probes — Ka0s Search Master

The WoW Forever client behaviors Search Master's code assumes but no one has measured in game
(documentation-§3, forever-quirks-§1). Each probe says what to run, what to read, and the safe
default the code ships until the answer lands. Run them on the WoW Forever client and record the
answer on the probe's `Result:` line with the date and the client build. These are the owner's to
run; an agent never fills a result. A result that contradicts the default becomes a finding in
[forever-quirks.md](forever-quirks.md)'s own section, and an answered probe stays here as its record.

## Auction house

**P-AH1. The auction deposit by length.** At an auction house, put a stackable item whose vendor
price you know (Search Master's tooltip shows it on the Vendor line) in the sell slot as a stack
of 20. Pick each length in turn, 2, 8 and 24 hours, and read the deposit the
house shows. Compare each with the vendor price of the stack times 5%, 20% and 60%, with at least
1 silver a listing. Repeat with one item worth at least 1 gold to the vendor, so the floor does not
hide the share.

*Safe default until it answers:* `core/Constants.lua`'s `AUCTION.DEPOSIT` (`{ [2] = 0.05, [8] = 0.20,
[24] = 0.60 }`, the Classic faction house's rule) and `AUCTION.MIN_DEPOSIT` (100 copper), at the
Auction duration setting's length (`auction.duration`, 8 hours by default), take the deposit off the auction price before the Auction or Vendor answer
(`modules/ItemSearchAuction.lua`). The addon never asks `GetAuctionDeposit`, which needs an item in
the sell slot. A different share is a change to those two constants.

Result:

## Quest log

**P-Q1. Which rung reads a quest's objectives (IR-IS-T2; closes IS-7's quest probe).** With a kill or
loot quest in your log, run `/dump C_QuestLog.GetQuestObjectives, GetQuestObjectiveInfo,
GetNumQuestLeaderBoards, GetQuestLogLeaderBoard` and `/dump C_QuestLog.GetQuestObjectives(<questID>)`,
then `/sm debug on` and hover the quest's creature: the console's "quest <id> objectives: N (<rung>)"
line names the rung that answered. Also `/dump C_QuestLog.ReadyForTurnIn, C_QuestLog.IsComplete,
GetQuestLogTitle` and which answers true for a finished quest (`Compat.QuestReady`). Smoke NS-TIP-15
walks it.

*Safe default until it answers:* `Compat.QuestObjectives` (`core/CompatSearch.lua`) tries
`C_QuestLog.GetQuestObjectives`, then `GetQuestObjectiveInfo` per slot, then the leader board's
"Name: a/b" text, each in pcall and IsSecret-guarded; with no rung answering, the creature tooltip's
quest row reads "<verb> · in your log" as before.

Result:

## Localized clients

**P-LOC1. The gathering nodes on a non-English client.** On a deDE or frFR WoW Forever client, hover
Copper Ore and Peacebloom (by their localized names) and open the window on each. Read the Gathered
from rows: whether the node names are English or localized, and whether the Skill column shows a
number (Mining 1, Herbalism 1) or a muted "?".

*Safe default until it answers:* the curated nodes (LibKa0s-Recipes-1.0's `GatherNode`, since
ItemSearch#8) are keyed by English node names. A node name
it does not know reads "?" for its skill, and the row is still listed and still files under its
profession (`modules/ItemSearchModel.lua`, `modules/ItemSearchCells.lua`). Smoke LOC-1 checks the
rest of a localized client.

Result:
