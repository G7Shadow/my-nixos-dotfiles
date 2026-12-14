{ self, ... }: {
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
      self.modules.nixos.podman
      self.modules.nixos.caddy
      self.modules.nixos.cockpit
      self.modules.nixos.pihole
      self.modules.nixos.nextcloud
      self.modules.nixos.vaultwarden
    ];

    # Trust the overlay so tailnet clients reach the services directly (Caddy
    # on 443, cockpit on 9090) without opening ports on the LAN interface.
    networking.firewall.trustedInterfaces = [ "tailscale0" ];

    services.tailscale = {
      enable = true;

      # Phones and other tailnet clients off the LAN reach the homelab by the
      # same names and addresses as at home: this host is advertised as a
      # one-machine subnet route, nothing else on 192.168.100.0/24 is exposed.
      # The route must be approved once in the admin console
      # (Machines -> Omega -> Edit route settings).
      useRoutingFeatures = "server";
      extraSetFlags = [ "--advertise-routes=192.168.100.194/32" ];
    };

    # Keep the Tailscale node identity across the tmpfs-root reboot.
    persistance.directories = [ "/var/lib/tailscale" ];

    # Cockpit is browsed from these addresses (LAN and tailnet). Without them
    # cockpit-ws rejects the WebSocket origin and the page stays blank.
    preferences.cockpit.origins = [
      "http://192.168.100.194:9090"
      "https://192.168.100.194:9090"
      "http://100.65.175.24:9090"
      "https://100.65.175.24:9090"
      "http://omega:9090"
      "https://cockpit.omega"
      # MagicDNS name: resolves on every tailnet device, anywhere, without
      # split DNS or a trusted certificate. This is the phone URL.
      "http://omega.tail2996b2.ts.net:9090"
      "https://omega.tail2996b2.ts.net:9090"
    ];

    # Serve the Caddy HTTPS site (Nextcloud) under the addresses already used
    # for plain HTTP, so old links keep working, plus its service name.
    preferences.caddy.aliases = [
      "192.168.100.194"
      "100.65.175.24"
      "nextcloud.omega"
    ];

    # Every service is reachable under its own name. These names need local DNS
    # records in Pi-hole pointing at 192.168.100.194 (dns.hosts in Pi-hole).
    preferences.caddy.sites = {
      # Pi-hole's UI lives under /admin/, so send the bare name there.
      # `dns.omega` is kept as an alias for old bookmarks.
      "pihole.omega" = {
        serverAliases = [ "dns.omega" ];
        upstream = "127.0.0.1:8080";
        rootRedirect = "/admin/";
      };
      "cockpit.omega" = {
        upstream = "127.0.0.1:9090";
      };
      # Vaultwarden binds to loopback only; this is the sole way in.
      #
      # Only HSTS and Permissions-Policy are added here. The app already sends
      # its own CSP, X-Frame-Options: SAMEORIGIN, X-Content-Type-Options and
      # Referrer-Policy, and it deliberately omits X-Frame-Options on the
      # 2FA-connector page so the browser extension can embed it. Overriding
      # those from the proxy breaks that flow, which the admin diagnostics
      # page checks for (see "HTTP Response Checks").
      #
      # `vault.omega` is kept as an alias for old bookmarks and for clients
      # already configured with it.
      "vaultwarden.omega" = {
        serverAliases = [ "vault.omega" ];
        upstream = "127.0.0.1:8222";
        extraConfig = ''
          header {
            Strict-Transport-Security "max-age=31536000"
            Permissions-Policy "camera=(), microphone=(), geolocation=()"
            -Server
          }
        '';
      };
      # Same vault under the tailnet's MagicDNS name. Phone apps (Bitwarden in
      # particular) cannot use *.omega: iOS resolves local names through
      # DoH/MagicDNS, so those never reach Pi-hole and the app reports an error
      # before any request leaves the device. omega.tail2996b2.ts.net is
      # answered by Tailscale itself on every device, with no DNS setup at all.
      "omega.tail2996b2.ts.net" = {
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
