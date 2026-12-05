{
  config,
  lib,
  pkgs,
  otherPkgs,
  ...
}:

let
  cfg = config.backup;
  host = config.networking.hostName;
  nas = "nasa.jakobkraus.de";
  restic = otherPkgs.nixpkgs-unstable.restic;
in
{
  options.backup = {
    enable = lib.mkEnableOption "restic backup to the Synology";
    paths = lib.mkOption {
      type = with lib.types; listOf str;
      default = [ ];
    };
    exclude = lib.mkOption {
      type = with lib.types; listOf str;
      default = [ ];
    };
    time = lib.mkOption {
      type = lib.types.str;
      default = "03:00";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = lib.versionAtLeast restic.version "0.19.1";
        message = "backup: restic >= 0.19.1 required (0.18 prune bug, 0.19.0 sftp bug)";
      }
    ];

    programs.ssh.knownHosts.${nas}.publicKey =
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIE/wfnQCu73B9UZQ7EMpcZHtzoolMCBos71QS1dmky6y";

    services.restic.backups.nas = {
      package = restic;
      inherit (cfg) paths exclude;
      repository = "sftp:backup-${host}@${nas}:/Restic/${host}";
      passwordFile = "/etc/restic/password";
      extraOptions = [ "sftp.command='ssh backup-${host}@${nas} -i /etc/restic/ssh_key -s sftp'" ];
      initialize = true;
      extraBackupArgs = [
        "--exclude-caches"
        "--one-file-system"
      ];
      inhibitsSleep = true;
      timerConfig = {
        OnCalendar = cfg.time;
        Persistent = true;
        RandomizedDelaySec = "30m";
      };

      # Wait up to 2 min for the NAS (e.g. right after boot/wake)
      backupPrepareCommand = ''
        for i in $(seq 1 24); do ${pkgs.netcat}/bin/nc -z ${nas} 22 && break; sleep 5; done
      '';
      # Report result to Uptime Kuma (runs on success and failure)
      backupCleanupCommand = ''
        if [ "$SERVICE_RESULT" = success ]; then s=up; m=OK; else s=down; m="$SERVICE_RESULT $EXIT_STATUS"; fi
        ${pkgs.curl}/bin/curl -fsS -m 10 --retry 3 -o /dev/null -G "$(cat /etc/restic/kuma-url)" \
          --data-urlencode "status=$s" --data-urlencode "msg=$m" || true
      '';
    };

    systemd.services.restic-backups-nas.serviceConfig = {
      Nice = 19;
      IOSchedulingClass = "idle";
      TimeoutStartSec = "8h";
    };
  };
}
