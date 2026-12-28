{
  self,
  inputs,
  ...
}: {
  flake.nixosModules.user = {
    pkgs,
    lib,
    ...
  }: let
    modules = with self.nixosModules; [
      zsh
    ];
  in {
    imports = modules;
    users.users.waltz = {
      isNormalUser = true;
      # Consider managing via sops-nix (`hashedPasswordFile`) instead of plaintext passwords.
      extraGroups = [
        "input"
        "uinput"
        "seat"
        "i2c"
        "audio"
        "video"
        "wheel"
        "plugdev"
        "networkmanager"
      ];
    };
  };
}
