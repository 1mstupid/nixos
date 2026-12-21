{
  inputs,
  self,
  ...
}: {
  flake.nixosModules.core = {pkgs, ...}: let
    modules = with self.nixosModules; [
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
        inputs.sops-nix.nixosModules.sops
        ../../../hardware/hardware-configuration.nix
      ]
      ++ modules;
    environment.systemPackages = with pkgs; [
      unzip
      p7zip-rar
      tree
      rembg
      usbutils
      lsof
      socat
      curlWithGnuTls
      wget
    ];
    system.stateVersion = "26.05";
  };
}
