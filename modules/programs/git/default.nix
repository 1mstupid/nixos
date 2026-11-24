{
  inputs,
  moduleWithSystem,
  ...
}: {
  flake.nixosModules.git = moduleWithSystem (
    {self'}: {
      programs.git = {
        enable = true;
        package = self'.packages.git;
      };
    }
  );

  perSystem = {pkgs, ...}: {
    packages.git = inputs.wrappers.wrappers.git.wrap {
      inherit pkgs;

      runtimePkgs = with pkgs; [
        git-secret
        delta
      ];

      settings = {
        user = {
          name = "Ítalo Barros";
          email = "italoHSB@tutamail.com";
        };

        credential.helper = "store";

        # Configure git to use delta
        core.pager = "delta";
        interactive.diffFilter = "delta --color-only";
        delta = {
          navigate = true;
          side-by-side = true; # Optional: remove if you prefer unified diffs
          line-numbers = true;
        };
        merge.conflictstyle = "diff3";
        diff.colorMoved = "default";
      };
    };
  };
}
