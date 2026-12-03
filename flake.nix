{
  description = "The AI's don't take jokes lightly as it seems";
  inputs = {
    # nix
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    # flatpak (not imported; re-enable with services/default.nix)
    # nix-flatpak.url = "github:gmodena/nix-flatpak/?ref=latest";
    nix-cachyos-kernel.url = "github:xddxdd/nix-cachyos-kernel/release";
    # San Francisco Fonts | Apple Fonts
    apple-fonts.url = "github:Lyndeno/apple-fonts.nix";
    apple-fonts.inputs.nixpkgs.follows = "nixpkgs";

    # Stylix
    stylix.url = "github:danth/stylix";
    stylix.inputs.nixpkgs.follows = "nixpkgs";

    # apps
    neru.url = "github:y3owk1n/neru";
    umbriel = {
      url = "github:1mstupid/umbriel";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    hyprland = {
      url = "github:1mstupid/hypr";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    ghost = {
      url = "github:vdbulcke/ghost";
      flake = false;
    };
    harpoon = {
      url = "github:Nacho114/harpoon";
      flake = false;
    };
    zjstatus = {
      url = "github:dj95/zjstatus";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    mpv.url = "github:1mstupid/mpv";
    mpv.flake = false;
    nvim = {
      url = "github:1mstupid/nvim";
    };
    # flake-parts
    flake-parts.url = "github:hercules-ci/flake-parts";
    wrappers.url = "github:BirdeeHub/nix-wrapper-modules";
    import-tree.url = "github:denful/import-tree";
  };

  outputs = inputs: inputs.flake-parts.lib.mkFlake {inherit inputs;} (inputs.import-tree ./modules);
}
