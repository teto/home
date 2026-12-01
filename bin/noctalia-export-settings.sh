#!/bin/sh
dest="$1"
noctalia config export --credentials omit > "$dest"
toml unset --toml-path "$dest" calendar
# this exports the home-assistant token
# [plugin_settings."pozzoo/hassio"]
toml unset --toml-path "$dest" plugin_settings."pozzoo/hassio"
