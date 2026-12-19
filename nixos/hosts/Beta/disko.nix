{
  # Beta install disk (Dell Latitude E5450, 500GB HDD).
  # Simple server layout: GPT + ESP + ext4 root (no impermanence/tmpfs root).
  flake.diskoConfigurations.diskoBeta = {
    disko.devices = {
      disk.main = {
        type = "disk";
        device = "/dev/disk/by-id/ata-ST500LM021-1KJ152_W624MFNM";
        content = {
          type = "gpt";
          partitions = {
            esp = {
              size = "1G";
              type = "EF00";
              content = {
                type = "filesystem";
                format = "vfat";
                mountpoint = "/boot";
                mountOptions = [ "umask=0077" ];
              };
            };
            root = {
              size = "100%";
              content = {
                type = "filesystem";
                format = "ext4";
                mountpoint = "/";
              };
            };
          };
        };
      };
    };
  };
}
