{ ... }: {
  # Syncthing on Beta (headless). Folders/devices are managed in the web GUI.
  flake.modules.nixos.syncthing =
    { config, ... }:
    let
      user = config.preferences.user.name;
      home = config.users.users.${user}.home;
    in
    {
      services.syncthing = {
        enable = true;
        user = user;
        group = "users";
        dataDir = "${home}/syncthing";
        configDir = "${home}/.config/syncthing";
        openDefaultPorts = true;

        # GUI bound to localhost; Caddy serves it over HTTPS.
        settings.gui.address = "127.0.0.1:8384";
      };

      preferences.caddy.sites."syncthing.omega" = {
        upstream = "127.0.0.1:8384";
      };
    };
}
