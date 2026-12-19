{
  ...
}: {
  flake.modules.nixos.ssh = {
    lib,
    ...
  }: {
    services.openssh = {
      enable = true;

      # NixOS opens port 22 in the firewall when sshd is enabled.
      # Trusted interfaces (such as wt0/virbr0) bypass filtering anyway.
      settings = {
        # Log in as the normal user and use sudo for root tasks.
        PermitRootLogin = "no";
        PasswordAuthentication = lib.mkDefault true;
      };
    };
  };
}
