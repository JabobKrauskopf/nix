# Backup

restic backup to the Synology (nasa.jakobkraus.de) over SFTP. One repo per host in `/Restic/<hostname>` on Volume 2. The NAS takes daily immutable snapshots of the `Restic` share, so even if a host gets compromised and deletes its repo, it can be rolled back.

Enable it on a host like this:

```nix
backup = {
  enable = true;
  time = "12:00";              # default 03:00
  paths = [ "/home/jakob" ];
  exclude = [ "/home/jakob/Downloads" ];
};
```

Repo password, SSH key and Uptime Kuma URL live in `/etc/restic/` (root only, never in the nix store):

| File | What |
| --- | --- |
| `/etc/restic/ssh_key` | SSH key for the `backup-<hostname>` user on the NAS |
| `/etc/restic/password` | repo encryption password, **also in Bitwarden** (`restic <hostname>`) |
| `/etc/restic/kuma-url` | push URL of the Uptime Kuma monitor, e.g. `https://kuma.../api/push/<token>` |

Without the password the backup is useless. Keep it in Bitwarden.

restic comes from nixpkgs-unstable since 26.05 still ships 0.18.1 (has a prune bug). There's an assertion for >= 0.19.1.

## Adding a new host

On the NAS:

1. In File Station, create a folder `<hostname>` in the `Restic` share.
2. Create a user `backup-<hostname>`: group `users` only, Read-only on the `Restic` share, everything else No Access. Under Applications only allow SFTP.
3. In File Station, open `Restic/<hostname>` → Properties → Permission and give `backup-<hostname>` Read/Write.

On the host:

```sh
sudo mkdir -p /etc/restic
sudo ssh-keygen -t ed25519 -N '' -f /etc/restic/ssh_key -C backup-<hostname>
sudo sh -c 'umask 077; openssl rand -base64 32 > /etc/restic/password'
sudo sh -c 'umask 077; echo "<kuma push url>" > /etc/restic/kuma-url'
```

Put the password into Bitwarden right away.

Upload the public key (log in with the user's password):

```text
sftp backup-<hostname>@nasa.jakobkraus.de
sftp> mkdir /home/.ssh
sftp> put /etc/restic/ssh_key.pub /home/.ssh/authorized_keys
sftp> chmod 700 /home/.ssh
sftp> chmod 600 /home/.ssh/authorized_keys
```

Check that the key login works without a password prompt:

```sh
sudo sftp -i /etc/restic/ssh_key backup-<hostname>@nasa.jakobkraus.de
```

In Uptime Kuma, add a Push monitor with Retries 0. Heartbeat interval: 90000 s (25h) for servers, 259200 s (3 days) for the desktop since it's not always on.

Then enable `backup` in the host config, rebuild and run the first backup by hand:

```sh
sudo nixos-rebuild switch --flake .
sudo systemctl start restic-backups-nas
journalctl -fu restic-backups-nas
```

The first run creates the repo.

## Restoring after a reinstall

The backups are on the NAS, the old host doesn't matter. The `nix` repo is part of the backup too. If it's not on a git remote, restore it by hand first (see the end of this section).

1. Install NixOS and rebuild from the flake.
2. Recreate the files in `/etc/restic/`:
   - `password`: **the same one** from Bitwarden, otherwise the old backups can't be read.
   - `ssh_key`: generate a new one and replace `authorized_keys` on the NAS (log in with the user's password like above, then `put` again).
   - `kuma-url`: copy it from Uptime Kuma.
3. Restore **before** the timer runs for the first time. It wouldn't break anything, but it would create a snapshot of the empty home.

```sh
sudo restic-nas snapshots
sudo restic-nas restore latest --target /
```

`restic-nas` is the wrapper the NixOS module creates. It already has repo, password and SSH settings. Owners and permissions are restored as well, as long as the user has the same UID again (1000).

Only part of it:

```sh
sudo restic-nas restore latest --target /tmp/restore --include /home/jakob/Projects
```

Restore without NixOS / without the wrapper (any machine with restic):

```sh
restic -r sftp:backup-<hostname>@nasa.jakobkraus.de:/Restic/<hostname> \
  -o sftp.command="ssh backup-<hostname>@nasa.jakobkraus.de -i <key> -s sftp" \
  restore latest --target /tmp/restore
```

## Everyday stuff

```sh
sudo restic-nas snapshots                     # what's there
sudo restic-nas ls latest | less              # what's in the last backup
sudo restic-nas diff <id1> <id2>              # what changed
sudo restic-nas mount /mnt/restic             # browse all snapshots as folders
systemctl list-timers restic-backups-nas      # next run
```

Exit code 3 means some files couldn't be read but the snapshot was still created. Uptime Kuma still goes red. Check the journal for which files it was.

## If the repo on the NAS is broken or deleted

Snapshot Replication on the NAS → `Restic` share → pick a snapshot → restore it (or copy only `<hostname>` out of it). Then check it:

```sh
sudo restic-nas check
```
