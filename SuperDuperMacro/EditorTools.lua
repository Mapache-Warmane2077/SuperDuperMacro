-- Presentation/validation helpers. No formatting codes are ever inserted into the edit buffer.
local function Escape(s) return (s:gsub("|", "||")) end
local function Color(s, color) return "|cff" .. color .. Escape(s) .. "|r" end
local function Lines(text)
    return (text:gsub("\r\n", "\n"):gsub("\r", "\n") .. "\n"):gmatch("([^\n]*)\n")
end
local conditionCommands = {CAST=true, CASTSEQUENCE=true, CASTRANDOM=true, USE=true, USERANDOM=true, EQUIP=true, EQUIP_TO_SLOT=true, STOPMACRO=true, TARGET=true, FOCUS=true, CLICK=true}
local conditionAliases = { ["/cast"]=true,["/castsequence"]=true,["/use"]=true,["/stopmacro"]=true,["/click"]=true,["/target"]=true,["/focus"]=true,["/equip"]=true,["/equipslot"]=true,["/castrandom"]=true,["/userandom"]=true }
for name in pairs(conditionCommands) do
    local i=1
    while type(_G["SLASH_"..name..i])=="string" do
        conditionAliases[_G["SLASH_"..name..i]:lower()]=true; i=i+1
    end
end
-- Conservative warnings only for leading conditional groups on recognized commands.
function sdm_AnalyzeDraft(kind, text)
    local issues = {}
    local ok, message, code, line = sdm_CheckDraft(kind, text)
    if not ok then issues[1] = {level="error", code=code, line=line or 1, message=message} end
    if ok and code == "syntax_unavailable" then issues[1] = {level="warning", code=code, line=1, message=message} end
    if (kind=="b" or kind=="f") and type(text)=="string" then
        local n=0
        for raw in Lines(text) do
            n=n+1
            local cmd, args=raw:match("^%s*(/[^%s]+)%s*(.*)$")
            if cmd and conditionAliases[cmd:lower()] then
                local rest=args
                while rest:sub(1,1)=="[" do
                    local close=rest:find("]",2,true)
                    local nest=rest:find("[",2,true)
                    if not close or (nest and nest<close) then
                        issues[#issues+1]={level="warning",code="condition_brackets",line=n,message=sdm_L("Unbalanced macro condition brackets. Check this line.")}; break
                    end
                    rest=rest:sub(close+1):gsub("^%s+","")
                end
            end
            if #issues>=40 then break end
        end
    end
    return issues
end
local keywords={}
for k in ("and break do else elseif end false for function if in local nil not or repeat return then true until while"):gmatch("%S+") do keywords[k]=true end
local function LongOpen(s,i)
    local eq=s:sub(i):match("^%[(=*)%[")
    if eq then return "]"..eq.."]", #eq+2 end
end
-- Small Lua 5.1 lexer; preserves all bytes, supports long comments and strings.
-- It is a highlighter, NOT a parser or executor.
local function LuaColorLine(raw,state)
    local out,i={},1
    while i<=#raw do
        if state.close then
            local a,b=raw:find(state.close,i,true)
            out[#out+1]=Color(raw:sub(i,b or #raw),state.color)
            if not a then return table.concat(out) end
            i=b+1; state.close=nil
        else
            local ch=raw:sub(i,i)
            local tail=raw:sub(i)
            if tail:sub(1,2)=="--" then
                local close,len=LongOpen(raw,i+2)
                if close then state.close,state.color=close,"79b98b"; out[#out+1]=Color(raw:sub(i,i+1+len),state.color); i=i+2+len
                else out[#out+1]=Color(tail,"79b98b"); break end
            elseif ch=="'" or ch=='"' then
                local j=i+1
                while j<=#raw do
                    local c=raw:sub(j,j)
                    if c=="\\" then j=j+2 elseif c==ch then j=j+1; break else j=j+1 end
                end
                out[#out+1]=Color(raw:sub(i,j-1),"e7c581"); i=j
            elseif ch=="[" then
                local close,len=LongOpen(raw,i)
                if close then state.close,state.color=close,"e7c581"; out[#out+1]=Color(raw:sub(i,i+len-1),state.color); i=i+len
                else out[#out+1]=Escape(ch); i=i+1 end
            elseif ch:match("[%a_]") then
                local word=tail:match("^[%a_][%w_]*")
                out[#out+1]=keywords[word] and Color(word,"83c8ff") or Escape(word); i=i+#word
            elseif ch:match("%d") then
                local num=tail:match("^0[xX][%da-fA-F]+") or tail:match("^%d+%.?%d*[eE][+-]?%d+") or tail:match("^%d+%.?%d*")
                out[#out+1]=Color(num,"c6a3f5"); i=i+#num
            else out[#out+1]=Escape(ch); i=i+1 end
        end
    end
    return table.concat(out)
end
local function MacroColorLine(raw)
    local indent,head,rest=raw:match("^(%s*)([/#][^%s]+)(.*)$")
    local key=head and head:lower()
    if raw:match("^%s*#") and key~="#show" and key~="#showtooltip" then return Color(raw,"79b98b") end
    if not head then return Escape(raw) end
    local hue=head:sub(1,1)=="#" and "79b98b" or "83c8ff"
    local out={Escape(indent),Color(head,hue)}
    local pos=1
    if key=="#show" or key=="#showtooltip" or conditionAliases[key] then
        while true do
            local first,last=rest:find("%b[]",pos)
            if not first then break end
            out[#out+1]=Escape(rest:sub(pos,first-1)); out[#out+1]=Color(rest:sub(first,last),"e7c581"); pos=last+1
        end
    end
    out[#out+1]=Escape(rest:sub(pos)); return table.concat(out)
end
-- Structured preview consumed by UI and DevTools. Limit render work for enormous drafts.
function sdm_BuildSyntaxPreview(kind,text)
    local issues=sdm_AnalyzeDraft(kind,text)
    local byLine={}
    for _,issue in ipairs(issues) do if not byLine[issue.line] or issue.level=="error" then byLine[issue.line]=issue end end
    local result={lines={},issues=issues,truncated=false}
    local n,bytes,state=0,0,{}
    for raw in Lines(text) do
        n=n+1; bytes=bytes+#raw
        if n>600 or bytes>80000 or #raw>8192 then result.truncated=true; break end
        local issue=byLine[n]
        local rendered=kind=="s" and LuaColorLine(raw,state) or MacroColorLine(raw)
        local prefix=string.format("%3d  ",n)
        if issue then prefix=Color(prefix,issue.level=="error" and "ff6666" or "ffcc66") else prefix=Color(prefix,"999999") end
        result.lines[#result.lines+1]={number=n,raw=raw,text=prefix..rendered,issue=issue and issue.code}
    end
    return result
end
local function SelectedDraft()
    local m=sdm_macros and sdm_macros[sdm_currentEdit]
    local edit=sdm_mainFrame_editScrollFrame_text
    if m and m.type~="c" and edit then return m,edit:GetText() or "",edit end
end
local preview, previewText, previewSummary, previewScroll, previewChild, tools, toolsInfo
local lastIssue
function sdm_EditorDraftChanged()
    lastIssue=nil
    -- Do not display a stale preview while editing. Refresh on explicit request.
    if preview and preview:IsShown() then preview:Hide() end
end
function sdm_GetEditorIssue() return lastIssue end
function sdm_ShowValidationIssue(entry,text,code,line)
    if sdm_macros and sdm_macros[sdm_currentEdit]==entry then
        lastIssue={code=code,line=line or 1}
        -- Keep cursor/selection intact until user explicitly asks for preview.
        if sdm_editorStatus then
            sdm_UpdateEditorStatus()
            local label=sdm_editorStatus:GetText() or ""
            sdm_editorStatus:SetTextColor(1,.28,.28)
            if code~="line_too_long" then sdm_editorStatus:SetText(label.." | "..sdm_L("Error on line %d.",line or 1)) end
        end
    end
end
local function Dialog(name,w,h,title)
    local f=CreateFrame("Frame",name,UIParent)
    f:SetWidth(w); f:SetHeight(h); f:SetPoint("CENTER"); f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true); f:EnableMouse(true)
    f:SetBackdrop({bgFile="Interface\\DialogFrame\\UI-DialogBox-Background",edgeFile="Interface\\DialogFrame\\UI-DialogBox-Border",tile=true,tileSize=32,edgeSize=32,insets={left=11,right=12,top=12,bottom=11}})
    local label=f:CreateFontString(nil,"OVERLAY","GameFontNormal"); label:SetPoint("TOP",f,"TOP",0,-16); label:SetText(title)
    local close=CreateFrame("Button",nil,f,"UIPanelCloseButton"); close:SetPoint("TOPRIGHT",f,"TOPRIGHT",-5,-5); close:SetScript("OnClick",function() f:Hide() end)
    f:Hide(); return f
end
local function Button(parent,label,w,x,y,fn)
    local b=CreateFrame("Button",nil,parent,"UIPanelButtonTemplate")
    b:SetWidth(w); b:SetHeight(24); b:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y); b:SetText(sdm_L(label)); b:SetScript("OnClick",fn); return b
end
function sdm_OpenPreview()
    local entry,text=SelectedDraft()
    if not entry then print("SDM: "..sdm_L("Preview unavailable for this selection.")); return false end
    if not preview then
        preview=Dialog("sdm_syntaxPreview",620,440,sdm_L("Preview (read-only)"))
        previewSummary=preview:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
        previewSummary:SetPoint("TOPLEFT",preview,"TOPLEFT",20,-38); previewSummary:SetWidth(574); previewSummary:SetHeight(55); previewSummary:SetJustifyH("LEFT"); previewSummary:SetJustifyV("TOP")
        previewScroll=CreateFrame("ScrollFrame","sdm_syntaxPreviewScroll",preview,"UIPanelScrollFrameTemplate")
        previewScroll:SetPoint("TOPLEFT",preview,"TOPLEFT",22,-97); previewScroll:SetPoint("BOTTOMRIGHT",preview,"BOTTOMRIGHT",-44,24)
        previewChild=CreateFrame("Frame",nil,previewScroll); previewChild:SetWidth(550); previewChild:SetHeight(315); previewScroll:SetScrollChild(previewChild)
        previewText=previewChild:CreateFontString(nil,"ARTWORK","GameFontHighlightSmall"); previewText:SetPoint("TOPLEFT",previewChild,"TOPLEFT",0,0); previewText:SetWidth(550); previewText:SetJustifyH("LEFT"); previewText:SetJustifyV("TOP")
        if previewText.SetWordWrap then previewText:SetWordWrap(true) end
    end
    local data=sdm_BuildSyntaxPreview(entry.type,text)
    local lines={}; for _,row in ipairs(data.lines) do lines[#lines+1]=row.text end
    local summary=sdm_L("Syntax preview: colors are visual only. Edit in the main editor.")
    if data.issues[1] then
        local issue=data.issues[1]
        if issue.level=="error" then summary=summary.."\n"..sdm_L("Error on line %d.",issue.line).." "..Escape(issue.message or issue.code)
        else summary=summary.."\n"..sdm_L("Warning: %s (line %d).",Escape(issue.message or issue.code),issue.line) end
    else summary=summary.."\n"..sdm_L("No validation errors detected.") end
    if data.truncated then summary=summary.."\n"..sdm_L("Preview truncated. The draft is unchanged.") end
    previewSummary:SetText(summary); previewText:SetText(table.concat(lines,"\n")); preview:Show()
    local height=previewText.GetStringHeight and previewText:GetStringHeight() or #lines*16
    previewChild:SetHeight(math.max(315,height+20)); if previewScroll.UpdateScrollChildRect then previewScroll:UpdateScrollChildRect() end; previewScroll:SetVerticalScroll(0)
    return true
end
function sdm_OpenTools()
    if not tools then
        tools=Dialog("sdm_toolsFrame",420,215,sdm_L("Tools"))
        Button(tools,"Check",118,20,-45,function() sdm_CheckEditor() end)
        Button(tools,"Preview",118,151,-45,function() sdm_OpenPreview() end)
        Button(tools,"Report",118,282,-45,function() sdm_OpenReport() end)
        Button(tools,"Capture on/off",180,20,-86,function() if sdm_ToggleErrorCapture then sdm_ToggleErrorCapture(); sdm_OpenTools() end end)
        Button(tools,"Clear errors",180,220,-86,function() if sdm_ConfirmClearErrors then sdm_ConfirmClearErrors() end end)
        toolsInfo=tools:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall"); toolsInfo:SetPoint("TOPLEFT",tools,"TOPLEFT",22,-124); toolsInfo:SetWidth(376); toolsInfo:SetHeight(68); toolsInfo:SetJustifyH("LEFT"); toolsInfo:SetJustifyV("TOP")
    end
    local enabled,count,installed=true,0,false
    if sdm_ErrorCaptureStatus then enabled,count,installed=sdm_ErrorCaptureStatus() end
    toolsInfo:SetText(sdm_L(enabled and "Error capture is on." or "Error capture is off.").."\n"..sdm_L("Error log: %d distinct entries.",count)..(installed and "" or "\n"..sdm_L("Error capture unavailable or replaced by another addon.")))
    tools:Show()
end
local driver=CreateFrame("Frame")
driver:RegisterEvent("PLAYER_LOGIN")
driver:SetScript("OnEvent",function(self)
    self:UnregisterEvent("PLAYER_LOGIN")
    sdm_LocalizeUI()
    if sdm_containerInstructions then sdm_containerInstructions:SetText(sdm_containerInstructionsString) end
    if not sdm_mainFrame_toolsButton and sdm_mainFrame then
        local b=CreateFrame("Button","sdm_mainFrame_toolsButton",sdm_mainFrame,"UIPanelButtonTemplate")
        b:SetWidth(110); b:SetHeight(20); b:SetPoint("TOPRIGHT",sdm_mainFrame,"TOPRIGHT",-175,-14); b:SetText(sdm_L("Tools")); b:SetScript("OnClick",sdm_OpenTools)
    end
end)
