-- Super Duper Macro: original author hypehuman. WotLK maintenance by El Mapache Warmane.
-- Keep existing SavedVariables, macro IDs and /click names compatible.
local appliedMacros = {}
local generatedFrames = {}
local reservedIDs = {}
local titleHint

function sdm_SlashHandler(command)
	if command=="" then
		if sdm_mainFrame:IsShown() then
			sdm_Quit()
		else
			sdm_mainFrame:Show()
		end
	elseif command:lower()=="test" then
		sdm_RunDiagnostics()
	elseif command:lower()=="check" then
		sdm_CheckEditor()
	elseif command:lower()=="report" then
		sdm_OpenReport()
	elseif command:lower()=="tools" and sdm_OpenTools then
        sdm_OpenTools()
    elseif command:lower()=="preview" and sdm_OpenPreview then
        sdm_OpenPreview()
    elseif command:lower()=="errors" and sdm_OpenTools then
        sdm_OpenTools()
    elseif command:sub(1,4):lower()=="run " then
		sdm_RunScript(command:sub(5))
	else
	  print("SDM: " .. sdm_L("Unrecognized command: %s", command))
	end
end

-- Secure operations are only performed outside combat. The queue contains closures,
-- not executable strings assembled from player-supplied text.
function sdm_MakeMacroFrame(name, text)
    if InCombatLockdown() then return false end
    if #text > 1023 then return false end
    local frame = _G[name] or CreateFrame("Button", name, nil, "SecureActionButtonTemplate")
    frame:SetAttribute("type", "macro")
    frame:SetAttribute("macrotext", text)
    return true
end

local function DisableMacroFrame(name)
    local frame = _G[name]
    if frame then
        frame:SetAttribute("type", nil)
        frame:SetAttribute("macrotext", nil)
    end
end

function sdm_MakeBlizzardMacro(ID, name, icon, text, perCharacter)
    if InCombatLockdown() then return false end
    local index, conflict = sdm_GetMacroIndex(ID, perCharacter)
    local prior=appliedMacros[ID]
    if conflict or (index and prior and prior.body and GetMacroBody(index)~=prior.body)
        or (index and not prior and GetMacroInfo(index)~=name and GetMacroBody(index)~=text) then
        print("SDM: "..sdm_L("Conflicting native macro. No native changes made."))
        return false
    end
    if index then
        EditMacro(index, name, icon, text, 1, perCharacter)
    else
        if GetMacroInfo(perCharacter and 54 or 36) then
            print("SDM: " .. sdm_L("No free Blizzard macro slot for %s. Your SDM entry is preserved.", name))
            return false
        end
        if not CreateMacro(name, icon or 1, text, perCharacter, 1) then
            print("SDM: " .. sdm_L("Could not create the Blizzard macro for %s.", name))
            return false
        end
    end
    -- EditMacro can reorder native slots. Verify the actual body before
    -- replacing secure frames or announcing a new applied revision.
    local written=sdm_GetMacroIndex(ID,perCharacter)
    if not written or GetMacroBody(written)~=text then
        print("SDM: "..sdm_L("Could not create the Blizzard macro for %s.",name))
        return false
    end
    return true
end

function sdm_GetSdmID(macroIndex)
    if type(macroIndex) ~= "number" or macroIndex < 1 or macroIndex > 54 then return nil end
    local body = GetMacroBody(macroIndex)
    if not body or body:sub(1, 4) ~= "#sdm" then return nil end
    local nl = body:find("\n", 5, true)
    local token = nl and body:sub(5, nl - 1) or body:sub(5)
    -- The legacy ID alphabet is retained, including its non-printable bytes.
    if token == "" or #token > 6 then return nil end
    local id = sdm_charsToNum(token)
    if id and sdm_numToChars(id) == token then return id end
end

function sdm_GetMacroIndex(sdmID, perCharacter)
    if sdmID == nil then return nil end
    local entry = sdm_macros and sdm_macros[sdmID]
    if perCharacter == nil and entry then perCharacter = entry.character ~= nil end
    local first, last = 1, 54
    if perCharacter == true then first = 37
    elseif perCharacter == false then last = 36 end
    local found
    for i = first, last do
        if sdm_GetSdmID(i) == sdmID then
            if found then return nil,true end
            found=i
        end
    end
    return found
end

function sdm_GetLinkText(nextName)
    return "/click [btn:5]"..nextName.." Button5;[btn:4]"..nextName.." Button4;[btn:3]"..nextName.." MiddleButton;[btn:2]"..nextName.." RightButton;"..nextName
end

local function NulLine(text)
    local pos=text:find("\000",1,true)
    if pos then
        local _,breaks=text:sub(1,pos-1):gsub("\r\n","\n"):gsub("[\r\n]","")
        return breaks+1
    end
end
function sdm_ValidateMacroText(kind, text)
    if type(text) ~= "string" then return false, sdm_L("Invalid macro text."), "invalid_text" end
    if kind ~= "b" and kind ~= "f" then return true end
    local nul=NulLine(text)
    if nul then return false, sdm_L("Macro text contains a NUL byte."), "nul_byte", nul end
    local lineNumber = 0
    for line in (text:gsub("\r\n", "\n"):gsub("\r", "\n") .. "\n"):gmatch("([^\n]*)\n") do
        lineNumber = lineNumber + 1
        if #line > 1023 then
            return false, sdm_L("Line %d is %d bytes; maximum is 1023. Split commands across lines (not a single castsequence).", lineNumber, #line), "line_too_long", lineNumber
        end
    end
    return true
end


-- Lengths follow the compiler's newline normalization. UTF-8 characters are
-- counted as code points (not grapheme clusters), while the limit is bytes.
function sdm_TextStats(text)
    text = type(text) == "string" and text or ""
    local stats = {bytes = #text, chars = #(text:gsub("[\128-\191]", "")), longest = 0, line = 1}
    local lineNumber = 0
    for line in (text:gsub("\r\n", "\n"):gsub("\r", "\n") .. "\n"):gmatch("([^\n]*)\n") do
        lineNumber = lineNumber + 1
        if #line > stats.longest then stats.longest, stats.line = #line, lineNumber end
    end
    stats.remaining = 1023 - stats.longest
    return stats
end

-- A script is compiled, never executed, to catch syntax errors before saving.
-- Do not reject valid custom commands/spells merely because SDM does not know
-- them: the client and other addons can define additional slash commands.
function sdm_CheckDraft(kind, text)
    local ok, err, code, line = sdm_ValidateMacroText(kind, text)
    if not ok then return false, err, code, line end
    if kind == "s" then
        local nul=NulLine(text)
        if nul then return false, sdm_L("Script contains a NUL byte."), "nul_byte", nul end
        if text:byte(1) == 27 then return false, sdm_L("Binary Lua chunks are not supported."), "binary_lua", 1 end
        local compiler = loadstring
        -- load accepts text only in Lua 5.2+, used by the offline harness.
        if not compiler and _VERSION ~= "Lua 5.1" then compiler = load end
        if type(compiler) ~= "function" then return true, sdm_L("Lua syntax check is unavailable on this client."), "syntax_unavailable" end
        local called, chunk, message = pcall(compiler, text, "SDM Script")
        if not called then return false, sdm_L("Lua syntax check failed: %s", tostring(chunk)), "lua_syntax" end
        if not chunk then return false, sdm_L("Lua syntax error: %s", tostring(message)), "lua_syntax", tonumber(tostring(message):match(":(%d+):")) end
    end
    return true, nil, "ok"
end

-- Build every frame before changing any secure attributes. A line is never
-- truncated, duplicated, or split. Link layers keep the original nesting model.
local function BuildHiddenFrames(plan, root, lines, layer)
    local chunks, chunk = {}, ""
    for _, line in ipairs(lines) do
        local candidate = chunk == "" and line or chunk .. "\n" .. line
        if #candidate > 1023 then
            assert(chunk ~= "", "oversized macro line")
            chunks[#chunks + 1] = chunk
            chunk = line
        else
            chunk = candidate
        end
    end
    chunks[#chunks + 1] = chunk
    if #chunks == 1 then
        plan[#plan + 1] = {name = root, text = chunks[1]}
        return
    end
    local links = {}
    for i, value in ipairs(chunks) do
        local name = root .. "_" .. layer .. "_" .. i
        plan[#plan + 1] = {name = name, text = value}
        links[#links + 1] = sdm_GetLinkText(name)
    end
    BuildHiddenFrames(plan, root, links, layer + 1)
end

function sdm_BuildMacroPlan(kind, id, text)
    local ok, err = sdm_ValidateMacroText(kind, text)
    if not ok then return nil, err end
    local lines, plan = {}, {}
    if kind == "b" then lines[1] = "#sdm" .. sdm_numToChars(id) end
    for line in text:gmatch("[^\r\n]+") do lines[#lines + 1] = line end
    local body = table.concat(lines, "\n")
    local limit = kind == "b" and 255 or 1023
    if #body <= limit then return body, plan, false end
    local root = "sdh" .. sdm_numToChars(id)
    local link = sdm_GetLinkText(root)
    local prefix, tail, overflow = "", {}, false
    for _, line in ipairs(lines) do
        local candidate = prefix == "" and line or prefix .. "\n" .. line
        if not overflow and #candidate + 1 + #link <= limit then
            prefix = candidate
        else
            overflow = true
            tail[#tail + 1] = line
        end
    end
    BuildHiddenFrames(plan, root, tail, 1)
    return (prefix == "" and link or prefix .. "\n" .. link), plan, true
end

function sdm_SetUpMacro(mTab)
    if not mTab or (mTab.type ~= "b" and mTab.type ~= "f") or not sdm_UsedByThisChar(mTab) then return false end
    if InCombatLockdown() then
        -- Multiple saves can be queued. Apply only the still-existing entry,
        -- using its latest contents once combat actually ends.
        return sdm_QueueMacroSetup(mTab)
    end
    local body, plan, extended = sdm_BuildMacroPlan(mTab.type, mTab.ID, mTab.text)
    if not body then print("SDM: " .. mTab.name .. ": " .. plan); return false end
    local id = mTab.ID
    local name = "sd" .. mTab.type .. "_" .. mTab.name
    -- Create the visible Blizzard slot first; do not discard a saved macro if full.
    if mTab.type == "b" and not sdm_MakeBlizzardMacro(id, mTab.buttonName or mTab.name, mTab.icon, body, mTab.character ~= nil) then return false end
    local fresh = {}
    for _, data in ipairs(plan) do
        sdm_MakeMacroFrame(data.name, data.text)
        fresh[data.name] = true
    end
    sdm_MakeMacroFrame(name, body)
    fresh[name] = true
    for oldName in pairs(generatedFrames[id] or {}) do
        if not fresh[oldName] then DisableMacroFrame(oldName) end
    end
    generatedFrames[id] = fresh
    appliedMacros[id] = {body = body, type = mTab.type, text = mTab.text, icon = mTab.icon, extended = extended, ID = id, perCharacter = mTab.character ~= nil}
    return true
end

local pendingSetups = {}
function sdm_QueueMacroSetup(mTab)
    if pendingSetups[mTab] then return true end
    pendingSetups[mTab] = true
    return sdm_DoOrQueue(function()
        pendingSetups[mTab] = nil
        if sdm_macros[mTab.ID] == mTab then return sdm_SetUpMacro(mTab) end
    end)
end

function sdm_GetAppliedMacro(id)
    return appliedMacros[id]
end

function sdm_RemoveMacroFrames(mTab)
    local id, kind, perCharacter = mTab.ID, mTab.type, mTab.character ~= nil
    local applied=appliedMacros[id]
    local expected=kind=="b" and (applied and applied.body or sdm_BuildMacroPlan(kind,id,mTab.text))
    reservedIDs[id] = true
    return sdm_DoOrQueue(function()
        for frameName in pairs(generatedFrames[id] or {}) do DisableMacroFrame(frameName) end
        generatedFrames[id], appliedMacros[id] = nil, nil
        if kind == "b" then
            local index,conflict = sdm_GetMacroIndex(id, perCharacter)
            if index and GetMacroBody(index)==expected then DeleteMacro(index)
            elseif index or conflict then print("SDM: "..sdm_L("Conflicting native macro. No native changes made.")) end
        end
        reservedIDs[id] = nil
    end)
end

local function RunBasicChecks()
    return pcall(function()
        for _, id in ipairs({0, 1, 53, 255, 1000, 100000}) do assert(sdm_charsToNum(sdm_numToChars(id)) == id) end
        local body, plan = sdm_BuildMacroPlan("b", 0, "#showtooltip\n" .. string.rep("a", 1023) .. "\n/use 10")
        assert(body and #body <= 255 and #plan > 0)
        for _, data in ipairs(plan) do assert(#data.text <= 1023 and data.text:sub(1, 1) ~= "\n") end
        assert(not sdm_BuildMacroPlan("b", 0, string.rep("a", 1024)))
    end)
end
function sdm_RunDiagnostics()
    local ok, err = RunBasicChecks()
    print("SDM " .. tostring(sdm_version or sdm_qian) .. " RC5" .. (ok and ": " .. sdm_L("Basic self-test passed (ID encoding and macro lengths).") or ": " .. sdm_L("Check failed: %s", tostring(err))))
    return ok, err
end
function sdm_Query(channel, target)
    -- Retained as a compatibility no-op. No automatic version broadcasts.
end
function sdm_SendMacro(mTab, chan, tar)
	if not mTab or mTab.type == "c" or type(mTab.text) ~= "string" or not chan then return end
	if #mTab.text > 1048576 or #mTab.name > 1024 then print("SDM: " .. sdm_L("Entry is too large to share.")); return end
	if sdm_sending then
		print("SDM: " .. sdm_L("You are already sending something."))
		return
	end
	local perCharacter=nil
	--make the string that will be split up and sent.  It consists of a bunch of values separated by commas.  They are, in order: the version the sender is running, the minimum version the receiver must have, the type of macro, the index of the icon, the perCharacter status ("<table value>" or "nil"), the length of the name, the length of the text, the name, and the text.  There is no comma between the name and the text.
	local textToSend = sdm_qian..","..sdm_minVersion..","..mTab.type..","..tostring(mTab.icon)..","..tostring(mTab.character)..","..mTab.name:len()..","..mTab.text:len()..","..mTab.name..mTab.text
	local pref = "Super Duper Macro send1" -- if the prefix ends in "send1", it's the first line.  If it ends in "send2", it's any line after the first.
	local lineLen = 254 - pref:len()
	local linesToSend={}
	local pos = 1
	while pos <= textToSend:len() do
		table.insert(linesToSend, textToSend:sub(pos, pos+lineLen-1))
		pos = pos+lineLen
	end
	sdm_sending={
		i=1,
		lines = linesToSend,
		numLines = getn(linesToSend),
		channel = chan,
		target = tar,
		prefix = pref
	}
	sdm_sendReceiveFrame_sendBar_statusBar:SetMinMaxValues(0, sdm_sending.numLines)
	sdm_sendReceiveFrame_sendBar_statusBar:SetValue(0)
	sdm_sendReceiveFrame_sendBar_statusBar_text:SetText("|cffffccff"..sdm_L("Sending to %s", sdm_sending.target or sdm_sending.channel).."|r")
	sdm_sendReceiveFrame_cancelSendButton:Enable()
	sdm_sendReceiveFrame_sendButton:Disable()
	sdm_sendReceiveFrame_sendPartyRadio:Disable()
	sdm_sendReceiveFrame_sendRaidRadio:Disable()
	sdm_sendReceiveFrame_sendBattlegroundRadio:Disable()
	sdm_sendReceiveFrame_sendGuildRadio:Disable()
	sdm_sendReceiveFrame_sendTargetRadio:Disable()
	sdm_sendReceiveFrame_sendArbitraryRadio:Disable()
	sdm_sendReceiveFrame_sendInput:EnableMouse(nil)
	sdm_updateFrame:Show()
end
function sdm_OnUpdate(self, elapsed) --used for sending macros
	self.TimeSinceLastUpdate = self.TimeSinceLastUpdate + elapsed
	if self.TimeSinceLastUpdate > sdm_updateInterval then
		if sdm_sending.i == 2 then
			sdm_sending.prefix="Super Duper Macro send2"
		end
		SendAddonMessage(sdm_sending.prefix, sdm_sending.lines[sdm_sending.i], sdm_sending.channel, sdm_sending.target)
		sdm_sendReceiveFrame_sendBar_statusBar:SetValue(sdm_sending.i)
		sdm_sending.i = sdm_sending.i+1
		if sdm_sending.i>sdm_sending.numLines then
			sdm_EndSending("|cff44ff00"..sdm_L("Sent to %s", sdm_sending.target or sdm_sending.channel).."|r")
		end
		self.TimeSinceLastUpdate = 0
	end
end
function sdm_EndSending(text)
	sdm_updateFrame:Hide()
	sdm_sendReceiveFrame_sendBar_statusBar_text:SetText(text)
	sdm_sending=nil
	sdm_sendReceiveFrame_cancelSendButton:Disable()
	if sdm_currentEdit and sdm_macros[sdm_currentEdit] and sdm_macros[sdm_currentEdit].type ~= "c" then
		sdm_sendReceiveFrame_sendButton:Enable()
	end
	sdm_sendReceiveFrame_sendPartyRadio:Enable()
	sdm_sendReceiveFrame_sendRaidRadio:Enable()
	sdm_sendReceiveFrame_sendBattlegroundRadio:Enable()
	sdm_sendReceiveFrame_sendGuildRadio:Enable()
	sdm_sendReceiveFrame_sendTargetRadio:Enable()
	sdm_sendReceiveFrame_sendArbitraryRadio:Enable()
	sdm_sendReceiveFrame_sendInput:EnableMouse(1)
end
function sdm_WaitForMacro(name)
	if sdm_receiving then
		print("SDM: " .. sdm_L("You are already receiving or waiting."))
		return
	end
	sdm_receiving = {playerName=name, first=true}
	sdm_sendReceiveFrame_receiveBar_statusBar:SetValue(0)
	sdm_sendReceiveFrame_receiveBar_statusBar_text:SetText("|cffffccff"..sdm_L("Waiting for %s", sdm_receiving.playerName).."|r")
	sdm_sendReceiveFrame_cancelReceiveButton:Enable()
	sdm_sendReceiveFrame_receiveButton:Disable()
	sdm_sendReceiveFrame_receiveTargetRadio:Disable()
	sdm_sendReceiveFrame_receiveArbitraryRadio:Disable()
	sdm_sendReceiveFrame_receiveInput:EnableMouse(nil)
	sdm_SelectItem(nil)
	sdm_newFrame:Show()
	sdm_newFrame_input:ClearFocus()
	sdm_newFrame_input:SetText(sdm_L("Receiving macro..."))
	sdm_newFrame_input:EnableMouse(nil)
	sdm_newFrame_buttonRadio:Disable()
	sdm_newFrame_floatingRadio:Disable()
	sdm_newFrame_scriptRadio:Disable()
	sdm_newFrame_globalRadio:Disable()
	sdm_newFrame_charspecRadio:Disable()
	sdm_newFrame_createButton:Disable()
end

local function ValidVersion(value)
    return type(value) == "string" and #value <= 32 and value:match("^%d[%d%.]*$") and not value:find("..", 1, true) and value:sub(-1) ~= "."
end
local function RejectReceive(reason)
    print("SDM: " .. sdm_L("Invalid or incompatible transfer: %s", reason))
    sdm_EndReceiving("|cffff0000"..sdm_L("Failed").."|r")
    sdm_newFrame:Hide()
end
function sdm_ReceiveLine(line, send1)
    local r = sdm_receiving
    if not r or r.text or type(line) ~= "string" then return end
    if r.first and send1 then
        local ver, minVer, kind, icon, scope, nameLen, textLen, payload = line:match("^([^,]+),([^,]+),([^,]+),([^,]+),([^,]+),(%d+),(%d+),(.*)$")
        nameLen, textLen = tonumber(nameLen), tonumber(textLen)
        local iconIndex = tonumber(icon)
        if not ValidVersion(ver) or not ValidVersion(minVer) or (kind ~= "b" and kind ~= "f" and kind ~= "s") or not nameLen or nameLen < 1 or nameLen > 1024 or not textLen or textLen > 1048576 or (icon ~= "nil" and (not iconIndex or iconIndex < 1 or iconIndex ~= math.floor(iconIndex))) then
            return RejectReceive(sdm_L("Malformed header."))
        end
        if sdm_CompareVersions(ver, sdm_minVersion) == 2 or sdm_CompareVersions(sdm_qian, minVer) == 2 then return RejectReceive(sdm_L("Incompatible version.")) end
        r.nameAndText, r.playerNameLen, r.textLen = payload, nameLen, textLen
        r.perCharacter, r.icon, r.type = scope ~= "nil", iconIndex or 1, kind
        if GetNumMacroIcons and r.icon > GetNumMacroIcons() then r.icon = 1 end
        r.first = false
        sdm_sendReceiveFrame_receiveBar_statusBar:SetMinMaxValues(0, nameLen + textLen)
        sdm_sendReceiveFrame_receiveBar_statusBar_text:SetText("|cffffccff"..sdm_L("Receiving").."|r")
        SendAddonMessage("Super Duper Macro receiving", sdm_qian, "WHISPER", r.playerName)
    elseif not r.first and not send1 then
        r.nameAndText = r.nameAndText .. line
    else return end
    local currLen = #r.nameAndText
    local expected = r.playerNameLen + r.textLen
    if currLen > expected then return RejectReceive(sdm_L("Payload too long.")) end
    sdm_sendReceiveFrame_receiveBar_statusBar:SetValue(currLen)
    if currLen == expected then
        r.name = r.nameAndText:sub(1, r.playerNameLen)
        r.text = r.nameAndText:sub(r.playerNameLen + 1)
        local ok, err = sdm_CheckDraft(r.type, r.text)
        if not ok then return RejectReceive(err) end
        if (r.type == "b" or r.type == "f") and sdm_ContainsIllegalChars(r.name) then return RejectReceive(sdm_L("Invalid name.")) end
        sdm_sendReceiveFrame_receiveBar_statusBar_text:SetText("|cffff9900"..sdm_L("Click \"Create\" to save").."|r")
        UIFrameFlash(sdm_newFrame_createButton_flash, 0.5, 0.5, 1e6, false)
        sdm_newFrame_input:EnableMouse(1)
        sdm_newFrame_buttonRadio:Enable()
        sdm_newFrame_floatingRadio:Enable()
        sdm_newFrame_scriptRadio:Enable()
        sdm_newFrame_globalRadio:Enable()
        sdm_newFrame_charspecRadio:Enable()
        sdm_newFrame_createButton:Enable()
        if r.type == "b" then sdm_newFrame_buttonRadio:Click()
        elseif r.type == "f" then sdm_newFrame_floatingRadio:Click()
        else sdm_newFrame_scriptRadio:Click() end
        if r.perCharacter then sdm_newFrame_charspecRadio:Click() else sdm_newFrame_globalRadio:Click() end
        sdm_newFrame_input:SetText(r.name)
    end
end
function sdm_EndReceiving(text)
	sdm_sendReceiveFrame_receiveBar_statusBar_text:SetText(text)
	sdm_sendReceiveFrame_cancelReceiveButton:Disable()
	sdm_sendReceiveFrame_receiveButton:Enable()
	sdm_mainFrame_newButton:Enable()
	sdm_sendReceiveFrame_receiveTargetRadio:Enable()
	sdm_sendReceiveFrame_receiveArbitraryRadio:Enable()
	sdm_sendReceiveFrame_receiveInput:EnableMouse(1)
	sdm_newFrame_input:SetText("")
	sdm_newFrame_input:EnableMouse(1)
	sdm_newFrame_buttonRadio:Enable()
	sdm_newFrame_floatingRadio:Enable()
	sdm_newFrame_scriptRadio:Enable()
	sdm_newFrame_globalRadio:Enable()
	sdm_newFrame_charspecRadio:Enable()
	sdm_newFrame_createButton:Enable()
	sdm_receiving=nil
end
function sdm_CancelSend()
	if not sdm_sending then return end
	SendAddonMessage("Super Duper Macro sendFailed", "Cancelled", sdm_sending.channel, sdm_sending.target)
	sdm_EndSending("|cffff0000"..sdm_L("Cancelled").."|r")
end
function sdm_CancelReceive()
	if not sdm_receiving then return end
	SendAddonMessage("Super Duper Macro recFailed", "Cancelled,"..sdm_qian, "WHISPER", sdm_receiving.playerName)
	sdm_EndReceiving("|cffff0000"..sdm_L("Cancelled").."|r")
	sdm_newFrame:Hide()
end
function sdm_CreateCancelButtonPressed()
	sdm_newFrame:Hide()
	if sdm_receiving then
		sdm_CancelReceive()
	end
end
function sdm_SplitString(s, pattern, limit, ...) --iterates through "s", splitting it between occurrences of "pattern", and returning the split portions IN BACKWARDS ORDER. Splits a maximum of <limit> times (optional)
	if limit==0 then
		return s, ...
	end
	local index = s:find(pattern)
	if (not index) then
		return s, ...
	end
	return sdm_SplitString(s:sub(index+pattern:len()), pattern, limit-1, s:sub(1, index-1), ...)
end

function sdm_VersionReceived(ver)
    -- Different client branches are not upgrades to this WotLK build.
end
function sdm_DoOrQueue(operation)
    if type(operation) ~= "function" then error("SDM: expected a queued function") end
    if InCombatLockdown() then
        sdm_eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
        if #sdm_doAfterCombat == 0 then print("SDM: " .. sdm_L("Changes will take effect after combat.")) end
        table.insert(sdm_doAfterCombat, operation)
        return true
    end
    return operation()
end
function sdm_Stringer(var) --converts a variable to a string for purposes of putting it in a string for RunScript(). Strings are formatted as quoted strings, other vars are converted to strings.
	if type(var)=="string" then
		return string.format("%q", var)
	else
		return tostring(var)
	end
end
function sdm_CompareVersions(firstString, secondString)
    local a, b = {}, {}
    for value in tostring(firstString or "0"):gmatch("[^.]+") do a[#a + 1] = tonumber(value) or 0 end
    for value in tostring(secondString or "0"):gmatch("[^.]+") do b[#b + 1] = tonumber(value) or 0 end
    for i = 1, math.max(#a, #b) do
        local x, y = a[i] or 0, b[i] or 0
        if x > y then return 1 elseif x < y then return 2 end
    end
    return 0
end
function sdm_About()
	print("Super Duper Macro "..tostring(sdm_version or sdm_qian).." RC5 - "..sdm_L("Original author: hypehuman. Updated by El Mapache Warmane for WoW 3.3.5a."))
    print("SDM: /sdm test | /sdm check | /sdm report | /sdm tools | /sdm preview")
end
-- WotLK UIDropDownMenu_SetWidth reserves 25 units for the arrow.
-- Re-measure the unwrapped text after a skin replaces the font.
local function FitDropdown(dropdown,minimum)
    if not dropdown then return end
    local text=_G[dropdown:GetName().."Text"]
    if not text or not text:GetText() then return end
    text:SetWidth(0)
    local width=math.max(minimum,math.ceil(text:GetStringWidth())+31)
    UIDropDownMenu_SetWidth(dropdown,width)
end
function sdm_TypeDropdownLoaded(self)
	self:SetScript("OnShow", nil)
	UIDropDownMenu_Initialize(self, sdm_InitializeTypeDropdown);
	UIDropDownMenu_SetText(self, sdm_L("Type"));
	FitDropdown(self,58)
end
function sdm_CharDropdownLoaded(self)
	self:SetScript("OnShow", nil)
	UIDropDownMenu_Initialize(self, sdm_InitializeCharDropdown);
	UIDropDownMenu_SetText(self, sdm_L("Character"));
	FitDropdown(self,100)
end
function sdm_InitializeTypeDropdown()
	local info = UIDropDownMenu_CreateInfo();
	local buttons = {
		{val="b", txt=sdm_L("Button Macros")},
		{val="f", txt=sdm_L("Floating Macros")},
		{val="s", txt=sdm_L("Scripts")}
	}
	for _,v in ipairs(buttons) do
		info.value = v.val;
		info.text = sdm_GetColor(v.val, v.txt);
		info.func = sdm_FilterButtonClicked;
		info.checked = sdm_listFilters[info.value];
		info.keepShownOnClick = 1;
		UIDropDownMenu_AddButton(info);		
	end
end
function sdm_InitializeCharDropdown()
	local info = UIDropDownMenu_CreateInfo();
	local buttons = {
		{val="global", txt=sdm_L("Global")},
		{val="true", txt=sdm_L("This Character")},
		{val="false", txt=sdm_L("Other Characters")}
	}
	
	for _,v in ipairs(buttons) do
		info.value = v.val;
		info.text = sdm_GetColor(v.val, v.txt);
		info.func = sdm_FilterButtonClicked;
		info.checked = sdm_listFilters[info.value];
		info.keepShownOnClick = 1;
		UIDropDownMenu_AddButton(info);	
	end
end
function sdm_FilterButtonClicked(self, _, _, on)
	sdm_listFilters[self.value] = on
	sdm_UpdateList()
end
function sdm_SendButtonClicked()
	local channel
	local target, realm
	if sdm_sendReceiveFrame_sendPartyRadio:GetChecked() then
		channel="PARTY"
	elseif sdm_sendReceiveFrame_sendRaidRadio:GetChecked() then
		channel="RAID"
	elseif sdm_sendReceiveFrame_sendBattlegroundRadio:GetChecked() then
		channel="BATTLEGROUND"
	elseif sdm_sendReceiveFrame_sendGuildRadio:GetChecked() then
		channel="GUILD"
	elseif sdm_sendReceiveFrame_sendTargetRadio:GetChecked() then
		channel="WHISPER"
		if UnitIsPlayer("target") then
			target, realm = UnitName("target")
			if realm then
				target = target.."-"..realm
			end
		end
	elseif sdm_sendReceiveFrame_sendArbitraryRadio:GetChecked() then
		channel="WHISPER"
		target=sdm_sendReceiveFrame_sendInput:GetText()
	end
	if channel=="WHISPER" and ((not target) or target=="" or target==sdm_thisChar.name) then
		return
	end
	sdm_sendReceiveFrame_sendInput:ClearFocus()
	sdm_SendMacro(sdm_macros[sdm_currentEdit], channel, target)
end
function sdm_ReceiveButtonClicked()
	local sender, realm
	if sdm_sendReceiveFrame_receiveTargetRadio:GetChecked() then
		if UnitIsPlayer("target") then
			sender, realm = UnitName("target")
			if realm then
				sender = sender.."-"..realm
			end
		end
	elseif sdm_sendReceiveFrame_receiveArbitraryRadio:GetChecked() then
		sender=sdm_sendReceiveFrame_receiveInput:GetText()
	end
	if ((not sender) or sender=="" or sender==sdm_thisChar.name) then return end
	sdm_sendReceiveFrame_receiveInput:ClearFocus()
	sdm_SaveConfirmationBox("sdm_WaitForMacro("..sdm_Stringer(sender)..")")
end
function sdm_NewButtonClicked()
	sdm_SaveConfirmationBox("sdm_SelectItem(nil) sdm_newFrame:Show() sdm_newFrame_input:SetFocus()")
end
function sdm_DeleteButtonClicked()
	sdm_ChangeContainer(sdm_macros[sdm_currentEdit], false)
	sdm_SelectItem(nil)
end
function sdm_ListItemClicked(self, button)
	local mTab = sdm_macros[self.index]
	if button=="RightButton" then
		sdm_currentlyPlacing = self.index
		sdm_UpdateList()
	elseif sdm_currentlyPlacing then
		local container
		if mTab.type=="c" then --If we clicked on a container, place the item in this container
			container = mTab.ID
		else --If we clicked on a non-container, place the item in the container that contains this macro
			container = mTab.container
		end
		sdm_ChangeContainer(sdm_macros[sdm_currentlyPlacing], container)
		sdm_currentlyPlacing=nil
		sdm_UpdateList()
	elseif mTab.type=="c" and not IsAltKeyDown() then
		mTab.open = not mTab.open
		sdm_UpdateList()
	else
		sdm_SaveConfirmationBox("sdm_SelectItem("..self.index..")")
	end
end
function sdm_SelectItem(newCurrentEdit)
	if sdm_listLocked then return end
	if sdm_macros[newCurrentEdit] then
		sdm_currentEdit = newCurrentEdit
	else
		sdm_currentEdit = nil
	end
	if (not sdm_currentEdit) then
		sdm_mainFrame_deleteButton:Disable()
		sdm_mainFrame_getLinkButton:Disable()
		sdm_mainFrame_changeIconButton:Disable()
		sdm_mainFrame_editScrollFrame:Hide()
		sdm_mainFrame_saveButton:Disable()
		sdm_sendReceiveFrame_sendButton:Disable()
		sdm_containerInstructions:Hide()
		sdm_currentTitle:Hide()
        if titleHint then titleHint:Hide() end
        sdm_UpdateEditorStatus()
	else
		sdm_mainFrame_editScrollFrame_text:ClearFocus()
		sdm_mainFrame_deleteButton:Enable()
		sdm_mainFrame_changeIconButton:Enable()
		if sdm_macros[sdm_currentEdit].type=="c" then
			sdm_mainFrame_editScrollFrame:Hide()
			sdm_containerInstructions:Show()
			sdm_mainFrame_getLinkButton:Disable()
		else
			sdm_mainFrame_editScrollFrame:Show()
			sdm_containerInstructions:Hide()
			sdm_mainFrame_getLinkButton:Enable()
		end
		sdm_mainFrame_editScrollFrame_text:SetText(sdm_macros[sdm_currentEdit].text or "")
		sdm_mainFrame_editScrollFrame:SetVerticalScroll(0)
		sdm_mainFrame_saveButton:Disable()
		if not sdm_sending and sdm_macros[sdm_currentEdit].type ~= "c" then
			sdm_sendReceiveFrame_sendButton:Enable()
		else
			sdm_sendReceiveFrame_sendButton:Disable()
		end
		sdm_UpdateEditorTitle()
		sdm_currentTitle:Show()
        sdm_UpdateEditorStatus()
	end
	sdm_UpdateList()
end
function sdm_ResetContainers() --Deletes all folders and places all items into the main list
	sdm_mainContents={}
	for i,v in pairs(sdm_macros) do
		if v.type=="c" then
			sdm_macros[i]=nil
		else
			sdm_SortedInsert(sdm_mainContents, v)
			v.container=nil
		end
	end
end
function sdm_ChangeContainer(mTab, newContainer) --removes the mTab from its current container and places it in the container with ID newContainer.  If newContainer is nil, it's placed in the main folder.  If newContainer is false, the item is deleted.
	if not mTab then return end
	local parent = newContainer
	local seen = {}
	while parent do --check to see if we're trying to put a folder inside itself
		if parent==mTab.ID or seen[parent] or not sdm_macros[parent] or sdm_macros[parent].type ~= "c" then return end
		seen[parent] = true
		parent = sdm_macros[parent].container
	end
	--remove the mTab from its current container.
	local prevContents--the .contents table of the container that currently holds this mTab
	if mTab.container==nil then
		prevContents = sdm_mainContents
	else
		prevContents = sdm_macros[mTab.container].contents
	end
	for i,ID in ipairs(prevContents) do
		if ID==mTab.ID then
			table.remove(prevContents, i)
			break
		end
	end
	--now we're done removing from old container
	if newContainer==false then --delete the mTab
		local type = mTab.type
		if type=="c" then --if we're deleting a container, move its contents into its parent.
			for _,ID in pairs(mTab.contents) do
				sdm_macros[ID].container=mTab.container
				sdm_SortedInsert(prevContents, sdm_macros[ID])
			end
		elseif sdm_UsedByThisChar(mTab) then
			if type=="b" or type=="f" then
				sdm_RemoveMacroFrames(mTab)
			end
		end
		sdm_macros[mTab.ID]=nil
	else --move mTab into newContainer
		local contents --the new container's contents
		if newContainer then
			contents=sdm_macros[newContainer].contents
		else
			contents = sdm_mainContents
		end
		sdm_SortedInsert(contents, mTab)
		mTab.container = newContainer
	end
end
function sdm_SortedInsert(contents, mTab) --inserts mTab's ID into t (a table of IDs) at an appropriate location.  Returns the location.
	local lLim = 1
	local uLim = getn(contents)+1
	local test
	--perform a binary search to see where we should insert the mTab (to maintain alphabetical order)
	while lLim < uLim do
		test=math.floor((lLim+uLim)/2)
		if sdm_IsAtLeast(mTab, sdm_macros[contents[test]]) then
			lLim=test+1
		else
			uLim=test
		end
	end
	table.insert(contents, lLim, mTab.ID)
	return lLim
end
function sdm_IsAtLeast(one, two, i) --sees if the first mTab is greater than or equal to the second
	i=i or 1
	local var
	if i==1 then
		var=function(mTab) return mTab.name:upper() end
	elseif i==2 then
		var=function(mTab) return mTab.name end
	elseif i==3 then
		var=function(mTab) return mTab.type end
	elseif i==4 then
		var=function(mTab) if mTab.character then return mTab.character.name end return string.format('%c', 1) end
	elseif i==5 then
		var=function(mTab) if mTab.character then return mTab.character.realm end return string.format('%c', 1) end
	else
		return true
	end
	if var(one) > var(two) then
		return true
	elseif var(one) < var(two) then
		return false
	else
		return sdm_IsAtLeast(one, two, i+1)
	end
end
function sdm_UpdateList()
	if not sdm_mainFrame:IsShown() or not sdm_macros or not sdm_mainContents then return end
	local f
	for i=getn(sdm_listItems),1,-1 do
		f=sdm_listItems[i]
		f:Hide()
		table.remove(sdm_listItems, i)
		table.insert(sdm_unusedListItems[f.isContainerFrame], f)
	end
	local sorted, offsets = {}, {}
	sdm_AddFolderContents(sorted, offsets, sdm_mainContents, 0)
	sdm_currentListItem = nil
	local listItem, isContainer, texture
	for i,mTab in ipairs(sorted) do
		isContainer = mTab.type=="c"
		listItem = table.remove(sdm_unusedListItems[isContainer],1)
		if not listItem then
			--create the listItem
			listItem = CreateFrame("Button", nil, sdm_mainFrame_macrosScroll_macroList)
			listItem.icon = listItem:CreateTexture(nil, "OVERLAY")
			listItem.text = listItem:CreateFontString(nil,"ARTWORK","GameFontNormal")
			listItem.text:SetJustifyH("LEFT")
			listItem.text:SetPoint("TOP")
			listItem.text:SetPoint("BOTTOMRIGHT")
			listItem.text:SetNonSpaceWrap(true)
			listItem.isContainerFrame=isContainer
			listItem:SetPoint("RIGHT")
			listItem:SetPoint("LEFT")
			listItem.highlight = listItem:CreateTexture(nil, "BACKGROUND")
			listItem.highlight:SetAllPoints(listItem)
            -- A bright additive selection obscures white text on dark skins.
            listItem.highlight:SetTexture(1,1,1,1)
            listItem.highlight:SetBlendMode("BLEND")
			listItem.highlight:Hide()
			listItem:SetScript("OnEnter", sdm_ListItemEntered)
			listItem:SetScript("OnLeave", sdm_ListItemLeft)
			listItem:SetScript("OnMouseUp", sdm_ListItemClicked)
			listItem.buttonHighlight = listItem:CreateTexture(nil, "HIGHLIGHT")
			listItem.buttonHighlight:SetBlendMode("ADD")
			listItem.buttonHighlight:SetAllPoints(listItem.icon)
			listItem:RegisterForDrag("LeftButton")
			if isContainer then
				listItem.icon:SetHeight(16)
				listItem.icon:SetWidth(16)
				listItem.buttonHighlight:SetTexture("Interface\\Buttons\\UI-PlusButton-Hilight")
			else
				listItem.slotIcon = listItem:CreateTexture(nil, "ARTWORK")
				listItem.slotIcon:SetTexture("Interface\\Buttons\\UI-EmptySlot-Disabled")
				listItem.slotIcon:SetPoint("CENTER", listItem.icon)
				listItem.buttonHighlight:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
				listItem.buttonHighlight:SetPoint("CENTER", listItem.icon, "CENTER")
			end
		end
		table.insert(sdm_listItems, listItem) --this should insert it at i
		--now, update the item's graphical elements
		if isContainer then
			if mTab.open then
				listItem.icon:SetTexture("Interface\\Buttons\\UI-MinusButton-UP")
			else
				listItem.icon:SetTexture("Interface\\Buttons\\UI-PlusButton-UP")
			end
		else
			if mTab.icon==1 then
				if mTab.type=="b" and sdm_UsedByThisChar(mTab) then
					local index = sdm_GetMacroIndex(mTab.ID)
					local ignored
					if index then ignored, texture = GetMacroInfo(index) else texture = nil end
				else
					texture = nil
				end
			else
				texture = GetMacroIconInfo(mTab.icon)
			end
			listItem.icon:SetTexture(texture or "Interface\\Icons\\INV_Misc_QuestionMark")
			listItem.icon:SetWidth(sdm_iconSize)
			listItem.icon:SetHeight(sdm_iconSize)
			listItem.slotIcon:SetWidth(sdm_iconSize*64/36)
			listItem.slotIcon:SetHeight(sdm_iconSize*64/36)
			if mTab.type=="b" and sdm_UsedByThisChar(mTab) then
				listItem:SetScript("OnDragStart", function(self, event, ...) 
					sdm_PickupMacro(self.index) 
				end)
			else
				listItem:SetScript("OnDragStart", nil)
			end
		end
		listItem.text:SetText(sdm_GetTitle(mTab))
		listItem:SetHeight(sdm_iconSize*(1+sdm_iconSpacing*2))
		listItem.icon:SetPoint("LEFT", sdm_iconSize*(sdm_iconSpacing + offsets[i]*(sdm_iconSpacing+1)) + (sdm_iconSize-listItem.icon:GetWidth())/2, 0)
		listItem.text:SetPoint("LEFT", sdm_iconSize*(sdm_iconSpacing + (offsets[i]+1)*(sdm_iconSpacing+1)), 0)
		listItem.index=mTab.ID
		if listItem.index==sdm_currentEdit then
			sdm_currentListItem = listItem
			listItem.highlight:SetVertexColor(.10,.21,.29,.94)
			listItem.highlight:Show()
			listItem.text:SetTextColor(sdm_GetColor(nil))
		else
			listItem.highlight:Hide()
			listItem.text:SetTextColor(sdm_GetColor(mTab.type))
		end
		if listItem.index==sdm_currentlyPlacing then
			listItem:SetAlpha(0.3)
		else
			listItem:SetAlpha(1)
		end
		listItem:ClearAllPoints()
		listItem:SetPoint("LEFT")
		listItem:SetPoint("RIGHT")
		if i==1 then
			listItem:SetPoint("TOP")
		else
			listItem:SetPoint("TOP", sdm_listItems[i-1], "BOTTOM")
		end
		listItem:Show()
	end
	local scroll = sdm_mainFrame_macrosScroll
	sdm_mainFrame_macrosScroll_macroList:SetHeight(math.max(1, #sorted * sdm_iconSize * (1 + sdm_iconSpacing * 2)))
	if scroll.UpdateScrollChildRect then scroll:UpdateScrollChildRect() end
end
function sdm_GetTitle(mTab)
	local result = mTab.name
	if mTab.character then
		result=result..sdm_GetColor(tostring(mTab.character.name==sdm_thisChar.name and mTab.character.realm==sdm_thisChar.realm), sdm_L(" (%s of %s)",mTab.character.name,mTab.character.realm))
	end
	return result
end
function sdm_AddFolderContents(mTabs, offsets, contents, offset, visited)
    visited = visited or {}
	for i,ID in ipairs(contents or {}) do
		local mTab = sdm_macros[ID]
		if mTab and not visited[ID] and sdm_IncludeInList(mTab) then
            visited[ID] = true
			table.insert(mTabs, mTab)
			table.insert(offsets, offset)
			if mTab.type=="c" and mTab.open then -- If it's an open container, add its contents too.
				sdm_AddFolderContents(mTabs, offsets, mTab.contents, offset+1, visited)
			end
		end
	end
end
function sdm_IncludeInList(mTab) --checks the filters to see if the item should be in the scrolling list
	if mTab.type=="c" then
		return true
	end
	if not sdm_listFilters[mTab.type] then
		return false
	end
	if not mTab.character then
		return sdm_listFilters["global"]
	end
	return sdm_listFilters[tostring(mTab.character.name==sdm_thisChar.name and mTab.character.realm==sdm_thisChar.realm)]
end
function sdm_MakeTextWhite(listItem)
	local t = listItem.text:GetText()
	listItem.text:SetText("|cffffffff"..t.."|r")
end
function sdm_MakeTextNotWhite(listItem)
	local t = listItem.text:GetText()
	if t:sub(1,2)=="|c" then
		listItem.text:SetText(t:sub(11, t:len()-2))
	end
end
function sdm_ListItemEntered(f)
	if sdm_macros[f.index].type=="c" then
		sdm_MakeTextWhite(f)
	end
end
function sdm_ListItemLeft(f)
	sdm_MakeTextNotWhite(f)
end
function sdm_GetColor(type, plainString)--if inputString is passed, it will return a new colored string.  If it's not passed, we will return three values.
	local r,g,b
	if type==nil then
		r,g,b= 1,1,1 --selected items
	elseif type=="b" then
		r,g,b= 1,1,.65 --button macros
	elseif type=="f" then
		r,g,b= 1,.62,.74 --floating macros
	elseif type=="s" then
		r,g,b= .76,.51,.29 --scripts
	elseif type=="true" then
		r,g,b= .7,.7,.7 --this character
	elseif type=="false" then
		r,g,b= .3,.3,.3 --other characters
	elseif type=="c" or type=="global" then
		r,g,b= NORMAL_FONT_COLOR.r,NORMAL_FONT_COLOR.g,NORMAL_FONT_COLOR.b --global or containers
	end
	if (not plainString) or r==nil then
		return r,g,b
	else
		local t = {r,g,b}
		local hex = ""
		for i,v in ipairs(t) do
			t[i] = string.format("%02x", math.floor(t[i]*255 + 0.5))
			while t[i]:len()<2 do
				t[i]="0"..t[i]
			end
			hex = hex..t[i]
		end
		return "|cff"..hex..plainString.."|r"
	end
end
function sdm_OnShow_changeIconFrame(f)
	local mTab = sdm_macros[sdm_currentEdit]
	if not sdm_macroUILoaded then
		MacroFrame_LoadUI()
	end
	MacroPopupFrame.selectedIcon=mTab.icon
	f.prevonshow=MacroPopupFrame:GetScript("OnShow")
	MacroPopupFrame:SetScript("OnShow", MacroPopupFrame_Update)
	f.prevonenter=MacroPopupEditBox:GetScript("OnEnterPressed")
	MacroPopupEditBox:SetScript("OnEnterPressed", sdm_ChangeIconOkayed)
	f.prevonesc=MacroPopupEditBox:GetScript("OnEscapePressed")
	MacroPopupEditBox:SetScript("OnEscapePressed", function() MacroPopupEditBox:ClearFocus() end)
	MacroPopupEditBox:SetAutoFocus(false)
	MacroFrame:Hide()
	f.prevmode=MacroPopupFrame.mode
	MacroPopupFrame.mode="sdm"
	f.prevpoints={}
	for i=1,MacroPopupFrame:GetNumPoints() do
		f.prevpoints[i]={MacroPopupFrame:GetPoint(i)}
	end
	MacroPopupFrame:ClearAllPoints()
	MacroPopupFrame:SetParent(f)
	MacroPopupFrame:SetPoint("BOTTOM")
	MacroPopupFrame:Show()
	local r1, r2, r3, r4
	r1,r2,r3,r4,f.fontstring = MacroPopupFrame:GetRegions()
	f.fontstring:SetText("        "..sdm_L("Different name on button:"))
	MacroPopupOkayButton:Hide()
	MacroPopupCancelButton:Hide()
	MacroPopupFrame_sdmOkayButton:Show()
	MacroPopupFrame_sdmCancelButton:Show()
	if mTab.type=="b" then
		if (not mTab.buttonName) then
			MacroPopupFrame_buttonTextCheckBox:SetChecked(nil)
		else
			MacroPopupFrame_buttonTextCheckBox:SetChecked(1)
		end
		MacroPopupFrame_buttonTextCheckBox:Show()
		f.fontstring:Show()
	else
		MacroPopupFrame_buttonTextCheckBox:SetChecked(nil)
		MacroPopupFrame_buttonTextCheckBox:Hide()
		f.fontstring:Hide()
	end
	MacroPopupFrame_buttonTextCheckBox:GetScript("OnClick")(MacroPopupFrame_buttonTextCheckBox)
	sdm_changeIconFrame_input:SetText(mTab.name or "")
end
function sdm_OnHide_changeIconFrame(f)
	MacroPopupFrame:SetScript("OnShow", f.prevonshow)
	MacroPopupEditBox:SetScript("OnEnterPressed", f.prevonenter)
	MacroPopupEditBox:SetScript("OnEscapePressed", f.prevonesc)
	MacroPopupEditBox:SetAutoFocus(true)
	MacroPopupFrame.mode=f.prevmode
	MacroPopupFrame:ClearAllPoints()
	MacroPopupFrame:SetParent(UIParent)
	for _,point in ipairs(f.prevpoints) do
		MacroPopupFrame:SetPoint(point[1], point[2], point[3], point[4], point[5])
	end
	f.fontstring:SetText(MACRO_POPUP_TEXT)
	f.fontstring:Show()
	MacroPopupEditBox:Show()
	MacroPopupOkayButton:Show()
	MacroPopupCancelButton:Show()
	MacroPopupFrame_sdmOkayButton:Hide()
	MacroPopupFrame_sdmCancelButton:Hide()
	MacroPopupFrame:Hide()
	MacroPopupFrame_buttonTextCheckBox:Hide()
end
function sdm_ChangeIconOkayed()
	local mTab = sdm_macros[sdm_currentEdit]
	local nameInputted = sdm_changeIconFrame_input:GetText()
	local iconInputted = MacroPopupFrame.selectedIcon
	if (not nameInputted) or nameInputted=="" or (mTab.type~="c" and not iconInputted) then
		return
	end
	if (mTab.type=="b" or mTab.type=="f") and sdm_ContainsIllegalChars(nameInputted, true) then return end
	if sdm_DoesNameConflict(nameInputted, mTab.type, mTab.character, sdm_currentEdit, true) then
		return
	end
		mTab.name = nameInputted
	sdm_ChangeContainer(mTab, mTab.container) --place the item in itself.  This is so that it gets re-sorted.
	if MacroPopupFrame_buttonTextCheckBox:GetChecked()==1 then
		mTab.buttonName = MacroPopupEditBox:GetText()
		if mTab.buttonName=="" then
			mTab.buttonName=" "
		end
	else
		mTab.buttonName=nil
	end
	if mTab.type~="c" then
		mTab.icon = iconInputted
	end
	sdm_changeIconFrame:Hide()
	if sdm_UsedByThisChar(mTab) and (mTab.type=="b" or mTab.type=="f") then
        sdm_SetUpMacro(mTab)
    end
    sdm_UpdateEditorTitle()
	sdm_UpdateList()
end
function sdm_buttonTextCheckBoxClicked(checked)
	if checked then
		MacroPopupEditBox:Show()
		if sdm_macros[sdm_currentEdit].buttonName and sdm_macros[sdm_currentEdit].buttonName~=" " then
			MacroPopupEditBox:SetText(sdm_macros[sdm_currentEdit].buttonName)
		else
			MacroPopupEditBox:SetText("")
		end
	else
		MacroPopupEditBox:Hide()
	end
end
function sdm_CollapseAllButtonClicked(self)
	local allOpenOrClosed = not self:GetChecked()
	for _,v in pairs(sdm_macros) do
		if v.type=="c" then
			v.open = allOpenOrClosed
		end
	end
	sdm_UpdateList()
end
function sdm_freezeEditFrame()
	sdm_descendants = {sdm_mainFrame:GetChildren()}
	sdm_mouseStates = {}
	local i=1
	for i,v in ipairs(sdm_descendants) do
		for j,w in ipairs({v:GetChildren()}) do
			table.insert(sdm_descendants, w)
		end
		sdm_mouseStates[i] = v:IsMouseEnabled()
		v:EnableMouse(false)
		i=i+1
	end
end
function sdm_thawEditFrame()
	for i,v in ipairs(sdm_descendants) do
		v:EnableMouse(sdm_mouseStates[i])
	end
end
-- The edit box survives Hide/Show. Discard must reset its buffer before
-- continuing, including when the postponed action merely hides the window.
function sdm_DiscardDraft()
    local entry = sdm_macros and sdm_macros[sdm_currentEdit]
    local edit = sdm_mainFrame_editScrollFrame_text
    if not entry or entry.type == "c" or not edit then return false end
    edit:ClearFocus()
    edit:SetText(entry.text or "")
    sdm_OnEditorChanged(edit)
    sdm_mainFrame_editScrollFrame:SetVerticalScroll(0)
    return true
end
function sdm_SaveConfirmationBox(postponed)
    local entry = sdm_macros and sdm_macros[sdm_currentEdit]
    local edit = sdm_mainFrame_editScrollFrame_text
    if not entry or entry.type == "c" or (entry.text or "") == edit:GetText() then
        RunScript(postponed)
        return
    end
    local selected = sdm_currentEdit
    local function SameEntry()
        return sdm_currentEdit == selected and sdm_macros[selected] == entry
    end
    edit:ClearFocus()
    StaticPopupDialogs["SDM_CONFIRM"] = {
        text = sdm_L("Do you want to save your changes to %s?", sdm_GetTitle(entry)),
        button1 = sdm_L("Save"),
        button3 = sdm_L("Don't Save"),
        button2 = sdm_L("Cancel"),
        OnAccept = function()
            if SameEntry() and sdm_Edit(entry, edit:GetText()) then
                RunScript(postponed)
            end
        end,
        OnAlt = function()
            if SameEntry() and sdm_DiscardDraft() then
                RunScript(postponed)
            end
        end,
        -- Cancel leaves the draft and the saved entry untouched.
        OnShow = sdm_freezeEditFrame,
        OnHide = sdm_thawEditFrame,
        timeout = 0,
        whileDead = 1,
    }
    local dialog = StaticPopup_Show("SDM_CONFIRM")
    if dialog then dialog:SetPoint("CENTER", "sdm_mainFrame", "CENTER") end
end
function sdm_GetLink(mTab)
	if sdm_UsedByThisChar(mTab) then
		if mTab.type=="b" then
			print(sdm_L("To run this macro, drag the button from the list and place it on your action bar, or use %s (case-sensitive).", string.format("%q", "/click sdb_"..mTab.name)))
		elseif mTab.type=="f" then
			print(sdm_L("To run this macro, use %s (case-sensitive).", string.format("%q", "/click sdf_"..mTab.name)))
		elseif mTab.type=="s" then
			print(sdm_L("To run this script, use %s or use the function sdm_RunScript(%s) (case-sensitive).", string.format("%q", "/sdm run "..mTab.name), string.format("%q", mTab.name)))
		end
	else
		print(sdm_L("You must be logged in as the appropriate character to run this."))
	end
end
function sdm_PickupMacro(ID)
    local mTab = sdm_macros and sdm_macros[ID]
    if not mTab or mTab.type ~= "b" or not sdm_UsedByThisChar(mTab) then return end
    if InCombatLockdown() then print("SDM: " .. sdm_L("Cannot pick up macros during combat.")); return end
    local index = sdm_GetMacroIndex(ID)
    if index then PickupMacro(index) else print("SDM: " .. sdm_L("No Blizzard macro slot is available for this entry.")) end
end
function sdm_Quit(append)
	local scriptOnQuit = "sdm_mainFrame:Hide() sdm_changeIconFrame:Hide() sdm_newFolderFrame:Hide()"
	if (not sdm_receiving) then
		scriptOnQuit = scriptOnQuit.." sdm_newFrame:Hide()"
		if (not sdm_sending) then
			scriptOnQuit = scriptOnQuit.." sdm_sendReceiveFrame:Hide()"
		end
	end
	if append then
		scriptOnQuit = scriptOnQuit..append
	end
	sdm_SaveConfirmationBox(scriptOnQuit)
end
local lastValidationFailure
function sdm_GetLastValidation() return lastValidationFailure end
function sdm_RestoreLastValidation(value) lastValidationFailure=value end
local function RememberValidationFailure(kind, text, code, line)
    local stats = sdm_TextStats(text)
    lastValidationFailure = {kind = kind, code = code or "failed", bytes = stats.bytes, longest = stats.longest, line = line or stats.line}
    if sdm_RecordValidation then sdm_RecordValidation(lastValidationFailure) end
end
function sdm_Edit(mTab, text)
    if not mTab or mTab.type == "c" then return false end
    local ok, err, code, line = sdm_CheckDraft(mTab.type, text)
    if not ok then
        RememberValidationFailure(mTab.type, text, code, line)
        if sdm_ShowValidationIssue then sdm_ShowValidationIssue(mTab, text, code, line) end
        print("SDM: " .. err)
        print("SDM: " .. sdm_L("Use /sdm report for a diagnostic report."))
        return false
    end
    if err then print("SDM: " .. err) end
    mTab.text = text
    sdm_SetUpMacro(mTab)
    sdm_mainFrame_saveButton:Disable()
    return true
end
function sdm_OnEditorChanged(self)
    if sdm_EditorDraftChanged then sdm_EditorDraftChanged() end
    local canSave=sdm_UpdateEditorStatus()
    local mTab = sdm_macros and sdm_macros[sdm_currentEdit]
    if canSave and mTab and mTab.type ~= "c" and mTab.text ~= self:GetText() then
        sdm_mainFrame_saveButton:Enable()
    else
        sdm_mainFrame_saveButton:Disable()
    end
end
function sdm_CreateButtonClicked()
	local name = sdm_newFrame_input:GetText()
	if name=="" then
		return
	end
	local type = nil
	if sdm_newFrame_buttonRadio:GetChecked() then
		type="b"
	elseif sdm_newFrame_floatingRadio:GetChecked() then
		type="f"
	elseif sdm_newFrame_scriptRadio:GetChecked() then
		type="s"
	end
	if not type or (sdm_receiving and not sdm_receiving.text) then return end
	if sdm_receiving and sdm_receiving.text then
		local ok, err = sdm_CheckDraft(type, sdm_receiving.text)
		if not ok then print("SDM: " .. err); return end
	end
	if (type=="b" or type=="f") and sdm_ContainsIllegalChars(name, true) then return end
	local character
	if sdm_newFrame_charspecRadio:GetChecked() then
		character=sdm_thisChar
	end
        if type=="b" then
		if (not character) and GetMacroInfo(36) then
			print("SDM: " .. sdm_L("You already have 36 global macros."))
			return
		elseif character and character.name==sdm_thisChar.name and character.realm==sdm_thisChar.realm and GetMacroInfo(54) then
			print("SDM: " .. sdm_L("You already have 18 character-specific macros."))
			return
		end
	end
	local conflict = sdm_DoesNameConflict(name, type, character, nil, true)
	if conflict then
		return
	end
	sdm_newFrame:Hide()
	sdm_SelectItem(sdm_CreateNew(type, name, character).ID)
end
function sdm_CreateFolderButtonClicked()
	local name = sdm_newFolderFrame_input:GetText()
	if name=="" then
		return
	end
	sdm_newFolderFrame:Hide()
	sdm_CreateNew("c", name)
	sdm_UpdateList()
end
local function NextFreeID()
    local nativeIDs = {}
    for i = 1,54 do
        local id=sdm_GetSdmID(i)
        if id then nativeIDs[id]=true end
    end
    local id=0
    while sdm_macros[id] or nativeIDs[id] or reservedIDs[id] do id=id+1 end
    return id
end
function sdm_CreateNew(type, name, character, beforeInsert)
    local mTab = {ID=NextFreeID()}
	mTab.type=type
	mTab.name=name
	if type=="c" then
		mTab.open = true
		mTab.contents = {}
	else
		mTab.icon=1
		if sdm_receiving and sdm_receiving.text then
			mTab.text=sdm_receiving.text
			mTab.icon=sdm_receiving.icon or 1
			SendAddonMessage("Super Duper Macro recDone", "", "WHISPER", sdm_receiving.playerName)
			sdm_EndReceiving("|cff44ff00"..sdm_L("Saved").."|r")
		else
			if type=="s" then
				mTab.text="-- "..sdm_L("Enter Lua commands here.")
			elseif type=="b" or type=="f" then
				mTab.text="# "..sdm_L("Enter macro text here.")
			else --this shouldn't happen
				mTab.text=""
			end
		end
		mTab.character=character
	end
    -- Register temporary ownership before publishing or touching native slots.
    if beforeInsert then beforeInsert(mTab) end
    sdm_macros[mTab.ID]=mTab
    if type=="b" or type=="f" then sdm_SetUpMacro(mTab) end
	sdm_ChangeContainer(mTab, nil)
	return mTab
end
function sdm_RunScript(name)
	if not sdm_macros then return end
	local luaText = nil
	for i,v in pairs(sdm_macros) do
		if v.type=="s" and v.name==name and sdm_UsedByThisChar(v) then
			luaText=v.text
			break
		end
	end
	if luaText then
		RunScript(luaText)
	else
		print("SDM: " .. sdm_L("Could not find a script named %s.", name))
	end
end
function sdm_DoesNameConflict(name, type, char, ignoring, printWarning) --returns a conflict if we find a macro of the same type and name that can be seen for a given character.  If no character is passed, we it's assumed to be global.  If we are passed <ignoring>, we will skip that particular macro index while checking.
	for i,v in pairs(sdm_macros) do
		if v.type~="c" and i~=ignoring and v.type==type and v.name==name and ((not char) or (not sdm_macros[i].character) or (char.name==sdm_macros[i].character.name and char.realm==sdm_macros[i].character.realm)) then --If they're the same name and type, we can only return false if they're both specific to different characters.
			if printWarning then
				print("SDM: " .. sdm_L("You may not have more than one of the same type with the same name (unless they are specific to different characters)."))
			end
			return i
		end
	end
end
function sdm_ContainsIllegalChars(s, printWarning) --s is the string to evaluate, printWarning is a boolean
	local b, found
	for i=1,s:len() do
		b = s:byte(i)
		found = false
		for _,v in ipairs(sdm_validChars) do
			if b==v then
				found=true
				break
			end
		end
		if not found then
			local badChar = s:sub(i,i)
			if printWarning then
				print(sdm_L("Invalid character in name: %s. For button macros, use the separate button label if needed.", badChar))
			end
			return badChar
		end
	end
end
function sdm_UsedByThisChar(mTab) --returns true if the macro is global or specific to this character.  Returns false if the macro belongs to another character or does not exist.
	if not mTab then
		return false
	end
	return (not mTab.character or (mTab.character.name==sdm_thisChar.name and mTab.character.realm==sdm_thisChar.realm))
end
function sdm_OnMembersChanged()
	local wasInGroupBefore=sdm_grouped
	if GetRealNumRaidMembers()>0 then
		sdm_grouped=true
		if not wasInGroupBefore then
			sdm_Query("RAID")
		end
	elseif GetRealNumPartyMembers()>0 then
		sdm_grouped=true
		if not wasInGroupBefore then
			sdm_Query("PARTY")
		end
	else
		sdm_grouped=false
	end
	local wasInBGBefore=sdm_inBG		
	if UnitInBattleground("player") then
		sdm_inBG = true
		if not wasInBGBefore then
			sdm_Query("BATTLEGROUND")
		end
	else
		sdm_inBG = false
	end
end
function sdm_numToChars(num) --converts a number into a string (with maximum compression)
	local base = getn(sdm_validChars) --the counting system we're working in.  sdm_validChars[1] is the digit for 0, [2] is the digit for 1, and so on.
	local place=0 --the power on the base that you multiply by the digit to get the value (0 is the ones place)
	while num >= math.pow(base, place+1) do
		place=place+1
	end
	local chars=""
	local count=0
	local digit
	local value
	while place>=0 do
		digit=base
		while digit>0 do
			digit=digit-1
			value = digit*math.pow(base, place)
			if count+value<=num then
				break
			end
		end
		count=count+value
		chars=chars..string.format("%c",sdm_validChars[digit+1])
		place=place-1
	end
	if count~=num then return nil end --this should never happen
	return chars
end
function sdm_charsToNum(chars) --converts characters back into a number
	if type(chars) ~= "string" or chars == "" then return nil end
	local base = getn(sdm_validChars)
	local num = 0
	local found
	for i=1,chars:len() do
		found = false
		for j,v in ipairs(sdm_validChars) do
			if chars:byte(i)==v then
				num = num + (j-1)*math.pow(base, (chars:len()-i))
				found = true
				break
			end
		end
		if not found then return nil end --this shouldn't happen unless we give bad chars
	end
	return num
end
function sdm_AddToExclusiveGroup(f, group, isButton) --f is the frame, group is a key, button is a boolean that tells if it's a button or a window
	sdm_exclusiveGroups = sdm_exclusiveGroups or {} --contains groups of mutually exclusive frames
	if not sdm_exclusiveGroups[group] then
		sdm_exclusiveGroups[group] = {buttons={}, windows={}}
	end
	if isButton then
		table.insert(sdm_exclusiveGroups[group].buttons, f)
	else
		table.insert(sdm_exclusiveGroups[group].windows, f)
		f.exclusiveGroupKey = group
		f:HookScript("OnShow", sdm_ExclusiveWindowShown)
		f:HookScript("OnHide", sdm_ExclusiveWindowHidden)
	end
end
function sdm_ExclusiveWindowShown(f) --when a window in the group is shown, disable all buttons in the group.
	local t = sdm_exclusiveGroups[f.exclusiveGroupKey]
	t.isEnabled={}
	for _,button in pairs(t.buttons) do
		if button:IsEnabled()==1 then
			t.isEnabled[button]=true
			button:Disable()
		end
	end
	sdm_listLocked=true --this should only apply to the "centerwindows" group, but right now that's all there is.
end
function sdm_ExclusiveWindowHidden(f) --reenable the buttons.
	local t = sdm_exclusiveGroups[f.exclusiveGroupKey]
	for _,button in pairs(t.buttons) do
		if t.isEnabled[button] then
			button:Enable()
		end
	end
	t.isEnabled=nil
	sdm_listLocked=false --this should only apply to the "centerwindows" group, but right now that's all there is.
end
function sdm_DefaultMacroFrameLoaded()
	sdm_eventFrame:UnregisterEvent("ADDON_LOADED")
	sdm_macroUILoaded=true
	local title = MacroFrameTitle or select(6, MacroFrame:GetRegions())
	if title and title.SetPoint then title:SetPoint("TOP",MacroFrame, "TOP", 76, -17) end -- Move the text "Create Macros" 76 units to the right.
	--Create the button that links from the default macro frame to the SDM frame
	local f = CreateFrame("Button", "$parent_linkToSDM", MacroFrame, "UIPanelButtonTemplate")
	f:SetWidth(150)
	f:SetHeight(19)
	f:SetPoint("TOPLEFT", 68, -14)
	f:SetText("Super Duper Macro")
	f:SetScript("OnClick", function() 
		HideUIPanel(MacroFrame)
		sdm_mainFrame:Show() 
	end)
	f = CreateFrame("CheckButton", "$parent_buttonTextCheckBox", MacroPopupFrame, "UICheckButtonTemplate")
	f:SetWidth(20)
	f:SetHeight(20)
	f:SetPoint("TOPLEFT", 25, -18)
	f:SetScript("OnClick", function() 
		sdm_buttonTextCheckBoxClicked(MacroPopupFrame_buttonTextCheckBox:GetChecked()==1) 
	end)
	f:Hide()
	f = CreateFrame("Button", "$parent_sdmCancelButton", MacroPopupFrame, "UIPanelButtonTemplate")
	f:SetWidth(78)
	f:SetHeight(22)
	f:SetPoint("BOTTOMRIGHT", -11, 13)
	f:SetText(CANCEL)
	f:SetScript("OnClick", function() 
		sdm_changeIconFrame:Hide() 
	end)
	f = CreateFrame("Button", "$parent_sdmOkayButton", MacroPopupFrame, "UIPanelButtonTemplate")
	f:SetWidth(78)
	f:SetHeight(22)
	f:SetPoint("RIGHT", MacroPopupCancelButton, "LEFT", -2, 0)
	f:SetText(OKAY)
	f:SetScript("OnClick", sdm_ChangeIconOkayed)
	hooksecurefunc("MacroFrame_Update", function() --This function prevents the user from messing with macros created by SDM.
		local selectedIsSDM = nil
		local globalTab = (MacroFrame.macroBase==0) --Is this the global tab or the character-specific tab?
		for i,v in pairs(sdm_macros or {}) do
			if v.type=="b" and sdm_UsedByThisChar(v) and ((globalTab and (not v.character)) or ((not globalTab) and v.character and v.character.name==sdm_thisChar.name and v.character.realm==sdm_thisChar.realm)) then
				local index = sdm_GetMacroIndex(v.ID)
				local prefix = index and ("MacroButton"..(index-MacroFrame.macroBase))
				if prefix and _G[prefix] then
				if index == MacroFrame.selectedMacro then --The currently selected macro is a SDM macro.  Deselect it for now, then later select another one.
					selectedIsSDM = index-MacroFrame.macroBase
					_G[prefix]:SetChecked(nil)
					MacroFrame.selectedMacro = nil
					MacroFrame_HideDetails()
				end
				_G[prefix]:Disable()
				_G[prefix.."Icon"]:SetTexture("Interface\\MacroFrame\\MacroFrame-Icon")
				_G[prefix.."Name"]:SetText("SDM")
				end
			end
		end
		if selectedIsSDM then
			local index=selectedIsSDM+1
			while index<=MacroFrame.macroMax do --if index exceeds this value, we know should stop because we've exceeded the number of slots on this pane.
				local buttonToCheck = _G["MacroButton"..index]
				if buttonToCheck:IsEnabled()==1 then
					buttonToCheck:Click()
					break
				end
				index=index+1
			end
		end
	end)
end
-- Re-index legacy arrays without dropping duplicate IDs or entire folders
-- when the root list is missing. Preserve the order of intact lists.
local function RestoreIndex()
    local indexed,repair={},{}
    for _,entry in pairs(sdm_macros) do
        local id=entry.ID
        if type(id)=="number" and id>=0 and id<math.huge and id==math.floor(id) and not indexed[id] then
            indexed[id]=entry
        else
            repair[#repair+1]=entry
        end
    end
    sdm_macros=indexed
    for _,entry in ipairs(repair) do
        entry.ID=NextFreeID()
        indexed[entry.ID]=entry
    end
    local linked={}
    local function keep(list,parent)
        local ids={}
        for _,id in ipairs(type(list)=="table" and list or {}) do
            if indexed[id] and indexed[id].container==parent and not linked[id] then
                ids[#ids+1]=id
                linked[id]=true
            end
        end
        return ids
    end
    for id,entry in pairs(indexed) do
        local parent,seen=entry.container,{[id]=true}
        while parent do
            if seen[parent] or not indexed[parent] or indexed[parent].type~="c" then
                entry.container=nil
                break
            end
            seen[parent]=true
            parent=indexed[parent].container
        end
    end
    sdm_mainContents=keep(sdm_mainContents)
    for id,entry in pairs(indexed) do
        if entry.type=="c" then entry.contents=keep(entry.contents,id) end
    end
    for id,entry in pairs(indexed) do
        if not linked[id] then
            local folder=indexed[entry.container]
            sdm_SortedInsert(folder and folder.contents or sdm_mainContents,entry)
        end
    end
end
SlashCmdList["SUPERDUPERMACRO"] = sdm_SlashHandler;
SLASH_SUPERDUPERMACRO1 = "/sdm";
sdm_countUpdateMacrosEvents=0
sdm_usedFrameNumsStart={}
sdm_usedFrameNumsStop={1}
sdm_validChars = {1,2,3,4,5,6,7,8,11,12,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,33,34,35,36,37,38,39,40,41,42,43,44,45,46,47,48,49,50,51,52,53,54,55,56,57,58,60,61,62,63,64,65,66,67,68,69,70,71,72,73,74,75,76,77,78,79,80,81,82,83,84,85,86,87,88,89,90,92,93,94,95,96,97,98,99,100,101,102,103,104,105,106,107,108,109,110,111,112,113,114,115,116,117,118,119,120,121,122,123,124,125,126,127,128,129,130,131,132,133,134,135,136,137,138,139,140,141,142,143,144,145,146,147,148,149,150,151,152,153,154,155,156,157,158,159,160,161,162,163,164,165,166,167,168,169,170,171,172,173,174,175,176,177,178,179,180,181,182,183,184,185,186,187,188,189,190,191,192,193,194,195,196,197,198,199,200,201,202,203,204,205,206,207,208,209,210,211,212,213,214,215,216,217,218,219,220,221,222,223,224,225,226,227,228,229,230,231,232,233,234,235,236,237,238,239,240,241,242,243,244,245,246,247,248,249,250,251,252,253,254,255}
sdm_qian = GetAddOnMetadata("SuperDuperMacro", "Version") or "1.9.0"
sdm_eventFrame = CreateFrame("Frame")
sdm_eventFrame:RegisterEvent("VARIABLES_LOADED")
sdm_eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
sdm_eventFrame:RegisterEvent("ADDON_LOADED")
sdm_eventFrame:RegisterEvent("CHAT_MSG_ADDON")
sdm_eventFrame:SetScript("OnEvent", function (self, event, ...)
	local arg1, arg2, arg3, arg4 = ...;
	if event=="VARIABLES_LOADED" then
		local oldVersion = sdm_version
		sdm_version=GetAddOnMetadata("SuperDuperMacro", "Version") --the version of this addon
		sdm_eventFrame:UnregisterEvent("VARIABLES_LOADED")
		if (not sdm_macros) then
			sdm_macros={} --type tokens: "b": button macro.  "f": floating macro.  "s": scripts.  "c": containers (folders)
		elseif sdm_CompareVersions(oldVersion or "1.8.3","1.6.1")==2 then
			if sdm_CompareVersions(oldVersion,"1.6")==2 then
				if sdm_CompareVersions(oldVersion,"1.3")==2 then
					--when updating from before 1.3:
					local oldMacros=sdm_macros
					sdm_macros={}
					local ID=1
					for i,v in ipairs(oldMacros) do
						sdm_macros[i]={type=v[1], name=v[2], text=v[3]}
						if v[4] then
							sdm_macros[i].character={name=v[4], server=v[5]}
						end
						if v[1]=="b" then
							sdm_macros[i].ID=ID
							ID=ID+1
							end
					end
				end
				--when updating from before 1.6:
				local attempt, found
				for i,v in pairs(sdm_macros) do
					if (not v.ID) then
						attempt = 0
						while true do --keep going until we find an unused ID
							found = nil
							for _,v in pairs(sdm_macros) do
								if v.ID==attempt then
									found=1
									break
								end
							end
							if not found then
								break
							end
							attempt = attempt+1
						end
						v.ID=attempt
					end
					if v.character then
						v.character.realm=v.character.server or v.character.realm
						v.character.server=nil
					end
					v.icon=1
					if v.hideName then
						v.buttonName=" "
						v.hideName=nil
					end
					if sdm_ContainsIllegalChars(v.name) then
						v.name = "<renamed>"..v.ID
					elseif sdm_DoesNameConflict(v.name, v.type, v.character, i) then
						v.name = v.name.."<renamed>"..v.ID
					end
				end
			end
			--when updating from before 1.6.1:
			for i,v in pairs(sdm_macros) do
				if v.buttonName=="" then
					v.buttonName=" "
				end
			end
		end
        RestoreIndex()
		sdm_iconSize=sdm_iconSize or 36
		if not sdm_listFilters then
			sdm_listFilters={b=true, f=true, s=true, global=true}
			sdm_listFilters["true"]=true
			sdm_listFilters["false"]=true
		end
		sdm_mainFrame_iconSizeSlider:SetValue(sdm_iconSize)
		sdm_mainFrame_iconSizeSlider:SetScript("OnValueChanged", function(self) sdm_iconSize = self:GetValue() sdm_UpdateList() end)
		sdm_SelectItem(nil) --We want to start with no macro selected

    elseif event=="PLAYER_ENTERING_WORLD" then
        sdm_eventFrame:UnregisterEvent("PLAYER_ENTERING_WORLD")
        sdm_DoOrQueue(function()
            if not sdm_macros then return end
            -- A copied #sdm header does not prove ownership. Leave extra
            -- native slots intact; setup rejects duplicate IDs in its scope.
            for _, mTab in pairs(sdm_macros) do
                -- Interrupted tests remain inert until explicit recovery, even without DevTools.
                if not mTab.sdmDevOwner and sdm_UsedByThisChar(mTab) then sdm_SetUpMacro(mTab) end
            end
        end)
	elseif event=="ADDON_LOADED" then
		local addonName = ...;
		if addonName=="Blizzard_MacroUI" then
			sdm_DefaultMacroFrameLoaded()
		end
	elseif event=="PLAYER_REGEN_ENABLED" then
		sdm_eventFrame:UnregisterEvent("PLAYER_REGEN_ENABLED")
		local queue = sdm_doAfterCombat
		sdm_doAfterCombat = {}
		local failures = 0
		for _, operation in ipairs(queue) do
			local ok, err = pcall(operation)
			if not ok then
				failures = failures + 1
				if sdm_RecordInternalError then sdm_RecordInternalError(err, nil, "queue") end
				print("SDM: " .. sdm_L("Queued operation failed: %s", tostring(err)))
			elseif err==false then
				-- The setup already reported the specific native slot error.
				failures = failures + 1
			end
		end
		if failures == 0 then print("SDM: " .. sdm_L("Pending macro operations processed.")) end
	elseif event=="CHAT_MSG_ADDON" then
		if type(arg1) == "string" and type(arg2) == "string" and type(arg4) == "string" and arg4~=sdm_thisChar.name and arg1:sub(1,17)=="Super Duper Macro" then
			local txt=arg1:sub(18)
			if txt==" query" then
				SendAddonMessage("Super Duper Macro response", sdm_qian, "WHISPER", arg4)
				sdm_VersionReceived(arg2)
			elseif txt==" response" then
				sdm_VersionReceived(arg2)
			elseif sdm_receiving and arg4:upper()==sdm_receiving.playerName:upper() and (not sdm_receiving.text) then
				if txt==" send1" then
					sdm_ReceiveLine(arg2, true)
				elseif txt==" send2" then
					sdm_ReceiveLine(arg2, false)
				elseif txt==" sendFailed" then
					print("SDM: "..sdm_L("%s failed to send the macro. Reason: %s",arg4,arg2))
					sdm_EndReceiving("|cffff0000"..sdm_L("Failed").."|r")
					sdm_newFrame:Hide()
				end
			elseif txt==" receiving" then
				print("SDM: "..sdm_L("Sending macro to %s...",arg4))
				sdm_VersionReceived(arg2)
			elseif txt==" recDone" then
				print("SDM: "..sdm_L("%s has accepted your macro.",arg4))
			elseif txt==" recFailed" then --"Super Duper Macro recFailed","reason,version"
				local version, reason = sdm_SplitString(arg2, ",", 1)
				print("SDM: "..sdm_L("%s did not receive your macro. Reason: %s",arg4,tostring(reason or version or sdm_L("Unknown"))))
				sdm_VersionReceived(version)
			end
		end
	
	end
end)
sdm_containerInstructionsString = sdm_L("Left-click on a folder to open or close it.\n\nTo move an item, right-click it, then left-click the destination folder.\n\nUse Change Name/Icon to rename a folder.\n\nDeleting a folder moves its contents into its parent.\n\nAlt-click a folder for these options.")
sdm_iconSpacing=5/36
sdm_listLocked=false --if this is true, clicking on a macro in the SDM list will do nothing.
if (IsAddOnLoaded("Blizzard_MacroUI")) then
	sdm_macroUILoaded=true --the default macro UI, which normally loads when you type /macro
	sdm_DefaultMacroFrameLoaded()
else
	sdm_macroUILoaded=false --the default macro UI, which normally loads when you type /macro
end
sdm_unusedListItems={}
sdm_listItems,sdm_unusedListItems[true],sdm_unusedListItems[false]={},{},{}
sdm_thisChar = {name=UnitName("player"), realm=GetRealmName()}
sdm_listItemPrefix = "sdm_mainFrame_macrosScroll_macroList_listItem"
sdm_grouped=false --assume they're in a party, because we're going to send the tell right off the bat anyway
sdm_inBG=false
sdm_sending=nil --info about the macro you're trying to send
sdm_receiving=nil --info about the macro you're receiving (or waiting to receive)
sdm_updateInterval=0.25 --can be as low as 0.01 and still work, but it might disconnect you if there are other addons sending out messages too.  0.25 is slower but safer.
sdm_versionWarning=false --has the player been warned about a new version yet this session?
sdm_doAfterCombat={} -- queued functions, never saved to disk
sdm_minVersion="1.6" --the oldest version that is compatible with this one for exchanging macros

-- The editor caption gets its own row; no overlap with the main title or About.
-- The layout is reapplied on show, including one deferred pass for UI skin addons.
local layoutPending
local layoutDriver = CreateFrame("Frame")
layoutDriver:Hide()
layoutDriver:SetScript("OnUpdate", function(self)
    self:Hide()
    if layoutPending then layoutPending = nil; sdm_LayoutEditor() end
end)
local function FitTitle(title)
    local main,scroll=sdm_mainFrame,sdm_mainFrame_editScrollFrame
    if not main:IsShown() or not scroll then return end
    if title.SetWordWrap then title:SetWordWrap(true) end
    if title.SetNonSpaceWrap then title:SetNonSpaceWrap(true) end
    title:SetHeight(0)
    local measured=math.ceil(title.GetStringHeight and title:GetStringHeight() or 0)
    local height=math.min(72,math.max(20,measured+2))
    title:SetHeight(height)
    local top=54+height
    scroll:SetPoint("TOPLEFT",main,"TOPLEFT",scroll.sdmEditorX or 332,-top)
    scroll.sdmEditorTop=top
    sdm_mainFrame_editScrollFrame_text:SetHeight(math.max(100,main:GetHeight()-top-(scroll.sdmEditorBottom or 82)))
    if measured>height then
        if not titleHint then
            titleHint=CreateFrame("Frame",nil,main)
            titleHint:SetAllPoints(title)
            titleHint:EnableMouse(true)
            titleHint:SetScript("OnEnter",function(self)
                GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
                GameTooltip:AddLine(title:GetText(),1,1,1,true)
                GameTooltip:Show()
            end)
            titleHint:SetScript("OnLeave",function() GameTooltip:Hide() end)
        end
        titleHint:Show()
    elseif titleHint then titleHint:Hide() end
end
function sdm_UpdateEditorTitle()
    local title = sdm_currentTitle
    local mTab = sdm_macros and sdm_macros[sdm_currentEdit]
    if not title or not mTab then return end
    local value = mTab.name
    if mTab.character then value = value .. sdm_L(" (%s of %s)",mTab.character.name,mTab.character.realm) end
    -- Give the FontString its full allocated width in sdm_LayoutEditor.
    -- Do not substitute an abbreviated string for the real title.
    title:SetText(value)
    title:SetTextColor(sdm_GetColor(mTab.type))
    FitTitle(title)
end
function sdm_LayoutEditor()
    local main, scroll, left = sdm_mainFrame, sdm_mainFrame_editScrollFrame, sdm_mainFrame_macrosScroll
    if not main or not main:IsShown() then return end
    local x = 332
    -- Keep the original skin; just reserve two distinct horizontal title rows.
    local about = sdm_mainFrame_aboutButton
    about:ClearAllPoints()
    about:SetPoint("TOPRIGHT", main, "TOPRIGHT", -30, -14)
    local origin=main:GetLeft() or 0
    local link,tools=sdm_mainFrame_linkToMacroFrame,sdm_mainFrame_toolsButton
    local first=(link and link:GetRight() or origin+188)-origin+10
    local last=(tools and tools:GetLeft() or origin+main:GetWidth()-285)-origin-10
    if last-first<120 then first,last=198,main:GetWidth()-295 end
    local width=math.max(1,math.min(220,last-first))
    local center=math.max(first+width/2,math.min(main:GetWidth()/2,last-width/2))
    sdm_mainFrameTitle:ClearAllPoints()
    sdm_mainFrameTitle:SetPoint("TOP",main,"TOP",center-main:GetWidth()/2,-18)
    sdm_mainFrameTitle:SetWidth(width)
    FitDropdown(sdm_mainFrame_charFilterDropdown,100)
    FitDropdown(sdm_mainFrame_typeFilterDropdown,58)
    local filter,all=sdm_mainFrame_typeFilterDropdown_Text,sdm_mainFrame_collapseAllButton_text
    if filter and all then
        filter:Show()
        if filter:GetLeft() and all:GetRight() and filter:GetLeft()<all:GetRight()+5 then filter:Hide() end
    end
    if left:GetRight() and main:GetLeft() then x = math.max(x, left:GetRight() - main:GetLeft() + 34) end
    -- On unusually narrow skins leave a usable editor instead of a negative width.
    x = math.min(x, math.max(260, main:GetWidth() - 220))
    scroll:ClearAllPoints()
    scroll.sdmEditorX,scroll.sdmEditorTop,scroll.sdmEditorBottom=x,74,82
    scroll:SetPoint("TOPLEFT", main, "TOPLEFT", x, -74)
    scroll:SetPoint("BOTTOMRIGHT", main, "BOTTOMRIGHT", -38, scroll.sdmEditorBottom)
    local edit = sdm_mainFrame_editScrollFrame_text
    edit:SetWidth(math.max(100, main:GetWidth() - x - 38))
    edit:SetHeight(math.max(100, main:GetHeight() - 156))
    local background = sdm_mainFrame_editBackground
    background:ClearAllPoints()
    background:SetPoint("TOPLEFT", scroll, "TOPLEFT", -5, 5)
    background:SetPoint("BOTTOMRIGHT", scroll, "BOTTOMRIGHT", 27, -4)
    sdm_currentTitle:ClearAllPoints()
    sdm_currentTitle:SetPoint("TOPLEFT", main, "TOPLEFT", x, -42)
    sdm_currentTitle:SetWidth(math.max(100, main:GetWidth() - x - 12))
    sdm_currentTitle:SetHeight(20)
    sdm_currentTitle:SetJustifyH("CENTER")
    sdm_currentTitle:SetJustifyV("MIDDLE")
    local status = sdm_editorStatus
    if status then
        status:ClearAllPoints()
        status:SetPoint("BOTTOMLEFT", main, "BOTTOMLEFT", x, 39)
        status:SetWidth(math.max(100, main:GetWidth() - x - 12))
        status:SetHeight(34)
        status:SetJustifyH("LEFT")
        if status.SetWordWrap then status:SetWordWrap(true) end
    end
    sdm_UpdateEditorTitle()
    sdm_UpdateEditorStatus()
end
function sdm_RequestLayout()
    sdm_LayoutEditor()
    layoutPending = true
    layoutDriver:Show()
end
pcall(layoutDriver.RegisterEvent,layoutDriver,"UI_SCALE_CHANGED")
pcall(layoutDriver.RegisterEvent,layoutDriver,"DISPLAY_SIZE_CHANGED")
layoutDriver:SetScript("OnEvent",function()
    if sdm_mainFrame and sdm_mainFrame:IsShown() then sdm_RequestLayout() end
end)


-- Counter and diagnostics are deliberately independent of the secure macro
-- compiler and action-button interpreter. No protected attributes are written.
local function GetDraft()
    local entry = sdm_macros and sdm_macros[sdm_currentEdit]
    local edit = sdm_mainFrame_editScrollFrame_text
    if not entry or entry.type == "c" or not edit then return end
    return entry, edit:GetText() or ""
end

-- Total length and the per-line budget are independent. A skin may increase
-- font height or narrow the editor. Reserve enough room for actual wrapping.
local function FitCounter(status)
    local main,scroll=sdm_mainFrame,sdm_mainFrame_editScrollFrame
    if not main or not scroll or not main:IsShown() then return end
    status:SetHeight(0)
    local measured=math.ceil(status.GetStringHeight and status:GetStringHeight() or 0)
    local height=math.max(34,measured+2)
    status:SetHeight(height)
    local bottom=39+height+9
    if scroll.sdmEditorBottom~=bottom then
        scroll.sdmEditorBottom=bottom
        scroll:SetPoint("BOTTOMRIGHT",main,"BOTTOMRIGHT",-38,bottom)
        sdm_mainFrame_editScrollFrame_text:SetHeight(math.max(100,main:GetHeight()-(scroll.sdmEditorTop or 74)-bottom))
    end
end

function sdm_UpdateEditorStatus()
    local status = sdm_editorStatus
    if not status then return false end
    local entry, text = GetDraft()
    if not entry then status:Hide(); return false end
    local stats=sdm_TextStats(text)
    local script=entry.type=="s"
    local total=string.format("%s   %s: %d  |  %s: %d",sdm_L("Total"),sdm_L("Chars"),stats.chars,sdm_L("Bytes"),stats.bytes)
    local details
    local blocked=not script and stats.remaining<0
    if script then
        details=sdm_L("Lua script (no per-line limit)")
    else
        details=string.format("%s #%d: %d/1023 %s  |  %s: %d",sdm_L("Max line"),stats.line,stats.longest,
            sdm_L("Bytes"),sdm_L(stats.remaining>=0 and "Left" or "Over"),math.abs(stats.remaining))
    end
    -- Never compile Lua on each keystroke. The full validator also runs on
    -- explicit checks and every save path, including popup and direct calls.
    local issue=sdm_GetEditorIssue and sdm_GetEditorIssue()
    local nul=NulLine(text)
    if nul then
        details=sdm_L("Line %d",nul).."  |  "..sdm_L(script and "Script contains a NUL byte." or "Macro text contains a NUL byte.")
        blocked=true
    elseif script and text:byte(1)==27 then
        details=sdm_L("Binary Lua chunks are not supported.")
        blocked=true
    elseif issue and issue.code=="lua_syntax" then
        details=sdm_L("Error on line %d.",issue.line or 1)
        blocked=true
    end
    if blocked then status:SetTextColor(1,.28,.28)
    elseif script then status:SetTextColor(.82,.82,.82)
    elseif stats.remaining<=50 then status:SetTextColor(1,.78,.25)
    else status:SetTextColor(.65,.90,.65) end
    status:SetText(total.."\n"..details)
    status:Show()
    FitCounter(status)
    return not blocked
end

function sdm_CheckEditor()
    local entry, text = GetDraft()
    if not entry then print("SDM: " .. sdm_L("Select a macro or script first.")); return false end
    local ok, message, code, line = sdm_CheckDraft(entry.type, text)
    local stats = sdm_TextStats(text)
    if not ok then
        RememberValidationFailure(entry.type, text, code, line)
        if sdm_ShowValidationIssue then sdm_ShowValidationIssue(entry, text, code, line) end
        print("SDM: " .. message)
        print("SDM: " .. sdm_L("Use /sdm report for a diagnostic report."))
        return false, code
    end
    print("SDM: " .. (message or sdm_L("Basic validation passed.")) .. sdm_L(" (%d chars, %d bytes).", stats.chars, stats.bytes))
    if sdm_AnalyzeDraft then
        local issues = sdm_AnalyzeDraft(entry.type, text)
        for _, issue in ipairs(issues) do if issue.level == "warning" then print("SDM: " .. sdm_L("Warning: %s (line %d).", issue.message, issue.line)); break end end
    end
    return true, code
end

function sdm_YesNo(value) return value and sdm_L("yes") or sdm_L("no") end
function sdm_ValidationDetails(v)
    return string.format("%s | %s: %s | %s: %d | %s: %d | %s",v.code,sdm_L("Type"),v.kind,
        sdm_L("Bytes"),v.bytes,sdm_L("Max line"),v.longest,sdm_L("Line %d",v.line))
end
function sdm_BuildReport()
    local version, build, interface = sdm_L("Unknown"), sdm_L("Unknown"), sdm_L("Unknown")
    if GetBuildInfo then
        local v, b, _, i = GetBuildInfo()
        version, build, interface = tostring(v or version), tostring(b or build), tostring(i or interface)
    end
    local result = RunBasicChecks()
    local lines = {
        "Super Duper Macro " .. tostring(sdm_qian or "1.9.0") .. " RC5",
        sdm_L("Original author: hypehuman. Updated by El Mapache Warmane for WoW 3.3.5a."),
        sdm_L("Client")..": "..version.." | "..sdm_L("Build")..": "..build.." | "..sdm_L("Interface")..": "..interface,
        sdm_L("Locale")..": "..tostring(GetLocale and GetLocale() or sdm_L("Unknown")),
        "ElvUI: "..sdm_YesNo(IsAddOnLoaded and IsAddOnLoaded("ElvUI")).." | AddOnSkins: "..sdm_YesNo(IsAddOnLoaded and (IsAddOnLoaded("ElvUI_AddOnSkins") or IsAddOnLoaded("AddOnSkins"))),
        sdm_L("Combat lockdown")..": "..sdm_YesNo(InCombatLockdown()),
        sdm_L("Basic self-test")..": "..(result and "PASS" or "FAIL"),
    }
    if GetCVar then lines[#lines+1]=sdm_L("UI scale")..": "..tostring(GetCVar("uiScale")).." | "..sdm_L("Use scale")..": "..tostring(GetCVar("useUiScale")) end
    if GetScreenWidth and GetScreenHeight then lines[#lines+1]=sdm_L("UI dimensions")..string.format(": %.0f x %.0f",GetScreenWidth(),GetScreenHeight()) end
    local entry,text=GetDraft()
    if entry then
        local stats=sdm_TextStats(text)
        local ok,_,code=sdm_CheckDraft(entry.type,text)
        lines[#lines+1]=sdm_L("Selected type")..": "..entry.type
        lines[#lines+1]=sdm_L("Draft")..sdm_L(" (%d chars, %d bytes).",stats.chars,stats.bytes).." "..sdm_L("Max line")..": "..stats.longest.." ("..sdm_L("Line %d",stats.line)..")"
        lines[#lines+1]=sdm_L("Draft validation")..": "..tostring(code or (ok and "ok" or "failed"))
        lines[#lines+1]=sdm_L("Unsaved changes")..": "..sdm_YesNo(entry.text~=text)
    else
        lines[#lines+1]=sdm_L("No macro or script selected.")
    end
    if lastValidationFailure then
        lines[#lines+1]=sdm_L("Last rejected validation this session")..": "..sdm_ValidationDetails(lastValidationFailure)
    end
    if sdm_AppendErrorReport then sdm_AppendErrorReport(lines) end
    lines[#lines + 1] = sdm_L("Describe the problem and how to reproduce it.")
    return table.concat(lines, "\n")
end

local reportFrame, reportEdit
function sdm_OpenReport()
    if sdm_InitDiagnostics then sdm_InitDiagnostics() end
    if not reportFrame then
        local frame = CreateFrame("Frame", "sdm_reportFrame", UIParent)
        frame:SetWidth(590); frame:SetHeight(310)
        frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
        frame:SetFrameStrata("DIALOG"); frame:SetClampedToScreen(true); frame:EnableMouse(true)
        frame:SetBackdrop({bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background", edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border", tile = true, tileSize = 32, edgeSize = 32, insets = {left = 11, right = 12, top = 12, bottom = 11}})
        local caption = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        caption:SetPoint("TOP", frame, "TOP", 0, -18); caption:SetText(sdm_L("SDM diagnostic report - Ctrl+A, Ctrl+C to copy"))
        local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -5, -5)
        close:SetScript("OnClick", function() frame:Hide() end)
        local scroll = CreateFrame("ScrollFrame", "sdm_reportScroll", frame, "UIPanelScrollFrameTemplate")
        scroll:SetPoint("TOPLEFT", frame, "TOPLEFT", 22, -43)
        scroll:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -43, 20)
        local edit = CreateFrame("EditBox", nil, scroll)
        edit:SetMultiLine(true); edit:SetAutoFocus(false); edit:EnableMouse(true)
        edit:SetFontObject(GameFontHighlightSmall)
        edit:SetWidth(520); edit:SetHeight(247)
        scroll:SetScrollChild(edit)
        edit:SetPoint("TOPLEFT", scroll, "TOPLEFT", 0, 0)
        edit:SetScript("OnEscapePressed", function(self) self:ClearFocus(); frame:Hide() end)
        frame:SetScript("OnHide", function() edit:ClearFocus() end)
        reportFrame, reportEdit = frame, edit
    end
    local report = sdm_BuildReport()
    local _, breaks = report:gsub("\n", "")
    reportEdit:SetHeight(math.max(247, (breaks + 3) * 15))
    reportEdit:SetText(report)
    sdm_reportScroll:SetVerticalScroll(0)
    reportFrame:Show(); reportEdit:SetFocus(); reportEdit:HighlightText()
end
