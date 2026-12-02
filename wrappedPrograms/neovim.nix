{ moduleWithSystem, ... }:
{
  # Prebuilt nix-wrapper-modules module. Extra packages/config can be added here
  # later; the wrapper still exposes plain `nvim`.
  flake.wrappers.neovim = { wlib, ... }: {
    imports = [ wlib.wrapperModules.neovim ];
  };

  flake.modules.nixos.neovim = moduleWithSystem (
    { self', ... }:
    { config, ... }:
    let
      user = config.preferences.user.name;
    in
    {
      hjem.users."${user}" = {
        packages = [ self'.packages.neovim ];
        environment.sessionVariables.EDITOR = "nvim";
      };
    }
  );
}
