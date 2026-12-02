{ ... }: {
  # Prebuilt nix-wrapper-modules module, replacing the plain env wrapper.
  flake.wrappers.nh =
    { wlib, ... }:
    {
      imports = [ wlib.wrapperModules.nh ];
      flake = "$HOME/my-nixos-dotfiles";
    };
}
