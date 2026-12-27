{ self, ... }: {
  # Homepage dashboard in rootless Podman, behind Caddy like the other
  # loopback-only services. Config lives under ~/homepage/config.
  flake.modules.nixos.homepage =
    { config, pkgs, ... }:
    let
      user = config.preferences.user.name;
      home = config.users.users.${user}.home;
      port = 3000;
      # Mutable users have no statically known uid at eval time; 1000 is
      # `config.preferences.user.name` on Beta (same pattern as beszel.nix).
      podmanRuntimeDir = "/run/user/1000";
      podmanSocket = "${podmanRuntimeDir}/podman/podman.sock";
    in
    {
      virtualisation.oci-containers.containers.homepage = {
        image = "ghcr.io/gethomepage/homepage:latest";

        # Loopback only: Caddy is the single entry point.
        ports = [ "127.0.0.1:${toString port}:3000/tcp" ];

        volumes = [
          "${home}/homepage/config:/app/config"
          # Docker-compatible Podman API for docker integrations/widgets.
          "${podmanSocket}:${podmanSocket}:ro"
        ];

        environment = {
          TZ = config.time.timeZone;
          HOMEPAGE_ALLOWED_HOSTS = "homepage.omega,localhost:3000,127.0.0.1:3000";
        };

        podman.user = user;
        autoStart = true;
      };

      # Podman does not create missing bind-mount sources.
      systemd.tmpfiles.rules = [
        "d ${home}/homepage 0755 ${user} users -"
        "d ${home}/homepage/config 0755 ${user} users -"
      ];

      # The rootless Podman socket is activated by the user's systemd manager.
      systemd.services.podman-homepage = {
        wants = [ "linger-users.service" ];
        after = [ "linger-users.service" ];
        preStart = ''
          for _ in $(seq 1 30); do
            [ -S ${podmanRuntimeDir}/podman/podman.sock ] && break
            ${pkgs.coreutils}/bin/sleep 0.5
          done
        '';
      };

      persistance.data.directories = [ "homepage" ];
    };
}
