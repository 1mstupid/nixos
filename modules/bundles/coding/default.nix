{
  self,
  moduleWithSystem,
  ...
}: {
  flake.nixosModules.coding = moduleWithSystem (
    {
      pkgs,
      inputs',
      ...
    }: let
      modules = with self.nixosModules; [
        git
        zellij
        nvim
        alacritty
        neru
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
        fd
        fzf
        ripgrep
        jq
        nvd
        nix-output-monitor
      ];
    }
  );
}
