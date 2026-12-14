{ self, ... }: {
  # Up/down monitoring with a status page that is easy to read on a phone:
  # one row per service, green/red, uptime percentage and response time.
  # Live host/container details stay in Cockpit; this is the "is it up?"
  # view and the place to attach notifications later.
  flake.modules.nixos.uptime-kuma =
    { config, ... }:
    let
      user = config.preferences.user.name;
      home = config.users.users."${user}".home;
      port = 3001;
    in
    {
      virtualisation.oci-containers.containers.uptime-kuma = {
        # Tag *and* digest, like the other pinned services.
        image =
          "docker.io/louislam/uptime-kuma:2.5.13"
          + "@sha256:42cb991ea7745dfe700576731794746bc625b7a694ebd2eb0c7e75cd3c120a2f";

        # Loopback only; Caddy publishes it as https://status.omega.
        ports = [ "127.0.0.1:${toString port}:${toString port}/tcp" ];
        volumes = [ "${home}/uptime-kuma:/app/data" ];

        environment.TZ = config.time.timeZone;

        podman.user = user;
        autoStart = true;

        extraOptions = [
          # SQLite lives in /app/data; nothing else needs to be writable.
          "--read-only"
          "--tmpfs=/tmp:rw,noexec,nosuid,size=64m"

          "--cap-drop=ALL"
          "--security-opt=no-new-privileges"

          "--pids-limit=200"
          "--memory=384m"
        ];
      };

      # The container is rootless, so the bind-mount source must exist and be
      # owned by the user before the unit starts.
      systemd.tmpfiles.rules = [
        "d ${home}/uptime-kuma 0755 ${user} users -"
      ];

      # Survive the tmpfs-root reboot.
      persistance.data.directories = [ "uptime-kuma" ];

      preferences.caddy.sites."status.omega" = {
        upstream = "127.0.0.1:${toString port}";
      };
    };
}
