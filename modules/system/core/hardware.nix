{...}: {
  flake.nixosModules.hardware = {
    pkgs,
    lib,
    ...
  }: {
    zramSwap = {
      enable = true;
      memoryPercent = 50;
      priority = 100;
    };

    hardware = {
      i2c.enable = true;
      uinput.enable = true;
      bluetooth = {
        settings.General.Experimental = true;
        enable = true;
        powerOnBoot = true;
      };
    };
  };
}
