-- Public, local-only diagnostic journal. Separate from personal macros and DevTools.
-- Default collection intentionally omits raw error strings and full stack traces:
-- these may include macro source, character names or other private information.
local files={SuperDuperMacro=true,MacroInterpreter=true,EditorTools=true,Diagnostics=true}
local maxErrors=20
local handler,previous,busy,initialized
local function Stamp() return time and time() or 0 end
local function Version() return tostring(GetAddOnMetadata("SuperDuperMacro","Version") or "1.9.0").." "..tostring(GetAddOnMetadata("SuperDuperMacro","X-Release") or "RC4") end
function sdm_InitDiagnostics()
    if initialized and type(sdm_diagnostics)=="table" then return sdm_diagnostics end
    if type(sdm_diagnostics)~="table" or sdm_diagnostics.schema~=1 then sdm_diagnostics={schema=1,enabled=true,errors={}} end
    if type(sdm_diagnostics.errors)~="table" then sdm_diagnostics.errors={} end
    if sdm_diagnostics.enabled==nil then sdm_diagnostics.enabled=true end
    while #sdm_diagnostics.errors>maxErrors do table.remove(sdm_diagnostics.errors,1) end
    initialized=true
    return sdm_diagnostics
end
local function Locations(source)
    local out,seen={},{}
    if type(source)~="string" then return out end
    -- Only exact directory + allowlisted module; not arbitrary user strings.
    source=source:gsub("\\","/")
    for file,line in source:gmatch("[Ss]uper[Dd]uper[Mm]acro/([%a]+)%.lua:(%d+)") do
        if files[file] then
            local value=file..".lua:"..line
            if not seen[value] then out[#out+1]=value; seen[value]=true end
            if #out>=8 then break end
        end
    end
    -- XML callback location if included in the engine's error string.
    for line in source:gmatch("[Ss]uper[Dd]uper[Mm]acro/SuperDuperMacro%.xml:(%d+)") do
        if #out<8 then out[#out+1]="SuperDuperMacro.xml:"..line; break end
    end
    return out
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
    local where=Locations(message); local frames=Locations(stack)
    if #where==0 and #frames==0 and origin~="queue" and origin~="protected" then return false end
    local location=where[1] or frames[1] or (origin=="protected" and "protected action" or "queued operation")
    local category=origin=="protected" and "protected" or Category(message); local key=version.."/"..location.."/"..category
    store.errors=store.errors or {}
    local found
    for i,entry in ipairs(store.errors) do if entry.key==key then found=table.remove(store.errors,i); break end end
    local fresh=not found
    found=found or {key=key,version=version,location=location,category=category,frames=frames,first=stamp,count=0}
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
        if busy then return end
        busy=true
        -- Don't change the existing error UI or swallow other addons' errors.
        pcall(function()
            local stack=type(debugstack)=="function" and debugstack(2,20,20) or ""
            sdm_RecordInternalError(message,stack)
        end)
        busy=false
        return previous(message)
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
    lines[#lines+1]="Automatic error capture: "..(enabled and "enabled" or "disabled").." | handler active: "..tostring(installed)
    lines[#lines+1]="Recorded internal error groups: "..count
    for _,e in ipairs(d.errors) do
        lines[#lines+1]=string.format("%s | %s | %s | count=%d | first=%s | last=%s",e.version,e.location,e.category,e.count,tostring(e.first),tostring(e.last))
        if e.frames and #e.frames>0 then lines[#lines+1]="  SDM locations: "..table.concat(e.frames," > ") end
    end
    if d.lastValidation then local v=d.lastValidation; lines[#lines+1]=string.format("Last persisted rejection: %s | %s | %s | bytes=%d | longest=%d | line=%d",v.version,v.code,v.kind,v.bytes,v.longest,v.line) end
    lines[#lines+1]="Privacy: only SDM locations/categories/counts; exact Lua error may be attached separately. Nothing is sent."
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
