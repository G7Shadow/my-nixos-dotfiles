{ ... }: {
  # Prebuilt nix-wrapper-modules module: generates the git config and exports
  # GIT_CONFIG_GLOBAL instead of hand-wrapping the binary.
  #
  # The generated file lives in the store, so `git config --global` cannot
  # write to it. Edit `settings` here instead; `~/.gitconfig` is only kept
  # (see general.nix) for git builds that bypass this wrapper.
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
