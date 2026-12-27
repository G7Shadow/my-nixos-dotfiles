{ moduleWithSystem, ... }:
{
  # Noctalia shell (wrapped, vimjoyer-style). Used on Alpha instead of Quickshell.
  flake.modules.nixos.noctalia = moduleWithSystem (
    { self', ... }:
    { config, ... }:
    let
      user = config.preferences.user.name;
    in
    {
      hjem.users."${user}".packages = [
        self'.packages.noctalia-shell
      ];

      environment.systemPackages = [
        self'.packages.noctalia-shell
      ];
    }
  );
}
