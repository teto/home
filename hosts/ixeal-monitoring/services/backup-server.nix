# Backup server: receives the restic backups pushed by the other hosts,
# e.g. open-webui's database (see hosts/ixeal-p7/services/backup.nix).
#
# The REST server is append-only: a compromised client can't destroy the existing snapshots.
# Hence old snapshots are pruned here, directly on the filesystem.
#
#   sudo restic-open-webui snapshots
{ pkgs, secrets, ... }:
let
  port = 8000;
  dataDir = "/var/lib/restic";
in
{
  services.restic.server = {
    enable = true;
    listenAddress = toString port;
    inherit dataDir;
    appendOnly = true;
    # No accounts: access is restricted by IP below, and the repositories are encrypted.
    extraFlags = [ "--no-auth" ];
  };

  networking.firewall.allowedTCPPorts = [ port ];

  systemd.sockets.restic-rest-server.socketConfig = {
    IPAddressDeny = "any";
    IPAddressAllow = [
      "localhost"
      # p7
      "192.168.6.70"
      "192.168.6.72"
    ];
  };

  # No paths: this only prunes and checks the repository
  services.restic.backups.open-webui = {
    user = "restic"; # owner of the files written by the REST server
    repository = "${dataDir}/open-webui";
    passwordFile = "${pkgs.writeText "restic-open-webui-password" secrets.accounts.ixeal.restic-open-webui-password}";

    pruneOpts = [
      "--keep-daily 7"
      "--keep-weekly 4"
      "--keep-monthly 6"
    ];
    runCheck = true;

    timerConfig = {
      OnCalendar = "04:30"; # after the backup of p7
      Persistent = true;
    };
  };

  # the repository is created by the first backup
  systemd.services.restic-backups-open-webui.unitConfig.ConditionPathExists =
    "${dataDir}/open-webui/config";
}
