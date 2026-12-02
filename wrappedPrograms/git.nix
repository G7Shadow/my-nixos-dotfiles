{ ... }: {
  # Prebuilt nix-wrapper-modules module: generates the git config and exports
  # GIT_CONFIG_GLOBAL instead of hand-wrapping the binary.
  flake.wrappers.git =
    { wlib, ... }:
    {
      imports = [ wlib.wrapperModules.git ];
      settings.user = {
        name = "G7Shadow";
        email = "l.jeremy.822001@gmail.com";
      };
    };
}
