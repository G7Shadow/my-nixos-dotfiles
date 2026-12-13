{ lib, ... }: {
  # Web-based system + container management. cockpit-podman talks to the
  # rootless Podman socket, which is the same one the Pi-hole container uses.
  flake.modules.nixos.cockpit =
    { pkgs, config, ... }:
    let
      port = toString config.services.cockpit.port;
      defaultOrigins = [
        "http://localhost:${port}"
        "https://localhost:${port}"
        "http://127.0.0.1:${port}"
        "https://127.0.0.1:${port}"
        "http://${config.networking.hostName}:${port}"
        "https://${config.networking.hostName}:${port}"
      ];
    in
    {
      # Extra scheme://host:port origins this host is browsed from, e.g. its
      # LAN or tailnet address. Keep host-specific addresses in the host.
      options.preferences.cockpit.origins = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = "Extra origins allowed to open Cockpit.";
      };

      config.services.cockpit = {
        enable = true;
        port = 9090;
        plugins = [ pkgs.cockpit-podman ];

        # Caddy serves Cockpit on 443 (see caddy.nix), so only expose the port
        # directly when nothing proxies it. Browsing https://<host>:9090 hits
        # the fallback certificate, which only covers localhost, and fails.
        openFirewall = !config.services.caddy.enable;

        # By default Cockpit redirects non-localhost HTTP to HTTPS, but its
        # self-signed certificate only covers localhost/127.0.0.1 (sscg 4.x
        # rejects the upstream SAN syntax, so the fallback cert omits the
        # hostname), which makes browsers abort the handshake. Allow plain
        # HTTP for LAN/tailnet access instead; those networks are trusted.
        settings.WebService.AllowUnencrypted = true;

        # TLS ends at Caddy, which forwards the original scheme. Without this
        # cockpit-ws thinks the request was plain HTTP and emits an http/ws
        # Content-Security-Policy, which browsers block as mixed content on an
        # https page (the UI then stays blank).
        settings.WebService.ProtocolHeader = "X-Forwarded-Proto";

        # The NixOS module hardcodes this to https://localhost:<port>, so
        # cockpit-ws rejects the WebSocket from every other origin ("bad
        # Origin" in the journal) and the page renders blank.
        allowed-origins = lib.mkForce (defaultOrigins ++ config.preferences.cockpit.origins);
      };
    };
}
