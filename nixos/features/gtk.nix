{ ... }: {
  # Everything for GTK in one place: font, icon theme, GTK packages, CSS
  # imports, and the settings backends GTK reads.
  #
  # GTK reads font/icons from three places depending on the toolkit/session:
  #   - ~/.config/gtk-{3,4}.0/settings.ini : GTK3/4 settings
  #   - org.gnome.desktop.interface GSettings/dconf : native Wayland GTK3
  #   - xsettingsd : X11/XWayland apps (XSettings)
  # dconf locks keep font-name/icon-theme authoritative even if nwg-look or a
  # desktop session tries to change them; gtk-theme and color-scheme stay
  # unlocked so wallust/theme-apply.sh and matugen can still switch schemes.
  flake.modules.nixos.gtk =
    { config, pkgs, ... }:
    let
      user = config.preferences.user.name;
      font = "SF Compact Text";
      icons = "Papirus-Dark";
      home = config.users.users.${user}.home;
      xsconf = "${home}/.config/xsettingsd/xsettingsd.conf";
    in
    {
      programs.dconf.enable = true;

      # Puts org.gnome.desktop.interface (gtk-theme, color-scheme, fonts, icons)
      # on the GSettings search path so native Wayland GTK3 apps read dconf.
      environment.systemPackages = [ pkgs.gsettings-desktop-schemas ];

      programs.dconf.profiles.user.databases = [
        {
          settings = {
            "org/gnome/desktop/interface" = {
              font-name = font;
              icon-theme = icons;
            };
          };
          locks = [
            "/org/gnome/desktop/interface/font-name"
            "/org/gnome/desktop/interface/icon-theme"
          ];
        }
      ];

      hjem.users."${user}" = {
        packages = with pkgs; [
          adwaita-icon-theme
          (papirus-icon-theme.override { color = "black"; })
          nwg-look
          xsettingsd
          adw-gtk3
        ];

        xdg.config.files = {
          "gtk-3.0/settings.ini".text = ''
            [Settings]
            gtk-font-name=${font}
            gtk-icon-theme-name=${icons}
            gtk-cursor-theme-name=macOS
            gtk-cursor-theme-size=24
            gtk-application-prefer-dark-theme=1
          '';
          "gtk-4.0/settings.ini".text = ''
            [Settings]
            gtk-font-name=${font}
            gtk-icon-theme-name=${icons}
            gtk-cursor-theme-name=macOS
            gtk-cursor-theme-size=24
            gtk-application-prefer-dark-theme=1
          '';
          "gtk-3.0/gtk.css".text = "@import 'colors.css';\n@import 'scheme.css';";
          # GTK4/libadwaita only applies this user stylesheet, so import the base
          # Colloid theme + the same per-scheme accent overlay GTK3 uses.
          "gtk-4.0/gtk.css".text = "@import 'theme.css';\n@import 'scheme.css';";
          "gtk-4.0/gtk-dark.css".text = "@import 'theme-dark.css';\n@import 'scheme.css';";
        };
      };

      # xsettingsd.conf is also written at runtime by theme-apply.sh (Net/ThemeName)
      # and nwg-look, so patch only the font/icon lines instead of owning the file.
      # Activation has a minimal PATH (no awk), so this uses bash builtins only.
      system.activationScripts.gtkXsettings = {
        text = ''
          xsconf="${xsconf}"
          if [ -f "$xsconf" ]; then
            content="$(< "$xsconf")"
            {
              seen_font=0
              seen_icons=0
              while IFS= read -r line || [ -n "$line" ]; do
                case "$line" in
                  "Gtk/FontName "*)
                    printf 'Gtk/FontName "%s"\n' "${font}"
                    seen_font=1
                    ;;
                  "Net/IconThemeName "*)
                    printf 'Net/IconThemeName "%s"\n' "${icons}"
                    seen_icons=1
                    ;;
                  *) printf '%s\n' "$line" ;;
                esac
              done <<< "$content"
              [ "$seen_font" -eq 1 ] || printf 'Gtk/FontName "%s"\n' "${font}"
              [ "$seen_icons" -eq 1 ] || printf 'Net/IconThemeName "%s"\n' "${icons}"
            } > "$xsconf"
          fi
        '';
      };
    };
}
