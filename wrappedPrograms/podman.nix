{ inputs, self, moduleWithSystem, ... }:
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
      imports = [
        self.modules.nixos.pihole
        self.modules.nixos.cockpit
        self.modules.nixos.nextcloud
      ];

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
    }
  );
}
