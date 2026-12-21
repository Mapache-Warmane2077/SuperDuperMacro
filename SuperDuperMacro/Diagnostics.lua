-- Public, local-only diagnostic journal. Separate from personal macros and DevTools.
-- Default collection intentionally omits raw error strings and full stack traces:
-- these may include macro source, character names or other private information.
local files={SuperDuperMacro=true,MacroInterpreter=true,EditorTools=true,Diagnostics=true}
local maxErrors=20
local handler,previous,busy,forwarding,initialized
local function Stamp() return time and time() or 0 end
local function Version() return tostring(GetAddOnMetadata("SuperDuperMacro","Version") or "2.0.0").." "..tostring(GetAddOnMetadata("SuperDuperMacro","X-Release") or "RC6") end
function sdm_InitDiagnostics()
    if initialized and type(sdm_diagnostics)=="table" then return sdm_diagnostics end
    if type(sdm_diagnostics)~="table" or sdm_diagnostics.schema~=1 then sdm_diagnostics={schema=1,enabled=true,errors={}} end
    if type(sdm_diagnostics.errors)~="table" then sdm_diagnostics.errors={} end
    if sdm_diagnostics.enabled==nil then sdm_diagnostics.enabled=true end
    while #sdm_diagnostics.errors>maxErrors do table.remove(sdm_diagnostics.errors,1) end
    initialized=true
    return sdm_diagnostics
end
-- A handler can see itself above the real fault. Only the first identifiable
-- source is evidence of origin. Later SDM frames are context, not attribution.
local function Locations(source,stack)
    local out,seen={},{}
    if type(source)~="string" then return out,false end
    for row in source:gsub("\\","/"):gmatch("[^\r\n]+") do
        local prefix=row:match("^(.-%.lua:%d+)") or row:match("^(.-%.xml:%d+)")
        if prefix then
            local file,ext,line=prefix:match("%f[%w_][Ss]uper[Dd]uper[Mm]acro/([%a]+)%.(%a+):(%d+)$")
            if not (files[file] and (ext=="lua" or (ext=="xml" and file=="SuperDuperMacro"))) then
                if #out==0 then return out,true end
            elseif not (stack and file=="Diagnostics") then
                local value=file.."."..ext..":"..line
                if not seen[value] then out[#out+1]=value; seen[value]=true end
                if #out>=8 then break end
            end
        end
        if not stack then break end
    end
    return out,false
end
local function Category(message)
    message=type(message)=="string" and message:lower() or ""
    if message:find("attempt to index",1,true) then return "index" end
    if message:find("attempt to call",1,true) then return "call" end
    if message:find("attempt to compare",1,true) then return "compare" end
    if message:find("bad argument",1,true) then return "argument" end
    if message:find("arithmetic",1,true) then return "arithmetic" end
    if message:find("blocked",1,true) or message:find("protected",1,true) then return "protected" end
    return "lua_error"
end
-- Testable pure journal update; explicit store avoids recording synthetic errors publicly.
function sdm_AddDiagnosticRecord(store,message,stack,origin,stamp,version)
    if type(store)~="table" or store.enabled==false then return false end
    local where,external=Locations(message)
    if external and origin~="queue" and origin~="protected" then return false end
    local frames=Locations(stack,true)
    if #where==0 and #frames==0 and origin~="queue" and origin~="protected" then return false end
    local location=where[1] or frames[1] or (origin=="protected" and "protected action" or "queued operation")
    local category=origin=="protected" and "protected" or Category(message); local key=version.."/"..location.."/"..category
    store.errors=store.errors or {}
    local found
    for i,entry in ipairs(store.errors) do if entry.key==key then found=table.remove(store.errors,i); break end end
    local fresh=not found
    found=found or {key=key,version=version,location=location,category=category,frames=frames,first=stamp,count=0}
    if #frames>0 then found.frames=frames end
    found.last=stamp; found.count=found.count+1
    store.errors[#store.errors+1]=found
    while #store.errors>maxErrors do table.remove(store.errors,1) end
    return true,fresh
end
local lastNotice
function sdm_RecordInternalError(message,stack,origin)
    local store=sdm_InitDiagnostics()
    local ok,fresh=sdm_AddDiagnosticRecord(store,message,stack,origin,Stamp(),Version())
    local now=GetTime and GetTime() or 0
    if ok and fresh and (not lastNotice or now-lastNotice>15) then
        lastNotice=now; print("SDM: "..sdm_L("SDM detected an internal Lua error. Use /sdm report or Tools > Report."))
    end
    return ok
end
function sdm_RecordValidation(record)
    local d=sdm_InitDiagnostics()
    d.lastValidation={kind=record.kind,code=record.code,bytes=record.bytes,longest=record.longest,line=record.line,version=Version(),time=Stamp()}
end
local function Install()
    if handler then return end
    if type(geterrorhandler)~="function" or type(seterrorhandler)~="function" then return end
    previous=geterrorhandler()
    if type(previous)~="function" then return end
    handler=function(message)
        if busy then
            -- A downstream handler may call the current handler again.
            -- Keep distinct, explicitly located SDM failures without re-forwarding.
            if forwarding and forwarding~=message then
                local outer=forwarding
                forwarding=nil
                pcall(sdm_RecordInternalError,message)
                forwarding=outer
            end
            return
        end
        busy=true
        pcall(function()
            local stack=type(debugstack)=="function" and debugstack(2,20,20) or ""
            sdm_RecordInternalError(message,stack)
        end)
        forwarding=message
        local ok,result=pcall(previous,message)
        forwarding,busy=nil,nil
        if not ok then error(result,0) end
        return result
    end
    seterrorhandler(handler)
end
function sdm_ErrorCaptureStatus()
    local d=sdm_InitDiagnostics()
    return d.enabled~=false,#d.errors,handler~=nil and type(geterrorhandler)=="function" and geterrorhandler()==handler
end
function sdm_ToggleErrorCapture()
    local d=sdm_InitDiagnostics(); d.enabled=not d.enabled
    if d.enabled then Install() end
    print("SDM: "..sdm_L(d.enabled and "Error capture is on." or "Error capture is off."))
    return d.enabled
end
function sdm_ConfirmClearErrors()
    StaticPopupDialogs.SDM_CLEAR_ERRORS={text=sdm_L("Clear errors").."?",button1=sdm_L("Delete"),button2=sdm_L("Cancel"),OnAccept=function() local d=sdm_InitDiagnostics(); d.errors={}; d.lastValidation=nil; print("SDM: "..sdm_L("Error log cleared.")); if sdm_OpenTools then sdm_OpenTools() end end,timeout=0,whileDead=1}
    StaticPopup_Show("SDM_CLEAR_ERRORS")
end
function sdm_AppendErrorReport(lines)
    local d=sdm_InitDiagnostics()
    local enabled,count,installed=sdm_ErrorCaptureStatus()
    lines[#lines+1]=sdm_L("Automatic error capture")..": "..sdm_YesNo(enabled).." | "..sdm_L("Active handler")..": "..sdm_YesNo(installed)
    lines[#lines+1]=sdm_L("Error log: %d distinct entries.",count)
    for _,e in ipairs(d.errors) do
        lines[#lines+1]=string.format("%s | %s | %s | %s=%d | %s=%s | %s=%s",e.version,e.location,e.category,
            sdm_L("Count"),e.count,sdm_L("First"),tostring(e.first),sdm_L("Last"),tostring(e.last))
        if e.frames and #e.frames>0 then lines[#lines+1]="  "..sdm_L("SDM locations")..": "..table.concat(e.frames," > ") end
    end
    if d.lastValidation then
        lines[#lines+1]=sdm_L("Last persisted rejection")..": "..d.lastValidation.version.." | "..sdm_ValidationDetails(d.lastValidation)
    end
    lines[#lines+1]=sdm_L("Nothing is sent automatically. Share only this report, never your macros file.")
end
local f=CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent",function(self,event,addon)
    if event=="PLAYER_LOGIN" then
        self:UnregisterEvent("PLAYER_LOGIN"); local d=sdm_InitDiagnostics(); if d.enabled then Install() end
        pcall(self.RegisterEvent,self,"ADDON_ACTION_BLOCKED")
        pcall(self.RegisterEvent,self,"ADDON_ACTION_FORBIDDEN")
    elseif addon=="SuperDuperMacro" then
        sdm_RecordInternalError(event,nil,"protected")
    end
end)
