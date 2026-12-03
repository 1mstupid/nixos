{ ... }:
{
  flake.nixosModules.desktopConfig = { pkgs, ... }: {
    networking = {
      interfaces.enp5s0.wakeOnLan.enable = true;
    };
    environment.systemPackages = with pkgs; [
    ];
  };
}
