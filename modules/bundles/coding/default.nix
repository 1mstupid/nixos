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
        at-spi2-core
        at-spi2-atk
        atk
        fzf
        jq
        nvd
        nix-output-monitor
      ];
    }
  );
}
