fx_version 'cerulean'
game 'gta5'
name 'rsg-jewelheist'
author 'RexShack'
version '1.1.0'
repository 'https://github.com/Rexshack-FiveM/rsg-jewelheist'
description 'RSG jewel store heist for FiveM for GTA V Enhanced: put the staff of Vangelico to sleep or hold them up, smash the cases and bring the jewels to the buyer'
shared_scripts { '@rsg-core/shared/locale.lua', '@rsg-core/shared/callback.lua', 'shared/config.lua', 'shared/locations.lua' }
client_scripts { 'client/main.lua', 'client/store.lua', 'client/robbery.lua', 'client/outside.lua' }
server_scripts { '@rsg-core/shared/economy.lua', 'server/main.lua' }
ui_page 'html/index.html'
files { 'html/*', 'locales/*.json' }
dependencies { 'rsg-core' }
