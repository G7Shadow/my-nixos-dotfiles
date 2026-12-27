{ self, ... }: {
  # Homarr dashboard in rootless Podman, following the same pattern as
  # Pi-hole / Nextcloud / Vaultwarden: the container is defined here, its data
  # lives under ~/homarr, and its secrets come from a sops-managed env file.
  #
  # Homarr holds credentials for the other services, so it is loopback-only
  # behind Caddy (`https://homarr.omega`), just like Vaultwarden.
  flake.modules.nixos.homarr =
    { config, pkgs, ... }:
    let
      user = config.preferences.user.name;
      home = config.users.users.${user}.home;
      port = 7575;
      # Mutable users have no statically known uid at eval time; 1000 is
      # `config.preferences.user.name` on Beta (same pattern as beszel.nix).
      podmanRuntimeDir = "/run/user/1000";
      podmanSocket = "${podmanRuntimeDir}/podman/podman.sock";
    in
    {
      imports = [ self.modules.nixos.sops ];

      virtualisation.oci-containers.containers.homarr = {
        image = "ghcr.io/homarr-labs/homarr:v2.17.1";

        # Loopback only: Caddy is the single entry point.
        ports = [ "127.0.0.1:${toString port}:7575/tcp" ];

        volumes = [
          "${home}/homarr:/appdata"
          # Docker-compatible Podman API for the container/status widgets.
          # Rootless Podman maps host uid of `user` to root inside this
          # container, so the socket is usable without extra ACLs.
          "${podmanSocket}:${podmanSocket}"
        ];

        environment = {
          TZ = config.time.timeZone;
          BASE_URL = "https://homarr.omega";

          # SQLite lives inside the /appdata volume (default in the image).
          DB_DRIVER = "better-sqlite3";
          DB_URL = "/appdata/db/db.sqlite";

          # Podman socket integration (container widgets).
          DOCKER_SOCKET_PATHS = podmanSocket;

          LOG_LEVEL = "info";
          TURBO_TELEMETRY_DISABLED = "1";
        };

        # Contains AUTH_SECRET=... and SECRET_ENCRYPTION_KEY=... (both 64 hex
        # characters), decrypted by sops-nix at boot.
        environmentFiles = [ config.sops.secrets."homarr-env".path ];

        podman.user = user;
        autoStart = true;

        extraOptions = [
          "--health-cmd=wget -q --spider http://127.0.0.1:7575/api/health/live || exit 1"
          "--health-interval=30s"
          "--health-timeout=10s"
          "--health-retries=3"
          "--health-start-period=60s"
        ];
      };

      sops.secrets."homarr-env" = {
        key = "homarr_env";
        owner = user;
        group = "users";
        restartUnits = [ "podman-homarr.service" ];
      };

      # Podman does not create missing bind-mount sources. The container runs
      # as root inside its user namespace, which maps to `user` on the host.
      systemd.tmpfiles.rules = [
        "d ${home}/homarr 0700 ${user} users -"
      ];

      # The rootless Podman socket is activated by the user's systemd manager;
      # wait for it before starting the container that bind-mounts it.
      systemd.services.podman-homarr = {
        wants = [ "linger-users.service" ];
        after = [ "linger-users.service" ];
        preStart = ''
          for _ in $(seq 1 30); do
            [ -S ${podmanRuntimeDir}/podman/podman.sock ] && break
            ${pkgs.coreutils}/bin/sleep 0.5
          done
        '';
      };

      persistance.data.directories = [ "homarr" ];
    };
}
