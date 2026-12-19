{ self, ... }: {
  # A small dashboard for the homelab: links to the services plus host
  # stats. Easy to read on a phone.
  flake.modules.nixos.glance =
    { config, ... }:
    let
      port = 8085;
    in
    {
      services.glance = {
        enable = true;
        settings = {
          server = {
            host = "127.0.0.1";
            inherit port;
          };
          pages = [
            {
              name = "Home";
              columns = [
                {
                  size = "small";
                  widgets = [
                    { type = "calendar"; }
                    {
                      type = "server-stats";
                      servers = [
                        {
                          type = "local";
                          name = config.networking.hostName;
                        }
                      ];
                    }
                  ];
                }
                {
                  size = "full";
                  widgets = [
                    {
                      type = "monitor";
                      cache = "1m";
                      title = "Services";
                      sites = [
                        {
                          title = "Vaultwarden";
                          url = "http://127.0.0.1:8222";
                          icon = "si:bitwarden";
                        }
                        {
                          title = "Nextcloud";
                          url = "http://127.0.0.1:8081";
                          icon = "si:nextcloud";
                        }
                        {
                          title = "Pi-hole";
                          url = "http://127.0.0.1:8080/admin/";
                          icon = "si:pihole";
                        }
                      ];
                    }
                    {
                      type = "bookmarks";
                      groups = [
                        {
                          title = "Open a service";
                          links = [
                            {
                              title = "Vaultwarden";
                              url = "https://vaultwarden.omega";
                              icon = "si:bitwarden";
                            }
                            {
                              title = "Nextcloud";
                              url = "https://nextcloud.omega";
                              icon = "si:nextcloud";
                            }
                            {
                              title = "Pi-hole";
                              url = "https://pihole.omega/admin/";
                              icon = "si:pihole";
                            }
                          ];
                        }
                      ];
                    }
                  ];
                }
              ];
            }
          ];
        };
      };

      # Behind Caddy like the other web services (HTTPS by name).
      preferences.caddy.sites."dashboard.omega" = {
        upstream = "127.0.0.1:${toString port}";
      };
    };
}
