Config = {}

-- Who can do it, and how often.
Config.MaxCrew = 4            -- how many players can take jewels in one heist
Config.PlayerCooldown = 60    -- minutes before a character who took part can take part again
Config.StoreCooldown = 60     -- minutes after a heist before the store is open again
Config.MinPolice = 1          -- officers on duty (rsg-police) needed before it can start (0: none). The staff test command skips this
Config.BlockedJobs = { 'police', 'ambulance' } -- whoever is working one of these cannot take part
Config.Harmless = { 'weapon_flashlight' }      -- items in hand that scare nobody and break no glass

-- Seconds to take jewels before the cases lock. The story's best and worst hacker give 90 and 55.
Config.Seconds = {
    gas = 90,                 -- everybody asleep. Starts with the first case
    loud = 55,                -- held up at gunpoint. Starts at once
}
Config.GasMinutes = 5         -- how long the staff sleep. Start on the first case within this time, or they wake up

-- The sleeping gas. The item is made when it does not exist yet; rsg-inventory 2.10.0 sells it at Ammu-Nation.
Config.Gas = {
    name = 'sleeping_gas',
    item = { label = 'Sleeping gas', weight = 500, stack = 5, description = 'For an air vent. Use it to mark the way to the roof of the Vangelico jewel store.' },
}
Config.VentDistance = 20.0    -- metres from the air vent, on the roof

-- The alarm's circuit board next to the air vent. After the gas somebody of the crew can solve a puzzle there for more time at the cases.
-- Needs rsg-puzzles. false for none.
Config.Hack = {
    puzzle = 'circuit',       -- 'circuit' (line up the blocks) or 'password' (put letters in order)
    level = 'normal',         -- 'easy', 'normal' or 'hard'. Tries and time are in the config of rsg-puzzles
    seconds = 20,             -- added to Config.Seconds.gas
    lock = 15,                -- seconds before the next try after it was not solved
}

-- Holding up the store.
Config.AimSeconds = 1.0       -- hold a weapon on somebody this long to start. A shot or a smashed case starts it too
Config.Guard = {
    fight = 50,               -- percent chance that the guard fights back instead of lying down
    accuracy = 12,            -- percent
    health = 160,             -- 100 is dead, 200 is a normal player at full health
    weapon = 'WEAPON_PISTOL',
}

Config.UseTarget = true       -- rsg-target for the cases, next to the E key (which is quicker with a weapon in hand)
Config.Reach = 1.3            -- metres from the place in front of a case

-- All 20 cases together, in dollars. Each case has the share it has in the story, so the best ones are worth 17 times the poorest.
-- rsg-economy's fare multiplier is applied on top.
Config.FullValue = 3000
Config.PayTo = 'cash'         -- 'cash' or 'bank'
Config.EscapeMinutes = 15     -- from a player's first case until they have to be at the buyer
Config.BuyerDistance = 8.0    -- metres from the meeting point

-- Reputation for everybody who is paid (needs rsg-reputation): points per track. Negative numbers take reputation away. false for none.
Config.Reputation = { street = 8, citizen = -8 }

-- Tells everybody working as police when the alarm goes off, and marks the store on their map.
-- The alarm: seconds after a hold-up starts, at once after a shot, and with sleeping gas when the time is up.
Config.AlarmSeconds = 5
Config.Police = { job = 'police', alert = true, blip = { sprite = 161, colour = 47, scale = 1.1, seconds = 180 } }

Config.StoreBlip = { sprite = 617, colour = 47, scale = 0.8 } -- false for none
Config.PanelPosition = 'right' -- the on-screen panel: 'right', 'left', 'top-left' or 'top'

Config.Ace = 'rsg.admin'      -- permission for the staff command
Config.TestCommand = 'jewelheist' -- /jewelheist: opens the store again and clears your cooldown; /jewelheist gas: also puts the staff to sleep (false for none)

-- Discord log (rsg-core webhook channel "jewelheist").
Config.LogStart = true
Config.LogPaid = true
Config.LogLost = true         -- jewels that were lost on the way
Config.LogAdmin = true        -- the staff command
