{ moduleWithSystem, ... }: {
  flake.modules.nixos.kitty = moduleWithSystem (
    { self', ... }:
    { config, ... }:
    let
      user = config.preferences.user.name;
    in
    {
      hjem.users."${user}".packages = [ self'.packages.kitty ];
    }
  );
}
