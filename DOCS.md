# rsg-jewelheist documentation

> **For FiveM for GTA V Enhanced only.**

## Overview
One store, one heist at a time, in the normal world. The server owns the state of the store, the time, the cases and what every player carries. Clients report what they do and act out what the server says. Data source: the decompiled story script `jewelry_heist.c`.

## Requirements
rsg-core 2.14.1 or newer (Discord channel `jewelheist`) and rsg-inventory 2.10.0. Optional: rsg-target (cases can then also be used through it), rsg-economy, rsg-reputation 1.2.12, rsg-anticheat.

## The heist
| `phase` | What happens |
|---|---|
| `idle` | The store is open |
| `gas` | Everybody is asleep. Without a smashed case within `GasMinutes` they wake up and the store is `idle` again |
| `loud` | Held up |
| `over` | The time is up, all cases are empty, or nobody was within 50 metres for 45 seconds. The cases are locked |
| `closed` | The store is empty of people until `StoreCooldown` has passed. It then opens when nobody is within 40 metres, or 10 minutes later in any case |

- **Crew:** there is no sign-up. Whoever starts the heist or smashes a case is in, up to `MaxCrew`, and gets the cooldown. A player who throws the gas uses up their cooldown even if nobody goes in.
- **Guard:** `Guard.fight` percent fight back in a hold-up. The guard goes after whoever started it and gives up when that player is down or far away. The other people cannot be hurt.
- **Cases:** a case is held for the player who smashes it and is free again if they stop. The jewels count once the animation has them in the bag.
- **Shots** break the glass they hit, set off the alarm, and limit the time left to `Seconds.loud` after gas.
- **Silenced weapons:** a silenced shot does not start a hold-up, but counts as a shot once a heist is going on.

## Pay
- Each case is worth its share of `FullValue`: value of the case in the story, divided by that of all cases. That is $24 to $416.
- At the buyer the sum goes through rsg-economy's fare multiplier to `PayTo`. Ledger reason: `crime:jewelheist`.
- Knocked out, logged out or later than `EscapeMinutes`: the jewels are lost.

## Configuration
`shared/config.lua`:
| Option | Purpose |
|---|---|
| `MaxCrew`, `PlayerCooldown`, `StoreCooldown` | Crew size and timers in minutes |
| `MinPolice`, `BlockedJobs`, `Harmless` | Police needed, jobs that cannot take part, and items in hand that do not count as a weapon |
| `Seconds.gas`, `Seconds.loud`, `GasMinutes` | Time for the cases, and how long the staff sleep |
| `Gas`, `VentDistance` | The item, and how close to the vent |
| `Hack` | The alarm's circuit board on the roof: puzzle, level, seconds won and lock, or `false` |
| `AimSeconds`, `Guard` | The hold-up |
| `UseTarget`, `Reach` | rsg-target next to the E key, and the distance to a case |
| `FullValue`, `PayTo`, `EscapeMinutes`, `BuyerDistance` | The jewels and the buyer |
| `Reputation` | Points per track, negative to take them, or `false` |
| `AlarmSeconds`, `Police` | The alarm |
| `StoreBlip`, `PanelPosition` | Map and panel |
| `Ace`, `TestCommand` | Staff command and its permission |
| `LogStart`, `LogPaid`, `LogLost`, `LogAdmin` | Discord log switches |

The price of the gas is in rsg-inventory: `Config.Shops.ammunation`.

`shared/locations.lua` holds the cases, the people, the doors, the vent, the way up and the buyers.

## Why the E key
A heist lasts 55 to 90 seconds with a weapon in hand, so the cases use the E key like the story does. With `UseTarget` they can be used through rsg-target as well. The vent is thrown at from a distance and the buyer is reached by car, so both are prompts.

## Commands
`/jewelheist [gas]` (`Config.TestCommand`, permission `Config.Ace`). It resets the store for everybody, also during a heist.

## Exports
Server: `IsCarrying(src)` (has jewels on them), `GetState()` (`{ phase, alarm }`).

## Database
None of its own. The item is stored in `rsg_items` by rsg-inventory. Heists and cooldowns are not kept after a restart.

## Security
- Position, routing bucket, weapon in hand, job, cooldown and being alive are checked on the server, and callbacks and reports are rate limited.
- A case can be emptied once, by one player at a time, and never in less than 1.5 seconds. The time limit runs on the server.
- The gas is only used from the roof and the item is taken by the server.
- Jewels are taken off the player before they are paid. Reaching the buyer faster than 70 m/s on average is refused and reported to rsg-anticheat (`jewelheist_delivery`).
- The server cannot see where a player aims, so a modified client can claim a hold-up without aiming. It still has to stand in the store with a weapon.
- No real explosion or gas grenade is used, because rsg-anticheat blocks those. The people exist only in each player's own game.

## Map
The store needs the IPL `post_hiest_unload`; `jewel2fake` and `bh1_16_refurb` must be off. This resource takes care of that. Keep `jewel2fake = false` in rsg-ipl.

## Left out from the story
Scouting the store, stealing the van and the gas, the hired crew, gas masks (the gas does not harm players), the cutscenes, the special cameras and the motorbike chase.

## Notes
- Check in game: the doors, the people and their animations, the glass of all 20 cases, standing in front of a case, the gas cloud, the climb to the roof and reaching the vent, the bell, how hard the guard is, and driving to the buyer in the storm drain.
- Languages: en, de, el, es, fr, ja, nl, pl, pt-br, ro.

## Discord log
Uses the shared webhook system of rsg-core, channel `jewelheist`. Set `set rsg_webhook_jewelheist "https://discord.com/api/webhooks/..."` (or the default `set rsg_webhook`) in server.cfg. Nothing is sent until a webhook is set.
Events: `start`, `paid`, `lost`, `admin` (`Config.LogStart`, `LogPaid`, `LogLost`, `LogAdmin`). Use `/webhooktest jewelheist` to check it.

## 1.0.1: fixes

- A case somebody started on and never finished is free for the others again after 15 seconds.
- The store check runs less often while the player is unarmed.

## 1.0.2: police needed
`Config.MinPolice` is now 1, and it counts officers on duty in rsg-police (without rsg-police: everybody working the job). `/jewelheist` skips it, so staff can test alone.

## 1.1.0: security cameras
With rsg-cctv running, the cameras of the store decide what the police hear when the alarm goes off. Working cameras add a description of the crew. Dark ones leave only the part of the map: no blip and no description. Without rsg-cctv nothing changes.

## 1.2.0: the alarm's circuit board
With rsg-puzzles running, somebody on the roof can work on the alarm (`E` near the air vent) once the gas is in. Solved, the crew has 20 more seconds at the cases: 110 instead of 90. It works once per heist, also while the others are already inside, but not after the alarm went off. Whoever does it is part of the crew and gets the cooldown. `/jewelheist gas` is the quickest way to test it. Settings: `Config.Hack`.

## Support
https://buymeacoffee.com/rexshack · https://rexshack.tebex.store
