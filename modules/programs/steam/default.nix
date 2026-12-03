{moduleWithSystem, ...}: {
  flake.nixosModules.steam = moduleWithSystem (
    {
      inputs',
      pkgs,
      ...
    }: {
      hardware.graphics.enable32bit = true;
      programs.steam = {
        enable = true;

        extraCompatPackages = with pkgs; [
          proton-ge-bin
        ];
      };
    }
  );
}
