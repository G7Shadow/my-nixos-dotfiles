{ inputs, ... }:
{
  # Wrapped Noctalia shell (default setup). Used on Alpha.
  perSystem = { pkgs, ... }: {
    packages.noctalia-shell = inputs.wrapper-modules.wrappers.noctalia-shell.wrap {
      inherit pkgs;
      package = pkgs.noctalia;
    };
  };
}
