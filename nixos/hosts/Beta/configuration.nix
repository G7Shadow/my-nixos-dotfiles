{
  inputs,
  self,
  ...
}:
{
  # Disabled for now: scaffold kept for later install.
  # flake.nixosConfigurations.Beta = inputs.nixpkgs.lib.nixosSystem {
  #   modules = [
  #     self.modules.nixos.hostBeta
  #   ];
  # };

  flake.modules.nixos.hostBeta =
    { pkgs, ... }:
    {
      imports = [
        self.modules.nixos.base
        self.modules.nixos.general
        self.modules.nixos.ssh
        self.modules.nixos.homelab
        self.modules.nixos.hostBeta-hardware

        inputs.disko.nixosModules.disko
        self.diskoConfigurations.diskoBeta
      ];

      boot = {
        loader.systemd-boot.enable = true;
        loader.systemd-boot.configurationLimit = 5;
        loader.efi.canTouchEfiVariables = true;
      };

      networking = {
        hostName = "Beta";
        networkmanager.enable = true;
      };

      time.timeZone = "America/Jamaica";
      i18n.defaultLocale = "en_US.UTF-8";

      # Headless server: reachable over SSH/NetBird, no desktop session.
      services.openssh.enable = true;

      nix.gc = {
        automatic = true;
        dates = "weekly";
        options = "--delete-older-than 7d";
      };

      nix.optimise.automatic = true;

      zramSwap = {
        enable = true;
        algorithm = "zstd";
      };

      system.stateVersion = "26.05";
    };
}
