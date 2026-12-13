{ self, ... }: {
  # Nextcloud in rootless Podman, following the same pattern as Pi-hole:
  # containers defined here, data under ~/nextcloud (persisted by impermanence),
  # passwords in a single sops-managed env file.
  flake.modules.nixos.nextcloud =
    {
      config,
      pkgs,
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
            NEXTCLOUD_ADMIN_USER = user;
            NEXTCLOUD_TRUSTED_DOMAINS = "192.168.100.194 100.65.175.24 omega localhost";
          };
          environmentFiles = [ config.sops.secrets."nextcloud-env".path ];
          networks = [ network ];
          podman.user = user;
          autoStart = true;

          # Start after PostgreSQL; the image also retries the first install.
          dependsOn = [ "nextcloud-db" ];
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
      systemd.services.nextcloud-network = {
        description = "Create the Podman network for Nextcloud";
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

          # Use the NixOS wrapper, not pkgs.podman: it puts newuidmap/newgidmap
          # from /run/wrappers/bin on PATH, which rootless podman needs.
          ${podman}/bin/podman network exists ${network} ||
            ${podman}/bin/podman network create ${network}
        '';
      };

      # Bringing either container up by hand must create the network too.
      systemd.services.podman-nextcloud-db = {
        wants = [ "nextcloud-network.service" ];
        after = [ "nextcloud-network.service" ];
      };
      systemd.services.podman-nextcloud = {
        wants = [ "nextcloud-network.service" ];
        after = [ "nextcloud-network.service" ];
      };

      # Podman does not create missing bind-mount sources.
      systemd.tmpfiles.rules = [
        "d ${home}/nextcloud 0755 ${user} users -"
        "d ${home}/nextcloud/html 0755 ${user} users -"
        "d ${home}/nextcloud/db 0700 ${user} users -"
      ];

      persistance.data.directories = [ "nextcloud" ];

      networking.firewall.allowedTCPPorts = [ port ];
    };
}
