{
  inputs,
  self,
  ...
}: {
  flake.nixosConfigurations.Beta = inputs.nixpkgs.lib.nixosSystem {
    modules = [
      self.modules.nixos.hostBeta
    ];
  };

  flake.modules.nixos.hostBeta = {
    lib,
    pkgs,
    ...
  }: {
    imports = [
      self.modules.nixos.base
      self.modules.nixos.general
      self.modules.nixos.ssh
      self.modules.nixos.homelab
      self.modules.nixos.k3s
      self.modules.nixos.powersave
      self.modules.nixos.hostBeta-hardware

      inputs.disko.nixosModules.disko
      self.diskoConfigurations.diskoBeta
    ];

    boot = {
      loader.systemd-boot.enable = true;
      loader.systemd-boot.configurationLimit = 5;
      loader.efi.canTouchEfiVariables = true;
    };

    # Beta is an always-on headless server: closing the lid must not suspend
    # the containers. Critical battery still shuts down cleanly via upower.
    services.logind.settings.Login = {
      HandleLidSwitch = lib.mkForce "ignore";
      HandleLidSwitchExternalPower = lib.mkForce "ignore";
      HandleLidSwitchDocked = lib.mkForce "ignore";
      IdleAction = lib.mkForce "ignore";
    };

    # Beta uses a normal ext4 root (no impermanence), so make sure the
    # container setup units can write under jeremyl's home.
    # Pi-hole bind-mount ownership is handled by pihole-fix-ownership.service
    # (it must end up as the container's mapped pihole uid, not jeremyl).
    systemd.tmpfiles.rules = [
      "d /home/jeremyl 0755 jeremyl users -"
    ];

    networking = {
      hostName = "Beta";
      networkmanager.enable = true;
    };

    # Beta is the NetBird routing peer for the Home LAN Network (Networks /
    # resources in the simplified NetBird architecture).
    services.netbird.useRoutingFeatures = "server";

    # Trust Beta's Caddy internal CA so local tools/clients verify *.omega.
    security.pki.certificateFiles = [../../../secrets/caddy-beta-root.crt];

    time.timeZone = "America/Jamaica";
    i18n.defaultLocale = "en_US.UTF-8";

    # Headless server: reachable over SSH/NetBird, no desktop session.
    services.openssh.enable = true;

    # Allow the n8n SSH user to restart only the homelab container units
    # without an interactive password prompt.
    security.sudo.extraRules = [
      {
        users = ["jeremyl"];
        commands =
          map (service: {
            command = "/run/current-system/sw/bin/systemctl restart ${service}";
            options = ["NOPASSWD"];
          }) [
            "podman-pihole.service"
            "podman-nextcloud-db.service"
            "podman-nextcloud.service"
            "podman-vaultwarden.service"
          ];
      }
    ];

    nix.gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 7d";
    };

    nix.optimise.automatic = true;

    zramSwap = {
      enable = true;
      algorithm = "zstd";
    };

    system.stateVersion = "26.05";
  };
}
