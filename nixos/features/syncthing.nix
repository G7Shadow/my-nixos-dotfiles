{ ... }: {
  # Syncthing on Omega and Beta. Devices/folders are paired in the web GUI;
  # both hosts use the same config/data layout so a folder can be shared 1:1.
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

        # GUI bound to localhost; on Beta Caddy serves it at https://syncthing.omega,
        # on Omega open http://127.0.0.1:8384 directly.
        settings.gui.address = "127.0.0.1:8384";
      };
    };
}
