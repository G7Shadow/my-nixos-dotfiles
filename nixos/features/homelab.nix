{ self, ... }: {
  # NetBird mesh connectivity, split out so headless hosts can join the
  # tailnet without also running Omega's container stack.
  flake.modules.nixos.netbird = { config, pkgs, ... }: {
    # Trust the NetBird WireGuard interface so mesh peers reach local services
    # directly without opening ports on the LAN interface.
    networking.firewall.trustedInterfaces = [ "wt0" ];

    services.netbird = {
      enable = true;

      # Enable routing features (loose reverse-path filtering + IP forwarding)
      # so this node can be used as a NetBird routing peer if needed later.
      useRoutingFeatures = "both";
    };

    # NetBird's embedded DNS resolver can bind :53 and conflict with Pi-hole.
    # This persists the disable-dns setting in NetBird config.
    systemd.services.netbird-disable-dns = {
      description = "Disable NetBird embedded DNS (Pi-hole owns port 53)";
      after = [ "netbird.service" ];
      wantedBy = [ "multi-user.target" ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
      };
      script = ''
        # Wait briefly for the daemon to be ready, then persist DNS-off.
        sleep 2
        ${config.services.netbird.package}/bin/netbird up --disable-dns || true
      '';
    };

    # Keep the NetBird identity/keys across tmpfs-root reboots on Omega.
    # On ext4 hosts (Beta) this option is present but unused.
    persistance.directories = [ "/var/lib/netbird" ];
  };

  # Everything the homelab runs, in one place: the container runtime, the
  # services behind it, and the LAN/tailnet wiring that ties them together.
  #
  # Host `configuration.nix` files only import this module; anything that is
  # not host hardware/boot/desktop policy belongs here or in the per-service
  # modules under nixos/features/.
  flake.modules.nixos.homelab = {
    # The service modules are listed here rather than in podman.nix, so this
    # is the single place that shows what the homelab is made of.
    imports = [
      self.modules.nixos.netbird
      self.modules.nixos.podman
      self.modules.nixos.caddy
      self.modules.nixos.pihole
      self.modules.nixos.nextcloud
      self.modules.nixos.vaultwarden
      self.modules.nixos.beszel
    ];

    # Serve the Caddy HTTPS site (Nextcloud) under Beta's addresses, plus its
    # service name. Beta is the always-on homelab host.
    preferences.caddy.aliases = [
      "192.168.100.193"
      "100.93.83.93"
      "nextcloud.omega"
    ];

    # Every service is reachable under its own name. These names need local DNS
    # records in Pi-hole pointing at Beta (192.168.100.193 / 100.93.83.93).
    preferences.caddy.sites = {
      # Pi-hole's UI lives under /admin/, so send the bare name there.
      "pihole.omega" = {
        upstream = "127.0.0.1:8080";
        rootRedirect = "/admin/";
      };
      # Vaultwarden binds to loopback only; this is the sole way in.
      #
      # Only HSTS and Permissions-Policy are added here. The app already sends
      # its own CSP, X-Frame-Options, X-Content-Type-Options and
      # Referrer-Policy, and it deliberately omits X-Frame-Options on the
      # 2FA-connector page so the browser extension can embed it. Overriding
      # those from the proxy breaks that flow, which the admin diagnostics
      # page checks for (see "HTTP Response Checks").
      "vaultwarden.omega" = {
        upstream = "127.0.0.1:8222";
        extraConfig = ''
          header {
            Strict-Transport-Security "max-age=31536000"
            Permissions-Policy "camera=(), microphone=(), geolocation=()"
            -Server
          }
        '';
      };
    };
  };
}
