{inputs, ...}: {
  perSystem = {system, ...}: {
    _module.args = {
      unfreePkgs = import inputs.nixpkgs {
        inherit system;
        config = {
          allowUnfree = true;
          allowUnfreePredicate = pkg:
            builtins.elem (inputs.nixpkgs.lib.getName pkg) [
              "antigravity-cli"
            ];
        };
      };
      # Make flakeLocation universally addressable
      flakeLocation = builtins.getEnv "PWD";
    };
  };

  flake.nixosModules.settings = {lib, ...}: {
    programs.nh = {
      enable = true;
      clean = {
        enable = true;
        extraArgs = "--keep-since 5d";
      };
    };

    nix = {
      settings = {
        substituters = [
          "https://cache.nixos.org"
        ];

        cores = 4;
        max-jobs = 4;
        eval-cache = true;
        nix-path = ["nixpkgs=${inputs.nixpkgs}"];
        experimental-features = [
          "nix-command"
          "flakes"
        ];
      };

      optimise.automatic = true;
    };

    nixpkgs = {
      config = {
        allowUnfree = true;
        allowUnfreePredicate = pkg:
          builtins.elem (lib.getName pkg) [
            "antigravity-cli"
          ];
      };
    };
  };
}
