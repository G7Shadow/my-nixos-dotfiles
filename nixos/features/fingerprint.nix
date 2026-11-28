{ moduleWithSystem, ... }: {
  flake.modules.nixos.fingerprint = moduleWithSystem (
    { ... }:
    { ... }: {
      services.fprintd.enable = true;

      persistance.directories = [
        "/var/lib/fprintd"
      ];
    }
  );
}