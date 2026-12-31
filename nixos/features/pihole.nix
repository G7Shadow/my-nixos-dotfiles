{ self, ... }: {
  flake.modules.nixos.pihole =
    {
      config,
      pkgs,
      ...
    }:
    let
      user = config.preferences.user.name;
      home = config.users.users.${user}.home;
    in
    {
      imports = [ self.modules.nixos.sops ];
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

          # Explicit upstreams so first-boot gravity update can resolve names.
          FTLCONF_dns_upstreams = "1.1.1.1;1.0.0.1";

          # Local service names. Kept declarative so Pi-hole UI/manual edits
          # aren't required after reinstall. Point at Beta's NetBird IP so
          # *.omega resolves on LAN and when clients are away over the tailnet.
          FTLCONF_dns_hosts = "100.93.83.93 dashboard.omega;100.93.83.93 pihole.omega;100.93.83.93 vaultwarden.omega;100.93.83.93 nextcloud.omega;100.93.83.93 syncthing.omega;100.93.83.93 homepage.omega";
        };

        # Contains FTLCONF_webserver_api_password=..., decrypted by sops-nix
        # at boot to /run/secrets/pihole-env and owned by the rootless user.
        environmentFiles = [ config.sops.secrets."pihole-env".path ];

        podman.user = user;
        autoStart = true;

        # Pi-hole answers HOSTNAME/HOSTNAMEFQDN queries with the machine's
        # hostname, which inside a container defaults to the container ID.
        # Do not copy the host's /etc/hosts in either: it maps the host
        # hostname to 127.0.0.2, so Pi-hole would answer the host name with a
        # loopback address for every LAN client. Local names come from
        # Pi-hole's own DNS records instead.
        extraOptions = [
          "--hostname=Beta"
          "--no-hosts"
          # Bootstrap: podman's DNS forwards to the host resolver, which is
          # Pi-hole itself on this host, so first-run gravity resolution would
          # be circular. Use external resolvers for the container's own lookups.
          "--dns=1.1.1.1"
          "--dns=1.0.0.1"
          "--health-cmd=dig +short +norecurse +retry=0 @127.0.0.1 pi.hole || exit 1"
          "--health-interval=30s"
          "--health-timeout=10s"
          "--health-retries=3"
          "--health-start-period=30s"
        ];
      };

      sops.secrets."pihole-env" = {
        # Top-level key in secrets/omega.yaml whose value is the env-file body.
        key = "pihole_env";
        owner = user;
        group = "users";

        # Changing the secret restarts the container so it picks up the new
        # password instead of keeping the old one until the next reboot.
        restartUnits = [ "podman-pihole.service" ];
      };

      persistance.data.directories = [ "pihole" ];

      # Let the home LAN query Pi-hole so the router can hand it out as the
      # DNS server. Never forward port 53 from the internet: an open resolver
      # gets abused for DNS amplification.
      networking.firewall.allowedTCPPorts = [ 53 ];
      networking.firewall.allowedUDPPorts = [ 53 ];

      # Podman does not create missing bind-mount sources here, so make them
      # before the container starts (and on a fresh impermanent boot).
      #
      # Owner/group are left as "-": these rules run again on every switch and
      # would otherwise reset the directories to the host user, undoing the
      # chown below. FTL runs as the image's pihole user and needs to create
      # files in them (dnsmasq.conf.temp), which fails with "Permission
      # denied" when the directory belongs to root.
      systemd.tmpfiles.rules = [
        "d ${home}/pihole 0755 - - -"
        "d ${home}/pihole/etc-pihole 0755 - - -"
        "d ${home}/pihole/etc-dnsmasq.d 0755 - - -"
      ];

      # tmpfiles creates these as the host user, but the container writes them
      # as its internal `pihole` user (uid 1000, which maps to host uid 100999
      # in the rootless user namespace). Without this, SQLite cannot create its
      # journal files and edits fail with "attempt to write a readonly database".
      systemd.services.pihole-fix-ownership = {
        description = "Give Pi-hole bind mounts to the container's pihole user";
        wantedBy = [ "podman-pihole.service" ];
        before = [ "podman-pihole.service" ];

        # /run/user/<uid> must exist before podman unshare runs.
        wants = [ "linger-users.service" ];
        after = [ "linger-users.service" ];

        serviceConfig = {
          Type = "oneshot";
          User = user;
          Group = "users";
        };
        environment = {
          HOME = home;
        };
        script = ''
          # users.users.<name>.uid is null with mutable users, so it cannot be
          # interpolated at eval time (that produced XDG_RUNTIME_DIR=/run/user/).
          # Ask for the real uid at runtime instead.
          export XDG_RUNTIME_DIR="/run/user/$(${pkgs.coreutils}/bin/id -u)"

          # Use the wrapper from virtualisation.podman, not pkgs.podman: the
          # wrapper puts the setuid newuidmap/newgidmap helpers in
          # /run/wrappers/bin on PATH. Before the container starts there is no
          # rootless pause namespace to join, so podman must build the uid map
          # itself and fails without them ("command required for rootless mode
          # with multiple IDs").
          exec ${config.virtualisation.podman.package}/bin/podman unshare chown -R 1000:1000 \
            ${home}/pihole/etc-pihole ${home}/pihole/etc-dnsmasq.d
        '';
      };
    };
}
