# Nightly backup of open-webui's database (accounts, chats, settings) to the monitoring host,
# see hosts/ixeal-monitoring/services/backup-server.nix for the retention.
# Uploaded files and the vector DB are not included.
#
# Run it now:  sudo systemctl start restic-backups-open-webui
# List:        sudo restic-open-webui snapshots
# Restore:
#   sudo restic-open-webui restore latest --target /tmp/restore
#   sudo systemctl stop open-webui
#   sudo rm -f /var/lib/open-webui/data/webui.db-{wal,shm}   # belong to the old database
#   # cp onto the existing file keeps its owner
#   sudo cp /tmp/restore/var/lib/open-webui-backup/webui.db /var/lib/open-webui/data/webui.db
#   sudo systemctl start open-webui
{
  config,
  lib,
  pkgs,
  secrets,
  ...
}:
let
  database = "${config.services.open-webui.stateDir}/data/webui.db";
  stagingDir = "/var/lib/open-webui-backup";
  snapshot = "${stagingDir}/webui.db";
  sqlite = lib.getExe pkgs.sqlite;
in
{
  services.restic.backups.open-webui = {
    repository = "rest:http://monitoring.ixeal.local:8000/open-webui";
    passwordFile = "${pkgs.writeText "restic-open-webui-password" secrets.accounts.ixeal.restic-open-webui-password}";
    initialize = true; # create the repository if it doesn't exist

    paths = [ snapshot ];

    # Copying the file of a live SQLite database can yield a corrupted copy: use its backup API
    backupPrepareCommand = ''
      set -eu
      rm -f ${snapshot}
      ${sqlite} -bail -cmd ".timeout 60000" "file:${database}?mode=ro" ".backup ${snapshot}"
      result=$(${sqlite} ${snapshot} "PRAGMA quick_check;")
      if [ "$result" != "ok" ]; then
        echo "corrupted snapshot: $result" >&2
        exit 1
      fi
    '';
    backupCleanupCommand = "rm -f ${snapshot}";

    timerConfig = {
      OnCalendar = "02:30";
      Persistent = true; # catch up if the machine was off
    };
  };

  systemd.services.restic-backups-open-webui.serviceConfig = {
    StateDirectory = baseNameOf stagingDir;
    StateDirectoryMode = "0700";
  };
}
