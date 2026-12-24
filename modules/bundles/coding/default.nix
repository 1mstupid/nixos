{self, ...}: {
  flake.nixosModules.coding = {pkgs, ...}: let
    modules = with self.nixosModules; [
      git
      zellij
      nvim
      neru
      ghostty
      scripts
    ];
  in {
    imports = modules;
    environment.systemPackages = with pkgs; [
      devenv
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
      opencode
      antigravity-cli
    ];
  };
}
