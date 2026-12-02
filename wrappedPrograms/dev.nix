{ ... }:
{
  # Prebuilt nix-wrapper-modules module; config is generated and exported via
  # OPENCODE_CONFIG/OPENCODE_TUI_CONFIG.
  flake.wrappers.opencode = { wlib, ... }: {
    imports = [ wlib.wrapperModules.opencode ];
  };

  # Language servers stay installed in the user profile (not the shell
  # wrapper): VSCodium is a graphical app and resolves them from PATH without
  # going through the wrapped zsh. The toolchain itself lives in
  # environment.nix's runtimeInputs.
  flake.modules.nixos.dev =
    { pkgs, config, ... }:
    let
      user = config.preferences.user.name;
    in
    {
      hjem.users."${user}".packages = with pkgs; [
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
    };
}
