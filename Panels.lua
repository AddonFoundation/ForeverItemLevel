local _, F = ...
local averages, watched = {}, {}
local statLabel, statAnchor

local function statsAverage(average, enabled)
    local pane = CharacterStatsPaneScrollBox
    local scroll = pane and pane.ScrollBox
    if not scroll or not scroll.GetPoint or not scroll.SetPoint then return false end
    if scroll.IsProtected and scroll:IsProtected() and InCombatLockdown() then
        return statLabel and statLabel:IsShown()
    end
    if not enabled then
        if statAnchor then
            scroll:SetPoint(statAnchor[1], statAnchor[2], statAnchor[3], statAnchor[4], statAnchor[5])
            statAnchor = nil
        end
        if statLabel then statLabel:Hide() end
        return false
    end
    if not pane:IsVisible() then return false end
    if not statAnchor then
        for i = 1, scroll:GetNumPoints() do
            local point, relative, relativePoint, x, y = scroll:GetPoint(i)
            if point == "TOPLEFT" then
                statAnchor = {point, relative or pane, relativePoint, x, y}
                scroll:SetPoint(point, relative or pane, relativePoint, x, y - 25)
                break
            end
        end
    end
    if not statAnchor then return false end
    if not statLabel then
        statLabel = pane:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        local font, size, flags = statLabel:GetFont()
        statLabel:SetFont(font, size + 2, flags)
        statLabel:SetPoint("BOTTOM", scroll, "TOP", 0, 5)
        statLabel:SetTextColor(1, 0.82, 0)
    end
    statLabel:SetText(average and ("Item Level: %.1f"):format(average) or "Item Level: pending")
    statLabel:Show()
    return true
end

function F.panel(prefix, parent, slots, enabled)
    local label = averages[prefix]
    if not parent or not parent:IsVisible() then return end
    local found = 0
    for s, name in ipairs(F.names) do
        local button = _G[prefix .. name .. "Slot"]
        if button then
            found = found + 1
            F.overlay(button, enabled and slots and slots[s], s)
        end
    end
    if not enabled or found == 0 then
        if label then label:Hide() end
        if prefix == "Character" then statsAverage(nil, false) end
        return found
    end
    local average = F.average(slots, prefix == "Character")
    if prefix == "Character" and statsAverage(average, true) then
        if label then label:Hide() end
        return found
    end
    if not label then
        label = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        local wrist = _G[prefix .. "WristSlot"]
        if wrist then label:SetPoint("TOPLEFT", wrist, "BOTTOMLEFT", 0, -6)
        else label:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", 8, 8) end
        averages[prefix] = label
    end
    label:SetText(average and ("Avg: %.1f"):format(average) or "Avg: pending")
    label:Show()
    return found
end

function F.panelWatch(frame, callback)
    if frame and not watched[frame] then
        watched[frame] = true
        F.watch(frame, "OnShow", callback)
    end
end

F.module("character", function()
    local function refresh()
        local frame = PaperDollFrame or CharacterFrame
        local slots
        if frame and frame:IsVisible() and F.db.character then slots = F.snapshot("player") end
        local count = F.panel("Character", frame, slots, F.db.character)
        F.status.character = not F.inventory and "missing inventory API" or
            (count and ("visible layout: " .. count .. " slot frames") or (frame and "attached, panel closed" or "waiting for paper doll"))
    end
    local function queue() F.defer("character", refresh) end
    local function attach()
        F.panelWatch(PaperDollFrame or CharacterFrame, queue)
        local stats = CharacterStatsPaneScrollBox
        if stats and not watched[stats] then
            F.panelWatch(stats, queue)
            F.watch(stats, "OnHide", queue)
        end
        queue()
    end
    for _, event in ipairs({"PLAYER_EQUIPMENT_CHANGED","PLAYER_ENTERING_WORLD","PLAYER_AVG_ITEM_LEVEL_UPDATE","PLAYER_REGEN_ENABLED","SETTINGS"}) do
        F.on("character", event, queue)
    end
    F.on("character", "ADDON_LOADED", attach)
    table.insert(F.itemListeners, queue)
    attach()
end)
