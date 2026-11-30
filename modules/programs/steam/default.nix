{moduleWithSystem, ...}: {
  flake.nixosModules.steam = moduleWithSystem (
    {
      inputs',
      pkgs,
      ...
    }: {
      programs.steam = {
        enable = true;

        extraCompatPackages = with pkgs; [
          proton-ge-bin
        ];
      };
    }
  );
}
