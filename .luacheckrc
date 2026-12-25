std = "lua51"
max_line_length = false
codes = true

-- Only vendored and frozen trees are out of scope; the test tree is linted (lint).
exclude_files = { "libs/", "docs/audits/", "docs/reviews/", "docs/revendor/", "_dev/", "tests/_kit/" }

globals = {
  "SearchMasterDB",                -- the SavedVariables write target
  "SearchMasterPerfDB",            -- the perf capture ring (core/PerfSetup.lua, performance-§5)
  "StaticPopupDialogs",          -- the reset confirmation (settings/General.lua)
  "BINDING_HEADER_SEARCHMASTER",   -- the key binding's category title (modules/Window.lua)
  "UISpecialFrames",             -- Escape closes the Search Master window (modules/Window.lua)
}

read_globals = {
  "_G", "LibStub",
  "CreateFrame", "CreateFont", "UIParent", "tinsert", "date", "time",
  "InCombatLockdown",
  "C_AddOns",
  "debugprofilestop",            -- the perf bracket's clock (performance-§2)
  "Settings", "StaticPopup_Show", "YES", "NO",
  -- Search Master's reads (core/Compat.lua, core/CompatSearch.lua) and the window and tooltip they feed
  "GameTooltip", "GameTooltipText", "TooltipDataProcessor", "Enum", "C_Timer", "GetTime",
  "STANDARD_TEXT_FONT", "ITEM_QUALITY_COLORS", "issecretvalue",
  "C_Item", "C_Map", "C_QuestLog", "C_SkillInfo", "C_Spell", "C_SpellBook", "C_TradeSkillUI",
  "C_MerchantFrame", "C_CurrencyInfo",
  "UnitRace", "UnitLevel", "UnitGUID", "UnitFactionGroup", "UnitClass",
  "GetInventoryItemID", "GetProfessions", "GetProfessionInfo", "IsSpellKnown", "IsPlayerSpell",
  "GetQuestLogTitle", "GetQuestLogIndexByID", "GetNumQuestLogEntries", "GetQuestObjectiveInfo",
  "GetNumQuestLeaderBoards", "GetQuestLogLeaderBoard", "GetBuildInfo", "GetCoinTextureString",
  "GetMouseFoci",                -- the Wowhead key's window-row and quest-log reads (core/CompatSearch.lua)
  "GetMerchantNumItems", "GetMerchantItemInfo", "GetMerchantItemID", "IsShiftKeyDown", "IsControlKeyDown", "IsAltKeyDown",
  "GetBindingKey", "GetBindingText", "GetBindingAction", "SetBinding", "SaveBindings", "GetCurrentBindingSet",
  "ChatFrameUtil", "ChatEdit_GetActiveWindow", "ChatEdit_InsertLink", "ChatFrame_OpenChat",
  -- the optional addons, each presence-guarded at its one read (core/CompatSearch.lua)
  "Auctionator", "TomTom",
}

-- The harness global is declared here, not in read_globals, so addon source cannot reach it (lint).
files["tests/"] = {
  globals = { "_G.IS_TEST", "_G.SearchMasterDB", "_G.SearchMasterPerfDB" },
}

-- Receivers a calling convention forces, ignored per file and never at the top level (lint):
-- NS:InitDB and NS:RunMigrations are colon methods with self unused, and the AceAddon callbacks
-- (addon:OnInitialize, addon:OnEnable) and the combat event method (addon:OnEnterCombat) are
-- called with self by AceAddon and AceEvent.
files["core/Database.lua"] = { ignore = { "212/self" } }
files["core/SearchMaster.lua"] = { ignore = { "212/self" } }
