-- The jewel store heist. The server owns all of it: the state of the store and its people, which case is broken or empty, the time that is
-- left, who has which jewels and what they are worth. Clients say what they do and act out what the server says.
local core = exports['rsg-core']
local CASES = #Vangelico.cases
local SMASH_MS = 1500        -- no case can be emptied faster than this; the animations take longer
local HOLD_MS = 15000        -- a case somebody started on is free again after this
local runs = {}              -- [src] = the jewels a player has: { cid, id, value, cases, till, leftAt, buyer }
local cooldown = {}          -- [citizenid] = time
local last = {}              -- [src] = { [what] = time of the last report }
local nextId, total = 0, 0
for _, c in ipairs(Vangelico.cases) do total = total + c.value end

-- phase: 'idle'; 'gas' (asleep); 'loud' (held up); 'over' (the cases are locked); 'closed' (nobody there any more).
-- guard: 'idle', 'asleep', 'down', 'fight', 'dead'. cases[i]: { glass (broken), by, at, empty }.
local store
local function fresh()
    store = { phase = 'idle', guard = 'idle', cases = {}, crew = {}, crewSize = 0 }
    for i = 1, CASES do store.cases[i] = {} end
end
fresh()

local blocked, harmless = {}, {}
for _, job in ipairs(Config.BlockedJobs) do blocked[job] = true end
for _, name in ipairs(Config.Harmless) do harmless[name] = true end

local function fail(err, arg) return { ok = false, err = err, arg = arg } end
local function notify(src, key, kind, icon, ...) core:Notify(src, { description = L(key, ...), type = kind, icon = icon or 'lock' }) end
local function flat(a, b) return #(vector2(a.x, a.y) - vector2(b.x, b.y)) end
local function int(v, min, max)
    v = math.tointeger(v)
    return v and v >= min and v <= max and v or nil
end
local function posOf(src)
    local ped = GetPlayerPed(src)
    if ped and ped ~= 0 then return GetEntityCoords(ped), ped end
end
local function gap(src, to)
    local pos = posOf(src)
    return pos and #(pos - to) or math.huge
end
local function jobOf(src)
    local j = core:GetJob(src)
    return j and j.name
end
-- On their feet, not in a vehicle and in the normal world.
local function able(src)
    local _, ped = posOf(src)
    return ped ~= nil and core:IsDead(src) == false and GetPlayerRoutingBucket(src) == 0 and GetVehiclePedIsIn(ped, false) == 0
end
local function inside(pos)
    local s = Vangelico.inside
    if not pos or pos.z < s.a.z or pos.z > s.b.z then return false end
    local dx, dy = s.b.x - s.a.x, s.b.y - s.a.y
    local len = math.sqrt(dx * dx + dy * dy)
    local along = ((pos.x - s.a.x) * dx + (pos.y - s.a.y) * dy) / len
    local side = ((pos.x - s.a.x) * dy - (pos.y - s.a.y) * dx) / len
    return along >= -1.0 and along <= len + 1.0 and math.abs(side) <= s.width / 2 + 1.0
end
local function armed(src)
    if GetResourceState('rsg-inventory') ~= 'started' then return false end
    local w = exports['rsg-inventory']:GetCurrentWeapon(src)
    return w ~= nil and not harmless[w.name]
end
-- True when this player did not report the same thing within the last ms.
local function slow(src, what, ms)
    local now = GetGameTimer()
    last[src] = last[src] or {}
    if last[src][what] and now - last[src][what] < ms then return false end
    last[src][what] = now
    return true
end
local function flag(src, what, details, weight)
    if GetResourceState('rsg-anticheat') == 'started' then exports['rsg-anticheat']:Flag(src, what, details, weight) end
end
local function log(on, event, src, title, level, fields)
    if on then core:Log('jewelheist', event, { src = src, title = title, level = level, fields = fields }) end
end

-- A puzzle of rsg-puzzles for a player: its number, or nil when it cannot be used. Its result can be asked once.
local function newPuzzle(src, kind, level)
    if GetResourceState('rsg-puzzles') ~= 'started' then return nil end
    local ok, id = pcall(function() return exports['rsg-puzzles']:Create(src, kind, level) end)
    return ok and id or nil
end
local function puzzleResult(src, id)
    local ok, how = pcall(function() return exports['rsg-puzzles']:Result(src, id) end)
    return ok and how or nil
end
-- Whether somebody on the roof can work on the alarm now.
local function hackable()
    return Config.Hack and store.phase == 'gas' and not store.hacked and not store.alarm and GetResourceState('rsg-puzzles') == 'started' or false
end

---------------------------------------------------------------- what the players see
local function view()
    local list = {}
    for i, c in ipairs(store.cases) do list[i] = (c.empty or c.by) and 2 or c.glass and 1 or 0 end
    return { phase = store.phase, how = store.how, guard = store.guard, target = store.target, cases = list, alarm = store.alarm == true, hack = hackable(), left = store.till and math.max(0, store.till - os.time()) or nil }
end
local function sync() TriggerClientEvent('rsg-jewelheist:client:store', -1, view()) end
local function syncRun(src)
    local r = runs[src]
    TriggerClientEvent('rsg-jewelheist:client:run', src, r and { value = r.value, cases = r.cases, buyer = r.buyer, left = math.max(0, r.till - os.time()) } or nil)
end

local function police()
    local list = {}
    for _, id in ipairs(GetPlayers()) do
        id = tonumber(id)
        if jobOf(id) == Config.Police.job then list[#list + 1] = id end
    end
    return list
end

-- Officers on duty, for Config.MinPolice. Without rsg-police everybody working the job counts.
local function onDuty()
    if GetResourceState('rsg-police') == 'started' then
        local ok, list = pcall(function() return exports['rsg-police']:GetOfficers() end)
        if ok and type(list) == 'table' then return #list end
    end
    return #police()
end
-- What the security cameras of rsg-cctv make of the alarm: nil (no cameras, or no rsg-cctv), true (they saw it) or false (they are dark, and
-- the police already got a vague warning instead of this one).
local function cameras(site, people)
    if GetResourceState('rsg-cctv') ~= 'started' then return nil end
    local ok, res = pcall(function() return exports['rsg-cctv']:Alarm(site, people, 'robbery') end)
    if ok then return res end
end
local function alarm()
    if store.alarm then return end
    store.alarm = true
    if not Config.Police.alert then return end
    local people = {}
    for _, id in ipairs(GetPlayers()) do
        id = tonumber(id)
        local cid = core:GetCitizenId(id)
        if cid and store.crew[cid] then people[#people + 1] = id end
    end
    if cameras('jewel', people) == false then return end
    core:NotifyJob(Config.Police.job, { description = L('police_alert'), type = 'warn', icon = 'shield' })
    if Config.Police.blip then for _, src in ipairs(police()) do TriggerClientEvent('rsg-jewelheist:client:alarm', src) end end
end

---------------------------------------------------------------- the crew and the start
-- Whether this player can take part. Returns the character, or nil and the answer.
local function allowed(src)
    local cid = core:GetCitizenId(src)
    if not cid or not able(src) then return nil, fail('err_generic') end
    if blocked[jobOf(src) or ''] then return nil, fail('err_job') end
    if store.crew[cid] then return cid end
    if runs[src] then return nil, fail('err_carrying') end
    if store.crewSize >= Config.MaxCrew then return nil, fail('err_crew') end
    local wait = (cooldown[cid] or 0) + Config.PlayerCooldown * 60 - os.time()
    if wait > 0 then return nil, fail('err_cooldown', math.ceil(wait / 60)) end
    return cid
end
local function join(cid)
    if store.crew[cid] then return end
    store.crew[cid], store.crewSize = true, store.crewSize + 1
    cooldown[cid] = os.time()
end

-- Starts a heist, or says why not.
local testing -- the staff member who used the test command: their next heist needs no police
local function begin(src, how)
    if store.phase ~= 'idle' then return fail(store.phase == 'closed' and 'err_closed' or 'err_generic') end
    local cid, bad = allowed(src)
    if not cid then return bad end
    if testing ~= cid and Config.MinPolice > 0 and onDuty() < Config.MinPolice then return fail('err_police') end
    testing = nil
    join(cid)
    nextId = nextId + 1
    local now = os.time()
    store.id, store.phase, store.how, store.lastNear, store.buyer = nextId, how, how, now, math.random(#Vangelico.buyers)
    if how == 'gas' then
        store.guard, store.gasTill = 'asleep', now + Config.GasMinutes * 60
    else
        store.till, store.alarmAt = now + Config.Seconds.loud, now + Config.AlarmSeconds
        if math.random(100) <= Config.Guard.fight then store.guard, store.target, store.fightAt = 'fight', src, now
        else store.guard = 'down' end
    end
    log(Config.LogStart, 'start', src, 'Jewel store heist started', 'warn', { { name = 'How', value = how == 'gas' and 'Sleeping gas' or 'Hold-up' } })
    return { ok = true }
end

-- A weapon held on somebody in the store.
Callback.register('holdup', function(src)
    if store.phase ~= 'idle' or not inside(posOf(src)) then return fail('err_generic') end
    if not armed(src) then return fail('err_weapon') end
    local res = begin(src, 'loud')
    if res.ok then sync() end
    return res
end)

Callback.register('gas', function(src)
    local pos = posOf(src)
    if not pos or pos.z < Vangelico.roof or #(pos - Vangelico.vent) > Config.VentDistance + 2.0 or not able(src) then return fail('err_generic') end
    if store.phase ~= 'idle' then return fail(store.phase == 'closed' and 'err_closed' or 'err_generic') end
    if GetResourceState('rsg-inventory') ~= 'started' then return fail('err_generic') end
    local inv = exports['rsg-inventory']
    if (inv:GetItemCount(src, Config.Gas.name) or 0) < 1 then return fail('err_no_gas') end
    local res = begin(src, 'gas')
    if not res.ok then return res end
    if not inv:RemoveItem(src, Config.Gas.name, 1) then -- counted a line earlier, so this is only a safeguard
        cooldown[core:GetCitizenId(src) or ''] = nil
        fresh()
        return fail('err_no_gas')
    end
    sync()
    return { ok = true, minutes = Config.GasMinutes }
end)

-- The alarm's circuit board on the roof: a puzzle, and more time when it is solved.
local function onRoof(src)
    local pos = posOf(src)
    return pos ~= nil and pos.z >= Vangelico.roof and #(pos - Vangelico.vent) <= Config.VentDistance + 2.0 and able(src)
end
Callback.register('hack', function(src)
    if not hackable() or not onRoof(src) then return fail('err_generic') end
    local cid, bad = allowed(src)
    if not cid then return bad end
    local now, h = GetGameTimer(), store.hack
    if h and h.by ~= src and now - h.at < 180000 then return fail('err_hack_taken') end
    if store.hackLock and now < store.hackLock then return fail('err_hack_locked', math.ceil((store.hackLock - now) / 1000)) end
    local id = newPuzzle(src, Config.Hack.puzzle, Config.Hack.level)
    if not id then return fail('err_generic') end
    join(cid)
    store.hack = { by = src, id = id, at = now }
    return { ok = true, id = id }
end)
Callback.register('hackDone', function(src)
    local h = store.hack
    if not h or h.by ~= src then return fail('err_generic') end
    store.hack = nil
    local how = puzzleResult(src, h.id)
    if how == 'failed' then
        store.hackLock = GetGameTimer() + Config.Hack.lock * 1000
        return fail('err_hack_locked', Config.Hack.lock)
    end
    if how == 'stopped' then return { ok = true } end
    if how ~= 'solved' or not hackable() or not onRoof(src) then return fail('err_generic') end
    store.hacked = true
    if store.till then store.till = store.till + Config.Hack.seconds end
    sync()
    return { ok = true, seconds = Config.Hack.seconds }
end)

-- A shot in the store. i: the case that was hit, or nil.
RegisterNetEvent('rsg-jewelheist:server:shot', function(i)
    local src = source
    if store.phase ~= 'gas' and store.phase ~= 'loud' or not slow(src, 'shot', 150) or not able(src) or not inside(posOf(src)) or not armed(src) then return end
    if blocked[jobOf(src) or ''] then return end
    local changed = false
    i = int(i, 1, CASES)
    local c = i and store.cases[i]
    if c and not c.glass and not c.by and not c.empty then c.glass, changed = true, true end
    if not store.alarm then
        alarm()
        changed = true
        if store.phase == 'gas' then store.till = math.min(store.till or math.huge, os.time() + Config.Seconds.loud) end
    end
    if changed then sync() end
end)

-- The guard was killed. Every game has its own guard, so whoever hits theirs says so.
RegisterNetEvent('rsg-jewelheist:server:guard', function()
    local src = source
    if not slow(src, 'guard', 1000) or not able(src) or gap(src, Vangelico.centre) > 30.0 or not armed(src) then return end
    if store.guard == 'dead' or store.phase == 'over' or store.phase == 'closed' then return end
    if store.phase == 'idle' and not begin(src, 'loud').ok then return end
    store.guard, store.target = 'dead', nil
    alarm()
    sync()
end)

---------------------------------------------------------------- the cases
local function free(c, src)
    return not c.empty and (not c.by or c.by == src or GetGameTimer() - c.at > HOLD_MS)
end
local function release(src)
    local found = false
    for _, c in ipairs(store.cases) do if c.by == src then c.by, c.at, found = nil, nil, true end end
    return found
end

Callback.register('case', function(src, i)
    i = int(i, 1, CASES)
    if not i then return fail('err_generic') end
    local s = Vangelico.cases[i].stand
    if gap(src, vector3(s.x, s.y, s.z + 1.0)) > Config.Reach + 1.7 then return fail('err_generic') end
    if store.phase == 'over' then return fail('err_locked') end
    if store.phase == 'closed' then return fail('err_closed') end
    if not armed(src) then return fail('err_weapon') end
    if store.phase == 'idle' then
        local res = begin(src, 'loud')
        if not res.ok then return res end
    end
    local cid, bad = allowed(src)
    if not cid then return bad end
    if runs[src] and runs[src].id ~= store.id then return fail('err_carrying') end
    local c = store.cases[i]
    if not free(c, src) then return fail('err_taken') end
    join(cid)
    release(src)
    local whole = not c.glass
    c.by, c.at, c.glass = src, GetGameTimer(), true
    if not store.till then store.till = os.time() + Config.Seconds.gas + (store.hacked and Config.Hack.seconds or 0) end
    sync()
    return { ok = true, whole = whole }
end)

Callback.register('caseDone', function(src, i)
    i = int(i, 1, CASES)
    local c = i and store.cases[i]
    if not c or c.by ~= src or GetGameTimer() - c.at < SMASH_MS or core:IsDead(src) ~= false then return fail('err_generic') end
    local s, cid = Vangelico.cases[i].stand, core:GetCitizenId(src)
    if not cid or gap(src, vector3(s.x, s.y, s.z + 1.0)) > Config.Reach + 2.7 then return fail('err_generic') end
    c.by, c.at, c.empty = nil, nil, true
    local value, now = math.floor(Config.FullValue * Vangelico.cases[i].value / total + 0.5), os.time()
    local r = runs[src]
    if not r then
        r = { cid = cid, id = store.id, value = 0, cases = 0, till = now + Config.EscapeMinutes * 60, leftAt = now, buyer = Vangelico.buyers[store.buyer] }
        runs[src] = r
    end
    r.value, r.cases, r.leftAt = r.value + value, r.cases + 1, now
    syncRun(src)
    return { ok = true, value = value }
end)
Callback.register('caseStop', function(src)
    if release(src) then sync() end
    return { ok = true }
end)

---------------------------------------------------------------- the buyer
local function lose(src, key)
    local r = runs[src]
    if not r then return end
    runs[src] = nil
    syncRun(src)
    notify(src, key, 'error')
    log(Config.LogLost, 'lost', src, 'Jewels lost', 'info', { { name = 'Worth', value = '$' .. r.value }, { name = 'Why', value = key } })
end

local function reputation(src)
    if type(Config.Reputation) ~= 'table' or GetResourceState('rsg-reputation') ~= 'started' then return end
    CreateThread(function()
        for track, points in pairs(Config.Reputation) do
            local ok, err = pcall(function()
                if points > 0 then exports['rsg-reputation']:Add(src, track, points, 'crime_jewelheist')
                elseif points < 0 then exports['rsg-reputation']:Remove(src, track, -points, 'crime_jewelheist') end
            end)
            if not ok then print(('^1[rsg-jewelheist] reputation failed: %s^0'):format(err)) end
        end
    end)
end

Callback.register('deliver', function(src)
    local r = runs[src]
    if not r or core:IsDead(src) ~= false or GetPlayerRoutingBucket(src) ~= 0 or gap(src, r.buyer) > Config.BuyerDistance + 2.0 then return fail('err_generic') end
    local took, way = os.time() - r.leftAt, flat(r.buyer, Vangelico.centre)
    if took < way / 70 then
        flag(src, 'jewelheist_delivery', ('%d m in %d s'):format(math.floor(way), took), 4)
        return fail('err_generic')
    end
    runs[src] = nil -- before paying, so nothing is ever paid twice
    local sum = math.floor(Economy.Price('fare', r.value))
    if sum <= 0 or not core:AddMoney(src, Config.PayTo, sum, 'crime:jewelheist') then
        runs[src] = r
        return fail('err_generic')
    end
    syncRun(src)
    notify(src, 'paid', 'success', 'money', sum)
    reputation(src)
    log(Config.LogPaid, 'paid', src, 'Jewels sold', 'success', { { name = 'Cases', value = tostring(r.cases) }, { name = 'Paid', value = '$' .. sum } })
    return { ok = true }
end)

---------------------------------------------------------------- once a second
local function anybody(dist)
    for _, id in ipairs(GetPlayers()) do
        id = tonumber(id)
        if gap(id, Vangelico.centre) < dist and core:IsDead(id) == false then return true end
    end
    return false
end

local function over(now)
    store.phase, store.till, store.overAt = 'over', nil, now
    if store.guard == 'fight' then store.guard, store.target = 'down', nil end
    alarm()
    for src in pairs(runs) do if runs[src].id == store.id and inside(posOf(src)) then notify(src, 'time_up', 'warn', 'warn') end end
    sync()
end

local function tickStore(now)
    local s = store
    if s.phase == 'idle' then return end
    if s.phase == 'gas' or s.phase == 'loud' then
        if s.phase == 'gas' and not s.till then
            if now >= s.gasTill then -- they wake up and saw nothing
                fresh()
                sync()
            end
            return
        end
        local freed = false -- a case somebody started on and never finished
        for _, c in ipairs(s.cases) do
            if c.by and GetGameTimer() - c.at > HOLD_MS then c.by, c.at, freed = nil, nil, true end
        end
        if freed then sync() end
        if s.alarmAt and now >= s.alarmAt and not s.alarm then
            alarm()
            sync()
        end
        if s.guard == 'fight' and (core:IsDead(s.target) ~= false or gap(s.target, Vangelico.centre) > 45.0 or now - s.fightAt > 90) then
            s.guard, s.target = 'down', nil -- the one the guard was after is gone
            sync()
        end
        local full = true
        for _, c in ipairs(s.cases) do if not c.empty then full = false break end end
        if anybody(50.0) then s.lastNear = now end
        if full or now >= s.till or now - s.lastNear > 45 then over(now) end
    elseif s.phase == 'over' then
        if now - s.overAt > 60 and not anybody(40.0) or now - s.overAt > 300 then
            s.phase, s.alarm = 'closed', nil
            sync()
        end
    elseif now - s.overAt >= Config.StoreCooldown * 60 and (not anybody(40.0) or now - s.overAt >= (Config.StoreCooldown + 10) * 60) then
        fresh()
        sync()
    end
end

local function tickRun(src, r, now)
    if core:IsDead(src) ~= false then return lose(src, 'lost_dead') end
    if core:GetCitizenId(src) ~= r.cid then return lose(src, 'lost_time') end
    if now >= r.till then return lose(src, 'lost_time') end
    if inside(posOf(src)) then r.leftAt = now end
end

local function guarded(fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then print(('^1[rsg-jewelheist] %s^0'):format(tostring(err))) end
end
CreateThread(function()
    while true do
        Wait(1000)
        local now, list = os.time(), {}
        guarded(tickStore, now)
        for src in pairs(runs) do list[#list + 1] = src end
        for _, src in ipairs(list) do if runs[src] then guarded(tickRun, src, runs[src], now) end end
    end
end)

Callback.register('store', function() return view() end)

---------------------------------------------------------------- the item
-- Makes the sleeping gas when it does not exist, and lets players use it: that marks the way to the roof.
local function ensureItem()
    local inv = exports['rsg-inventory']
    for _ = 1, 60 do
        if GetResourceState('rsg-inventory') == 'started' then
            local ok, items = pcall(function() return inv:Items() end)
            if ok and type(items) == 'table' and next(items) then
                if not items[Config.Gas.name] then
                    local added, err = inv:AddItemDefinition(Config.Gas.name, Config.Gas.item)
                    if not added then return print(('^1[rsg-jewelheist] item %s was not added: %s^0'):format(Config.Gas.name, tostring(err))) end
                end
                inv:CreateUsableItem(Config.Gas.name, function(src) TriggerClientEvent('rsg-jewelheist:client:guide', src) end)
                return
            end
        end
        Wait(1000)
    end
end
CreateThread(ensureItem)
AddEventHandler('onResourceStart', function(res) if res == 'rsg-inventory' then CreateThread(ensureItem) end end)

-- Staff: /jewelheist [gas]
if Config.TestCommand then
    RegisterCommand(Config.TestCommand, function(src, args)
        if src == 0 then return print('Use this command in game.') end
        if not IsPlayerAceAllowed(src, Config.Ace) then return notify(src, 'err_access', 'error') end
        local cid = core:GetCitizenId(src)
        if not cid then return end
        fresh()
        cooldown[cid], testing = nil, cid
        if runs[src] then runs[src] = nil syncRun(src) end
        if args[1] == 'gas' then
            local res = begin(src, 'gas')
            if not res.ok then notify(src, res.err, 'error', nil, res.arg) end
        end
        sync()
        TriggerClientEvent('rsg-jewelheist:client:waypoint', src)
        notify(src, store.phase == 'gas' and 'test_gas' or 'test_ready', 'success', 'info')
        log(Config.LogAdmin, 'admin', src, 'Jewel store made ready by staff', 'admin', { { name = 'Sleeping gas', value = store.phase == 'gas' and 'Yes' or 'No' } })
    end, false)
end

---------------------------------------------------------------- coming and going
local function gone(src)
    last[src], runs[src] = nil, nil
    if store.hack and store.hack.by == src then store.hack = nil end
    if release(src) then sync() end
    if store.target == src then store.target = 0 end -- IsDead(0) is nil, so the guard gives up
end
AddEventHandler('rsg-core:server:playerUnloaded', gone)
AddEventHandler('playerDropped', function() gone(source) end)

exports('IsCarrying', function(src) return runs[tonumber(src)] ~= nil end) -- has jewels from the store on them
exports('GetState', function() return { phase = store.phase, alarm = store.alarm == true } end)
