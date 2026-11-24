{
  flake.nixosModules.scripts = {
    lib,
    pkgs,
    ...
  }: let
    scriptNames = [
      "network"
      "record"
      "mpv-single"
      "screenshot"
      "hypr-reload"
      "wallpaper-theme"
    ];

    scripts = pkgs.runCommand "personal-scripts" {} ''
      for script in ${lib.escapeShellArgs scriptNames}; do
        install -Dm755 "${./bin}/$script" "$out/bin/$script"
      done
    '';
  in {
    environment.systemPackages = [
      pkgs.binutils
      scripts
    ];
  };
}
