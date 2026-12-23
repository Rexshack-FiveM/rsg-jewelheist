-- Outside the store: the map, the way to the roof, the air vent, the buyer and the police.
local storeBlip, buyerBlip, policeBlip
local guide -- { step, till }: showing the way to the roof
local teal = { 45, 212, 191 }

local function marker(kind, pos, size, height)
    DrawMarker(kind, pos.x, pos.y, pos.z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, size, size, height, teal[1], teal[2], teal[3], 120, false, false, 2, false, nil, nil, false)
end

if Config.StoreBlip then
    Config.StoreBlip.short = true
    storeBlip = Jewel.blip(Vangelico.front, Config.StoreBlip, 'blip_store')
end

---------------------------------------------------------------- the roof
RegisterNetEvent('rsg-jewelheist:client:guide', function()
    guide = { step = 1, till = GetGameTimer() + 600000 }
    local p = Vangelico.climb[1]
    SetNewWaypoint(p.x, p.y)
    Jewel.notify('guide', 'info')
end)

local function throw()
    local ped, v = PlayerPedId(), Vangelico.vent
    local model = Jewel.model('prop_gas_grenade')
    TaskTurnPedToFaceCoord(ped, v.x, v.y, v.z, 700)
    Wait(700)
    if Jewel.dead() then return end
    local prop
    if model then
        prop = CreateObject(model, v.x, v.y, v.z - 10.0, false, false, false)
        SetEntityCollision(prop, false, false)
        AttachEntityToEntity(prop, ped, GetPedBoneIndex(ped, 28422), 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, false, false, false, false, 2, true, 0)
        SetModelAsNoLongerNeeded(model)
    end
    if Jewel.dict('weapons@projectile@') then TaskPlayAnim(ped, 'weapons@projectile@', 'throw_m_fb_stand', 8.0, -8.0, 900, 48, 0.0, false, false, false) end
    Wait(500)
    if prop then DeleteEntity(prop) end
    local res = Jewel.call('gas')
    if not res then return end
    guide = nil
    PlaySoundFromCoord(-1, 'Grenade_Throw_Success', v.x, v.y, v.z, 'JEWEL_HEIST_SOUNDS', false, 0, false)
    Jewel.notify('gas_done', 'success', res.minutes)
end

CreateThread(function()
    while true do
        local wait, pos = 1000, GetEntityCoords(PlayerPedId())
        if guide then
            if GetGameTimer() > guide.till then guide = nil
            else
                local p = Vangelico.climb[guide.step]
                local gap = #(pos - p)
                if gap < 60.0 then wait = 0 marker(2, vector3(p.x, p.y, p.z + 1.6), 0.5, 0.5) end
                if gap < 3.0 and Vangelico.climb[guide.step + 1] then guide.step = guide.step + 1 end
            end
        end
        if pos.z > Vangelico.roof and #(pos - Vangelico.vent) < Config.VentDistance and Jewel.store and Jewel.store.phase == 'idle' then
            wait = 0
            marker(2, vector3(Vangelico.vent.x, Vangelico.vent.y, Vangelico.vent.z + 1.2), 0.6, 0.6)
            if Jewel.free() then
                Jewel.help('prompt_vent')
                if IsControlJustPressed(0, 38) then CreateThread(function() Jewel.doing(throw) end) Wait(500) end
            end
        end
        Wait(wait)
    end
end)

---------------------------------------------------------------- the buyer
CreateThread(function()
    while true do
        local wait, run = 1000, Jewel.run
        local want = run and not Jewel.inside and run.buyer or nil
        if want and not buyerBlip then
            buyerBlip = Jewel.blip(want, { sprite = 500, colour = 47, scale = 0.9 }, 'blip_buyer')
            SetBlipRoute(buyerBlip, true)
            SetBlipRouteColour(buyerBlip, 47)
        elseif not want and buyerBlip then
            Jewel.unblip(buyerBlip)
            buyerBlip = nil
        end
        if want and not Jewel.dead() then
            local gap = #(GetEntityCoords(PlayerPedId()) - want)
            if gap < 60.0 then
                wait = 0
                marker(1, vector3(want.x, want.y, want.z - 1.0), 5.0, 1.0)
                if gap < Config.BuyerDistance and not Jewel.busy and not IsNuiFocused() then
                    Jewel.help('prompt_deliver')
                    if IsControlJustPressed(0, 38) then
                        CreateThread(function() Jewel.doing(function() Jewel.call('deliver') end) end)
                        Wait(500)
                    end
                end
            end
        end
        Wait(wait)
    end
end)

---------------------------------------------------------------- the police, and staff
RegisterNetEvent('rsg-jewelheist:client:alarm', function()
    local cfg = Config.Police.blip
    if not cfg then return end
    Jewel.unblip(policeBlip)
    local b = Jewel.blip(Vangelico.front, cfg, 'blip_alarm')
    policeBlip = b
    SetTimeout(cfg.seconds * 1000, function() if policeBlip == b then Jewel.unblip(b) policeBlip = nil end end)
end)
RegisterNetEvent('rsg-jewelheist:client:waypoint', function() SetNewWaypoint(Vangelico.front.x, Vangelico.front.y) end)

-- Back at the character screen.
AddEventHandler('rsg-core:client:dataChanged', function(data)
    if data then return end
    guide = nil
    Jewel.unblip(policeBlip)
    policeBlip = nil
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    Jewel.unblip(storeBlip)
    Jewel.unblip(buyerBlip)
    Jewel.unblip(policeBlip)
end)
