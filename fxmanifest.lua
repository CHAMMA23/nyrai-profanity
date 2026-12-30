fx_version 'cerulean'
game 'gta5'

name 'profanity'
description 'NYRA-I profanity'
version '1.0.0'

dependencies {
    'ox_lib',
}

shared_scripts {
    '@ox_lib/init.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua',
}

files {
    'config/**/*.lua',
}

lua54 'yes'
use_experimental_fxv2_oal 'yes'
