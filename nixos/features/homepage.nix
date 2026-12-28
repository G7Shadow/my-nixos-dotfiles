{ ... }: {
  # Homepage runs as a k3s Deployment on beta-01 (migrated from rootless Podman).
  # Config/images stay under ~/homepage; Caddy fronts it at https://homepage.omega.
  # k3s auto-applies manifests dropped in /var/lib/rancher/k3s/server/manifests.
  flake.modules.nixos.homepage =
    { config, ... }:
    let
      user = config.preferences.user.name;
      home = config.users.users.${user}.home;
    in
    {
      environment.etc."rancher/k3s/server/manifests/homepage.yaml".source =
        ../../k3s/homepage.yaml;

      systemd.tmpfiles.rules = [
        "d /var/lib/rancher/k3s/server/manifests 0755 root root -"
        "L+ /var/lib/rancher/k3s/server/manifests/homepage.yaml - - - - /etc/rancher/k3s/server/manifests/homepage.yaml"

        "d ${home}/homepage 0755 ${user} users -"
        "d ${home}/homepage/config 0755 ${user} users -"
        "d ${home}/homepage/images 0755 ${user} users -"
        "f ${home}/homepage/.env 0600 ${user} users -"
      ];

      preferences.caddy.sites."homepage.omega" = {
        upstream = "127.0.0.1:30000";
      };

      # Ensure the manifest symlink exists before k3s starts scanning.
      systemd.services.k3s.after = [ "systemd-tmpfiles-setup.service" ];
    };
}
