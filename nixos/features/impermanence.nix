{ moduleWithSystem, self, ... }: {
  flake.modules.nixos.impermanence = moduleWithSystem (
    { ... }:
    { config, ... }: {
      imports = [
        self.modules.nixos.extra_impermanence
      ];

      persistance.enable = true;
      persistance.user = config.preferences.user.name;
    }
  );
}
