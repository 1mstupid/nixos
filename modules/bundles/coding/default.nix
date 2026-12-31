{self, ...}: {
  flake.nixosModules.coding = {pkgs, ...}: let
    modules = with self.nixosModules; [
      git
      nvim
      neru
      alacritty
      scripts
    ];
  in {
    imports = modules;
    environment.systemPackages = with pkgs; [
      # Workaround: nixpkgs updated nixComponents_git to libgit2_2 (2.0.0), breaking devenv's pinned nix 2.35 fork.
      (devenv.override {
        nixVersions =
          pkgs.nixVersions
          // {
            nixComponents_git = pkgs.nixVersions.nixComponents_git.overrideScope (_: _: {
              libgit2 = pkgs.libgit2;
            });
          };
      })
      lazygit
      gh
      yazi
      python3
      nodejs_latest
      fd
      fzf
      ripgrep
      jq
      nvd
      nix-output-monitor
      herdr-desktop
      antigravity-cli
    ];
  };
}
