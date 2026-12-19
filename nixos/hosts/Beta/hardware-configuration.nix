{ lib, ... }:
{
  # TODO: replace with Beta's real hardware config (generated on the machine),
  # but keep it as a flake-parts module (flake.modules.nixos.hostBeta-hardware).
  flake.modules.nixos.hostBeta-hardware =
    { modulesPath, ... }:
    {
      imports = [
        (modulesPath + "/installer/scan/not-detected.nix")
      ];

      # TODO: set for Beta's actual hardware.
      boot.initrd.availableKernelModules = [ ];
      boot.initrd.kernelModules = [ ];
      boot.kernelModules = [ ];
      boot.extraModulePackages = [ ];

      networking.useDHCP = lib.mkDefault true;

      nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
    };
}
