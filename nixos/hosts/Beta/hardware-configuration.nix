{ config, lib, ... }:
{
  # Dell Latitude E5450: Intel i5 (Haswell), Intel iGPU, Intel Wi-Fi, SATA HDD.
  # Headless server, so no desktop/GPU stack is enabled here.
  flake.modules.nixos.hostBeta-hardware =
    { modulesPath, ... }:
    {
      imports = [
        (modulesPath + "/installer/scan/not-detected.nix")
      ];

      boot.initrd.availableKernelModules = [
        "ahci"
        "sd_mod"
        "usb_storage"
        "xhci_pci"
      ];
      boot.initrd.kernelModules = [ ];
      boot.kernelModules = [
        "i915"
        "iwlwifi"
      ];
      boot.extraModulePackages = [ ];

      hardware.cpu.intel.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;

      networking.useDHCP = lib.mkDefault true;

      nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
    };
}
