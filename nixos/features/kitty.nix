{ ... }: {
  flake.modules.nixos.kitty =
    { pkgs, config, ... }:
    let
      user = config.preferences.user.name;
    in
    {
      hjem.users."${user}".packages = with pkgs; [ kitty ];
    };
}
