local _, F = ...
local cache, pending, snapshot, owner = {}, nil, nil, nil
local lastRequest, issuing, active = -math.huge, false, false
local scheduled = false
local function trace(reason)
    if F.status["Last mouseover"] ~= reason and F.db.debug then print("FIL mouseover: " .. reason) end
    F.status["Last mouseover"] = reason
end
local function guid(unit)
    if not F.readable(unit) or not unit or not UnitExists(unit) then return end
    local value = UnitGUID(unit)
    if F.readable(value) then return value end
end
local function manual()
    return InspectFrame and InspectFrame.unit
end
function F.cachedGUID(key)
    local entry = key and cache[key]
    if entry and GetTime() - entry.time < 120 then return entry.level end
end
function F.cached(unit)
    return F.cachedGUID(guid(unit))
end

local function paint()
    local unit = manual()
    local key = guid(unit)
    local parent = InspectPaperDollFrame or InspectFrame
    F.panel("Inspect", parent, key and key == owner and snapshot, F.db.inspect and key)
    F.status.inspect = parent and "inspect frame attached" or "waiting for Blizzard_InspectUI"
end
local function queue() F.defer("inspect", paint) end

local function remember(key, slots, unit)
    local level
    -- Only query the native inspect result for the matching ready inspection.
    if unit and guid(unit) == key and C_PaperDollInfo and C_PaperDollInfo.GetInspectItemLevel then
        local value = C_PaperDollInfo.GetInspectItemLevel(unit)
        if F.readable(value) and type(value) == "number" and value > 0 and value < math.huge then
            level = value
        end
    end
    level = level or F.average(slots, false)
    if not level then return end
    local now = GetTime()
    for id, entry in pairs(cache) do
        if now - entry.time >= 120 then cache[id] = nil end
    end
    cache[key] = {level=level, time=now}
end

local request
local function observe(unit)
    lastRequest = GetTime()
    pending = {guid=guid(unit), own=issuing}
    local observed = pending
    if C_Timer and C_Timer.After then
        C_Timer.After(observed.own and 6 or 12, function()
            if pending ~= observed then return end
            pending = nil
            trace("inspection response timed out")
            if not observed.own or guid("mouseover") ~= observed.guid then F.run("inspect", request) end
        end)
    end
    snapshot, owner = nil, nil
    if manual() then F.run("inspect", paint) end
end
request = function()
    if not F.db.mouseover then return end
    local key = guid("mouseover")
    if not key or not UnitIsPlayer("mouseover") or UnitIsUnit("mouseover","player") or F.cached("mouseover") then return end
    if not active then trace("passive only; see Mouseover inspection") return end
    if manual() then trace("manual inspection active") return end
    if InCombatLockdown() then trace("waiting for combat to end") return end
    if pending then trace("waiting for inspection response") return end
    if not CanInspect("mouseover") then trace("client declined inspection") return end
    -- CanInspect is the eligibility check used by Forever's own inspect UI.
    -- CheckInteractDistance tests the achievement interaction, which can reject
    -- a valid mouseover token. Let the server enforce inspection distance.
    local delay = 4 - (GetTime() - lastRequest)
    if delay > 0 then
        if not scheduled then
            scheduled = true
            C_Timer.After(delay, function()
                scheduled = false
                F.run("inspect", request)
            end)
        end
        return
    end
    issuing = true
    trace("inspection requested")
    NotifyInspect("mouseover")
    issuing = false
end

function F.requestHover(unit)
    if UnitIsUnit(unit, "mouseover") then
        F.defer("inspectHover", function() F.run("inspect", request) end)
    end
end

F.module("inspect", function()
    if not (F.inventory and UnitGUID and UnitExists and UnitIsPlayer and UnitIsUnit and GetTime) then
        F.status.inspect = "unsupported inventory or unit identity API"
        return
    end
    local function attach()
        F.panelWatch(InspectPaperDollFrame or InspectFrame, queue)
        queue()
    end
    if hooksecurefunc and NotifyInspect and ClearInspectPlayer then
        hooksecurefunc("NotifyInspect", function(unit) F.run("inspect", observe, unit) end)
        hooksecurefunc("ClearInspectPlayer", function()
            pending, snapshot, owner = nil, nil, nil
            queue()
        end)
        active = CanInspect and InCombatLockdown and C_Timer and C_Timer.After
    end
    F.status["Mouseover inspection"] = active and "enabled, shared requests observed" or "passive cache only (missing request, hook or timer API)"
    F.status["GetInspectItemLevel"] = type(C_PaperDollInfo and C_PaperDollInfo.GetInspectItemLevel)
    F.on("inspect", "INSPECT_READY", function(key)
        if not F.readable(key) or not key then return end
        if pending and pending.guid ~= key then return end
        pending = nil
        local unit = manual()
        if not unit and F.db.mouseover then unit = "mouseover" end
        if guid(unit) ~= key then request() return end
        snapshot, owner = F.snapshot(unit), key
        cache[key] = nil
        remember(key, snapshot, unit)
        trace(cache[key] and "average cached" or "waiting for equipment data")
        local captured = snapshot
        local function retry()
            if owner ~= key or snapshot ~= captured or cache[key] or guid(unit) ~= key then return end
            captured = F.snapshot(unit)
            snapshot = captured
            remember(key, snapshot, unit)
            paint()
            if cache[key] then
                trace("average cached")
                if F.refreshUnitTip then F.refreshUnitTip(key) end
            end
        end
        if not cache[key] and C_Timer and C_Timer.After then
            for _, delay in ipairs({0.25, 1, 2}) do C_Timer.After(delay, function() F.run("inspect", retry) end) end
        end
        paint()
        if F.refreshUnitTip then F.refreshUnitTip(key) end
    end)
    F.on("inspect", "UPDATE_MOUSEOVER_UNIT", function() F.defer("inspectHover", function() F.run("inspect", request) end) end)
    F.on("inspect", "PLAYER_REGEN_ENABLED", request)
    F.on("inspect", "PLAYER_TARGET_CHANGED", queue)
    F.on("inspect", "ADDON_LOADED", attach)
    F.on("inspect", "SETTINGS", queue)
    table.insert(F.itemListeners, function()
        F.run("inspect", function()
            if owner and snapshot and not cache[owner] then
                local unit = manual() or "mouseover"
                if guid(unit) == owner then snapshot = F.snapshot(unit) end
                remember(owner, snapshot)
                if F.refreshUnitTip then F.refreshUnitTip(owner) end
            end
            queue()
        end)
    end)
    attach()
end)
