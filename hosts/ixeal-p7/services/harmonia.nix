# Binary cache serving p7's /nix/store (CUDA builds, llama-cpp, comfyui...) to the LAN.
# Reachable at http://cache.p7.ixeal.local through nginx (see ./nginx.nix).
#
# Clients need:
#   substituters = [ "http://cache.p7.ixeal.local" ];
#   trusted-public-keys = [ "<content of /var/lib/secrets/harmonia.pub on p7>" ];
{
  config,
  lib,
  pkgs,
  ...
}:
let
  secretDir = "/var/lib/secrets";
  secretKey = "${secretDir}/harmonia.secret";
  publicKey = "${secretDir}/harmonia.pub";
  keyName = "cache.${config.networking.fqdnOrHostName}-1";
in
{
  services.harmonia = {
    # talks to the store through its own daemon instead of nix-daemon
    daemon.enable = true;

    cache = {
      enable = true;
      # only nginx talks to harmonia
      settings.bind = "127.0.0.1:5000";
      # lower than cache.nixos.org (40) so p7 is preferred on the LAN
      settings.priority = 30;
      signKeyPaths = [ secretKey ];
    };
  };

  # Generate the signing key on first boot so it never lands in the nix store.
  systemd.services.harmonia-keygen = {
    description = "Generate harmonia signing key";
    wantedBy = [ "harmonia.service" ];
    before = [ "harmonia.service" ];
    unitConfig.ConditionPathExists = "!${secretKey}";
    serviceConfig.Type = "oneshot";
    script = ''
      install -d -m 0700 ${secretDir}
      umask 077
      ${lib.getExe' config.nix.package "nix-store"} --generate-binary-cache-key \
        ${keyName} ${secretKey} ${publicKey}
      chmod 0644 ${publicKey}
    '';
  };

  systemd.services.harmonia = {
    requires = [ "harmonia-keygen.service" ];
    after = [ "harmonia-keygen.service" ];
  };

  environment.systemPackages = [
    (pkgs.writeShellScriptBin "harmonia-pubkey" "cat ${publicKey}")
  ];
}
