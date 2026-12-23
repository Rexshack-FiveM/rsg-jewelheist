-- The store: its people, the glass of the cases, the doors, the gas and the alarm bell. Every game has its own copy of all this and acts out
-- what the server says, so nothing here is worth cheating with.
local DICT = 'missheist_jewel'
local SHOWN = 60.0           -- metres from which the people exist
local ALARM = 'JEWEL_STORE_HEIST_ALARMS'
local group = select(2, AddRelationshipGroup('RSG_JEWEL_STORE'))
SetRelationshipBetweenGroups(3, group, joaat('PLAYER'))
local guard, staff = nil, {}  -- { ped, d, look }
local glass = {}              -- [i] = what this game shows: 0 whole, 1 broken
local making, bell, fog, lookedAt, reported = false, false, nil, 0, 0

CreateThread(function()
    -- The store as it is before the story's robbery: open, with its cases.
    RequestIpl('post_hiest_unload')
    for _, name in ipairs({ 'jewel2fake', 'bh1_16_refurb' }) do if IsIplActive(name) then RemoveIpl(name) end end
end)

---------------------------------------------------------------- people
local function remove(p) if p and p.ped and DoesEntityExist(p.ped) then DeleteEntity(p.ped) end end
local function clear()
    remove(guard)
    for _, p in ipairs(staff) do remove(p) end
    guard, staff = nil, {}
end

local function make(d)
    local model = Jewel.model(d.model)
    if not model then return end
    local ped = CreatePed(26, model, d.pos.x, d.pos.y, d.pos.z - 0.15, d.pos.w, false, true)
    SetModelAsNoLongerNeeded(model)
    if ped == 0 then return end
    for _, l in ipairs(d.looks or {}) do SetPedComponentVariation(ped, l[1], l[2], l[3], 0) end
    SetEntityAsMissionEntity(ped, true, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
    SetPedRelationshipGroupHash(ped, group)
    SetPedDropsWeaponsWhenDead(ped, false)
    SetPedCanRagdollFromPlayerImpact(ped, false)
    return { ped = ped, d = d }
end

local function makeAll()
    clear()
    if not Jewel.dict(DICT) then return end
    guard = make(Vangelico.guard)
    if guard then
        SetPedMaxHealth(guard.ped, 200)
        SetEntityHealth(guard.ped, Config.Guard.health)
    end
    for _, d in ipairs(Vangelico.staff) do
        local p = make(d)
        if p then
            SetEntityInvincible(p.ped, true) -- nobody has to be hurt here
            staff[#staff + 1] = p
        end
    end
end

local LOOKS = {}
function LOOKS.idle(p) TaskStartScenarioInPlace(p.ped, p.d.idle, 0, true) end
function LOOKS.asleep(p, first)
    local at = Vangelico.asleepAt
    SetEntityCollision(p.ped, false, false)
    TaskPlayAnimAdvanced(p.ped, DICT, p.d.asleep, at.pos.x + (p.d.shift or 0.0), at.pos.y, at.pos.z, 0.0, 0.0, at.turn, 4.0, -4.0, -1, 5122, first and 0.9 or 0.0, 2, 0)
end
function LOOKS.down(p)
    local at = Vangelico.downAt
    SetEntityCollision(p.ped, false, false)
    TaskPlayAnimAdvanced(p.ped, DICT, p.d.down, at.pos.x, at.pos.y, at.pos.z, 0.0, 0.0, at.turn, 4.0, -4.0, -1, 5121, 0.0, 2, 0)
end
function LOOKS.fight(p, _, s)
    ClearPedTasksImmediately(p.ped)
    GiveWeaponToPed(p.ped, joaat(Config.Guard.weapon), 250, false, true)
    SetPedAccuracy(p.ped, Config.Guard.accuracy)
    SetPedCombatAttributes(p.ped, 46, true) -- never gives up
    SetPedFleeAttributes(p.ped, 0, false)
    -- Only the copy in the game of the one the guard is after shoots; the others just show it.
    if s.target == GetPlayerServerId(PlayerId()) then return TaskCombatPed(p.ped, PlayerPedId(), 0, 16) end
    local player = GetPlayerFromServerId(s.target or 0)
    if player ~= -1 then TaskAimGunAtEntity(p.ped, GetPlayerPed(player), -1, false) end
end
function LOOKS.dead(p)
    if IsPedDeadOrDying(p.ped, true) then return end
    ClearPedTasksImmediately(p.ped)
    SetEntityHealth(p.ped, 0)
end

local function apply(p, look, s)
    if not p or p.look == look or not DoesEntityExist(p.ped) then return end
    local first = p.look == nil
    if p.look == 'fight' then RemoveAllPedWeapons(p.ped, true) end
    if look ~= 'dead' and look ~= 'idle' and look ~= 'fight' then
        if not Jewel.dict(DICT) then return end
        ClearPedTasksImmediately(p.ped)
    end
    p.look = look
    LOOKS[look](p, first, s)
end

local function people(s)
    if s.phase == 'closed' then return clear() end
    if making then return end
    local look = (s.how == 'gas' or s.phase == 'gas') and 'asleep' or s.phase == 'idle' and 'idle' or 'down'
    -- Open again after a heist, or a store that staff made ready: fresh people.
    if not guard or staff[1] and look == 'idle' and staff[1].look and staff[1].look ~= 'idle' then
        making = true
        local ok, err = pcall(makeAll)
        making = false
        if not ok then print(('^1[rsg-jewelheist] %s^0'):format(err)) end
        if not guard then return end
    end
    if IsPedDeadOrDying(guard.ped, true) and s.guard ~= 'dead' then
        if reported == 0 then
            reported = GetGameTimer()
            TriggerServerEvent('rsg-jewelheist:server:guard')
        elseif GetGameTimer() - reported > 4000 then -- the server did not count it: a new guard
            reported = 0
            remove(guard)
            guard = make(Vangelico.guard)
            if guard then SetEntityHealth(guard.ped, Config.Guard.health) end
        end
    else
        reported = 0
        apply(guard, s.guard, s)
    end
    for _, p in ipairs(staff) do apply(p, look, s) end
end

-- The one of these people the player is aiming at, if any.
function Jewel.aimedAt()
    local player = PlayerId()
    local function at(p) return p and DoesEntityExist(p.ped) and not IsPedDeadOrDying(p.ped, true)
        and (IsPlayerFreeAimingAtEntity(player, p.ped) or IsPlayerTargettingEntity(player, p.ped)) end
    if at(guard) then return guard.ped end
    for _, p in ipairs(staff) do if at(p) then return p.ped end end
end

---------------------------------------------------------------- the glass
local function caseObject(i)
    local c = Vangelico.cases[i]
    local obj = GetRayfireMapObject(c.pos.x, c.pos.y, c.pos.z, 1.0, Vangelico.kinds[c.kind].glass)
    if DoesRayfireMapObjectExist(obj) then return obj end
end

-- Lets the glass of a case break after so many ms. The object needs a moment to get ready (states 4 and 5) before it may break (6).
function Jewel.smash(i, delay)
    if glass[i] == 1 then return end
    glass[i] = 1
    CreateThread(function()
        local obj, at = caseObject(i), GetGameTimer() + delay
        if not obj then return end
        SetStateOfRayfireMapObject(obj, 4)
        local limit = at + 1500
        while GetGameTimer() < at or GetStateOfRayfireMapObject(obj) ~= 5 and GetGameTimer() < limit do Wait(0) end
        if glass[i] ~= 1 then return end
        SetStateOfRayfireMapObject(obj, 6)
        local p = Vangelico.cases[i].pos
        PlaySoundFromCoord(-1, 'SMASH_CABINET_PLAYER', p.x, p.y, p.z, 'JEWEL_HEIST_SOUNDS', false, 0, false)
    end)
end

local function cases(s)
    for i, state in ipairs(s.cases) do
        local want = state > 0 and 1 or 0
        if glass[i] == nil then                  -- just arrived: no show, only the result
            local obj = caseObject(i)
            if obj then
                if want == 1 then SetStateOfRayfireMapObject(obj, 9)
                elseif GetStateOfRayfireMapObject(obj) ~= 3 then SetStateOfRayfireMapObject(obj, 11) end
                glass[i] = want
            end
        elseif want == 1 and glass[i] == 0 and Jewel.smashing ~= i then
            Jewel.smash(i, state == 2 and 900 or 0) -- somebody else is swinging at it, or shot it
        elseif want == 0 and glass[i] == 1 then
            local obj = caseObject(i)
            if obj then SetStateOfRayfireMapObject(obj, 11) end
            glass[i] = 0
        end
    end
end

---------------------------------------------------------------- the bell and the gas
local function ring(on)
    if on and not bell then
        if PrepareAlarm(ALARM) then
            StartAlarm(ALARM, false)
            bell = true
        end
    elseif not on and bell then
        StopAlarm(ALARM, true)
        bell = false
    end
end

local function gas(on)
    if on and not fog then
        if not Jewel.ptfx('scr_jewelheist') then return end
        local p = Vangelico.fog
        UseParticleFxAsset('scr_jewelheist')
        fog = { level = 0.0, fx = StartParticleFxLoopedAtCoord('scr_jewel_fog_volume', p.x, p.y, p.z, 0.0, 0.0, 0.0, 1.0, false, false, false, false) }
    elseif not on and fog then
        StopParticleFxLooped(fog.fx, false)
        fog = nil
    end
    if fog then
        fog.level = math.min(1.0, fog.level + 0.03) -- it fills the store in about 15 seconds
        SetParticleFxLoopedEvolution(fog.fx, 'scr_jewel_fog_volume', fog.level, false)
    end
end

local function leave()
    clear()
    ring(false)
    gas(false)
    glass = {}
    ReleaseNamedScriptAudioBank('SCRIPT\\JWL_HEIST_RAID_GLASS_SMASH')
    RemoveAnimDict(DICT)
end

local function step()
    local pos, s = GetEntityCoords(PlayerPedId()), Jewel.store
    local gap = #(pos - Vangelico.centre)
    if not s or gap > SHOWN or exports['rsg-core']:GetPlayerData() == nil then
        if Jewel.near then
            Jewel.near, Jewel.inside = false, false
            leave()
        end
        return 1000
    end
    Jewel.near = true
    Jewel.inside = Jewel.onFloor(pos)
    RequestScriptAudioBank('SCRIPT\\JWL_HEIST_RAID_GLASS_SMASH', false, -1)
    if GetGameTimer() - lookedAt > 5000 then
        lookedAt = GetGameTimer()
        for _, d in ipairs(Vangelico.doors) do SetStateOfClosestDoorOfType(joaat(d.model), d.pos.x, d.pos.y, d.pos.z, false, 0.0, false) end
    end
    people(s)
    cases(s)
    ring(s.alarm)
    gas(s.phase == 'gas')
    return 400
end

CreateThread(function()
    while true do
        local ok, wait = pcall(step)
        if not ok then print(('^1[rsg-jewelheist] %s^0'):format(wait)) wait = 5000 end
        Wait(wait)
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    for i, shown in pairs(glass) do
        local obj = shown == 1 and caseObject(i)
        if obj then SetStateOfRayfireMapObject(obj, 11) end
    end
    leave()
end)
