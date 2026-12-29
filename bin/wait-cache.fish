#!/usr/bin/env fish
# Wait until a package is available in a nix binary cache, then send a notification.

set -l usage "Usage: wait-cache.fish [-t|--timeout SECONDS] [-c|--cache URL] [--cuda] INSTALLABLE

  -t, --timeout  seconds to wait between two checks (default: 600)
  -c, --cache    binary cache to query (default: https://cache.nixos.org)
      --cuda     evaluate the package with nixpkgs' config.cudaSupport = true
  -h, --help     show this help

Example: wait-cache.fish -t 60 nixpkgs#hello"

argparse h/help 't/timeout=!_validate_int --min 1' 'c/cache=' cuda -- $argv
or exit 2

if set -q _flag_help
    echo $usage
    exit 0
end

if test (count $argv) -ne 1
    echo $usage >&2
    exit 2
end

set -l timeout 600
set -q _flag_timeout; and set timeout $_flag_timeout

set -l cache https://cache.nixos.org
set -q _flag_cache; and set cache (string trim --right --chars=/ -- $_flag_cache)

set -l pkg $argv[1]
set -l out
if set -q _flag_cuda
    # Flake outputs are already configured: find the package set the installable
    # comes from, then re-import its nixpkgs with the same config and overlays.
    set -l parts (string split -m1 '#' -- $pkg)
    if test (count $parts) -ne 2
        echo "--cuda needs an installable such as nixpkgs#hello" >&2
        exit 2
    end
    set -l flake $parts[1]
    set -l attr $parts[2]
    set -l system (nix eval --raw --impure --expr builtins.currentSystem)
    or exit 1
    set -l pkgset legacyPackages.$system

    # e.g. nixosConfigurations.<host>.pkgs.<attr> or legacyPackages.<system>.<attr>
    set -l m (string match -r '^(.+\.pkgs|legacyPackages\.[^.]+)\.(.+)$' -- $attr)
    if test (count $m) -eq 3
        set pkgset $m[2]
        set attr $m[3]
    end

    set out (nix eval --raw "$flake#$pkgset" --apply "pkgs: (import pkgs.path {
        localSystem = pkgs.stdenv.buildPlatform.system;
        config = pkgs.config // { cudaSupport = true; allowUnfree = true; };
        overlays = pkgs.overlays;
    }).$attr.outPath")
    or exit 1
else
    set out (nix eval --raw "$pkg.outPath")
    or exit 1
end

# /nix/store/<hash>-<name> -> <hash>
set -l hash (string split -m1 -f1 - -- (path basename -- $out))
echo "Waiting for $out in $cache (checking every $timeout s)"

# Query the narinfo directly: nix itself caches misses for an hour
while true
    set -l code (curl --silent --head --location --max-time 30 --output /dev/null --write-out '%{http_code}' "$cache/$hash.narinfo")
    switch $code
        case 200
            break
        case 404 403
            # not cached yet (S3-backed caches may answer 403)
        case '*'
            echo "Unexpected answer from $cache (HTTP $code), will retry" >&2
    end
    sleep $timeout
end

echo "$pkg is available in $cache"
notify-send "Nix cache" "$pkg is available in $cache"
# a missing notification daemon is not a failure
exit 0
