{ ... }:
{
  # Prebuilt nix-wrapper-modules module. Installed via environment.nix's
  # runtimeInputs, so `nvim` resolves inside the wrapped shell.
  flake.wrappers.neovim = { wlib, ... }: {
    imports = [ wlib.wrapperModules.neovim ];
  };
}
