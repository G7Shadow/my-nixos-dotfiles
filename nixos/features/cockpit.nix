{ ... }: {
  # Web-based system + container management. cockpit-podman talks to the
  # rootless Podman socket, which is the same one the Pi-hole container uses.
  flake.modules.nixos.cockpit = { pkgs, ... }: {
    services.cockpit = {
      enable = true;
      port = 9090;
      plugins = [ pkgs.cockpit-podman ];
      openFirewall = true;

      # By default Cockpit redirects non-localhost HTTP to HTTPS. The
      # self-signed certificate only carries SANs for localhost/127.0.0.1
      # (sscg 4.x rejects the upstream SAN syntax, so it falls back to a cert
      # without the hostname), which makes browsers abort the handshake. Allow
      # plain HTTP for LAN/tailnet access instead; the network is trusted.
      settings.WebService.AllowUnencrypted = true;
    };
  };
}
