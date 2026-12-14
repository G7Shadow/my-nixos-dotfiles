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

    services.tailscale.enable = true;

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
    ];

    # Serve the Caddy HTTPS site (Nextcloud) under the addresses already used
    # for plain HTTP, so old links keep working.
    preferences.caddy.aliases = [
      "192.168.100.194"
      "100.65.175.24"
    ];

    # Other web services get their own HTTPS names. These names need local DNS
    # records in Pi-hole pointing at 192.168.100.194.
    preferences.caddy.sites = {
      # Pi-hole's UI lives under /admin/, so send the bare name there.
      "dns.omega" = {
        upstream = "127.0.0.1:8080";
        rootRedirect = "/admin/";
      };
      "cockpit.omega" = {
        upstream = "127.0.0.1:9090";
      };
      # Vaultwarden binds to loopback only; this is the sole way in. The
      # headers are set here rather than by the app: no framing, no referrer
      # leakage to other origins, no sniffing, and HSTS so a typo cannot
      # downgrade to http.
      "vault.omega" = {
        upstream = "127.0.0.1:8222";
        extraConfig = ''
          header {
            Strict-Transport-Security "max-age=31536000"
            X-Content-Type-Options "nosniff"
            X-Frame-Options "DENY"
            Referrer-Policy "no-referrer"
            Permissions-Policy "camera=(), microphone=(), geolocation=()"
            -Server
          }
        '';
      };
    };
  };
}
