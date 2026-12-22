local _, F = ...
local frames = {"GameTooltip","ItemRefTooltip","ShoppingTooltip1","ShoppingTooltip2","ItemRefShoppingTooltip1","ItemRefShoppingTooltip2"}
local function usable(t)
    return t and not (t.IsForbidden and t:IsForbidden()) and t.GetName and t:GetName() and t.NumLines and t.AddLine
end
local function lines(t)
    local seen = {}
    local prefix = t:GetName() .. "TextLeft"
    for i = 1, t:NumLines() do
        local line = _G[prefix .. i]
        local value = line and line:GetText()
        if F.readable(value) and type(value) == "string" then
            seen[value:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")] = true
        end
    end
    return seen
end

local function hasNativeLevel(data, level)
    local kind = Enum and Enum.TooltipDataLineType and Enum.TooltipDataLineType.ItemLevel
    if not kind or not data or not F.readable(data.lines) or not data.lines then return false end
    if canaccesstable and not canaccesstable(data.lines) then return false end
    for _, line in ipairs(data.lines) do
        if F.readable(line) and (not canaccesstable or canaccesstable(line))
            and F.readable(line.type) and line.type == kind then
            local value = line.leftText
            if F.readable(value) and type(value) == "string"
                and value:find("%f[%d]" .. level .. "%f[%D]") then return true end
        end
    end
    return false
end

local function itemLink(t, data)
    local link
    if data then
        if not F.readable(data.guid) or not F.readable(data.hyperlink) then return end
        link = data.hyperlink
        if not link and data.guid and C_Item and C_Item.GetItemLinkByGUID then link = C_Item.GetItemLinkByGUID(data.guid) end
    end
    if not link and t.GetItem then link = select(2, t:GetItem()) end
    return link
end

local function itemTip(t, data)
    if not F.db.tooltips or not usable(t) then return end
    local level, _, equip = F.info(itemLink(t, data))
    if not level then return end
    local seen = lines(t)
    local text = (ITEM_LEVEL or "Item Level %d"):format(level)
    if not seen[text] and not hasNativeLevel(data, level) then t:AddLine(text, 1, 0.82, 0) end
    if not GetInventoryItemLink then return end
    for _, slot in ipairs(F.compare[equip]) do
        local equipped = GetInventoryItemLink("player", slot)
        local old, _, oldType = F.info(equipped)
        if old and not (equip == "INVTYPE_WEAPON" and slot == 17 and oldType ~= "INVTYPE_WEAPON" and oldType ~= "INVTYPE_WEAPONOFFHAND") then
            local diff = level - old
            local label = _G[F.names[slot]:upper() .. "SLOT"] or F.names[slot]
            local delta = ("%s: %+d item levels"):format(label, diff)
            -- Paired slots can share the same localized label.
            if #F.compare[equip] > 1 then delta = ("%s (%d): %+d item levels"):format(label, slot, diff) end
            if not seen[delta] then
                t:AddLine(delta, diff > 0 and 0.2 or 1, diff < 0 and 0.2 or 1, diff == 0 and 1 or 0.2)
            end
        end
    end
end

local function displayedUnit(t, data)
    if not F.readable(data) or (data and canaccesstable and not canaccesstable(data)) then return end
    if data and not F.readable(data.guid) then return end
    if data and data.guid then
        local hoverGUID = UnitGUID("mouseover")
        if F.readable(hoverGUID) and hoverGUID == data.guid then return "mouseover" end
    end
    if data and data.guid and UnitTokenFromGUID then
        local unit = UnitTokenFromGUID(data.guid)
        if F.readable(unit) and unit then return unit end
    end
    if t.GetUnit then return select(2, t:GetUnit()) end
end

local function unitTip(t, data)
    if not F.db.mouseover or t ~= GameTooltip or not usable(t) then return end
    if not F.readable(data) or (data and canaccesstable and not canaccesstable(data)) then return end
    -- The world-cursor tooltip can have a GUID before it has a usable unit token.
    local key = data and data.guid
    if not F.readable(key) then return end
    local unit = displayedUnit(t, data)
    if not key and F.readable(unit) and unit then key = UnitGUID(unit) end
    if not F.readable(key) or not key then
        F.status["Unit tooltip display"] = "waiting for tooltip GUID"
        return
    end
    local level = F.cachedGUID and F.cachedGUID(key)
    if F.readable(unit) and unit then
        local current = UnitGUID(unit)
        if F.readable(current) and current == key and UnitIsPlayer(unit) then
            if UnitIsUnit(unit, "player") then level = F.average(F.snapshot(unit), true)
            elseif not level and F.requestHover then F.requestHover(unit) end
        end
    end
    if level then
        local text = ("Equipped Item Level: %.1f"):format(level)
        if not lines(t)[text] then t:AddLine(text, 1, 0.82, 0) end
        F.status["Unit tooltip display"] = "average line added"
    else
        F.status["Unit tooltip display"] = "no cached average for displayed GUID"
    end
end

local function install(key, kind, fn)
    local processor = TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall
    local id = Enum and Enum.TooltipDataType and Enum.TooltipDataType[kind]
    local function process(t, data)
        if not usable(t) then return end
        if not F.readable(data) or (data and canaccesstable and not canaccesstable(data)) then return end
        if kind ~= "Unit" and data and t.GetPrimaryTooltipData and t:GetPrimaryTooltipData() ~= data then return end
        for _, name in ipairs(frames) do
            if _G[name] == t then F.run(key, fn, t, data) return end
        end
    end
    if processor and id then
        processor(id, process)
        F.status[key] = "TooltipDataProcessor / " .. kind
    else
        local count, script = 0, "OnTooltipSet" .. kind
        for _, name in ipairs(frames) do
            local t = _G[name]
            if usable(t) and t.HasScript and t:HasScript(script) then
                F.watch(t, script, function(self) F.run(key, fn, self) end)
                count = count + 1
            end
        end
        F.status[key] = count > 0 and ("legacy hooks: " .. count) or ("unsupported " .. kind .. " tooltip")
    end
end

F.module("tooltips", function()
    install("tooltips", "Item", itemTip)
    local nameType = Enum and Enum.TooltipDataLineType and Enum.TooltipDataLineType.ItemName
    if nameType and TooltipDataProcessor and TooltipDataProcessor.AddLinePostCall then
        TooltipDataProcessor.AddLinePostCall(nameType, function(t, line)
            if not F.db.tooltips or not usable(t) or _G[t:GetName()] ~= t then return end
            local allowed = false
            for _, name in ipairs(frames) do if t == _G[name] then allowed = true break end end
            if not allowed or not t.GetPrimaryTooltipData then return end
            local data = t:GetPrimaryTooltipData()
            if not F.readable(data) or not data or (canaccesstable and not canaccesstable(data)) then return end
            local rows = data.lines
            if not F.readable(rows) or not rows or (canaccesstable and not canaccesstable(rows)) or rows[1] ~= line then return end
            F.run("tooltips", function()
                local level = F.info(itemLink(t, data))
                if not level or hasNativeLevel(data, level) then return end
                local text = (ITEM_LEVEL or "Item Level %d"):format(level)
                for _, row in ipairs(rows) do
                    if F.readable(row) and (not canaccesstable or canaccesstable(row))
                        and F.readable(row.leftText) and row.leftText == text then return end
                end
                if not lines(t)[text] then t:AddLine(text, 1, 0.82, 0) end
            end)
        end)
    end
    local function update()
        for _, name in ipairs(frames) do
            local t = _G[name]
            if usable(t) and t:IsShown() and t.RebuildFromTooltipInfo and t.IsTooltipType and Enum and Enum.TooltipDataType
                and t:IsTooltipType(Enum.TooltipDataType.Item) then t:RebuildFromTooltipInfo() end
        end
    end
    local function queue() F.defer("tooltips", update) end
    table.insert(F.itemListeners, queue)
    F.on("tooltips", "PLAYER_EQUIPMENT_CHANGED", queue)
    F.on("tooltips", "SETTINGS", queue)
end)
F.module("unitTooltip", function()
    local function refresh(key)
        local t = GameTooltip
        if not F.db.mouseover then return end
        if not usable(t) or not t:IsShown() then
            F.status["Unit tooltip display"] = "GameTooltip hidden or unavailable"
            return
        end
        local data = t.GetPrimaryTooltipData and t:GetPrimaryTooltipData()
        if not F.readable(data) or (data and canaccesstable and not canaccesstable(data)) then return end
        if data and t.IsTooltipType and Enum and Enum.TooltipDataType and not t:IsTooltipType(Enum.TooltipDataType.Unit) then
            F.status["Unit tooltip display"] = "GameTooltip is not a unit"
            return
        end
        local current = data and data.guid
        if not F.readable(current) then return end
        if not current then
            local unit = displayedUnit(t, data)
            if F.readable(unit) and unit then current = UnitGUID(unit) end
        end
        if F.readable(current) and current and (not key or current == key) then
            local before = t:NumLines()
            F.run("unitTooltip", unitTip, t, data)
            if t:NumLines() > before then t:Show() end
        else
            F.status["Unit tooltip display"] = "waiting for tooltip GUID"
        end
    end
    local function queue()
        F.defer("unitTooltipRefresh", function() F.run("unitTooltip", refresh) end)
    end
    install("unitTooltip", "Unit", function(t, data)
        if t ~= GameTooltip then return end
        unitTip(t, data)
        queue()
    end)
    F.refreshUnitTip = function()
        queue()
        -- Give the client and other tooltip callbacks time to finish rebuilding.
        if C_Timer and C_Timer.After then C_Timer.After(0.2, queue) end
    end
    F.watch(GameTooltip, "OnShow", queue)
    F.on("unitTooltip", "UPDATE_MOUSEOVER_UNIT", queue)
    F.on("unitTooltip", "SETTINGS", queue)
end)
