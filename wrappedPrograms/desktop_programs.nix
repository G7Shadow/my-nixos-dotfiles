{ self, ... }: {
  flake.modules.nixos.desktop-packages = { ... }: {
    imports = [
      self.modules.nixos.dev
      self.modules.nixos.desktop-apps
      self.modules.nixos.desktop-utils
    ];
  };
}
