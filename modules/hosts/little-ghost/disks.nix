{ config, ... }:
let
  owner = config.flake.aspects.owner.username;

  # Every LUKS container gets the same passphrase, so one prompt unlocks them
  # all at boot. The file is only read while formatting, from the installer.
  luks = name: content: {
    type = "luks";
    inherit name content;
    passwordFile = "/tmp/secret.key";
    settings.allowDiscards = true;
    # Unlocks from the TPM once enrolled; falls back to the passphrase otherwise.
    settings.crypttabExtraOpts = [ "tpm2-device=auto" ];
  };
in
{
  flake.diskoConfigurations.little-ghost = {
    disko.devices.disk.main = {
      device = "/dev/disk/by-id/nvme-WD_BLACK_SN850X_4000GB_25033U801640";
      type = "disk";
      content.type = "gpt";
      content.partitions.ESP = {
        size = "2G";
        type = "EF00";
        content = {
          type = "filesystem";
          format = "vfat";
          mountpoint = "/boot";
          mountOptions = [ "umask=0077" ];
        };
      };
      content.partitions.swap = {
        size = "66G";
        content = luks "cryptswap" {
          type = "swap";
          resumeDevice = true;
        };
      };
      content.partitions.root = {
        size = "100%";
        content = luks "cryptroot" {
          type = "filesystem";
          format = "ext4";
          mountpoint = "/";
          mountOptions = [ "noatime" ];
        };
      };
    };

    disko.devices.disk.data = {
      device = "/dev/disk/by-id/nvme-WD_BLACK_SN850X_4000GB_25033U801680";
      type = "disk";
      content.type = "gpt";
      content.partitions.data = {
        size = "100%";
        content = luks "cryptdata" {
          type = "filesystem";
          format = "ext4";
          # No root-reserved blocks; the default 5% would cost ~200G here.
          extraArgs = [
            "-m"
            "0"
          ];
          mountpoint = "/storage";
          mountOptions = [ "noatime" ];
        };
      };
    };
  };

  flake.modules.nixos.little-ghost = {
    systemd.tmpfiles.settings.data."/storage".d = {
      user = owner;
      group = "users";
      mode = "0755";
    };
  };
}
