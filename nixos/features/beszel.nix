{ self, ... }: {
  # Beszel monitoring hub + local agent (replaces Glance).
  # After first switch, open the hub UI, create an admin account, then add the
  # local agent and copy its public key into services.beszel.agent.environment.KEY
  # (or move it to a sops-managed environmentFile).
  flake.modules.nixos.beszel =
    { config, ... }:
    let
      hubPort = 8090;
    in
    {
      services.beszel.hub = {
        enable = true;
        host = "127.0.0.1";
        port = hubPort;
      };

      services.beszel.agent = {
        enable = true;
        environment = {
          LISTEN = "127.0.0.1:45876";
          HUB_URL = "http://127.0.0.1:${toString hubPort}";
          # TODO: set to the public key shown by the Beszel hub when adding this system.
          KEY = "";
        };
      };

      # Keep hub/agent state across Omega's impermanent reboots.
      persistance.directories = [
        "/var/lib/beszel-hub"
        "/var/lib/beszel-agent"
      ];

      # Behind Caddy like the other web services (HTTPS by name).
      preferences.caddy.sites."dashboard.omega" = {
        upstream = "127.0.0.1:${toString hubPort}";
      };
    };
}
