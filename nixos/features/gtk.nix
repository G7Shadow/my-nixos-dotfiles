{ ... }: {
  # GTK packages and color-scheme CSS stubs. Fonts, icons, sizes, and theme
  # are picked interactively with nwg-look and persist in ~/.config
  # (dconf + gtk-{3,4}.0/settings.ini + xsettingsd.conf), so nothing here
  # locks or overwrites those choices.
  flake.modules.nixos.gtk =
    { config, pkgs, ... }:
    let
      user = config.preferences.user.name;
    in
    {
      programs.dconf.enable = true;

      # Puts org.gnome.desktop.interface (gtk-theme, color-scheme, fonts, icons)
      # on the GSettings search path so nwg-look and native Wayland GTK3 apps
      # can read/write dconf (xsettingsd only reaches X11/XWayland apps).
      environment.systemPackages = [ pkgs.gsettings-desktop-schemas ];

      hjem.users."${user}" = {
        packages = with pkgs; [
          adwaita-icon-theme
          (papirus-icon-theme.override { color = "black"; })
          nwg-look
          xsettingsd
          adw-gtk3
        ];

        xdg.config.files = {
          "gtk-3.0/gtk.css".text = "@import 'colors.css';\n@import 'scheme.css';";
          # GTK4/libadwaita only applies this user stylesheet, so import the base
          # Colloid theme + the same per-scheme accent overlay GTK3 uses.
          "gtk-4.0/gtk.css".text = "@import 'theme.css';\n@import 'scheme.css';";
          "gtk-4.0/gtk-dark.css".text = "@import 'theme-dark.css';\n@import 'scheme.css';";
        };
      };
    };
}
