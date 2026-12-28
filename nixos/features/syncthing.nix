{ ... }: {
  # Syncthing on Omega and Beta, fully declarative. The NixOS module applies
  # devices/folders to the running daemon through its REST API (syncthing-init),
  # so no browser is needed on headless Beta.
  #
  # Omega sends its dotfiles checkout -> Beta receives it, so edits made on
  # Omega land in Beta's ~/my-nixos-dotfiles and `nh os switch` builds them.
  flake.modules.nixos.syncthing =
    { config, lib, ... }:
    let
      user = config.preferences.user.name;
      home = config.users.users.${user}.home;
      isOmega = config.networking.hostName == "Omega";
      isBeta = config.networking.hostName == "Beta";

      # Device IDs come from `syncthing device-id --home=~/.config/syncthing`.
      omegaId = "6JGUI4W-HQAYHRV-P2XO2C5-ZRKHJEZ-CLYLV3K-M7BQ36G-7IJJQSA-IRGF7QA";
      betaId = "3XPQBCO-IDMGQ4F-U2DOZHK-QWR4XD7-YU35HXE-BQXFNWZ-HWPMFBN-MTVIFQZ";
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
        settings.gui = {
          address = "127.0.0.1:8384";
          # Caddy terminates TLS and forwards Host: syncthing.omega.
          insecureSkipHostcheck = true;
        };

        settings.devices =
          lib.optionalAttrs isBeta { omega = { id = omegaId; }; }
          // lib.optionalAttrs isOmega { beta = { id = betaId; }; };

        settings.folders.dotfiles = {
          id = "dotfiles";
          label = "dotfiles";
          path = "${home}/my-nixos-dotfiles";
          type = if isOmega then "sendonly" else "receiveonly";
          devices = if isOmega then [ "beta" ] else [ "omega" ];
        };
      };
    };
}
