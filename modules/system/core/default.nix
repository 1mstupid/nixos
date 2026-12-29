{
  inputs,
  self,
  ...
}: {
  flake.nixosModules.core = {pkgs, ...}: let
    modules = with self.nixosModules; [
      secrets
      user
      variables
      bootloader
      settings
      hardware
      locale
    ];
  in {
    imports =
      [
        ../../../hardware/hardware-configuration.nix
      ]
      ++ modules;
    environment.systemPackages = with pkgs; [
      bubblewrap
      unzip
      p7zip-rar
      tree
      usbutils
      lsof
      socat
      curlWithGnuTls
      wget
    ];
    system.stateVersion = "26.05";
  };
}
