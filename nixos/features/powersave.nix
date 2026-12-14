{ ... }: {
  flake.modules.nixos.powersave = {
    services.thermald.enable = true;
    powerManagement.powertop.enable = true;
    services.upower.enable = true;

    # The homelab containers (pihole, nextcloud, vaultwarden, caddy) live on this
    # laptop, so closing the lid must only lock the session and never suspend.
    # While suspended nothing can serve DNS/Nextcloud/Vaultwarden for the LAN.
    services.logind.settings.Login = {
      HandleLidSwitch = "lock"; # battery — lock, stay awake
      HandleLidSwitchExternalPower = "lock"; # AC — Quickshell locks
      HandleLidSwitchDocked = "ignore"; # external monitor
      IdleAction = "ignore"; # never idle-suspend the host
    };

    services.power-profiles-daemon.enable = false;

    services.auto-cpufreq = {
      enable = true;
      settings = {
        charger = {
          governor = "performance";
          turbo = "always";
        };
        battery = {
          governor = "powersave";
          turbo = "never";
        };
      };
    };
  };
}
