# SHELL = bash
# provide a default
# Add justfile() function, returning the current justfile, and justfile_directory()

# TODO include global justfile

HOSTNAME := `hostname`
# 'path:' +
NIXPKGS_REPO := env('HOME') / 'nixpkgs'
HM_REPO := env('HOME') / "hm"
# BLOG_FOLDER := "${HOME}/blog"

# loads variables from .env

set dotenv-load
# not versioned, where we store secrets

SECRETS_FOLDER := justfile_directory() / "secrets"

import? 'justfile.generated'

default:
    just --choose

# update noctalia's config
# TODO remove noctalia-update-settings.fish "justfile_directory()"
# remove / filter some sections ?
noctalia-update-config:
    # wallhavenApiKey
    # TODO use toml-cli to filter out sections
    noctalia-export-settings.sh hosts/{{ HOSTNAME }}/home-manager/users/teto/programs/noctalia-settings.toml

# bootstrap router
# --disk-encryption-keys
# --copy-host-keys copy over existing /etc/ssh/ssh_host_* host keys to the installation
# --generate-hardware-config
# write it to the specified path. lo
# --disk-encryption-keys local path
bootstrap-router target="teto@nixos":
    nixos-anywhere --target-host {{ target }} --flake '.#router' \
    --copy-host-keys \
    --generate-hardware-config nixos-generate-config hosts/router/hardware.nix \
    -i {{ SECRETS_FOLDER }}/ssh/id_rsa \
    --build-on local \
    --debug

# deploy a brand new nixos install
bootstrap-desktop target="root@bootstrap.local":
    nixos-anywhere --target-host {{ target }} --flake '.#laptop' \
    --disk-encryption-keys /tmp/disk-1.key /tmp/disk-1.key

# use --extra-files
# might need to change with root after reboot
# --phases
# target can be ubuntu@myvps.com
# we specify the client key else a new one gets regenerated every time and one

# can't reconnect easily
bootstrap-vps target:
    # TODO create /tmp/luks.key if it doesn't exist yet
    # --copy-host-keys  to avoid having to remove old fingerprint
    nixos-anywhere --target-host {{ target }} --flake '.#neotokyo' \
    --copy-host-keys \
    --generate-hardware-config nixos-generate-config hosts/neotokyo/hardware.nix \
    -i secrets/ssh/id_rsa \
    --debug

bump-meli:
    nix-update -F --version=branch=master meli-teto

# urn:schemas-upnp-org:device:MediaRenderer:1
discover-upnp-renderers:
    gssdp-discover --timeout=5 \
      --target=urn:schemas-upnp-org:device:MediaRenderer:1

# just to save the command

nix-repl:
    nix repl ~/home \
        --override-input nixpkgs {{ NIXPKGS_REPO }} \
        --override-input hm {{ HM_REPO }}

# build nixosConfiguration to get its closure size
build-nom hostname:
    nom build .#nixosConfigurations.{{ hostname }}.config.system.build.toplevel 
    nix path-info ./result

# nix store diff-closures /run/current-system ./result

convert-currencies:
    # installed from libqalculate
    qalc --exrates '100 EUR to CHF' to update rates from net

# backup my photo folder
backup-photos $AWS_ACCESS_KEY_ID=`pass show self-hosting/backblaze-restic-backup-key/username` $AWS_SECRET_ACCESS_KEY=`pass show self-hosting/backblaze-restic-backup-key/password`:
    # le --password-command c'est RESTIC_PASSWORD_FILE
    restic backup ~/Nextcloud --repository-file=~/.config/sops-nix/secrets/restic/teto-bucket

backup-mount:
    bin/restic-wrapper.sh restic mount ./b2-mount

# Generate system-specific systemd credentials such that they dont appear on the git repo
systemd-credentials:
    # systemd-ask-password -n | systemd-creds encrypt --name=foo-secret -p - - 
    systemd-creds encrypt --name=foo-secret -p INPUT OUTPUT

# regen fortunes (not necessary with some fortunes version ?!)
# strfile not necessarilyu in PATH !

# TODO using vocage instead
fortunes:
    mkdir -p ~/.local/share/matt
    strfile -c % fortunes/jap.txt ~/.local/share/matt/jap.txt.dat   

# Update the nix derivations for firefox plugins
firefox-addons:
    mozilla-addons-to-nix overlays/firefox/addons.json overlays/firefox/generated.nix

# lint-nix lint-lua
lint:
    treefmt --formatters=nixfmt --allow-missing-formatter -u info

lint-check:
    treefmt --formatters=nixfmt --allow-missing-formatter -u info --fail-on-change

lint-nix:
    # this looks at .direnv files, it's crazy let's use treefmt instead
    # nixfmt --check .
    treefmt --formatters=nixfmt --allow-missing-formatter -u info

# deploy my router
deploy-router:
    # we MUST skip checks else it fails
    # deploy .\#router  -s  --auto-rollback false --magic-rollback false
    #     nix
    # run `nix path-info -Sh ./result` to see first if you have enough place
    deploy .\#router  -s  # --boot

# [confirm("prompt")]
deploy-neotokyo: (deploy "neotokyo")

deploy nixosConfig:
    # --magic-rollback false --auto-rollback=false
    echo "add --remote-build if you meet signature issues"
    deploy .#{{ nixosConfig }} -s -- --override-input nixpkgs {{ NIXPKGS_REPO }} 

# regenerate my email contacts
# (to speed up alot autocompletion)
# contacts:
# 	sh ./{{justfile_directory()}}/bin-nix/generate-addressbook
# http://stackoverflow.com/questions/448910/makefile-variable-assignment

# symlink all my dotfiles in $HOME
stow-config:
    stow -t {{ config_local_directory() }} config

# symlink home/ dotfiles into $HOME
stow-home:
    stow --dotfiles -t {{ home_directory() }} home

# symlink bin/ dotfiles into $HOME
stow-bin:
    mkdir -p "{{ data_directory() }}/../bin"
    stow -t "{{ data_directory() }}/../bin" bin

# symlink to XDG_DATA_HOME
stow-local:
    echo "Local: {{ data_local_directory() }}"
    echo "data_directory: {{ data_directory() }}"
    stow -t {{ data_local_directory() }}/.. local

# Build my router image

# [confirm("prompt")]
routerIso:
    nix build .\#nixosConfigurations.routerIso.config.system.build.isoImage

router-build:
    nix build .\#nixosConfigurations.router.config.system.build.toplevel

# this shouldn't need to be done !
# use systemd tmpfiles ?
cache:
    #mkdir -p $(shell echo "${XDG_CACHE_HOME:-$HOME/.cache}/less")
    # todo should be done
    # TODO we shouln't have to create {{ cache_directory() }}/vdirsyncer
    mkdir -p {{ cache_directory() }}/less 

fonts:
    echo "Regenerating cache"
    echo "list fonts with fc-list"
    fc-cache -vf

# xdg:
# Example: xdg-mime default qutebrowser.desktop text/html

# Configure nautilus
nautilus:
    gsettings set org.gnome.desktop.background show-desktop-icons false

# update my nix vim plugins overlay
update-vimPlugins:
    # TODO make it so it works with --commit !
    nix run {{ NIXPKGS_REPO }}#vimPluginsUpdater -- \
      --nixpkgs ~/nixpkgs \
      -i {{ justfile_directory() }}/overlays/vim-plugins/vim-plugin-names \
      -o {{ justfile_directory() }}/overlays/vim-plugins/generated.nix \
      --github-token=$(cat ~/.config/sops-nix/secrets/github_token) \
      --no-commit

# update my luarocks overlay
update-luarocks-packages:
    # TODO make it so it works with --commit !
    nix run {{ NIXPKGS_REPO }}#luarocks-packages-updater -- \
      -i {{ justfile_directory() }}/overlays/luarocks-packages/luarocks-list.csv \
      -o {{ justfile_directory() }}/overlays/luarocks-packages/generated.nix \
      --github-token=$(cat ~/.config/sops-nix/secrets/github_token) \
      --no-commit

# https://unix.stackexchange.com/questions/74184/how-to-save-current-command-on-zsh
zsh-load-history:
    hist_file="shell_history.txt"
    builtin fc -R -I "$hist_file"

    # Flush history / HIST_FILE
    builtin fc -W "$hist_file_merged"

# Check nix sqlite database
nix-check-db:
    # run in nix shell nixpkgs#sqlite
    sqlite3 /nix/var/nix/db/db.sqlite 'pragma integrity_check'

# receive secrets
secrets-wormhole-receive:
    # TODO one issue here is that we dont restore permissions
    # after we also need to call stow-secrets
    wormhole-rs receive

# rsync

# TODO remove once yazi proved it works nice
secrets-scp-sync:
    # laptop must exist in ssh config
    scp -P12666 -r teto@192.168.1.16:/home/teto/home/secrets {{ SECRETS_FOLDER }}

# install git hooks
git-hooks:
    ln -sf {{ justfile_directory() }}/contrib/pre-push  .git/hooks

secrets-wormhole-send:
    wormhole-rs send {{ SECRETS_FOLDER }}

# snippet to regenerate the doc of some project
panvimdoc:
    panvimdoc --project-name gp.nvim --vim-version "neovim" --input-file README.md --demojify true --treesitter true --doc-mapping true --doc-mapping-project-name true --dedup-subheadings true

monitor-list:
    ddcutil detect

# set as mapping ?
monitor-increase-brightness:
    ddcutil setvcp 10 + 10
    # ddcutil setvcp 10 - 10

# speed up notmuch operations by pruning database
notmuch-speedup:
    notmuch compact

# cumulative changes between the booted and current system generations
nix-diff-booted:
    nix store diff-closures /run/*-system

udev-restart:
    sudo udevadm control --reload-rules
    sudo udevadm trigger

# rsync-send:

nix-ping-store:
    nix store info --store http://jedha.local

# you need to bump the flake first since nix-forecast doesn't accept input overrides yet
nix-forecast:
    nix-forecast -s -c .#nixosConfigurations.{{ HOSTNAME }}

# see 'nix-forecast' warning
nix-weather:
    nix-weather -n {{ HOSTNAME }} -c .

# TODO this should be generated in justfile.generated ?
bitwarden-sync-to-password-store:
    # bw login
    bw export
    pass-perso import pass bitwarden  <FILE>

mk-neovim-spells:
    nvim --headless -i NONE -u NONE +'mkspell! local/share/nvim/site/spell/computer' +'quit!'

refresh-ssh-public-keys:
    ssh-keyscan -q -p4231 -ted25519 neotokyo.fr | cut -d' ' -f2,3 > host_key.pub

eval-jedha-no-secrets:
    nix eval .#nixosConfigurations.jedha-no-secrets.config.system.build.toplevel

hass-list-blueprints:
    hass-cli -x -o yaml raw ws blueprint/list --json '{"domain":"script"}'

# TODO move it to generated justfile (for remote/ )
sync-secrets:
    # -P => progress
    # -a => --archive:  It is a quick way of saying you want recursion and want to preserve almost everything.  
    # --delete
    # This  tells  rsync  to delete extraneous files from the receiving side (those that
    # don't exist on the sending side), but only for the directories that are being syn‐
    # --delete-delay 
    # --max-delete=0 to be warned
    # Use the -n or --dry-run flag with -iv
    # rsync -avhP -e ssh jedha:home/secrets ./secrets
    rsync -avhP --dry-run -e ssh ./secrets/ tatooine:home/secrets 

# see what is in the nix store
inspect-current-generation:
    nix-graph /run/current-system/sw

# install awtrix-ng firmware
# https://blueforcer.github.io/awtrix-ng/esp32/getting-started/flashing/
flash-ulanzi-tc001:
    esptool --chip esp32 --port /dev/ttyUSB0 --baud 460800 write-flash 0x0 usb-awtrix-ng-4mb.bin

# check dlna servers on the network
scan-upnp:
    nmap --script=broadcast-upnp-info 192.168.0.0/16
