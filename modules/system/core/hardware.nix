{
  self,
  inputs,
  ...
}: {
  flake.nixosModules.hardware = {
    pkgs,
    lib,
    ...
  }: {
    zramSwap = {
      enable = true;
      memoryPercent = 50;
      priority = 5; # Higher priority (lower number or higher preference depending on kernel, but let's check standard NixOS priorities)
    };

    swapDevices = [
      {
        device = "/swapfile";
        size = 16 * 1024;
        priority = 10; # Lower priority (higher number means it gets used last)
      }
    ];
    hardware = {
      i2c.enable = true;
      bluetooth = {
        enable = true;
        powerOnBoot = true;
      };
    };
  };
}
