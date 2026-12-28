{
  inputs,
  self,
  ...
}:
{
  flake.nixosConfigurations.Alpha = inputs.nixpkgs.lib.nixosSystem {
    modules = [
      self.modules.nixos.hostAlpha
    ];
  };

  flake.modules.nixos.hostAlpha =
    {
      pkgs,
      lib,
      ...
    }:
    {
      imports = [
        self.modules.nixos.base

        self.modules.nixos.general
        self.modules.nixos.desktop
        self.modules.nixos.noctalia
        self.modules.nixos.pipewire
        self.modules.nixos.powersave
        self.modules.nixos.gaming
        self.modules.nixos.quadra
        self.modules.nixos.herdr
        self.modules.nixos.hostAlpha-hardware
      ];

      boot = {
        kernelPackages = pkgs.linuxPackages_latest;
        loader.systemd-boot.enable = true;
        loader.systemd-boot.configurationLimit = 5;
        loader.timeout = 60;
        loader.efi.canTouchEfiVariables = true;
        supportedFilesystems = [ "ntfs" ];
      };

      networking = {
        hostName = "Alpha";
        networkmanager.enable = true;
      };

      time.timeZone = "America/Jamaica";
      i18n.defaultLocale = "en_US.UTF-8";

      services.xserver.xkb = {
        layout = "us";
        variant = "";
      };

      services.displayManager = {
        defaultSession = "hyprland-uwsm";
        sddm = {
          enable = true;
          wayland.enable = true;
        };
      };

      hardware.cpu.amd.updateMicrocode = true;
      hardware.graphics = {
        enable = true;
        enable32Bit = true;
      };

      hardware.bluetooth.enable = true;

      # Trust Beta's Caddy internal CA for *.omega services.
      security.pki.certificateFiles = [ ../../../secrets/caddy-beta-root.crt ];

      services = {
        flatpak.enable = true;
        fwupd.enable = true;
        fstrim.enable = true;
        udisks2.enable = true;
        dbus.enable = true;
      };

      nix.gc = {
        automatic = true;
        dates = "weekly";
        options = "--delete-older-than 7d";
      };

      nix.optimise.automatic = true;

      zramSwap = {
        enable = true;
        algorithm = "zstd";
      };

      system.stateVersion = "25.05";
    };
}
