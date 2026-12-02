{ moduleWithSystem, ... }:
{
  # Wrapped CLI tools: prebuilt nix-wrapper-modules modules generate their
  # config/env and expose them as packages.
  flake.wrappers = {
    kitty = { wlib, ... }: {
      imports = [ wlib.wrapperModules.kitty ];
    };
    htop = { wlib, ... }: {
      imports = [ wlib.wrapperModules.htop ];
    };
    ripgrep = { wlib, ... }: {
      imports = [ wlib.wrapperModules.ripgrep ];
    };
    bat = { wlib, ... }: {
      imports = [ wlib.wrapperModules.bat ];
    };
    eza = { wlib, ... }: {
      imports = [ wlib.wrapperModules.eza ];
    };
  };

  flake.modules.nixos.cli-tools = moduleWithSystem (
    { self', ... }:
    { pkgs, config, ... }:
    let
      user = config.preferences.user.name;
    in
    {
      hjem.users."${user}".packages = with pkgs; [
        self'.packages.htop
        lsof
        tree
        wget
        zoxide
        self'.packages.ripgrep
        fzf
        self'.packages.bat
        self'.packages.eza
        fd
        lazygit
      ];
    }
  );
}
