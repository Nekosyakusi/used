fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'NS-UsedCarDealer'
author 'Antigravity'
description 'Advanced Used Car Auction & Dealership Management System for QBCore'
version '2.0.3'

shared_scripts {
    '@ox_lib/init.lua',
    'config/config.lua',
    'shared/main.lua',
    'locales/*.lua'
}

client_scripts {
    'client/cl-spawn.lua',
    'client/cl-main.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/sv-integrations.lua',
    'server/sv-main.lua'
}

ui_page 'web/dist/index.html'

files {
    'web/dist/index.html',
    'web/dist/**/*',
    'locales/*.lua'
}

dependencies {
    'qb-core',
    'oxmysql',
    'ox_lib'
}
