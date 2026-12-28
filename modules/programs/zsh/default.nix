{
  inputs,
  moduleWithSystem,
  ...
}: {
  flake.nixosModules.zsh = moduleWithSystem (
    {self', ...}: {pkgs, ...}: {
      programs.zsh = {
        enable = true;
        enableCompletion = false;
        enableBashCompletion = false;
        autosuggestions.enable = false;
        syntaxHighlighting.enable = false;
        histSize = 10000;
      };
      environment.shells = [self'.packages.zsh];
      users.defaultUserShell = self'.packages.zsh;
      # Added pkgs.atuin so the CLI is available in PATH
      environment.systemPackages = [
        self'.packages.zsh
        pkgs.zoxide
        pkgs.atuin
      ];
    }
  );

  perSystem = {pkgs, ...}: let
    inherit (pkgs) lib;

    homeDirectory = "/home/waltz";
    sessionVariables = {
      EDITOR = "nvim";
      VISUAL = "nvim";
      BROWSER = "firefox";
    };
    sessionVariablesZsh = lib.concatStringsSep "\n" (
      lib.mapAttrsToList (name: value: "export ${name}=${lib.escapeShellArg value}") sessionVariables
    );

    # Build-time init script generation
    zoxideZshInit = pkgs.runCommand "zoxide-zsh-init.zsh" {} ''
      ${lib.getExe pkgs.zoxide} init zsh > ''$out
    '';

    atuinZshInit = pkgs.runCommand "atuin-zsh-init.zsh" {} ''
      export HOME="$TMPDIR"
      export XDG_CONFIG_HOME="$TMPDIR/.config"
      export XDG_DATA_HOME="$TMPDIR/.local/share"
      ${lib.getExe pkgs.atuin} init zsh > ''$out
    '';
  in {
    packages.zsh = inputs.wrappers.wrappers.zsh.wrap {
      inherit pkgs;
      zshAliases = {
        cat = lib.getExe pkgs.bat;
        lg = lib.getExe pkgs.lazygit;
        man = "man -P \"${lib.getExe pkgs.bat} -p\"";
        config = "hx ~/dotfiles/hosts/waltz/configuration.nix";
        v = "nvim";
        ns = "nix search nixpkgs";
        nsh = "nix-shell -p";
        hm = "hx ~/dotfiles/modules/home/home.nix";
        flake = "hx ~/dotfiles/flake.nix";
        br = lib.getExe pkgs.broot;
        re = "cd ~/Projects/nixos 2>/dev/null && nh os switch -H nixos-btw";

        g = "git";
        ga = "git add";
        gaa = "git add --all";
        gc = "git commit -v";
        gcm = "git commit -m";
        gco = "git checkout";
        gd = "git diff";
        gl = "git pull";
        gp = "git push";
        gst = "git status";
      };

      zshrc.content = ''
        ${sessionVariablesZsh}

        setopt autocd
        setopt HIST_IGNORE_DUPS
        setopt SHARE_HISTORY
        setopt PROMPT_SUBST
        PROMPT='%F{blue}%1~%f %F{%(?.green.red)}❯%f '

        export NH_FLAKE="${homeDirectory}/Projects/nixos"
        export PATH="${homeDirectory}/.cargo/bin:${homeDirectory}/.local/bin:$PATH"

        if [[ $SHLVL -eq 1 && -z ''${ZELLIJ:-} ]]; then
          ${lib.getExe pkgs.bunnyfetch}
        fi

        function copy-output() {
          local file
          file=$(mktemp)

          cat > "$file"

          wl-copy < "$file"
          rm -f "$file"
        }

        source ${zoxideZshInit}

        # Cached compinit (rebuild dump only when missing or older than 24h)
        autoload -Uz compinit
        setopt extendedglob
        if [[ ! -f ''${ZDOTDIR:-$HOME}/.zcompdump || -n ''${ZDOTDIR:-$HOME}/.zcompdump(#qN.mh+24) ]]; then
          compinit -u
        else
          compinit -C -u
        fi

        # Replaced zsh-fzf-history-search with Atuin
        source ${atuinZshInit}
        source ${pkgs.zsh-nix-shell}/share/zsh-nix-shell/nix-shell.plugin.zsh
        source ${pkgs.zsh-fast-syntax-highlighting}/share/zsh/plugins/fast-syntax-highlighting/fast-syntax-highlighting.plugin.zsh

        function _lazy_load_zvm() {
          zle -D _lazy_load_zvm
          source ${pkgs.zsh-vi-mode}/share/zsh-vi-mode/zsh-vi-mode.plugin.zsh
          zvm_init

          # Re-bind Atuin after zsh-vi-mode initializes so viins/vicmd don't clobber Ctrl+R
          bindkey -M viins '^R' atuin-search
          bindkey -M vicmd '^R' atuin-search
          bindkey -M vicmd '/' atuin-search

          zle vi-cmd-mode
        }
        zle -N _lazy_load_zvm
        bindkey -M emacs '^[' _lazy_load_zvm
        bindkey -M viins '^[' _lazy_load_zvm
      '';
    };
  };
}
