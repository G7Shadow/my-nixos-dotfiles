{ inputs, moduleWithSystem, ... }:
{
  perSystem =
    { pkgs, ... }:
    {
      packages.podman = inputs.wrappers.lib.wrapPackage {
        inherit pkgs;
        package = pkgs.podman;
        runtimeInputs = [ pkgs.podman-compose ];
      };
    };

  flake.modules.nixos.podman = moduleWithSystem (
    { self', ... }:
    { pkgs, config, ... }:
    let
      user = config.preferences.user.name;
    in
    {
      virtualisation.podman = {
        enable = true;
        dockerCompat = true;
        defaultNetwork.settings.dns_enabled = true;
      };

      virtualisation.containers.containersConf.settings.engine = {
        compose_providers = [ "${pkgs.podman-compose}/bin/podman-compose" ];
        compose_warning_logs = false;
      };

      virtualisation.containers.registries.settings = {
        "short-name-mode" = "disabled";
        unqualified-search-registries = [
          "docker.io"
          "quay.io"
        ];
        registry = [
          { location = "docker.io"; }
          { location = "quay.io"; }
        ];
      };

      hjem.users."${user}".packages = [ self'.packages.podman ];

      persistance.data.directories = [ ".local/share/containers" ];

      # Rootless containers are started by the user's systemd manager, which
      # only exists while the user is logged in. Linger keeps it alive so the
      # container can start at boot.
      users.users."${user}".linger = true;

      # A small web server, started at boot and recreated on every switch.
      # httpd is already in the local image store, so nothing is downloaded.
      virtualisation.oci-containers.containers.web = {
        image = "docker.io/library/httpd:latest";
        ports = [ "8080:80" ];
        podman.user = user;
        autoStart = true;

        # Anything worth keeping goes in a volume, not the container's own
        # writable layer. Example:
        # volumes = [ "/home/${user}/servers/web:/usr/local/apache2/htdocs" ];
      };
    }
  );
}
