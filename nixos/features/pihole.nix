{ ... }: {
  flake.modules.nixos.pihole =
    { config, ... }:
    let
      user = config.preferences.user.name;
      home = config.users.users.${user}.home;
    in
    {
      # Rootless containers cannot publish port 53 while unprivileged ports
      # start at 1024. 53 is the smallest value that keeps 0-52 reserved.
      boot.kernel.sysctl."net.ipv4.ip_unprivileged_port_start" = 53;

      # Rootless containers are started by the user's systemd manager, which
      # only exists while the user is logged in. Linger keeps it alive at boot.
      users.users."${user}".linger = true;

      virtualisation.oci-containers.containers.pihole = {
        image = "docker.io/pihole/pihole:latest";

        # DNS over TCP and UDP, plus the admin web UI.
        ports = [
          "53:53/tcp"
          "53:53/udp"
          "8080:80/tcp"
        ];

        # Keep settings and blocklists in the user's home, which is persisted
        # by impermanence. The container is rootless, so root-owned paths such
        # as /var/lib/pihole would be unwritable.
        volumes = [
          "${home}/pihole/etc-pihole:/etc/pihole"
          "${home}/pihole/etc-dnsmasq.d:/etc/dnsmasq.d"
        ];

        environment = {
          TZ = config.time.timeZone;

          # Tailnet clients come from 100.64.0.0/10, which Pi-hole does not
          # treat as "local" by default.
          FTLCONF_dns_listeningMode = "all";
        };

        # Contains FTLCONF_webserver_api_password=...
        # Create it before the first switch, readable only by you:
        #   mkdir -p ~/pihole
        #   printf 'FTLCONF_webserver_api_password=change-me\n' > ~/pihole/pihole.env
        #   chmod 600 ~/pihole/pihole.env
        environmentFiles = [ "${home}/pihole/pihole.env" ];

        podman.user = user;
        autoStart = true;
      };

      persistance.data.directories = [ "pihole" ];

      # Let the home LAN query Pi-hole so the router can hand it out as the
      # DNS server. Never forward port 53 from the internet: an open resolver
      # gets abused for DNS amplification.
      networking.firewall.allowedTCPPorts = [ 53 ];
      networking.firewall.allowedUDPPorts = [ 53 ];

      # Podman does not create missing bind-mount sources here, so make them
      # before the container starts (and on a fresh impermanent boot).
      systemd.tmpfiles.rules = [
        "d ${home}/pihole 0755 ${user} users -"
        "d ${home}/pihole/etc-pihole 0755 ${user} users -"
        "d ${home}/pihole/etc-dnsmasq.d 0755 ${user} users -"
      ];

      # sops-nix alternative: after adding the sops-nix input, an age key at
      # /var/lib/sops-nix/key.txt (persisted), and secrets/omega.yaml, drop the
      # environmentFiles line above and use:
      #
      # sops.secrets."pihole-env" = {
      #   key = "pihole_env";
      #   owner = user;
      #   restartUnits = [ "podman-pihole.service" ];
      # };
      # environmentFiles = [ config.sops.secrets."pihole-env".path ];
    };
}
