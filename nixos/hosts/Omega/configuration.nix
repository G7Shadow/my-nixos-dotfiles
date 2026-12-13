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
        self.modules.nixos.podman
        self.modules.nixos.caddy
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
        firewall.trustedInterfaces = [ "tailscale0" ];
      };

      services.tailscale.enable = true;

      # Cockpit is browsed from these addresses (LAN and tailnet). Without
      # them cockpit-ws rejects the WebSocket origin and the page stays blank.
      preferences.cockpit.origins = [
        "http://192.168.100.194:9090"
        "https://192.168.100.194:9090"
        "http://100.65.175.24:9090"
        "https://100.65.175.24:9090"
        "http://omega:9090"
        "https://cockpit.omega"
      ];

      # Serve the Caddy HTTPS site (Nextcloud) under the addresses already
      # used for plain HTTP, so old links keep working.
      preferences.caddy.aliases = [
        "192.168.100.194"
        "100.65.175.24"
      ];

      # Other web services get their own HTTPS names. These names need local
      # DNS records in Pi-hole pointing at 192.168.100.194.
      preferences.caddy.sites = {
        # Pi-hole's UI lives under /admin/, so send the bare name there.
        "dns.omega" = {
          upstream = "127.0.0.1:8080";
          rootRedirect = "/admin/";
        };
        "cockpit.omega" = {
          upstream = "127.0.0.1:9090";
        };
      };

      # Publicly trusted certificates for the DuckDNS names. DuckDNS can only
      # answer the ACME challenge for the zone itself, so one wildcard
      # certificate covers every name; the site block routes by host.
      preferences.caddy.acme.email = "l.jeremy.822001@gmail.com";

      preferences.caddy.extraVirtualHosts."*.jeremylab.duckdns.org" = ''
        @dnsroot {
          host dns.jeremylab.duckdns.org
          path /
        }
        redir @dnsroot /admin/ 302

        @cloud host cloud.jeremylab.duckdns.org
        handle @cloud {
          reverse_proxy 127.0.0.1:8081
        }

        @dns host dns.jeremylab.duckdns.org
        handle @dns {
          reverse_proxy 127.0.0.1:8080
        }

        @cockpit host cockpit.jeremylab.duckdns.org
        handle @cockpit {
          reverse_proxy 127.0.0.1:9090
        }

        handle {
          respond "not found" 404
        }
      '';

      # Keep the Tailscale node identity across the tmpfs-root reboot.
      persistance.directories = [ "/var/lib/tailscale" ];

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
