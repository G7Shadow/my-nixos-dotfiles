{
  inputs,
  ...
}: {
  # Decrypt secrets/omega.yaml at boot with the age key in /var/lib/sops-nix.
  # Only hosts that import this module need the key; Pi-hole pulls it in via
  # its own import, so Omega gets it and Alpha does not.
  flake.modules.nixos.sops = {
    config,
    ...
  }: let
    home = config.users.users.${config.preferences.user.name}.home;
  in {
    imports = [ inputs.sops-nix.nixosModules.sops ];

    sops = {
      defaultSopsFile = ../../secrets/omega.yaml;

      # User-owned identity file. ~/.config is persisted by impermanence and
      # mounted in stage-1, so it is available before sops-nix runs. Using the
      # home path also means the user can decrypt/ edit secrets with `sops`
      # directly, without sudo.
      age.keyFile = "${home}/.config/sops/age/keys.txt";
    };
  };
}
