# rsg-jewelheist

> **For FiveM for GTA V Enhanced only.** Not tested on a live server.

A short heist on the Vangelico jewel store in Rockford Hills, for 1 to 4 players. The 20 cases, what each one is worth compared to the others, the animations, the people in the store, the way over the roof and the time limits come from the game's own story mission. The store is part of the base game, so no MLO is needed.

## How it works
There are two ways to do it:

- **Sleeping gas.** Buy it at Ammu-Nation ($300). Use it from your inventory to mark the way to the roof, climb up from the building site south-east of the store and throw it into the air vent (`E`). Everybody falls asleep and no alarm goes off. You have 5 minutes to get inside, and **90 seconds** from the first case.
- **Hold-up.** Walk in and hold a weapon on somebody for a second, fire a shot or smash a case. Everybody lies down, but half the time the guard fights back. The police are called after 5 seconds and you have **55 seconds**.

Then:
1. Stand at a case with a weapon in your hand and press `E`. The cases differ a lot: the best one is worth 17 times the poorest.
2. A case whose glass was shot out is emptied faster, but a shot always sets off the alarm. With sleeping gas it also cuts the time to 55 seconds at most.
3. When the time is up, the cases lock and the alarm goes off. Get out.
4. Bring the jewels to the buyer in the storm drain within 15 minutes. If you are knocked out on the way, they are gone.

Everybody is paid for the jewels they took themselves. All 20 cases together are worth $3,000. One player cannot empty them all in time, so bring friends.

## Install
1. Requires rsg-core 2.14.1 or newer (it adds the Discord channel) and rsg-inventory 2.10.0 (it sells the sleeping gas and tells the server what is in your hand). rsg-target, rsg-economy and rsg-reputation (1.2.12 adds the text) are used when they run.
2. Add `ensure rsg-jewelheist` to server.cfg after rsg-core and rsg-inventory.
3. No database tables and nothing to import. The item `sleeping_gas` (500 g, stacks to 5) is made on the first start.

Settings: `shared/config.lua`. The store is in `shared/locations.lua`. Language: `setr rsg_locale "en"` (en, de, el, es, fr, ja, nl, pl, pt-br, ro).

To try it (permission `rsg.admin`): `/jewelheist` opens the store again, clears your cooldown and sets a waypoint. `/jewelheist gas` also puts everybody to sleep.

See DOCS.md for details.

## Police and reputation
- When the alarm goes off, everybody working as police gets a message and a mark on the map for 3 minutes. At least 1 officer has to be on duty before it can start (`Config.MinPolice`).
- Whoever is working as police or medic cannot take part.
- **Reputation:** everybody who is paid gets 8 Street points and loses 8 Citizen points, when rsg-reputation is running. Change it with `Config.Reputation`, or set it to `false`.

## Discord log
Uses the shared webhook system of rsg-core, channel `jewelheist`. Set `set rsg_webhook_jewelheist "https://discord.com/api/webhooks/..."` (or the default `set rsg_webhook`) in server.cfg. Nothing is sent until a webhook is set.
Logged: heists started (`Config.LogStart`), jewels sold (`Config.LogPaid`), jewels lost (`Config.LogLost`) and the staff command (`Config.LogAdmin`).

## 1.0.1: fixes

- A case somebody started on and never finished is free for the others again after 15 seconds.
- The store check runs less often while the player is unarmed.

## 1.1.0: security cameras
With rsg-cctv running, the cameras of the store decide what the police hear when the alarm goes off. Working cameras add a description of the crew. Dark ones leave only the part of the map: no blip and no description. Without rsg-cctv nothing changes.

## 1.2.0: the alarm's circuit board
With rsg-puzzles running, somebody on the roof can work on the alarm (`E` near the air vent) once the gas is in. Solved, the crew has 20 more seconds at the cases: 110 instead of 90. It works once per heist, also while the others are already inside, but not after the alarm went off. Whoever does it is part of the crew and gets the cooldown. `/jewelheist gas` is the quickest way to test it. Settings: `Config.Hack`.

## Support
- https://buymeacoffee.com/rexshack
- https://rexshack.tebex.store
