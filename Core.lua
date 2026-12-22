local _, F = ...
local bus = CreateFrame("Frame")
local handlers, modules, queued = {}, {}, {}
F.status, F.failed = {}, {}
local defaults = {
    size = 12, position = "BOTTOMRIGHT", style = "icon", bank = true, mouseover = true,
    character = true, inspect = true, bags = true, tooltips = true, quality = true, debug = false,
}
local anchors = {TOPLEFT=true, TOPRIGHT=true, BOTTOMLEFT=true, BOTTOMRIGHT=true, CENTER=true}

function F.readable(v)
    return not issecretvalue or not issecretvalue(v)
end

function F.run(key, fn, ...)
    if F.failed[key] then return end
    local ok, err = pcall(fn, ...)
    if not ok then
        F.failed[key] = tostring(err)
        print("FIL disabled " .. key .. " for this session: " .. F.failed[key])
    end
end

function F.on(key, event, fn)
    if not handlers[event] then
        if C_EventUtils and C_EventUtils.IsEventValid and not C_EventUtils.IsEventValid(event) then
            F.status[event] = "unsupported event"
            return
        end
        bus:RegisterEvent(event)
        handlers[event] = {}
    end
    table.insert(handlers[event], {key, fn})
end

function F.module(key, fn)
    modules[#modules+1] = {key, fn}
end

function F.defer(key, fn)
    if queued[key] or F.failed[key] then return end
    local function refresh()
        queued[key] = nil
        F.run(key, fn)
    end
    queued[key] = true
    if C_Timer and C_Timer.After then C_Timer.After(0, refresh) else refresh() end
end

function F.watch(frame, script, fn)
    if frame and frame.HasScript and frame:HasScript(script) then
        frame:HookScript(script, fn)
    end
end

local function dispatch(event, ...)
    for _, h in ipairs(handlers[event] or {}) do F.run(h[1], h[2], ...) end
end

local function settings()
    if type(ForeverItemLevelDB) ~= "table" then ForeverItemLevelDB = {} end
    F.db = ForeverItemLevelDB
    if F.db.style == nil and anchors[F.db.position] and F.db.position ~= "BOTTOMRIGHT" then F.db.style = "custom" end
    for k, v in pairs(defaults) do
        if k == "size" then
            F.db.size = math.floor(math.max(8, math.min(24, tonumber(F.db.size) or v)))
        elseif type(F.db[k]) ~= type(v) then F.db[k] = v end
    end
    if not anchors[F.db.position] then F.db.position = defaults.position end
end

bus:RegisterEvent("PLAYER_LOGIN")
bus:SetScript("OnEvent", function(_, event, ...)
    if event == "PLAYER_LOGIN" then
        settings()
        -- Internal settings notifications never go through RegisterEvent.
        handlers.SETTINGS = {}
        for _, m in ipairs(modules) do F.run(m[1], m[2]) end
    end
    dispatch(event, ...)
end)

SLASH_FOREVERITEMLEVEL1 = "/fil"
SlashCmdList.FOREVERITEMLEVEL = function(msg)
    if not F.db then return end
    local cmd, arg = msg:lower():match("^%s*(%S*)%s*(.-)%s*$")
    if cmd == "status" then
        local version, build, _, interface = GetBuildInfo()
        print(("FIL 0.1.8 | client %s (%s) | interface %s"):format(version, build, interface))
        for _, m in ipairs(modules) do
            local k = m[1]
            print(k, F.failed[k] or F.status[k] or "initialized", F.db[k] == false and "(off)" or "")
        end
        for k, v in pairs(F.status) do
            local feature = false
            for _, m in ipairs(modules) do if k == m[1] then feature = true end end
            if not feature then print(k, v) end
        end
        for k,v in pairs(defaults) do if type(v) == "boolean" and not F.db[k] then print(k, "off") end end
        return
    elseif cmd == "reset" then
        for k, v in pairs(defaults) do F.db[k] = v end
    elseif cmd == "size" and tonumber(arg) then
        F.db.size = math.floor(math.max(8, math.min(24, tonumber(arg))))
    elseif cmd == "style" and (arg == "icon" or arg == "outside" or arg == "custom") then F.db.style = arg
    elseif cmd == "position" and anchors[arg:upper()] then
        F.db.position = arg:upper()
        F.db.style = "custom"
    elseif type(defaults[cmd]) == "boolean" then F.db[cmd] = not F.db[cmd]
    else
        print("/fil character | inspect | mouseover | tooltips | bags | bank | quality | debug | status | reset")
        print("/fil size 8-24 | position TOPLEFT, TOPRIGHT, BOTTOMLEFT, BOTTOMRIGHT or CENTER")
        print("/fil style icon | outside | custom")
        return
    end
    print("FIL", cmd, cmd == "reset" and "defaults restored" or tostring(F.db[cmd]))
    dispatch("SETTINGS")
end
