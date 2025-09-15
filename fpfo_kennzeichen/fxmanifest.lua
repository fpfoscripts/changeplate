fx_version 'cerulean'
game 'gta5'
lua54 'yes'

author 'FPFO'
description 'Wunschkennzeichen (ox_inventory, ESX, oxmysql)'
version '1.0.0'


shared_scripts {
    '@es_extended/imports.lua',
    '@ox_lib/init.lua',
    'config.lua'
}

client_scripts {
    'config.lua',
    'client/main.lua'
}


server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua'
}


dependencies {
    'es_extended',
    'ox_inventory',
    'oxmysql',
    'ox_lib'
}


exports {
    'useKennzeichen'
}
