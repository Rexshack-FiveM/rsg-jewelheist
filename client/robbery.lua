-- In the store: holding it up, shooting the glass, and emptying the cases.
local DICT = 'missheist_jewel'
local heldSince, askedAt, shotAt = nil, 0, 0
local spots = {}  -- [i] = where the player stands for a case
local BLOCKED = { 24, 25, 22, 23, 30, 31, 37, 44, 45, 73, 140, 141, 142, 257, 263, 264 }

local function phase() return Jewel.store and Jewel.store.phase end
local function harmless(ped)
    if not IsPedArmed(ped, 7) then return true end
    local weapon = GetSelectedPedWeapon(ped)
    for _, name in ipairs(Config.Harmless) do if joaat(name) == weapon then return true end end
    return false
end

---------------------------------------------------------------- the hold-up and shots
local function holdup()
    heldSince, askedAt = nil, GetGameTimer()
    CreateThread(function()
        if not Jewel.call('holdup') then askedAt = GetGameTimer() + 8000 end -- do not repeat the message all the time
    end)
end

-- The whole case closest to where the shot went.
local function hitCase(ped)
    local hit, at = GetPedLastWeaponImpactCoord(ped)
    if not hit then return end
    local best, gap = nil, 0.9
    for i, c in ipairs(Vangelico.cases) do
        local dist = #(at - c.pos)
        if Jewel.store.cases[i] == 0 and dist < gap then best, gap = i, dist end
    end
    return best
end

local function watch()
    local ped, now, p = PlayerPedId(), GetGameTimer(), phase()
    if not Jewel.inside or not p or p == 'over' or p == 'closed' or IsEntityDead(ped) then heldSince = nil return 300 end
    if p == 'idle' then
        if harmless(ped) then heldSince = nil return 200 end
        if now < askedAt + 1500 then heldSince = nil return 0 end
        if IsPedShooting(ped) and not IsPedCurrentWeaponSilenced(ped) then holdup() return 0 end
        if not Jewel.aimedAt() then heldSince = nil return 0 end
        heldSince = heldSince or now
        if now - heldSince >= Config.AimSeconds * 1000 then holdup() end
        return 0
    end
    if now - shotAt > 200 and IsPedShooting(ped) then
        shotAt = now
        TriggerServerEvent('rsg-jewelheist:server:shot', hitCase(ped))
    end
    return 0
end
CreateThread(function()
    while true do
        local ok, wait = pcall(watch)
        if not ok then print(('^1[rsg-jewelheist] %s^0'):format(wait)) wait = 5000 end
        Wait(wait)
    end
end)

---------------------------------------------------------------- emptying a case
local function spot(i)
    if spots[i] then return spots[i].pos, spots[i].heading end
    local s = Vangelico.cases[i].stand
    if not Jewel.dict(DICT) then return vector3(s.x, s.y, s.z + 1.0), s.w end
    local anim = Vangelico.kinds[Vangelico.cases[i].kind].anim
    local pos = GetAnimInitialOffsetPosition(DICT, anim, s.x, s.y, s.z, 0.0, 0.0, s.w, 0.0, 2)
    local rot = GetAnimInitialOffsetRotation(DICT, anim, s.x, s.y, s.z, 0.0, 0.0, s.w, 0.0, 2)
    -- Never far from the point the server measures from.
    if #(vector2(pos.x, pos.y) - vector2(s.x, s.y)) > 1.5 then pos, rot = vector3(s.x, s.y, s.z + 1.0), vector3(0.0, 0.0, s.w) end
    spots[i] = { pos = pos, heading = rot.z }
    return pos, rot.z
end

local function open(i)
    local p = phase()
    return p and p ~= 'over' and p ~= 'closed' and Jewel.store.cases[i] ~= 2
end
-- The nearest case that can be emptied from here.
local function nearest(reach)
    if not Jewel.inside or not Jewel.free() then return end
    local at, best, gap = GetEntityCoords(PlayerPedId()), nil, reach
    for i in ipairs(Vangelico.cases) do
        if open(i) then
            local pos = spot(i)
            local dist = #(vector2(at.x, at.y) - vector2(pos.x, pos.y))
            if dist < gap then best, gap = i, dist end
        end
    end
    return best
end

local function walkTo(ped, pos, heading)
    TaskGoStraightToCoord(ped, pos.x, pos.y, pos.z, 1.5, 1200, heading, 0.1)
    local limit = GetGameTimer() + 1200
    while GetGameTimer() < limit and #(vector2(pos.x, pos.y) - GetEntityCoords(ped).xy) > 0.2 do Wait(0) end
end

local function empty(i)
    local ped, c = PlayerPedId(), Vangelico.cases[i]
    local k, s = Vangelico.kinds[c.kind], c.stand
    if harmless(ped) then return Jewel.notify('err_weapon', 'error') end
    if not Jewel.dict(DICT) then return Jewel.notify('err_generic', 'error') end
    local model = Jewel.model(k.prop)
    Jewel.ptfx('scr_jewelheist')
    local pos, heading = spot(i)
    walkTo(ped, pos, heading)
    Jewel.smashing = i -- the glass breaks with this player's own swing
    local res = Jewel.call('case', i)
    if not res then Jewel.smashing = nil return ClearPedTasks(ped) end

    local from = res.whole and 0.0 or k.broken
    local length = GetAnimDuration(DICT, k.anim) * 1000
    if length < 1000 then length = 6000 end
    -- A networked scene, so the others see it too.
    local scene = NetworkCreateSynchronisedScene(s.x, s.y, s.z, 0.0, 0.0, s.w, 2, false, false, 1.0, from, 1.0)
    NetworkAddPedToSynchronisedScene(ped, scene, DICT, k.anim, 4.0, -4.0, 1, 0, 1000.0, 0)
    NetworkStartSynchronisedScene(scene)
    local start, smashed, asked, prop, stopped = GetGameTimer(), not res.whole, false, nil, false
    while true do
        Wait(0)
        for _, control in ipairs(BLOCKED) do DisableControlAction(0, control, true) end
        local part = from + (GetGameTimer() - start) / length
        if not smashed and part >= k.smash then
            smashed = true
            Jewel.smash(i, 0)
            local gun = GetCurrentPedWeaponEntityIndex(ped, true)
            if gun ~= 0 and HasNamedPtfxAssetLoaded('scr_jewelheist') then
                UseParticleFxAsset('scr_jewelheist')
                StartParticleFxNonLoopedOnEntity('scr_jewel_cab_smash', gun, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, false, false, false)
            end
        end
        if model and not prop and part >= k.grab and part < k.stow then
            prop = CreateObject(model, s.x, s.y, s.z - 3.0, false, false, false)
            SetEntityCollision(prop, false, false)
            AttachEntityToEntity(prop, ped, GetPedBoneIndex(ped, 60309), 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, false, false, false, false, 2, true, 0)
        elseif prop and prop ~= 0 and part >= k.stow then
            DeleteEntity(prop)
            prop = 0
        end
        if not asked and part >= k.stow and GetGameTimer() - start > 1700 then
            asked = true
            CreateThread(function()
                local done = Jewel.call('caseDone', i)
                if done then
                    PlaySoundFrontend(-1, 'ROBBERY_MONEY_TOTAL', 'HUD_FRONTEND_CUSTOM_SOUNDSET', true)
                    Jewel.notify('case_done', 'success', done.value)
                end
            end)
        end
        if asked and part >= 0.92 then break end
        if Jewel.dead() or IsPedRagdoll(ped) then stopped = true break end
    end
    if prop and prop ~= 0 then DeleteEntity(prop) end
    if model then SetModelAsNoLongerNeeded(model) end
    NetworkStopSynchronisedScene(scene)
    Jewel.smashing = nil
    if stopped and not asked then Callback.await('caseStop') end
    if not Jewel.dead() then ClearPedTasks(ped) end
end

local function take(i) if i and open(i) then Jewel.doing(empty, i) Jewel.smashing = nil end end

---------------------------------------------------------------- the E key, and rsg-target next to it
CreateThread(function()
    while true do
        local i = nearest(Config.Reach)
        -- Before the start only with a weapon in hand, so customers do not see it.
        if i and (phase() ~= 'idle' or not harmless(PlayerPedId())) then
            Jewel.help('prompt_case')
            if IsControlJustPressed(0, 38) then CreateThread(function() take(i) end) Wait(300) end
            Wait(0)
        else
            Wait(Jewel.inside and 200 or 700)
        end
    end
end)

local zones = {}
local function dropZones()
    if GetResourceState('rsg-target') == 'started' then for _, id in ipairs(zones) do exports['rsg-target']:removeZone(id) end end
    zones = {}
end
CreateThread(function()
    while true do
        Wait(1000)
        local want = Config.UseTarget and Jewel.inside and GetResourceState('rsg-target') == 'started'
        if not want and zones[1] then dropZones()
        elseif want and not zones[1] then
            for i, c in ipairs(Vangelico.cases) do
                zones[#zones + 1] = exports['rsg-target']:addSphereZone({ coords = c.pos, radius = 0.6, name = 'rsg-jewelheist-' .. i, options = {
                    { name = 'jewelheist_case_' .. i, label = L('target_case'), icon = 'fa-solid fa-gem', distance = Config.Reach + 1.0,
                        canInteract = function() return open(i) and Jewel.free() and nearest(Config.Reach + 0.5) == i end, onSelect = function() take(i) end },
                } })
            end
        end
    end
end)
AddEventHandler('onClientResourceStop', function(res) if res == 'rsg-target' then zones = {} end end)
AddEventHandler('onResourceStop', function(res) if res == GetCurrentResourceName() then dropZones() end end)
