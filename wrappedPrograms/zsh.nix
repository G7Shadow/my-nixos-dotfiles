{ ... }: {
  # Prebuilt nix-wrapper-modules module. Generates the zdotdir/zshrc at build
  # time instead of writing a .zshrc to the store by hand.
  flake.wrappers.zsh =
    { pkgs, wlib, ... }:
    {
      imports = [ wlib.wrapperModules.zsh ];

      # hjem is used here, not home-manager, so there is no session-vars file.
      hmSessionVariables = null;

      zshAliases = {
        v = "nvim";
        # herdr attaches/launches the default persistent session.
        h = "herdr";
        gs = "git status";
        ga = "git add";
        gc = "git commit";
        gp = "git push";
        gl = "git log --oneline";
        gd = "git diff";
        ls = "eza --icons";
        ll = "eza -l --icons";
        la = "eza -la --icons";
        lt = "eza --tree --icons";
        cat = "bat";
        cd = "z";
      };

      zshrc.content = ''
        # sshd starts a *login* shell, and /etc/profile resets PATH, dropping
        # the binaries the wrapper injected. Put back the ones the interactive
        # shell actually calls so zoxide/starship/direnv/fzf work over SSH.
        path=(
          ${pkgs.zoxide}/bin
          ${pkgs.starship}/bin
          ${pkgs.direnv}/bin
          ${pkgs.fzf}/bin
          $path
        )

        export EDITOR=nvim
        export HISTFILE="$HOME/.zsh_history"
        export HISTSIZE=10000
        export SAVEHIST=10000
        setopt SHARE_HISTORY APPEND_HISTORY INC_APPEND_HISTORY
        autoload -Uz compinit && compinit -C

        eval "$(${pkgs.zoxide}/bin/zoxide init zsh)"
        eval "$(starship init zsh)"
        eval "$(${pkgs.direnv}/bin/direnv hook zsh)"
        eval "$(${pkgs.fzf}/bin/fzf --zsh)"

        source ${pkgs.zsh-autosuggestions}/share/zsh-autosuggestions/zsh-autosuggestions.zsh
        source ${pkgs.zsh-syntax-highlighting}/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh

        if [ -x "${pkgs.nitch}/bin/nitch" ] && [ -z "$TMUX" ] && [ -z "$HERDR_ENV" ]; then
          ${pkgs.nitch}/bin/nitch
        fi
      '';
    };
}
