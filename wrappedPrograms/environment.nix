{ inputs, ... }: {
  # Prebuilt nix-wrapper-modules module. The wrapper sets STARSHIP_CONFIG to
  # its generated starship.toml, so the shell only has to call `starship`.
  flake.wrappers.starship = { wlib, ... }: {
    imports = [ wlib.wrapperModules.starship ];
    settings = {
      command_timeout = 500;
      scan_timeout = 100;
    };
  };

  perSystem =
    { pkgs, lib, self', ... }:
    let
      python = pkgs.python3.withPackages (
        ps: with ps; [
          pygobject3
          gst-python
        ]
      );
    in
    {
      # Vimjoyer-style: the shell wrapper carries the interactive tools instead
      # of putting them in the user profile. Graphical-session tools stay in
      # their own modules (desktop-utils/desktop-apps), because Hyprland,
      # Quickshell and hypridle spawn them without going through this shell.
      packages.environment = inputs.wrappers.lib.wrapPackage {
        inherit pkgs;
        package = self'.packages.zsh;
        runtimeInputs = with pkgs; [
          # shell integration
          zoxide
          fzf
          self'.packages.starship
          direnv
          nitch

          # cli tools
          self'.packages.htop
          lsof
          tree
          wget
          self'.packages.ripgrep
          fd
          lazygit
          self'.packages.bat
          self'.packages.eza

          # dev toolchain
          alejandra
          cmake
          gcc
          python
          gnumake
          yo
          nodejs
          vsce
          unzip
          curl
          jq

          # wrapped programs
          self'.packages.git
          self'.packages.nh
          self'.packages.neovim
          self'.packages.opencode
          self'.packages.tmux
        ];
        env = {
          EDITOR = lib.getExe self'.packages.neovim;
        };
      };
    };
}
