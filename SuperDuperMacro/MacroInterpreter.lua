-- Super Duper Macro: visual interpreter for WotLK 3.3.5a, updated by El Mapache Warmane.
-- This module observes the native macro sequence. It never casts spells,
-- clicks secure buttons, or changes protected action attributes in combat.
local trim = strtrim or function(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
local handlers = {}
local commands = {}
local question = "Interface\\Icons\\INV_Misc_QuestionMark"
local function SpellBookIndex(name, rank)
    if not name then return end
    local total = 0
    for i = 1, GetNumSpellTabs() do
        local _, _, offset, count = GetSpellTabInfo(i)
        total = math.max(total, (offset or 0) + (count or 0))
    end
    for i = total, 1, -1 do
        local n, r = GetSpellName(i, BOOKTYPE_SPELL)
        if n == name and (not rank or rank == "" or r == rank) then return i end
    end
end
local function ResolveSpell(value, target)
    if type(value) ~= "string" or value == "" then return end
    local clean = trim((value:gsub("^!", "")))
    if clean == "" or clean:lower() == "null" then return end
    local name, rank, texture = GetSpellInfo(clean)
    -- GetSpellName takes a numeric spellbook index, not a spell name.
    local base, explicit = clean:match("^(.-)%s*%((.-)%)$")
    local index
    if base and explicit ~= "" then
        index = SpellBookIndex(base, explicit)
        if index then
            name, rank = GetSpellName(index, BOOKTYPE_SPELL)
            texture = GetSpellTexture(index, BOOKTYPE_SPELL)
        end
    end
    if name then
        return {kind = "spell", name = name, rank = rank, target = target, texture = texture, index = index, query = clean}
    end
    -- A mount/pet may be represented by a companion rather than a spellbook spell.
    if GetNumCompanions and GetCompanionInfo then
        for _, kind in ipairs({"MOUNT", "CRITTER"}) do
            for i = 1, GetNumCompanions(kind) do
                local _, n, _, tex = GetCompanionInfo(kind, i)
                if n == clean then return {kind = "companion", name = n, texture = tex, target = target} end
            end
        end
    end
end
local function ResolveItem(value, target)
    if type(value) ~= "string" or value == "" then return end
    local name, bag, slot = SecureCmdItemParse(value)
    -- 3.3.5 SecureCmdItemParse returns string captures, including bag "0".
    bag, slot = tonumber(bag), tonumber(slot)
    local link, tex
    if bag ~= nil and slot ~= nil then
        link = GetContainerItemLink(bag, slot)
        tex = GetContainerItemInfo(bag, slot)
    elseif slot ~= nil then
        link = GetInventoryItemLink("player", slot)
        tex = GetInventoryItemTexture("player", slot)
    end
    if slot ~= nil and not link and not tex then return end
    local item = link or name or value
    local n, l, _, _, _, _, _, _, _, icon = GetItemInfo(item)
    if n or tex or (slot and link) then
        link = link or l
        return {kind = "item", name = n or name, link = link, texture = tex or icon, target = target, bag = bag, slot = slot, query = link or n or name}
    end
end
local function SpellOrItem(value, target)
    if not value or value == "" then return end
    -- Items in equipment/bag slots take precedence for numeric /use arguments.
    local name, bag, slot = SecureCmdItemParse(value)
    if slot ~= nil or (name and GetItemInfo(name)) then return ResolveItem(value, target) end
    return ResolveSpell(value, target)
end
handlers.CAST = function(msg)
    local value, target = SecureCmdOptionParse(msg)
    return SpellOrItem(value, target)
end
handlers.USE = handlers.CAST
handlers.CASTSEQUENCE = function(msg)
    local sequence, target = SecureCmdOptionParse(msg)
    if not sequence or sequence == "" then return end
    local _, item, spell = QueryCastSequence(sequence)
    -- QueryCastSequence also returns an item's spell (sometimes "").
    -- The item owns the icon, bag/slot and cooldown in that case.
    if item then return ResolveItem(item, target), true end
    if spell then return ResolveSpell(spell, target), true end
    -- An active sequence with no resolvable next spell (e.g. null) is not
    -- a reason to display an unrelated later /use command.
    return nil, true
end
handlers.CASTRANDOM = function(msg)
    local values, target = SecureCmdOptionParse(msg)
    if not values or values == "" then return end
    return SpellOrItem(trim(values:match("^[^,]+") or ""), target)
end
handlers.USERANDOM = handlers.CASTRANDOM
handlers.EQUIP = function(msg)
    local value, target = SecureCmdOptionParse(msg)
    return ResolveItem(value, target)
end
handlers.EQUIP_TO_SLOT = function(msg)
    local value = SecureCmdOptionParse(msg)
    local item = value and value:match("^%d+%s+(.+)$")
    -- The leading number is the destination, not the item being displayed.
    return ResolveItem(item)
end
local aliases = {CAST = "/cast", USE = "/use", CASTSEQUENCE = "/castsequence", CASTRANDOM = "/castrandom", USERANDOM = "/userandom", EQUIP = "/equip", EQUIP_TO_SLOT = "/equipslot"}
for kind, handler in pairs(handlers) do
    commands[aliases[kind]:upper()] = handler
    local i = 1
    while _G["SLASH_" .. kind .. i] do
        commands[_G["SLASH_" .. kind .. i]:upper()] = handler
        i = i + 1
    end
end
sdm_importantSlashHash = commands

-- Parse once per applied macro revision, but evaluate conditionals and sequences
-- each time. Explicit #show/#showtooltip wins even if not at the start.
local function Compile(text)
    local c = {lines = {}}
    if type(text) ~= "string" then return c end
    for raw in text:gmatch("[^\r\n]+") do
        local line = trim(raw)
        local directive, args = line:match("^(#[^%s]+)%s*(.*)$")
        directive = directive and directive:lower()
        if directive == "#showtooltip" or directive == "#show" then
            c.show = 1
            if directive == "#showtooltip" then c.tooltip = 1 end
            if args ~= "" and not c.explicit then c.explicit = args end
        else
            local cmd, msg = line:match("^(/[^%s]+)%s*(.*)$")
            local handler = cmd and commands[cmd:upper()]
            if handler then c.lines[#c.lines + 1] = {handler = handler, msg = trim(msg)} end
        end
    end
    return c
end
local function Evaluate(c)
    if c.explicit then return handlers.CAST(c.explicit), c.show, c.tooltip end
    for _, line in ipairs(c.lines) do
        local action, active = line.handler(line.msg)
        if action or active then return action, c.show, c.tooltip end
    end
    return nil, c.show, c.tooltip
end
function sdm_GetMacrotextAction(text)
    local a, show, tooltip = Evaluate(Compile(text))
    if a then return a.kind, a.name, a.rank or a.link, a.target, show, tooltip, a.texture, a.bag, a.slot end
    return nil, nil, nil, nil, show, tooltip
end
local compiled = setmetatable({}, {__mode = "k"})
local function AppliedAction(mTab)
    local c = compiled[mTab]
    if not c then c = Compile(mTab.text); compiled[mTab] = c end
    return Evaluate(c)
end

local known, active, painted = {}, {}, {}
local pools = {
    {"ActionButton", 12}, {"BonusActionButton", 12},
    {"MultiBarBottomLeftButton", 12}, {"MultiBarBottomRightButton", 12},
    {"MultiBarRightButton", 12}, {"MultiBarLeftButton", 12},
    {"DominosActionButton", 120}, {"BT4Button", 120},
}
local function ValidSlot(slot)
    slot = tonumber(slot)
    if slot and slot > 0 and slot == math.floor(slot) then return slot end
end
local function ButtonSlot(btn)
    if not btn then return end
    -- LAB uses a numeric action for spells/items as well. Check the type first.
    if btn._state_type then
        if btn._state_type == "action" then return ValidSlot(btn._state_action) end
        return
    end
    if btn.GetAttribute then
        local kind = btn:GetAttribute("type")
        if kind and kind ~= "action" then return end
    end
    if btn.action then return ValidSlot(btn.action) end
    if btn.GetAttribute and btn:GetAttribute("type") == "action" then
        if ActionButton_CalculateAction then return ValidSlot(ActionButton_CalculateAction(btn)) end
        return ValidSlot(btn:GetAttribute("action"))
    end
end
local function DynamicForSlot(slot)
    if not slot then return end
    local kind, index = GetActionInfo(slot)
    if kind ~= "macro" or type(index) ~= "number" then return end
    local id = sdm_GetSdmID(index)
    local mTab = id and sdm_GetAppliedMacro(id)
    -- Short macros use Blizzard's own exact icon/tooltip engine. We only
    -- supplement an extended proxy, and only if the question mark was selected.
    if mTab and mTab.type == "b" and mTab.extended and mTab.icon == 1 and ((index > 36) == mTab.perCharacter) then return mTab end
end
local function Regions(btn)
    local name = btn:GetName()
    return btn.icon or btn.Icon or (name and _G[name .. "Icon"]), btn.cooldown or btn.Cooldown or (name and _G[name .. "Cooldown"])
end
local function SetColor(icon, usable, mana)
    if not icon or not icon.SetVertexColor then return end
    if usable then icon:SetVertexColor(1, 1, 1)
    elseif mana then icon:SetVertexColor(.5, .5, 1)
    else icon:SetVertexColor(.4, .4, .4) end
end
-- A cooldown is a running animation, not a texture. Avoid restarting it on
-- every 200ms poll. Track the last timer actually written, including writes
-- from Blizzard/LibActionButton, instead of caching only SDM's desired values.
local function Observe(event, btn, ...)
    if type(sdm_DevObserve)=="function" then
        local ok = pcall(sdm_DevObserve, event, btn, ...)
        if not ok then sdm_DevObserve=nil end
    end
end
local cooldownState = setmetatable({}, {__mode = "k"})
local buttonCooldown = setmetatable({}, {__mode = "k"})
local function NormalizeTimer(start, duration, enable)
    start, duration = tonumber(start) or 0, tonumber(duration) or 0
    if enable == true then enable = 1 else enable = tonumber(enable) or 0 end
    if start <= 0 or duration <= 0 or enable <= 0 then return 0, 0, 0 end
    return start, duration, enable
end
local function ReleaseCooldown(btn)
    local cd = buttonCooldown[btn]
    if cd then cooldownState[cd] = nil; buttonCooldown[btn] = nil end
    return cd
end
local function SetCooldown(btn, cd, start, duration, enable)
    if not cd or not CooldownFrame_SetTimer then return end
    if buttonCooldown[btn] ~= cd then
        ReleaseCooldown(btn)
        buttonCooldown[btn] = cd
    end
    local state = cooldownState[cd]
    if not state or state.button ~= btn then
        state = {button = btn}
        cooldownState[cd] = state
    end
    start, duration, enable = NormalizeTimer(start, duration, enable)
    if state.start == start and state.duration == duration and state.enable == enable then return end
    Observe("sdm_timer", btn, start, duration, enable)
    -- Set state first: secure post-hook observes the write synchronously.
    state.start, state.duration, state.enable = start, duration, enable
    state.writing = true
    CooldownFrame_SetTimer(cd, start, duration, enable)
    state.writing = nil
end
local function RestoreNative(btn, slot)
    ReleaseCooldown(btn)
    if not painted[btn] then return end
    painted[btn] = nil
    if not slot then return end -- the other button type owns its rendering
    local icon, cd = Regions(btn)
    if icon and icon.SetTexture then icon:SetTexture(GetActionTexture(slot)) end
    SetColor(icon, IsUsableAction(slot))
    if cd and CooldownFrame_SetTimer then
        local start, duration, enable = NormalizeTimer(GetActionCooldown(slot))
        CooldownFrame_SetTimer(cd, start, duration, enable)
    end
end
local function Paint(btn, slot, mTab, result, cooldownOnly)
    local icon, cd = Regions(btn)
    if not icon or not icon.SetTexture then return end
    local a = result
    painted[btn] = true
    if not cooldownOnly then
        local texture = a and a.texture or question
        if not icon.GetTexture or icon:GetTexture() ~= texture then icon:SetTexture(texture); Observe("icon_change",btn) end
    end
    local start, duration, enable, usable, mana
    if a and a.kind == "spell" then
        if a.index then
            start, duration, enable = GetSpellCooldown(a.index, BOOKTYPE_SPELL)
            -- IsUsableSpell accepts spell names on this client; rank is kept.
            usable, mana = IsUsableSpell(a.query)
        else
            start, duration, enable = GetSpellCooldown(a.query)
            usable, mana = IsUsableSpell(a.query)
        end
    elseif a and a.kind == "item" then
        if a.bag ~= nil and a.slot ~= nil then
            start, duration, enable = GetContainerItemCooldown(a.bag, a.slot)
        elseif a.slot ~= nil then
            start, duration, enable = GetInventoryItemCooldown("player", a.slot)
        elseif a.link then
            local id = tonumber(a.link:match("item:(%d+)"))
            if id then start, duration, enable = GetItemCooldown(id) end
        end
        if a.query and IsUsableItem then usable, mana = IsUsableItem(a.query) else usable = true end
    else
        usable = true
    end
    if not cooldownOnly then SetColor(icon, usable, mana) end
    SetCooldown(btn, cd, start, duration, enable)
end
local function UpdateButton(btn, results, cooldownOnly)
    local slot = ButtonSlot(btn)
    local mTab = DynamicForSlot(slot)
    if not mTab then active[btn] = nil; RestoreNative(btn, slot); return end
    active[btn] = true
    if not btn:IsVisible() then return end
    local cached = results and results[mTab]
    if not cached then
        cached = {AppliedAction(mTab)}
        if results then results[mTab] = cached end
    end
    Paint(btn, slot, mTab, cached[1], cooldownOnly)
end
-- Both WotLK FrameXML and the WotLK ElvUI LibActionButton use this helper.
-- Leave every unmanaged cooldown alone. If native code changes a managed
-- timer, re-evaluate the current action before restoring its correct timer.
if type(CooldownFrame_SetTimer) == "function" then
    hooksecurefunc("CooldownFrame_SetTimer", function(cd, start, duration, enable)
        local state = cooldownState[cd]
        if not state then return end
        state.start, state.duration, state.enable = NormalizeTimer(start, duration, enable)
        if state.writing then return end
        local btn = state.button
        Observe("native_timer",btn,state.start,state.duration,state.enable)
        if not DynamicForSlot(ButtonSlot(btn)) then
            ReleaseCooldown(btn)
            return
        end
        UpdateButton(btn, nil, true)
    end)
end
local function Discover()
    for _, pool in ipairs(pools) do
        for i = 1, pool[2] do local btn = _G[pool[1] .. i]; if btn then known[btn] = true end end
    end
    for bar = 1, 15 do
        for i = 1, 12 do local btn = _G["ElvUI_Bar" .. bar .. "Button" .. i]; if btn then known[btn] = true end end
    end
end
local function Refresh(rebuild)
    local results = {}
    if rebuild then
        Discover()
        for btn in pairs(known) do UpdateButton(btn, results) end
    else
        for btn in pairs(active) do UpdateButton(btn, results) end
    end
end
local dirty, pending = true, true
local function Schedule(rebuild)
    pending = true
    if rebuild then dirty = true end
end
local function AfterNativeButton(btn)
    if not btn then return end
    known[btn] = true
    -- Native buttons may redraw after the event. Repaint their visual regions
    -- only, with no call to protected methods.
    UpdateButton(btn)
end
for _, name in ipairs({"ActionButton_Update", "ActionButton_UpdateCooldown", "ActionButton_UpdateUsable"}) do
    if type(_G[name]) == "function" then hooksecurefunc(name, AfterNativeButton) end
end
if GameTooltip and GameTooltip.SetAction then
    hooksecurefunc(GameTooltip, "SetAction", function(self, slot)
        local mTab = DynamicForSlot(ValidSlot(slot))
        if not mTab then return end
        local a, _, tooltip = AppliedAction(mTab)
        if not tooltip or not a then return end
        if a.kind == "spell" then
            local index = a.index or SpellBookIndex(a.name, a.rank)
            if index then self:SetSpell(index, BOOKTYPE_SPELL)
            else local link = GetSpellLink(a.query); if link then self:SetHyperlink(link) end end
        elseif a.kind == "item" then
            if a.bag ~= nil and a.slot ~= nil then self:SetBagItem(a.bag, a.slot)
            elseif a.slot ~= nil then self:SetInventoryItem("player", a.slot)
            elseif a.link then self:SetHyperlink(a.link) end
        end
    end)
end
hooksecurefunc("sdm_SetUpMacro", function() Schedule(true) end)
local driver = CreateFrame("Frame")
local rebuildEvents = {PLAYER_LOGIN = true, PLAYER_ENTERING_WORLD = true, ADDON_LOADED = true, ACTIONBAR_SLOT_CHANGED = true, ACTIONBAR_PAGE_CHANGED = true, UPDATE_BONUS_ACTIONBAR = true, UPDATE_MACROS = true, UPDATE_SHAPESHIFT_FORM = true}
for event in pairs(rebuildEvents) do driver:RegisterEvent(event) end
for _, event in ipairs({"UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_SENT", "SPELL_UPDATE_COOLDOWN", "ACTIONBAR_UPDATE_COOLDOWN", "SPELL_UPDATE_USABLE", "PLAYER_TARGET_CHANGED", "MODIFIER_STATE_CHANGED", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED", "BAG_UPDATE", "PLAYER_EQUIPMENT_CHANGED"}) do driver:RegisterEvent(event) end
local elapsed, discoverElapsed = 0, 0
driver:SetScript("OnEvent", function(_, event, unit)
    if (event == "UNIT_SPELLCAST_SUCCEEDED" or event == "UNIT_SPELLCAST_SENT") and unit ~= "player" then return end
    Schedule(rebuildEvents[event])
end)
driver:SetScript("OnUpdate", function(_, delta)
    elapsed, discoverElapsed = elapsed + delta, discoverElapsed + delta
    if discoverElapsed >= 2 then dirty = true; discoverElapsed = 0 end
    if elapsed < .2 then return end
    elapsed = 0
    if dirty or pending or next(active) then
        Refresh(dirty)
        dirty, pending = false, false
    end
end)
