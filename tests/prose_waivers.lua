-- tests/prose_waivers.lua — what the kit's US-English gate MUST NOT correct here.
--
-- Read by `tests/_kit/test_prose.lua` (localization-5). Per FILE and per WORD, never per file alone:
-- a whole-file waiver hides every OTHER British spelling in a file this repo edits often. Every
-- entry carries its reason.

return {
    waived = {
        -- GAME DATA. C_QuestLog.GetQuestObjectives answers each objective's count done under
        -- Blizzard's own field name, `num` .. "Fulfilled" (IR-IS-T2, Compat.QuestObjectives); the read
        -- and the doubles that stand in for it must spell the field as the client does.
        ["core/CompatSearch.lua"] = { fulfil = true },
        ["tests/test_item_search.lua"] = { fulfil = true },
        ["tests/test_npc_search_tip.lua"] = { fulfil = true },
        ["tests/test_npc_search_inlog.lua"] = { fulfil = true },
    },
}
