-- What the other files share: messages, streaming, the panel, and the state the server sends. The server decides everything that matters.
Jewel = { store = nil, run = nil, near = false, inside = false, busy = false } -- store: as the server sees it; run: the jewels this player has
local panelOn, ready = false, false
local EMPTY = { idle = true, closed = true }

function Jewel.notify(key, kind, ...) exports['rsg-core']:Notify({ description = L(key, ...), type = kind, icon = 'lock' }) end

function Jewel.help(key)
    BeginTextCommandDisplayHelp('STRING')
    AddTextComponentSubstringPlayerName(L(key))
    EndTextCommandDisplayHelp(0, false, true, -1)
end

-- Calls the server and shows what went wrong. Returns the answer, or nil.
function Jewel.call(name, ...)
    local res = Callback.await(name, ...)
    if res and res.ok then return res end
    if res and res.arg then Jewel.notify(res.err, 'error', res.arg) else Jewel.notify(res and res.err or 'err_generic', 'error') end
end

local function load(request, loaded, name, ms)
    local limit = GetGameTimer() + ms
    request(name)
    while not loaded(name) and GetGameTimer() < limit do Wait(10) end
    return loaded(name)
end
function Jewel.model(name)
    local hash = joaat(name)
    return IsModelInCdimage(hash) and load(RequestModel, HasModelLoaded, hash, 8000) and hash or nil
end
function Jewel.dict(name) return load(RequestAnimDict, HasAnimDictLoaded, name, 5000) end
function Jewel.ptfx(name) return load(RequestNamedPtfxAsset, HasNamedPtfxAssetLoaded, name, 4000) end

function Jewel.dead() return IsEntityDead(PlayerPedId()) end
function Jewel.free() return not Jewel.busy and not Jewel.dead() and not IsPedInAnyVehicle(PlayerPedId(), false) and not IsNuiFocused() end

-- Runs fn while nothing else can be done, and never leaves the player stuck when it fails.
function Jewel.doing(fn, ...)
    if Jewel.busy or Jewel.dead() then return end
    Jewel.busy = true
    local ok, err = pcall(fn, ...)
    Jewel.busy = false
    if not ok then print(('^1[rsg-jewelheist] %s^0'):format(tostring(err))) end
end

function Jewel.blip(pos, cfg, key)
    local b = AddBlipForCoord(pos.x, pos.y, pos.z)
    SetBlipSprite(b, cfg.sprite)
    SetBlipColour(b, cfg.colour)
    SetBlipScale(b, cfg.scale)
    SetBlipAsShortRange(b, cfg.short == true)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName(L(key))
    EndTextCommandSetBlipName(b)
    return b
end
function Jewel.unblip(b) if b and DoesBlipExist(b) then RemoveBlip(b) end end

-- The shop floor, the same shape as on the server.
function Jewel.onFloor(pos)
    local s = Vangelico.inside
    if pos.z < s.a.z or pos.z > s.b.z then return false end
    local dx, dy = s.b.x - s.a.x, s.b.y - s.a.y
    local len = math.sqrt(dx * dx + dy * dy)
    local along = ((pos.x - s.a.x) * dx + (pos.y - s.a.y) * dy) / len
    return along >= 0.0 and along <= len and math.abs((pos.x - s.a.x) * dy - (pos.y - s.a.y) * dx) / len <= s.width / 2
end

---------------------------------------------------------------- panel
-- Seconds left, between two messages of the server.
local function left(d) return d and d.left and math.max(0, math.ceil(d.left - (GetGameTimer() - d.at) / 1000)) end
Jewel.left = left
local function clock(s) return ('%d:%02d'):format(s // 60, s % 60) end

function Jewel.panel()
    local s, r = Jewel.store, Jewel.run
    local here = s and Jewel.inside and not EMPTY[s.phase]
    if IsPauseMenuActive() or not here and not r then
        if panelOn then SendNUIMessage({ action = 'hide' }) panelOn = false end
        return
    end
    panelOn = true
    local d = { action = 'panel', position = Config.PanelPosition, title = L('panel_title'), rows = {} }
    local rows = d.rows
    if here then
        local open = 0
        for _, state in ipairs(s.cases) do if state ~= 2 then open = open + 1 end end
        d.warn = s.phase == 'over' or s.guard == 'fight'
        d.status = L(s.phase == 'over' and 'stage_over' or s.guard == 'fight' and 'stage_guard' or 'stage_cases')
        local t = left(s)
        if t then rows[#rows + 1] = { L('panel_time'), clock(t) } end
        if s.phase ~= 'over' then rows[#rows + 1] = { L('panel_cases'), tostring(open) } end
        if Config.Police.alert then rows[#rows + 1] = { L('panel_alarm'), L(s.alarm and 'alarm_on' or 'alarm_off') } end
    else
        d.status = L('stage_run')
        rows[1] = { L('panel_time'), clock(left(r)) }
    end
    if r then rows[#rows + 1] = { L('panel_bag'), '$' .. r.value } end
    SendNUIMessage(d)
end

CreateThread(function()
    while true do
        Wait(400)
        if panelOn or Jewel.inside or Jewel.run then Jewel.panel() end
    end
end)

---------------------------------------------------------------- from the server
local function set(s)
    s.at = GetGameTimer()
    Jewel.store = s
    ready = true
    Jewel.panel()
end
RegisterNetEvent('rsg-jewelheist:client:store', set)
RegisterNetEvent('rsg-jewelheist:client:run', function(r)
    if r then r.at = GetGameTimer() end
    Jewel.run = r
    Jewel.panel()
end)
CreateThread(function()
    while not ready do
        local s = Callback.await('store')
        if s and not ready then set(s) end
        if not ready then Wait(5000) end
    end
end)

-- Back at the character screen.
AddEventHandler('rsg-core:client:dataChanged', function(data)
    if data then return end
    Jewel.run = nil
    Jewel.panel()
end)
