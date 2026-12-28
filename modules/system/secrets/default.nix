{inputs, ...}: {
  flake.nixosModules.secrets = {pkgs, ...}: {
    imports = [
      inputs.sops-nix.nixosModules.sops
    ];

    environment.systemPackages = with pkgs; [
      sops
      age
    ];

    sops = {
      # Currently using the local user age key so existing secrets decrypt cleanly.
      # When setting up YubiKeys, generate a dedicated root-owned host key at
      # /var/lib/sops-nix/key.txt (0400), add its public key to .sops.yaml,
      # run `sops updatekeys`, and point `age.keyFile` there.
      age.keyFile = "/home/waltz/.config/sops/age/keys.txt";
    };
  };
}
