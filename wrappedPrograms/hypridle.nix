{ ... }: {
  # Prebuilt nix-wrapper-modules module. The wrapper passes --config to a
  # generated hypridle.conf, replacing the dotfile of the same name.
  flake.wrappers.hypridle = { wlib, ... }: {
    imports = [ wlib.wrapperModules.hypridle ];
    settings = {
      general = {
        lock_cmd = "qs ipc call lock lock";
        before_sleep_cmd = "loginctl lock-session";
        after_sleep_cmd = "hyprctl dispatch dpms on";
      };
      listener = [
        {
          timeout = 150;
          on-timeout = "brightnessctl -s set 10";
          on-resume = "brightnessctl -r";
        }
        {
          timeout = 150;
          on-timeout = "brightnessctl -sd rgb:kbd_backlight set 0";
          on-resume = "brightnessctl -rd rgb:kbd_backlight";
        }
        {
          timeout = 300;
          on-timeout = "qs ipc call lock lock";
        }
        {
          timeout = 330;
          on-timeout = "hyprctl dispatch dpms off";
          on-resume = "hyprctl dispatch dpms on && brightnessctl -r";
        }
        # No suspend listener on purpose: this laptop also serves the homelab
        # containers, which must stay up while the lid is closed or the screen
        # is dimmed/locked. Suspend is still available manually from the
        # Quickshell power menu.
      ];
    };
  };
}
