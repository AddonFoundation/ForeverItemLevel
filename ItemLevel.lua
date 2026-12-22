local _, F = ...
F.names = {"Head","Neck","Shoulder","Shirt","Chest","Waist","Legs","Feet","Wrist","Hands",
    "Finger0","Finger1","Trinket0","Trinket1","Back","MainHand","SecondaryHand","Ranged","Tabard"}
F.compare = {
    INVTYPE_HEAD={1}, INVTYPE_NECK={2}, INVTYPE_SHOULDER={3}, INVTYPE_BODY={4},
    INVTYPE_CHEST={5}, INVTYPE_ROBE={5}, INVTYPE_WAIST={6}, INVTYPE_LEGS={7},
    INVTYPE_FEET={8}, INVTYPE_WRIST={9}, INVTYPE_HAND={10}, INVTYPE_FINGER={11,12},
    INVTYPE_TRINKET={13,14}, INVTYPE_CLOAK={15}, INVTYPE_WEAPON={16,17},
    INVTYPE_2HWEAPON={16}, INVTYPE_WEAPONMAINHAND={16}, INVTYPE_WEAPONOFFHAND={17},
    INVTYPE_SHIELD={17}, INVTYPE_HOLDABLE={17}, INVTYPE_RANGED={18}, INVTYPE_RANGEDRIGHT={18},
    INVTYPE_THROWN={18}, INVTYPE_RELIC={18}, INVTYPE_TABARD={19},
}
local item = C_Item or {}
local metadata = item.GetItemInfo or GetItemInfo
local detailed = item.GetDetailedItemLevelInfo or GetDetailedItemLevelInfo
local color = item.GetItemQualityColor or GetItemQualityColor
local linkFor, idFor = GetInventoryItemLink, GetInventoryItemID
local awaiting = {}
local nativeAverage = GetAverageItemLevel
local function requestData(id)
    if id and not awaiting[id] then
        awaiting[id] = true
        if item.RequestLoadItemDataByID and not (item.IsItemDataCachedByID and item.IsItemDataCachedByID(id)) then
            item.RequestLoadItemDataByID(id)
        end
    end
end
F.inventory = linkFor and idFor
F.status["Item APIs"] = ("GetItemInfo=%s, GetDetailedItemLevelInfo=%s, inventory link/ID=%s/%s, quality color=%s"):format(
    type(metadata), type(detailed), type(linkFor), type(idFor), type(color))
F.status["GetAverageItemLevel"] = type(GetAverageItemLevel)

function F.info(link)
    if not F.readable(link) or type(link) ~= "string" or not metadata or not detailed then return end
    local name, _, quality, _, _, _, _, _, equip = metadata(link)
    if name and not F.compare[equip] then return end
    local level = name and detailed(link)
    if type(level) == "number" and level > 0 then return level, quality, equip end
    local id = tonumber(link:match("item:(%d+)"))
    requestData(id)
end

function F.snapshot(unit)
    if not F.inventory then return end
    local slots = {}
    for s = 1, #F.names do
        local link, id = linkFor(unit, s), idFor(unit, s)
        if not F.readable(link) or not F.readable(id) then slots[s] = false
        elseif link then slots[s] = link
        elseif id or (GetInventoryItemTexture and GetInventoryItemTexture(unit, s)) then
            slots[s] = false
            requestData(id)
        end
    end
    return slots
end

function F.average(slots, player)
    if not slots then return end
    local total, count, twoHand = 0, 0, false
    for s = 1, 18 do
        if s ~= 4 and not (s == 17 and twoHand and slots[s] == nil) then
            count = count + 1
            if slots[s] ~= nil then
                local level, _, equip = F.info(slots[s])
                if not level then return end
                total = total + level
                if s == 16 then twoHand = equip == "INVTYPE_2HWEAPON" end
            end
        end
    end
    if player and type(nativeAverage) == "function" then
        local ok, _, equipped = pcall(nativeAverage)
        if not ok then
            F.status["GetAverageItemLevel"] = "call failed: " .. tostring(_)
            nativeAverage = nil
        elseif F.readable(equipped) and type(equipped) == "number" and equipped > 0 and equipped < math.huge then
            F.status["Equipped average"] = "native (second return)"
            return equipped
        end
    end
    if player then F.status["Equipped average"] = "FIL slot calculation" end
    if player or total > 0 then return total/count end
end

local labels = setmetatable({}, {__mode="k"})
local leftColumn = { [1]=true,[2]=true,[3]=true,[4]=true,[5]=true,[9]=true,[15]=true,[19]=true }
function F.overlay(button, link, slot)
    if not button then return end
    local label = labels[button]
    local level, quality = F.info(link)
    if not level then
        if label then label:Hide() end
        return
    end
    if not label then
        label = button:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        if label.SetDrawLayer then label:SetDrawLayer("OVERLAY", 7) end
        labels[button] = label
    end
    local font = STANDARD_TEXT_FONT or label:GetFont()
    local style = F.db.style
    local large = slot and style == "icon"
    label:SetFont(font, F.db.size + (large and 4 or 0), large and "THICKOUTLINE" or "OUTLINE")
    label:ClearAllPoints()
    if style == "custom" then
        label:SetPoint(F.db.position, button, F.db.position)
    elseif not slot then
        label:SetPoint("TOPLEFT", button, "TOPLEFT", 2, -2)
    elseif style == "outside" then
        if slot >= 16 and slot <= 18 then label:SetPoint("BOTTOM", button, "TOP", 0, 2)
        elseif leftColumn[slot] then label:SetPoint("LEFT", button, "RIGHT", 4, 0)
        else label:SetPoint("RIGHT", button, "LEFT", -4, 0) end
    else
        label:SetPoint("BOTTOM", button, "BOTTOM", 0, 2)
    end
    local r,g,b = 1,1,1
    if slot and style == "outside" then r,g,b = 1,0.82,0
    elseif F.db.quality and color and quality then r,g,b = color(quality) end
    label:SetTextColor(r,g,b)
    label:SetText(level)
    label:Show()
end

F.module("items", function()
    F.status.items = metadata and detailed and "effective levels by item link" or "missing item API"
    F.on("items", "GET_ITEM_INFO_RECEIVED", function(id, success)
        if awaiting[id] then
            awaiting[id] = nil
            if success ~= false then
                for _, callback in ipairs(F.itemListeners) do callback() end
            end
        end
    end)
end)
F.itemListeners = {}
