std = "lua51"
max_line_length = false
codes = true

-- Only vendored and frozen trees are out of scope; the test tree is linted (lint).
exclude_files = { "libs/", "docs/audits/", "docs/reviews/", "docs/revendor/", "_dev/", "tests/_kit/" }
ignore = { "212/self", "212/event" }

globals = {
  "ItemSearchDB",                -- the SavedVariables write target
  "ItemSearchPerfDB",            -- the perf capture ring (core/PerfSetup.lua, performance-§5)
  "StaticPopupDialogs",          -- the reset confirmation (settings/General.lua)
  "BINDING_HEADER_ITEMSEARCH",   -- the key binding's category title (modules/Window.lua)
  "UISpecialFrames",             -- Escape closes the Item Search window (modules/Window.lua)
}

read_globals = {
  "_G", "LibStub",
  "CreateFrame", "CreateFont", "UIParent", "tinsert", "date", "time",
  "InCombatLockdown",
  "C_AddOns",
  "debugprofilestop",            -- the perf bracket's clock (performance-§2)
  "Settings", "StaticPopup_Show", "YES", "NO",
  -- Item Search's reads (core/Compat.lua, core/CompatSearch.lua) and the window and tooltip they feed
  "GameTooltip", "GameTooltipText", "TooltipDataProcessor", "Enum", "C_Timer", "GetTime",
  "STANDARD_TEXT_FONT", "ITEM_QUALITY_COLORS", "RAID_CLASS_COLORS", "issecretvalue",
  "C_Item", "C_ClassColor", "C_Map", "C_QuestLog", "C_SkillInfo", "C_SpellBook", "C_TradeSkillUI",
  "C_MerchantFrame", "C_CurrencyInfo",
  "UnitRace", "UnitLevel", "UnitGUID", "UnitFactionGroup", "UnitClass",
  "GetInventoryItemID", "GetProfessions", "GetProfessionInfo", "IsSpellKnown", "IsPlayerSpell",
  "GetQuestLogTitle", "GetQuestLogIndexByID", "GetBuildInfo", "GetCoinTextureString",
  "GetMerchantNumItems", "GetMerchantItemInfo", "GetMerchantItemID", "IsShiftKeyDown",
  "GetBindingKey", "GetBindingText", "GetBindingAction", "SetBinding", "SaveBindings", "GetCurrentBindingSet",
  "ChatFrameUtil", "ChatEdit_GetActiveWindow", "ChatEdit_InsertLink", "ChatFrame_OpenChat",
  -- the optional addons, each presence-guarded at its one read (core/CompatSearch.lua)
  "Auctionator", "TomTom",
}

-- The harness global is declared here, not in read_globals, so addon source cannot reach it (lint).
files["tests/"] = {
  globals = { "_G.IS_TEST", "_G.ItemSearchDB", "_G.ItemSearchPerfDB" },
}
