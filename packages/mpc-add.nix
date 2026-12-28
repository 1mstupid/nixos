{pkgs, ...}: let
  script =
    builtins.replaceStrings
    ["@MPC@" "@NC@"]
    ["${pkgs.mpc}/bin/mpc" "${pkgs.netcat}/bin/nc"]
    (builtins.readFile ./mpc-add.sh);
in
  pkgs.writeShellApplication {
    name = "mpc-add";

    runtimeInputs = [
      pkgs.coreutils
      pkgs.gnused
      pkgs.gnugrep
    ];

    text = script;
  }
