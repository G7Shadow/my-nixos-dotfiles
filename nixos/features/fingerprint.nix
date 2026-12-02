{ ... }: {
  flake.modules.nixos.fingerprint = {
    services.fprintd.enable = true;

    persistance.directories = [
      "/var/lib/fprintd"
    ];
  };
}
