{ moduleWithSystem, ... }:
{
  # Prebuilt nix-wrapper-modules module; config is generated and exported via
  # OPENCODE_CONFIG/OPENCODE_TUI_CONFIG.
  flake.wrappers.opencode = { wlib, ... }: {
    imports = [ wlib.wrapperModules.opencode ];
  };

  flake.modules.nixos.dev = moduleWithSystem (
    { self', ... }:
    { pkgs, config, ... }:
    let
      user = config.preferences.user.name;
      wrappedGit = self'.packages.git;
      wrappedOpencode = self'.packages.opencode;
    in
    {
      hjem.users."${user}".packages = with pkgs; [
        alejandra
        cmake
        gcc
        (python3.withPackages (
          ps: with ps; [
            pygobject3
            gst-python
          ]
        ))
        wrappedOpencode
        gnumake
        yo
        nodejs
        vsce
        unzip
        wrappedGit
        curl
        jq

        vscode-langservers-extracted
        lua-language-server
        typescript-language-server
        nil
        nixd
        clang-tools
        hyprls
        pyright
        tree-sitter
        kdePackages.qtdeclarative
        sass
        dart-sass
      ];
    }
  );
}
