{ moduleWithSystem, ... }:
{
  flake.modules.nixos.desktop-apps = moduleWithSystem (
    { inputs', ... }:
    { pkgs, config, ... }:
    let
      user = config.preferences.user.name;
      thunarWithPlugins = pkgs.thunar.override {
        thunarPlugins = [
          pkgs.thunar-archive-plugin
          pkgs.thunar-media-tags-plugin
        ];
      };

      # localsend 1.18.0 in the pinned nixpkgs is missing zlib from its
      # wrapper, so it dies on launch with:
      #   libz.so.1: cannot open shared object file
      # Upstream fixed this with `runtimeDependencies = [ zlib ]`. Drop this
      # wrapper once the flake's nixpkgs includes that fix.
      localsendWithZlib = pkgs.symlinkJoin {
        name = "localsend-${pkgs.localsend.version}";
        paths = [ pkgs.localsend ];
        nativeBuildInputs = [ pkgs.makeWrapper ];
        postBuild = ''
          wrapProgram $out/bin/localsend_app \
            --prefix LD_LIBRARY_PATH : ${pkgs.lib.makeLibraryPath [ pkgs.zlib ]}
        '';
      };
    in
    {
      # LocalSend listens on 53317/tcp+udp. The NixOS firewall is enabled and
      # drops those ports by default, so peers that discover this machine can
      # never open the transfer connection (their side reports
      # "tcp connect error: deadline has elapsed").
      networking.firewall.allowedTCPPorts = [ 53317 ];
      networking.firewall.allowedUDPPorts = [ 53317 ];

      services.gvfs.enable = true;

      services.dbus.packages = [
        thunarWithPlugins
        pkgs.tumbler
        pkgs.accountsservice
        pkgs.at-spi2-core
        pkgs.geoclue2
        pkgs.kdePackages.kwallet
        pkgs.kdePackages.xdg-desktop-portal-kde
      ];

      hjem.users."${user}" = {
        packages = with pkgs; [
          brave
          (vesktop.override { withSystemVencord = true; })
          spotify
          vscodium
          obsidian
          netflix
          onlyoffice-desktopeditors
          localsendWithZlib
          prismlauncher
          zed-editor
          obs-studio
          easyeffects
          thunarWithPlugins
          pkgs.thunar-volman
          pkgs.tumbler
          nautilus
          file-roller
          virt-manager
        ];

        systemd.services = {
          tumbler = {
            description = "Xfce thumbnailer service for Thunar and GTK file choosers";
            startLimitBurst = 5;
            startLimitIntervalSec = 10;
            serviceConfig = {
              Type = "dbus";
              BusName = "org.freedesktop.thumbnails.Thumbnailer1";
              ExecStart = "${pkgs.tumbler}/lib/tumbler-1/tumblerd";
            };
            wantedBy = [ "graphical-session.target" ];
          };
        };
      };
    }
  );
}
