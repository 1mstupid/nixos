{inputs, ...}: {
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
        extra-substituters = [
          "https://cache.lantian.pub/lantian"
        ];
        extra-trusted-public-keys = [
          "lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ="
        ];

        cores = 0;
        max-jobs = "auto";
        eval-cache = true;
        nix-path = ["nixpkgs=${inputs.nixpkgs}"];
        experimental-features = [
          "nix-command"
          "flakes"
        ];
      };

      optimise.automatic = true;
    };

    nixpkgs.config.allowUnfree = true;
  };
}
