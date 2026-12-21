{moduleWithSystem, ...}: {
  flake.nixosModules.steam = moduleWithSystem (
    {pkgs, ...}: {
      hardware.graphics.enable32Bit = true;
      programs.steam = {
        enable = true;

        extraCompatPackages = with pkgs; [
          proton-ge-bin
        ];
      };
    }
  );
}
