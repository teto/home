#!.bin/sh
dest="$1"
noctalia config export --credentials omit > "$dest"
toml unset --toml-path "$dest" calendar

