local _, F = ...
local bagLink = C_Container and C_Container.GetContainerItemLink or GetContainerItemLink
F.status["Container item link"] = type(bagLink)

-- Bag frames enumerate (index, button). The bank enumerates pooled buttons directly.
local function inventory(key, enumerate, bind)
    F.module(key, function()
        if not bagLink then F.status[key] = "missing container item link API" return end
        local previous, attached = {}, {}
        local queue
        local function attach(frame, methods)
            if attached[frame] then return end
            attached[frame] = true
            F.watch(frame, "OnShow", queue)
            F.watch(frame, "OnHide", queue)
            if hooksecurefunc then
                for _, method in ipairs(methods) do
                    if type(frame[method]) == "function" then hooksecurefunc(frame, method, queue) end
                end
            end
        end
        local function refresh()
            local current = {}
            local function show(button, bag, slot)
                if not button or type(bag) ~= "number" or type(slot) ~= "number" or slot < 1 then return end
                current[button] = true
                F.overlay(button, bagLink(bag, slot))
            end
            F.status[key] = enumerate(attach, F.db[key] and show)
            for button in pairs(previous) do
                if not current[button] then F.overlay(button, nil) end
            end
            previous = current
        end
        queue = function() F.defer(key, refresh) end
        for _, event in ipairs(bind) do F.on(key, event, queue) end
        table.insert(F.itemListeners, queue)
        queue()
    end)
end

inventory("bags", function(attach, show)
    if not ContainerFrameUtil_EnumerateContainerFrames then return "missing container frame iterator" end
    local found = false
    for _, frame in ContainerFrameUtil_EnumerateContainerFrames() do
        if frame.EnumerateValidItems then
            found = true
            attach(frame, {"UpdateItems","UpdateItemLayout"})
            if show and frame:IsVisible() then
                for _, button in frame:EnumerateValidItems() do
                    if button and button.GetBagID and button.GetID and button:IsVisible() then
                        show(button, button:GetBagID(), button:GetID())
                    end
                end
            end
        end
    end
    return found and "Blizzard container frames" or "waiting for bag frames"
end, {"ADDON_LOADED","BAG_UPDATE_DELAYED","BAG_OPEN","BAG_CLOSED","SETTINGS","CVAR_UPDATE"})

inventory("bank", function(attach, show)
    local panel = BankFrame and BankFrame.BankPanel
    if not panel then return "waiting for BankFrame.BankPanel" end
    if not panel.EnumerateValidItems then return "unsupported bank layout" end
    attach(panel, {"GenerateItemSlotsForSelectedTab","RefreshAllItemsForSelectedTab","SetItemDisplayEnabled"})
    if show and panel:IsVisible() and panel.itemButtonPool then
        for button in panel:EnumerateValidItems() do
            if button.GetBankTabID and button.GetContainerSlotID and button:IsVisible() then
                show(button, button:GetBankTabID(), button:GetContainerSlotID())
            end
        end
    end
    return "Blizzard bank panel pool"
end, {"ADDON_LOADED","BANKFRAME_OPENED","BANKFRAME_CLOSED","BAG_UPDATE_DELAYED","SETTINGS"})
