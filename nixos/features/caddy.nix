{ lib, ... }: {
  # Caddy in front of the LAN/tailnet services, so they can be reached over
  # HTTPS by name instead of http://<ip>:<port>. There is no public domain
  # here, so certificates come from Caddy's own CA (`tls internal`): each
  # client device has to trust its root certificate once.
  flake.modules.nixos.caddy =
    { config, ... }:
    let
      # An HTTPS listener without the :port and without :80 redirect noise.
      site = lib.toLower config.networking.hostName;
    in
    {
      options.preferences.caddy.aliases = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = ''
          Extra names (usually the host's LAN and tailnet addresses) that
          serve the same site as `https://<hostname>`, so existing bookmarks
          keep working after switching to HTTPS.
        '';
      };

      config = {
        services.caddy = {
          enable = true;

          virtualHosts.${site} = {
            serverAliases = config.preferences.caddy.aliases;
            extraConfig = ''
              tls internal
              reverse_proxy 127.0.0.1:8081
            '';
          };
        };

        # The service runs as the unprivileged `caddy` user but owns 80/443.
        systemd.services.caddy.serviceConfig.AmbientCapabilities = [ "CAP_NET_BIND_SERVICE" ];

        networking.firewall.allowedTCPPorts = [ 80 443 ];

        # Caddy keeps its internal CA and issued certificates here. Persist it:
        # otherwise the root certificate changes on every boot (tmpfs root) and
        # every device would have to trust a new one.
        persistance.directories = [ "/var/lib/caddy" ];
      };
    };
}
