{ ... }:
{
  # Wrapped CLI tools: prebuilt nix-wrapper-modules modules generate their
  # config/env and expose them as packages. They enter PATH through the
  # `environment` shell wrapper's runtimeInputs.
  flake.wrappers = {
    kitty = { wlib, ... }: {
      imports = [ wlib.wrapperModules.kitty ];
      # The wrapper passes --config to its generated file, which otherwise
      # bypasses ~/.config/kitty/kitty.conf (wallust colors, shaders, fonts).
      extraConfig = ''
        include ~/.config/kitty/kitty.conf
      '';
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
}
