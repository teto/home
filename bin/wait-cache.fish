#!/usr/bin/env fish
# Wait until a package is available in a nix binary cache, then send a notification.

set -l usage "Usage: wait-cache.fish [-t|--timeout SECONDS] [-c|--cache URL] [--cuda] INSTALLABLE|HASH

  -t, --timeout  seconds to wait between two checks (default: 600)
  -c, --cache    binary cache to query (default: https://cache.nixos.org)
      --cuda     evaluate the package with nixpkgs' config.cudaSupport = true
  -h, --help     show this help

With --cuda, an unfree package or a bare hash, these caches are queried as well:
  https://cache.nixos-cuda.org
  https://nix-community.cachix.org

Examples:
  wait-cache.fish -t 60 nixpkgs#hello
  wait-cache.fish x52lzqsw0akbghagjdk7w9q89ydjdy3j"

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

set -l caches https://cache.nixos.org
set -q _flag_cache; and set caches (string trim --right --chars=/ -- $_flag_cache)

set -l pkg $argv[1]
# cache.nixos.org lacks most cuda and unfree builds
set -l extra_caches https://cache.nixos-cuda.org https://nix-community.cachix.org
set -l use_extra_caches false

set -l out
# nix hashes are 32 characters long and never contain e, o, t or u
set -l given_hash (string match -r -g '^(?:/nix/store/)?([0-9a-df-np-sv-z]{32})(?:-[^/]+)?$' -- $pkg)
if test -n "$given_hash"
    if set -q _flag_cuda
        echo "--cuda has no effect on a hash" >&2
        exit 2
    end
    # nothing to evaluate, so the license is unknown: query every cache
    set use_extra_caches true
    set out $pkg
else if set -q _flag_cuda
    set use_extra_caches true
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
    # meta stays readable even when nixpkgs refuses to evaluate an unfree package
    set -l eval_flags
    if test "$(nix eval --json "$pkg.meta.unfree" 2>/dev/null)" = true
        set use_extra_caches true
        set -x NIXPKGS_ALLOW_UNFREE 1
        set eval_flags --impure
    end
    set out (nix eval --raw $eval_flags "$pkg.outPath")
    or exit 1
end

if test $use_extra_caches = true
    for c in $extra_caches
        contains -- $c $caches; or set -a caches $c
    end
end

# /nix/store/<hash>-<name> -> <hash>
set -l hash (string split -m1 -f1 - -- (path basename -- $out))
echo "Waiting for $out (checking every $timeout s) in:"
printf '  %s\n' $caches

# Query the narinfo directly: nix itself caches misses for an hour
set -l found
while true
    for cache in $caches
        set -l code (curl --silent --head --location --max-time 30 --output /dev/null --write-out '%{http_code}' "$cache/$hash.narinfo")
        switch $code
            case 200
                set found $cache
                break
            case 404 403
                # not cached yet (S3-backed caches may answer 403)
            case '*'
                echo "Unexpected answer from $cache (HTTP $code), will retry" >&2
        end
    end
    test -n "$found"; and break
    sleep $timeout
end

# the narinfo knows the full store path, even when we were only given a hash
set -l store_path (curl --silent --location --max-time 30 "$found/$hash.narinfo" | string match -r -g '^StorePath: (.+)$')
test -n "$store_path"; or set store_path $out

echo "$pkg is available in $found ($store_path)"
# not available on servers
command -q notify-send; and notify-send "Nix cache" "$pkg is available in $found"
# a missing notification daemon is not a failure
exit 0
