local aliases = {enGB="enUS", esMX="esES"}
function sdm_LocaleCode()
    local code = GetLocale and GetLocale() or "enUS"
    code = aliases[code] or code
    return SDM_Locales[code] and code or "enUS"
end
function sdm_L(key, ...)
    local locale = SDM_Locales[sdm_LocaleCode()] or {}
    local value = locale[key] or (SDM_Locales.enUS and SDM_Locales.enUS[key]) or key
    if select("#", ...) > 0 then return string.format(value, ...) end
    return value
end
local bindings = {
    {"sdm_mainFrameTitle","Super Duper Macro"},
    {"sdm_mainFrame_newButton","New"},
    {"sdm_mainFrame_sendReceiveButton","Send/Receive"},
    {"sdm_mainFrame_typeFilterDropdown_Text","Filters:"},
    {"sdm_mainFrame_collapseAllButton_text","All"},
    {"sdm_mainFrame_saveButton","Save"},
    {"sdm_mainFrame_deleteButton","Delete"},
    {"sdm_mainFrame_getLinkButton","Usage..."},
    {"sdm_mainFrame_changeIconButton","Change Name/Icon"},
    {"sdm_mainFrame_newFolderButton","New Folder"},
    {"sdm_mainFrame_linkToMacroFrame","Standard Macros"},
    {"sdm_mainFrame_aboutButton","About SDM"},
    {"sdm_newFrame_buttonRadio_Text","Button Macro"},
    {"sdm_newFrame_floatingRadio_Text","Floating Macro"},
    {"sdm_newFrame_scriptRadio_Text","Script"},
    {"sdm_newFrame_globalRadio_Text","Global"},
    {"sdm_newFrame_charspecRadio_Text","Character-specific"},
    {"sdm_newFrame_input_Text","Name: "},
    {"sdm_newFrame_createButton","Create"},
    {"sdm_newFrame_cancelButton","Cancel"},
    {"sdm_newFolderFrame_explanationText","Alt-click on a folder in the list for options and instructions."},
    {"sdm_newFolderFrame_input_Text","Name: "},
    {"sdm_newFolderFrame_createButton","Create"},
    {"sdm_newFolderFrame_cancelButton","Cancel"},
    {"sdm_changeIconFrame_input_Text","Name: "},
    {"sdm_sendReceiveFrame_sendInstructionText","Send currently selected macro to waiting targets:"},
    {"sdm_sendReceiveFrame_receiveInstructionText","Await a macro from a player:"},
    {"sdm_sendReceiveFrame_sendPartyRadio_Text","Party"},
    {"sdm_sendReceiveFrame_sendRaidRadio_Text","Raid"},
    {"sdm_sendReceiveFrame_sendBattlegroundRadio_Text","Battleground"},
    {"sdm_sendReceiveFrame_sendGuildRadio_Text","Guild"},
    {"sdm_sendReceiveFrame_sendTargetRadio_Text","Your current target"},
    {"sdm_sendReceiveFrame_sendArbitraryRadio_Text","A specific character:"},
    {"sdm_sendReceiveFrame_sendButton","Send"},
    {"sdm_sendReceiveFrame_cancelSendButton","Cancel"},
    {"sdm_sendReceiveFrame_receiveTargetRadio_Text","Your current target"},
    {"sdm_sendReceiveFrame_receiveArbitraryRadio_Text","A specific character:"},
    {"sdm_sendReceiveFrame_receiveButton","Receive"},
    {"sdm_sendReceiveFrame_cancelReceiveButton","Cancel"},
}
function sdm_LocalizeUI()
    for _, entry in ipairs(bindings) do
        local widget = _G[entry[1]]
        if widget and widget.SetText then widget:SetText(sdm_L(entry[2])) end
    end
end
function sdm_LocaleCoverage(locale)
    locale = aliases[locale] or locale
    local t = SDM_Locales[locale] or {}
    local total, translated = 0, 0
    for key in pairs(SDM_Locales.enUS) do total=total+1; if t[key] then translated=translated+1 end end
    return translated, total
end
SDM_TEXT_1 = sdm_L("New")
SDM_TEXT_2 = sdm_L("Send/Receive")
SDM_TEXT_3 = sdm_L("Filters:")
SDM_TEXT_4 = sdm_L("All")
SDM_TEXT_5 = sdm_L("Save")
SDM_TEXT_6 = sdm_L("Delete")
SDM_TEXT_7 = sdm_L("Usage...")
SDM_TEXT_8 = sdm_L("Change Name/Icon")
SDM_TEXT_9 = sdm_L("New Folder")
SDM_TEXT_10 = sdm_L("Standard Macros")
SDM_TEXT_11 = sdm_L("About SDM")
SDM_TEXT_12 = sdm_L("Button Macro")
SDM_TEXT_13 = sdm_L("Floating Macro")
SDM_TEXT_14 = sdm_L("Script")
SDM_TEXT_15 = sdm_L("Global")
SDM_TEXT_16 = sdm_L("Character-specific")
SDM_TEXT_17 = sdm_L("Name: ")
SDM_TEXT_18 = sdm_L("Create")
SDM_TEXT_19 = sdm_L("Cancel")
SDM_TEXT_20 = sdm_L("Alt-click on a folder in the list for options and instructions.")
SDM_TEXT_21 = sdm_L("Send currently selected macro to waiting targets:")
SDM_TEXT_22 = sdm_L("Await a macro from a player:")
SDM_TEXT_23 = sdm_L("Party")
SDM_TEXT_24 = sdm_L("Raid")
SDM_TEXT_25 = sdm_L("Battleground")
SDM_TEXT_26 = sdm_L("Guild")
SDM_TEXT_27 = sdm_L("Your current target")
SDM_TEXT_28 = sdm_L("A specific character:")
SDM_TEXT_29 = sdm_L("Send")
SDM_TEXT_30 = sdm_L("Receive")
SDM_TEXT_58 = sdm_L("Super Duper Macro")
