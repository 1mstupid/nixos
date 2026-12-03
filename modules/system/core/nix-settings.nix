{inputs, ...}: {
  perSystem = {system, ...}: {
    _module.args = {
      unfreePkgs = import inputs.nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };
      # Make flakeLocation universally addressable
      flakeLocation = builtins.getEnv "PWD";
    };
  };

  flake.nixosModules.settings = {...}: {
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
          "https://tg-owt.cachix.org"
          "https://attic.xuyh0120.win/lantian"
        ];

        trusted-substituters = [
          "https://tg-owt.cachix.org"
        ];

        trusted-public-keys = [
          "tg-owt.cachix.org-1:lp0BukIhSK3EIyLcDhDZ5zABgT48nmNp6t4SnZ0wr8w="
          "lantian:EeAUQ+W+6r7EtwnmYjeVwx5kOGEBpjlBfPlzGlTNvHc="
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
      };
    };
  };
}
