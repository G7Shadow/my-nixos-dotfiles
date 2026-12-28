{ self, moduleWithSystem, ... }: {
  flake.modules.nixos.theme = moduleWithSystem (
    { inputs', self', ... }:
    { pkgs, config, ... }:
    let
      user = config.preferences.user.name;
      awww = inputs'.awww.packages.awww;
    in
    {
      imports = [ self.modules.nixos.gtk ];

      environment.variables = {
        XCURSOR_THEME = "macOS";
        XCURSOR_SIZE = "24";
        HYPRCURSOR_THEME = "macOS";
        HYPRCURSOR_SIZE = "24";
      };

      fonts.packages = with pkgs; [
        nerd-fonts.jetbrains-mono
        material-symbols
        rubik
        (google-fonts.override { fonts = [ "Manrope" ]; })
        inputs'.apple-fonts.packages.sf-pro
        inputs'.apple-fonts.packages.sf-pro-nerd
        inputs'.apple-fonts.packages.sf-compact
        inputs'.apple-fonts.packages.sf-compact-nerd
        inputs'.apple-fonts.packages.sf-mono
        inputs'.apple-fonts.packages.sf-mono-nerd
        noto-fonts-cjk-sans
      ];

      hjem.users."${user}" = {
        packages = with pkgs; [
          matugen
          wallust
          apple-cursor
          glib
          libsForQt5.qt5ct
          kdePackages.qt6ct
          self'.packages.hypridle
          awww
          wl-clipboard
          mangohud
          hyprsunset
        ];

        xdg.config.files = {
          "qt5ct/qt5ct.conf".text = ''
            color_scheme_path=~/.local/share/color-schemes/Matugen.colors
            custom_palette=true
            icon_theme=breeze
            style=<Breeze>
          '';

          "qt6ct/qt6ct.conf".text = ''
            color_scheme_path=~/.local/share/color-schemes/Matugen.colors
            custom_palette=true
            icon_theme=breeze
            style=<Breeze>
          '';
        };
      };
    }
  );
}
