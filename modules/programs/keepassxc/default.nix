{ ... }:
{
  flake.nixosModules.keepassxc =
    { pkgs, ... }:
    {
      environment.systemPackages = [
        pkgs.keepassxc
      ];

      systemd.user.services.keepassxc = {
        description = "KeePassXC Password Manager";
        wantedBy = [ "graphical-session.target" ];
        partOf = [ "graphical-session.target" ];
        after = [ "graphical-session.target" ];

        serviceConfig = {
          ExecStart = "${pkgs.keepassxc}/bin/keepassxc --minimized";
          Restart = "on-failure";
          RestartSec = 3;
        };
      };
    };
}
