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

      # Caddy routes by hostname, so every additional service needs a name of
      # its own (`pihole.omega`, `vaultwarden.omega`, ...). Those names must
      # resolve to this host: add them as local DNS records in Pi-hole.
      options.preferences.caddy.sites = lib.mkOption {
        type = lib.types.attrsOf (lib.types.submodule {
          options = {
            upstream = lib.mkOption {
              type = lib.types.str;
              description = "Plain HTTP `host:port` on localhost this name forwards to.";
            };
            rootRedirect = lib.mkOption {
              type = lib.types.nullOr lib.types.str;
              default = null;
              description = ''
                Where to redirect a request for exactly `/`. Some apps serve
                nothing at the root and live under a subpath instead, for
                example Pi-hole at `/admin/`.
              '';
            };
            extraConfig = lib.mkOption {
              type = lib.types.lines;
              default = "";
              description = ''
                Raw Caddyfile directives appended to the site block, for
                response headers or other per-site tuning.
              '';
            };
          };
        });
        default = { };
        description = "Extra sites to serve over HTTPS.";
      };

      config.services.caddy = {
        enable = true;

        virtualHosts =
          lib.mapAttrs (name: siteConfig: {
            extraConfig = ''
              tls internal
              ${lib.optionalString (siteConfig.rootRedirect != null) ''
                @root path /
                redir @root ${siteConfig.rootRedirect} 302
              ''}
              reverse_proxy ${siteConfig.upstream}
              ${siteConfig.extraConfig}
            '';
          }) config.preferences.caddy.sites
          // {
            # Nextcloud is the main site, also served under the host's
            # addresses so existing bookmarks keep working.
            ${site} = {
              serverAliases = config.preferences.caddy.aliases;
              extraConfig = ''
                tls internal
                reverse_proxy 127.0.0.1:8081
              '';
            };
          };
      };

      # The service runs as the unprivileged `caddy` user but owns 80/443.
      config.systemd.services.caddy.serviceConfig.AmbientCapabilities = [ "CAP_NET_BIND_SERVICE" ];

      config.networking.firewall.allowedTCPPorts = [ 80 443 ];

      # Caddy keeps its internal CA and issued certificates here. Persist it:
      # otherwise the root certificate changes on every boot (tmpfs root) and
      # every device would have to trust a new one.
      config.persistance.directories = [ "/var/lib/caddy" ];

      # Plain-HTTP download of Beta's internal CA root so phones/browsers can
      # install it before they trust any *.omega HTTPS site. Served on both
      # the LAN IP and the NetBird IP so remote clients (e.g. a phone on
      # cellular) can fetch it over the tailnet.
      config.environment.etc."caddy-ca/caddy-local-root.crt".source =
        ../../secrets/caddy-beta-root.crt;

      config.services.caddy.extraConfig = ''
        http://192.168.100.193:80, http://100.93.83.93:80 {
          root * /etc/caddy-ca
          file_server
        }
      '';
    };
}
