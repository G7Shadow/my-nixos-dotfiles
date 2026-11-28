{ moduleWithSystem, ... }: {
  flake.modules.nixos.quadra = moduleWithSystem (
    { inputs', ... }:
    { config, ... }:
    let
      user = config.preferences.user.name;
    in
    {
      # Quadra: runs the macOS Roblox client on Linux through Rosemary.
      # Upstream ships a package only (no NixOS module), so this module just
      # installs it; the desktop entry and the MIME/URI handlers come with the
      # package. Rosemary and Roblox are downloaded by the launcher on first
      # run into ~/.local/share/quadra.
      hjem.users."${user}".packages = [
        inputs'.quadra.packages.quadra
      ];

      # Omega mounts / as tmpfs, so without these the Roblox install, the
      # Rosemary runtime and the download cache are lost on every reboot.
      persistance.data.directories = [
        ".local/share/quadra"
        # Quadra writes its own roblox / roblox-player / roblox-studio URI
        # handler entries here at runtime (src/backend/desktop_entries.rs).
        # ~/.config is already persisted, which covers the matching
        # ~/.config/mimeapps.list default-app associations.
        ".local/share/applications"
      ];
      persistance.cache.directories = [
        ".cache/quadra"
      ];
    }
  );
}
