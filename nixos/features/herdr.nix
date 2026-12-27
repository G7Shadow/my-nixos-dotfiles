{ ... }: {
  # Herdr terminal multiplexer (Omega/Alpha only). Beta is headless and does not
  # need the local TUI/client; reach Beta by opening an SSH pane/tab from Herdr.
  #
  # Includes herdr-core (`hc`) so the Herdr mobile/desktop app can connect to
  # this machine over SSH/NetBird.
  flake.modules.nixos.herdr =
    { pkgs, ... }:
    {
      environment.systemPackages = [
        pkgs.herdr # TUI multiplexer (`herdr`)
        pkgs.herdr-core # backend/runtime for Herdr app (`hc`)
      ];
    };
}
