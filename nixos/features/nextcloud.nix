{ self, ... }: {
  # Nextcloud in rootless Podman, following the same pattern as Pi-hole:
  # containers defined here, data under ~/nextcloud (persisted by impermanence),
  # passwords in a single sops-managed env file.
  flake.modules.nixos.nextcloud =
    {
      config,
      pkgs,
      lib,
      ...
    }:
    let
      user = config.preferences.user.name;
      home = config.users.users.${user}.home;
      port = 8081;
      podman = config.virtualisation.podman.package;
      network = "nextcloud";
    in
    {
      imports = [ self.modules.nixos.sops ];

      virtualisation.oci-containers.containers = {
        nextcloud-db = {
          image = "docker.io/library/postgres:17-alpine";
          volumes = [ "${home}/nextcloud/db:/var/lib/postgresql/data" ];
          environment = {
            POSTGRES_DB = "nextcloud";
            POSTGRES_USER = "nextcloud";
          };

          # Contains POSTGRES_PASSWORD=... and NEXTCLOUD_ADMIN_PASSWORD=...
          environmentFiles = [ config.sops.secrets."nextcloud-env".path ];
          networks = [ network ];
          podman.user = user;
          autoStart = true;
          extraOptions = [
            "--health-cmd=pg_isready -U nextcloud -d nextcloud || exit 1"
            "--health-interval=30s"
            "--health-timeout=10s"
            "--health-retries=5"
            "--health-start-period=30s"
          ];
        };

        nextcloud = {
          # Pinned to a major: pulling `latest` across a major version would
          # skip the sequential upgrade Nextcloud requires.
          image = "docker.io/library/nextcloud:35-apache";

          ports = [ "${toString port}:80/tcp" ];
          volumes = [ "${home}/nextcloud/html:/var/www/html" ];

          environment = {
            # Both containers join the `nextcloud` network below, whose DNS
            # resolves container names (the default `podman` network here has
            # dns_enabled=false, so it cannot be used for this).
            POSTGRES_HOST = "nextcloud-db";
            POSTGRES_DB = "nextcloud";
            POSTGRES_USER = "nextcloud";

            # The image auto-installs on first start when these are present.
            # Later changes need `occ config:system:set`; this list only
            # applies to a fresh install.
            NEXTCLOUD_ADMIN_USER = user;
            # Beta is the homelab host; keep localhost for local checks.
            NEXTCLOUD_TRUSTED_DOMAINS = "192.168.100.193 100.93.83.93 beta nextcloud.omega localhost";
          };
          environmentFiles = [ config.sops.secrets."nextcloud-env".path ];
          networks = [ network ];
          podman.user = user;
          autoStart = true;

          # Start after PostgreSQL; the image also retries the first install.
          dependsOn = [ "nextcloud-db" ];
          extraOptions = [
            "--health-cmd=curl -fsS http://127.0.0.1/status.php || exit 1"
            "--health-interval=30s"
            "--health-timeout=10s"
            "--health-retries=5"
            "--health-start-period=60s"
          ];
        };
      };

      # Password for both the admin user and the database. Note that the DB
      # password is baked into the cluster at first initdb; changing it here
      # later would not update PostgreSQL.
      sops.secrets."nextcloud-env" = {
        key = "nextcloud_env";
        owner = user;
        group = "users";
      };

      # Podman only creates named networks that already exist in its store,
      # and the auto-created default `podman` network has DNS disabled, so
      # create a dedicated one first. Same idea as the pihole ownership
      # oneshot: a small service that makes the runtime state podman needs.
      #
      # It also makes the bind-mount sources. tmpfiles is not enough: on a
      # switch that adds the `nextcloud` persistence directory, tmpfiles runs
      # first and `home-${user}-nextcloud.mount` then mounts over the
      # directories it just created, hiding them.
      systemd.services.nextcloud-setup = {
        description = "Prepare the Podman network and data directories for Nextcloud";
        wantedBy = [ "multi-user.target" ];
        before = [
          "podman-nextcloud.service"
          "podman-nextcloud-db.service"
        ];

        # /run/user/<uid> has to exist before rootless podman runs.
        wants = [ "linger-users.service" ];
        after = [ "linger-users.service" ];

        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
          User = user;
          Group = "users";
        };
        environment.HOME = home;
        script = ''
          # users.users.<name>.uid is null with mutable users, so ask at runtime.
          export XDG_RUNTIME_DIR="/run/user/$(${pkgs.coreutils}/bin/id -u)"

          # Podman does not create missing bind-mount sources.
          ${pkgs.coreutils}/bin/mkdir -p ${home}/nextcloud/html ${home}/nextcloud/db

          # Do not chmod the db directory here: it belongs to the postgres user
          # inside the container, and an unprivileged chmod would fail.

          # Use the NixOS wrapper, not pkgs.podman: it puts newuidmap/newgidmap
          # from /run/wrappers/bin on PATH, which rootless podman needs.
          #
          # Explicit forwarders are required: aardvark-dns resolves container
          # names on this network but forwards external queries to the host's
          # resolver, which may be a loopback address it cannot reach from the
          # network namespace. Without these, apps.nextcloud.com is unresolved
          # inside the container and the app store fails to load.
          ${podman}/bin/podman network exists ${network} ||
            ${podman}/bin/podman network create \
              --dns 1.1.1.1 --dns 1.0.0.1 ${network}
        '';
      };

      # Bringing either container up by hand must prepare things first.
      systemd.services.podman-nextcloud-db = {
        wants = [ "nextcloud-setup.service" ];
        after = [ "nextcloud-setup.service" ];
      };
      systemd.services.podman-nextcloud = {
        wants = [ "nextcloud-setup.service" ];
        after = [ "nextcloud-setup.service" ];
      };

      # Podman does not create missing bind-mount sources. Owner/group are "-"
      # so a switch (which re-runs these rules) cannot take the directories away
      # from the accounts that write them: PostgreSQL runs as its own uid inside
      # the container and fails with "Permission denied" on its data directory
      # if this rule resets it to the host user.
      systemd.tmpfiles.rules = [
        "d ${home}/nextcloud 0755 - - -"
        "d ${home}/nextcloud/html 0755 - - -"
        "d ${home}/nextcloud/db 0700 - - -"
      ];

      persistance.data.directories = [ "nextcloud" ];

      # Caddy fronts Nextcloud on 443 (see caddy.nix); the container port is
      # plain HTTP, so only expose it when nothing proxies it.
      networking.firewall.allowedTCPPorts = lib.optionals (!config.services.caddy.enable) [ port ];
    };
}
