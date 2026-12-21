{inputs, ...}: {
  flake.nixosModules.neru = {
    config,
    pkgs,
    lib,
    ...
  }: {
    imports = [
      inputs.neru.nixosModules.default
    ];

    nixpkgs.overlays = [
      inputs.neru.overlays.default
    ];

    services.gnome.at-spi2-core.enable = true;

    environment.systemPackages = with pkgs; [
      at-spi2-core
      at-spi2-atk
      atk
    ];

    services.neru = {
      enable = true;
      package = pkgs.neru;
      configFile = ./config.toml;
    };

    systemd.user.services.neru = {
      after = ["graphical-session.target" "kmonad.service"];
      wants = ["graphical-session.target"];
      bindsTo = ["kmonad.service"];
      partOf = ["kmonad.service"];
      wantedBy = ["kmonad.service"];

      serviceConfig = {
        ExecStartPre = pkgs.writeShellScript "wait-for-kmonad-uinput" ''
          set -eu

          for _ in $(seq 1 30); do
            if ${pkgs.systemd}/bin/systemctl --user is-active --quiet kmonad.service; then
              # Check /dev/input/by-id for symlinks matching kmonad's virtual device name
              for dev in /dev/input/by-id/*kmonad* /dev/input/by-id/*KMonad*; do
                if [ -e "$dev" ]; then
                  exit 0
                fi
              done

              # Fallback: check udev/sysfs device names for "kmonad output"
              for name_file in /sys/class/input/event*/device/name; do
                if [ -r "$name_file" ] && grep -qi "kmonad output" "$name_file"; then
                  exit 0
                fi
              done
            fi
            sleep 0.5
          done

          echo "kmonad.service or kmonad uinput device did not become ready in time" >&2
          exit 1
        '';
      };
    };
  };
}
