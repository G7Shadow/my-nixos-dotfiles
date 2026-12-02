{ self, ... }: {
  flake.modules.nixos.impermanence =
    { config, ... }: {
      imports = [
        self.modules.nixos.extra_impermanence
      ];

      persistance.enable = true;
      persistance.user = config.preferences.user.name;
    };
}
