{ self, ... }: {
  # Beszel monitoring hub + local agent (replaces Glance).
  # After first switch, open the hub UI, create an admin account, then add the
  # local agent and copy its public key into services.beszel.agent.environment.KEY
  # (or move it to a sops-managed environmentFile).
  flake.modules.nixos.beszel =
    { config, lib, pkgs, ... }:
    let
      hubPort = 8090;
      podmanRuntimeDir = "/run/user/1000"; # jeremyl (rootless podman)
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
          # Public key from Beszel hub (Add System).
          KEY = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIa+QZN2dA4s1k5BlXDiT8WbDMWJ8QzY/zqZd0Ww9uz6";
          # Monitor the user's rootless Podman containers (socket is jeremyl uid 1000).
          DOCKER_HOST = "unix:///run/user/1000/podman/podman.sock";
        };
      };

      # The upstream modules use DynamicUser + StateDirectory, which conflicts
      # with pre-created/persisted /var/lib dirs on Omega. Use static users.
      users.users.beszel-hub = {
        isSystemUser = true;
        group = "beszel-hub";
        home = "/var/lib/beszel-hub";
      };
      users.groups.beszel-hub = { };

      users.users.beszel-agent = {
        isSystemUser = true;
        group = "beszel-agent";
        extraGroups = [ "users" ]; # read rootless podman socket
        home = "/var/lib/beszel-agent";
      };
      users.groups.beszel-agent = { };

      systemd.services.beszel-hub.serviceConfig = {
        DynamicUser = lib.mkForce false;
        User = "beszel-hub";
        Group = "beszel-hub";
      };

      systemd.services.beszel-agent.serviceConfig = {
        DynamicUser = lib.mkForce false;
        User = "beszel-agent";
        Group = "beszel-agent";
        # Allow traversal to jeremyl's rootless podman socket (/run/user/1000 is 0700).
        ExecStartPre = lib.mkAfter [
          "+${pkgs.writeShellScript "beszel-agent-podman-acl" ''
            if [ -d ${podmanRuntimeDir}/podman ]; then
              ${pkgs.acl}/bin/setfacl -m u:beszel-agent:rx ${podmanRuntimeDir} ${podmanRuntimeDir}/podman
            fi
          ''}"
        ];
      };

      # Ensure dirs exist with the right owner (also fixes previously
      # root-owned dirs left by DynamicUser/StateDirectory attempts).
      systemd.tmpfiles.rules = [
        "d /var/lib/beszel-hub 0700 beszel-hub beszel-hub -"
        "d /var/lib/beszel-agent 0700 beszel-agent beszel-agent -"
      ];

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
