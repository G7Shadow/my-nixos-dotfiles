{ lib, ... }:
{
  # Declare the flake output as mergeable so multiple hosts can each define
  # their own disko configuration (diskoOmega, diskoBeta, ...).
  options.flake.diskoConfigurations = lib.mkOption {
    type = lib.types.lazyAttrsOf lib.types.unspecified;
    default = { };
  };
}
