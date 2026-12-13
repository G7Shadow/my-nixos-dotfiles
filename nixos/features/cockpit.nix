{ ... }: {
  # Web-based system + container management. cockpit-podman talks to the
  # rootless Podman socket, which is the same one the Pi-hole container uses.
  flake.modules.nixos.cockpit = { pkgs, ... }: {
    services.cockpit = {
      enable = true;
      port = 9090;
      plugins = [ pkgs.cockpit-podman ];
      openFirewall = true;
    };
  };
}
