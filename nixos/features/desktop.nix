{ moduleWithSystem, self, ... }: {
  flake.modules.nixos.desktop = moduleWithSystem (
    { ... }:
    { ... }: {
      imports = [
        self.modules.nixos.hyprland
        self.modules.nixos.kitty
        self.modules.nixos.theming
        self.modules.nixos.virtualization
        self.modules.nixos.desktop-packages
        self.modules.nixos.dotfiles
        self.modules.nixos.neovim
        self.modules.nixos.fingerprint
      ];
    }
  );
}
