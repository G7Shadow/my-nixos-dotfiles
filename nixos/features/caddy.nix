{ lib, self, ... }: {
  # Caddy in front of the LAN/tailnet services, so they can be reached over
  # HTTPS by name instead of http://<ip>:<port>.
  #
  # Two kinds of sites:
  #  - `sites` and the hostname itself are LAN/tailnet names, so their
  #    certificates come from Caddy's own CA (`tls internal`) and every client
  #    has to trust its root once.
  #  - `extraVirtualHosts` is a raw escape hatch for a public name (typically
  #    a wildcard zone); with `acme` enabled those get publicly trusted
  #    certificates through the DNS-01 challenge, so nothing is exposed and
  #    the names can still resolve to a private address via Pi-hole.
  flake.modules.nixos.caddy =
    { config, pkgs, ... }:
    let
      # An HTTPS listener without the :port and without :80 redirect noise.
      site = lib.toLower config.networking.hostName;
      acme = config.preferences.caddy.acme;
    in
    {
      imports = [ self.modules.nixos.sops ];

      options.preferences.caddy.aliases = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = ''
          Extra names (usually the host's LAN and tailnet addresses) that
          serve the same site as `https://<hostname>`, so existing bookmarks
          keep working after switching to HTTPS.
        '';
      };

      options.preferences.caddy.acme = lib.mkOption {
        type = lib.types.nullOr (lib.types.submodule {
          options = {
            email = lib.mkOption {
              type = lib.types.str;
              description = "Contact address for the ACME account.";
            };
            dnsProvider = lib.mkOption {
              type = lib.types.str;
              default = "duckdns";
              description = "Caddy DNS challenge provider module to use.";
            };
            tokenEnv = lib.mkOption {
              type = lib.types.str;
              default = "DUCKDNS_TOKEN";
              description = "Environment variable holding the provider API token.";
            };
          };
        });
        default = null;
        description = ''
          Enable publicly trusted certificates through the ACME DNS-01
          challenge. The token is read from the `caddy_env` sops secret.
          Leave null to keep using Caddy's internal CA only.
        '';
      };

      # Caddy routes by hostname, so every additional service needs a name of
      # its own (`dns.omega`, `cockpit.omega`, ...). Those names must resolve
      # to this host: add them as local DNS records in Pi-hole. They are LAN
      # names, so they always use the internal CA.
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
          };
        });
        default = { };
        description = "Extra LAN sites to serve over HTTPS with the internal CA.";
      };

      # Keyed by Caddy site address. Contents are Caddyfile directives, so a
      # wildcard zone can route by host with `handle`.
      options.preferences.caddy.extraVirtualHosts = lib.mkOption {
        type = lib.types.attrsOf lib.types.lines;
        default = { };
        description = "Raw extra Caddyfile site blocks, keyed by site address.";
      };

      config.services.caddy = {
        enable = true;

        # A DNS challenge provider is a Caddy plugin, so stock Caddy cannot
        # do it. Only pay the build cost when ACME is actually enabled.
        package = lib.mkIf (acme != null) (pkgs.caddy.withPlugins {
          plugins = [ "github.com/caddy-dns/duckdns@v0.5.0" ];
          hash = "sha256-jSavcX0BjQRJZr8bJGy/mMPfLYYwlX+PeWc1IAzAZMM=";
        });

        globalConfig = lib.optionalString (acme != null) ''
          email ${acme.email}
          acme_dns ${acme.dnsProvider} {env.${acme.tokenEnv}}
        '';

        # The token is only read as the service starts; systemd reads the
        # file as root, so the caddy user does not need access to it.
        environmentFile = lib.mkIf (acme != null) config.sops.secrets."caddy-env".path;

        virtualHosts =
          lib.mapAttrs (name: siteConfig: {
            extraConfig = ''
              tls internal
              ${lib.optionalString (siteConfig.rootRedirect != null) ''
                @root path /
                redir @root ${siteConfig.rootRedirect} 302
              ''}
              reverse_proxy ${siteConfig.upstream}
            '';
          }) config.preferences.caddy.sites
          // lib.mapAttrs (name: extraConfig: { inherit extraConfig; })
            config.preferences.caddy.extraVirtualHosts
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

      config.sops.secrets."caddy-env" = lib.mkIf (acme != null) {
        key = "caddy_env";
        restartUnits = [ "caddy.service" ];
      };

      # The service runs as the unprivileged `caddy` user but owns 80/443.
      config.systemd.services.caddy.serviceConfig.AmbientCapabilities = [ "CAP_NET_BIND_SERVICE" ];

      config.networking.firewall.allowedTCPPorts = [ 80 443 ];

      # Caddy keeps its internal CA and issued certificates here. Persist it:
      # otherwise the root certificate changes on every boot (tmpfs root) and
      # every device would have to trust a new one.
      config.persistance.directories = [ "/var/lib/caddy" ];
    };
}
