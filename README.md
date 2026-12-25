# Nixfiles

This repo contains the Nix configurations for my PC and MacBook Pro. It was
set up following the dendritic pattern. The following are good references for
learning about the dendritic pattern:

- [Vimjoyer](https://youtu.be/-TRbzkw6Hjs?si=siag0txOXPpXdlM6)
    - Youtube video that got my initial setup off the ground
- [mightyiam](https://github.com/mightyiam/infra)
    - Repo I tried to model my current repo after
- [vic](https://dendrix.denful.dev/Dendritic.html)
    - Small post talking about the dendritic pattern and how it works 

## Private SSH hosts

`modules/ssh.nix` only manages hosts that are safe to publish. Private hosts go
in `~/.ssh/config.local`, which is not managed by this repo and is included at
the top of the generated `~/.ssh/config`. Each machine needs its own copy, along
with the matching key in `~/.ssh/`.

| Host            | User    | Port | Key                  |
| --------------- | ------- | ---- | -------------------- |
| VPS             | `jorge` | 22   | `~/.ssh/ionos_vps`   |
| Forgejo         | `git`   | 222  | `~/.ssh/forgejo`     |

```
Host <hostname>
  User <user>
  Port <port>
  IdentityFile <key>
  IdentitiesOnly yes
```

## Installing a NixOS host

Each host describes its drives for
[disko](https://github.com/nix-community/disko) in
`modules/hosts/<host>/disks.nix`. **These steps erase every drive listed there.**
Don't switch to a host's config on an install that disko didn't format: its
mounts won't exist.

1. If you're reinstalling, back up the SSH keys to a USB drive mounted at
   `/mnt/usb`. Unplug it only after seeing `Backup OK`. The copy isn't encrypted, so keep the drive somewhere safe.

   ```sh
   sudo mkdir -p /mnt/usb/nixos-backup
   sudo cp -r --preserve=mode,timestamps ~/.ssh /etc/ssh /mnt/usb/nixos-backup/
   sync
   sudo diff -r ~/.ssh /mnt/usb/nixos-backup/.ssh &&
     sudo diff -r /etc/ssh /mnt/usb/nixos-backup/ssh &&
     sudo umount /mnt/usb && echo "Backup OK"
   ```

2. If the host uses Secure Boot, put it in Setup Mode in the firmware. Then boot
   the NixOS installer from a separate USB stick and connect to the network.
3. Check that every `device` in the host's `disks.nix` is listed and is the drive
   you expect:

   ```sh
   ls -l /dev/disk/by-id/
   lsblk -o NAME,SIZE,MODEL,SERIAL
   ```

4. If the host's drives are encrypted, set the disk passphrase. All the encrypted
   partitions share it, and there is no recovery without it.

   ```sh
   read -rsp 'Passphrase: ' p1; echo; read -rsp 'Again: ' p2; echo
   [ -n "$p1" ] && [ "$p1" = "$p2" ] && (umask 077; printf %s "$p1" > /tmp/secret.key) && echo saved || echo 'empty or mismatched, try again'
   unset p1 p2
   ```

5. Partition, format and mount, then install:

   ```sh
   export NIX_CONFIG='experimental-features = nix-command flakes'
   sudo --preserve-env=NIX_CONFIG nix run github:nix-community/disko -- \
     --mode destroy,format,mount --flake github:gomezaj/nixfiles#<host>
   sudo nixos-install --no-root-passwd --flake github:gomezaj/nixfiles#<host>
   sudo nixos-enter --root /mnt -c 'passwd jorge'
   ```

6. Reboot and log in as `jorge`. If the host uses Secure Boot, run
   `sudo sbctl status`. The installer doesn't stop if enrolling the keys fails, so
   if it still reports Setup Mode, run `sudo sbctl enroll-keys -m -f`. Then turn
   on Secure Boot in the firmware.
7. If the host's `disks.nix` sets `tpm2-device=auto`, enroll the TPM so the drives
   unlock without the passphrase. Do this only once Secure Boot is on, because the
   unlock is tied to its state. List the host's encrypted partitions with
   `lsblk -o PARTLABEL,FSTYPE | grep crypto_LUKS`, then run this for each one:

   ```sh
   sudo systemd-cryptenroll --tpm2-device=auto --tpm2-pcrs=7 \
     /dev/disk/by-partlabel/<partlabel>
   ```

   Reboot to check that it works. The passphrase stays valid as a fallback. If a
   firmware or Secure Boot change stops the TPM unlock, run the command again with
   `--wipe-slot=tpm2` added.
8. If you made a backup in step 1, mount the backup drive. Check its name with `lsblk`
   and replace `sdX1`:

   ```sh
   sudo mkdir -p /mnt/usb
   sudo mount -o ro /dev/sdX1 /mnt/usb
   ```

9. Restore the SSH keys. `~/.ssh/config` is a symlink, so `-type f` skips it;
   Home Manager generates that one.

   ```sh
   install -d -m 700 ~/.ssh
   sudo find /mnt/usb/nixos-backup/.ssh -type f \
     -exec install -o jorge -g users -m 600 -t /home/jorge/.ssh {} +
   sudo find /mnt/usb/nixos-backup/ssh -type f -name 'ssh_host_*' \
     -exec install -m 600 -t /etc/ssh {} +
   sudo systemctl restart sshd
   ```

10. Check that GitHub greets you by username, then unmount the drive. Delete
    `nixos-backup` from it once everything works.

    ```sh
    ssh -T git@github.com
    sudo umount /mnt/usb
    ```
