{ self, ... }: {
  # Beszel monitoring hub + agent.
  # Hub runs on Beta. Agents can run on Beta/Omega and report to the hub.
  flake.modules.nixos.beszel-agent =
    { config, lib, pkgs, ... }:
    let
      podmanRuntimeDir = "/run/user/1000"; # jeremyl (rootless podman)
    in
    {
      options.preferences.beszel.agent = {
        hubUrl = lib.mkOption {
          type = lib.types.str;
          default = "http://127.0.0.1:8090";
          description = "Beszel hub URL this agent connects to.";
        };
        key = lib.mkOption {
          type = lib.types.str;
          default = "";
          description = "Public key from the Beszel hub for this system.";
        };
        dockerHost = lib.mkOption {
          type = lib.types.str;
          default = "unix:///run/user/1000/podman/podman.sock";
          description = "Docker/Podman socket for container metrics. Set empty to disable.";
        };
      };

      config = {
        services.beszel.agent = {
          enable = true;
          environment = {
            LISTEN = "0.0.0.0:45876";
            HUB_URL = config.preferences.beszel.agent.hubUrl;
            KEY = config.preferences.beszel.agent.key;
          } // lib.optionalAttrs (config.preferences.beszel.agent.dockerHost != "") {
            # Monitor rootless Podman containers (socket is jeremyl uid 1000).
            DOCKER_HOST = config.preferences.beszel.agent.dockerHost;
          };
        };

        users.users.beszel-agent = {
          isSystemUser = true;
          group = "beszel-agent";
          extraGroups = [ "users" ]; # read rootless podman socket
          home = "/var/lib/beszel-agent";
        };
        users.groups.beszel-agent = { };

        systemd.services.beszel-agent.serviceConfig = {
          DynamicUser = lib.mkForce false;
          User = "beszel-agent";
          Group = "beszel-agent";
          # ICMP network monitors probe with raw sockets; the agent runs
          # unprivileged, so grant just CAP_NET_RAW.
          AmbientCapabilities = [ "CAP_NET_RAW" ];
          # Allow traversal to jeremyl's rootless podman socket (/run/user/1000 is 0700).
          ExecStartPre = lib.mkAfter [
            "+${pkgs.writeShellScript "beszel-agent-podman-acl" ''
              if [ -d ${podmanRuntimeDir}/podman ]; then
                ${pkgs.acl}/bin/setfacl -m u:beszel-agent:rx ${podmanRuntimeDir} ${podmanRuntimeDir}/podman
              fi
            ''}"
          ];
        };

        systemd.tmpfiles.rules = [
          "d /var/lib/beszel-agent 0700 beszel-agent beszel-agent -"
        ];

        persistance.directories = [ "/var/lib/beszel-agent" ];
      };
    };

  flake.modules.nixos.beszel =
    { config, lib, ... }:
    let
      hubPort = 8090;
    in
    {
      imports = [ self.modules.nixos.beszel-agent ];

      services.beszel.hub = {
        enable = true;
        host = "0.0.0.0";
        port = hubPort;
      };

      # Default: local agent reports to local hub.
      preferences.beszel.agent.hubUrl = lib.mkDefault "http://127.0.0.1:${toString hubPort}";
      preferences.beszel.agent.key = lib.mkDefault "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHCjNz4j9hJFjxKa/8kHrnlimdKw4s/2SZdj59iw5QXP";

      users.users.beszel-hub = {
        isSystemUser = true;
        group = "beszel-hub";
        home = "/var/lib/beszel-hub";
      };
      users.groups.beszel-hub = { };

      systemd.services.beszel-hub.serviceConfig = {
        DynamicUser = lib.mkForce false;
        User = "beszel-hub";
        Group = "beszel-hub";
      };

      systemd.tmpfiles.rules = [
        "d /var/lib/beszel-hub 0700 beszel-hub beszel-hub -"
      ];

      persistance.directories = [ "/var/lib/beszel-hub" ];

      # Behind Caddy like the other web services (HTTPS by name).
      preferences.caddy.sites."dashboard.omega" = {
        upstream = "127.0.0.1:${toString hubPort}";
      };
    };
}