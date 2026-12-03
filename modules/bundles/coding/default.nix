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
        fd
        fzf
        python315
        ripgrep
        jq
        nvd
        nix-output-monitor
      ];
    }
  );
}
