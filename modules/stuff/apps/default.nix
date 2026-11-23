{
  self,
  inputs,
  moduleWithSystem,
  ...
}: {
  flake.nixosModules.apps = moduleWithSystem (
    {inputs', ...}: {pkgs, ...}: {
      imports = with self.nixosModules; [
        hyprland
        steam
        helium
      ];

      programs.appimage.enable = true;
      programs.appimage.binfmt = true;

      environment.systemPackages = with pkgs; [
        (inputs'.zapfast.packages.default.overrideAttrs (old: {
          nativeBuildInputs =
            (old.nativeBuildInputs or [])
            ++ [pkg-config];

          buildInputs =
            (old.buildInputs or [])
            ++ [openssl sqlcipher];
        }))

        libqalculate
        mpv-handler
        (callPackage ../../../packages/localsend-cli.nix {})
      ];
    }
  );
}
