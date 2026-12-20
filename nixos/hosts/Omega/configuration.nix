{
  inputs,
  self,
  ...
}:
{
  flake.nixosConfigurations.Omega = inputs.nixpkgs.lib.nixosSystem {
    modules = [
      self.modules.nixos.hostOmega
    ];
  };

  flake.modules.nixos.hostOmega =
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
        self.modules.nixos.pipewire
        self.modules.nixos.gaming
        self.modules.nixos.quadra
        self.modules.nixos.quickshell
        self.modules.nixos.powersave
        # Beta is the always-on homelab host. Omega keeps NetBird for access.
        self.modules.nixos.netbird
        self.modules.nixos.beszel-agent
        self.modules.nixos.ssh
        self.modules.nixos.hostOmega-hardware
        self.modules.nixos.impermanence

        inputs.disko.nixosModules.disko
        self.diskoConfigurations.diskoOmega
      ];

      boot = {
        loader.systemd-boot.enable = true;
        loader.systemd-boot.configurationLimit = 5;
        loader.timeout = 15;
        loader.efi.canTouchEfiVariables = true;
        supportedFilesystems = [ "ntfs" ];
      };

      zramSwap = {
        enable = true;
        memoryPercent = 50;
      };

      # zram backs swapping; 100 moves cold pages there even with RAM free,
      # which can add decompression stalls during gaming.
      boot.kernel.sysctl = {
        "vm.swappiness" = 60;
        "vm.page-cluster" = 0;
      };

      networking = {
        hostName = "Omega";
        networkmanager.enable = true;
        modemmanager.enable = false;

        # Beta runs the homelab; resolve its service names over NetBird.
        hosts."100.93.83.93" = [
          "dashboard.omega"
          "pihole.omega"
          "vaultwarden.omega"
          "nextcloud.omega"
        ];
      };

      # Report Omega stats to Beszel hub running on Beta.
      preferences.beszel.agent = {
        hubUrl = "http://100.93.83.93:8090";
        key = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHCjNz4j9hJFjxKa/8kHrnlimdKw4s/2SZdj59iw5QXP";
      };

      hardware.bluetooth.enable = true;

      time.timeZone = "America/Jamaica";
      i18n.defaultLocale = "en_US.UTF-8";

      hardware.cpu.intel.updateMicrocode = true;
      hardware.graphics = {
        enable = true;
        enable32Bit = true;
        extraPackages = with pkgs; [
          intel-media-driver
          intel-vaapi-driver
        ];
      };

      services.xserver.xkb = {
        layout = "us";
        variant = "";
      };

      services.desktopManager.plasma6.enable = true;

      services.displayManager = {
        defaultSession = "hyprland-uwsm";
        sddm = {
          enable = true;
        };
      };

      services = {
        xserver.enable = true;
        flatpak.enable = true;
        fwupd.enable = true;
        fstrim.enable = true;
        udisks2.enable = true;
        dbus.enable = true;
        qemuGuest.enable = lib.mkForce false;
        spice-vdagentd.enable = lib.mkForce false;
      };

      powerManagement.powertop.enable = lib.mkForce false;

      systemd.services = {
        NetworkManager-wait-online.enable = false;
        libvirtd.wantedBy = lib.mkForce [ ];
        libvirt-guests.wantedBy = lib.mkForce [ ];
        libvirt-default-network.wantedBy = lib.mkForce [ "libvirtd.service" ];
      };

      nix.gc = {
        automatic = true;
        dates = "weekly";
        options = "--delete-older-than 7d";
      };

      nix.optimise.automatic = true;

      system.stateVersion = "25.05";
    };
}
