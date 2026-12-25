{
  self,
  inputs,
  moduleWithSystem,
  ...
}: {
  flake.nixosModules.auditVm = moduleWithSystem (
    {
      self',
      inputs',
      ...
    }: {pkgs, ...}: {
      imports = [
        self.nixosModules.hyprland
        self.nixosModules.coding
      ];

      networking.hostName = "audit-vm";
      networking.networkmanager.enable = true;

      nixpkgs.hostPlatform = "x86_64-linux";
      nixpkgs.config.allowUnfree = true;
      nixpkgs.overlays = [
        inputs.apple-fonts.overlays.default
      ];

      fonts.packages = [
        pkgs.nerd-fonts.fira-mono
        pkgs.nerd-fonts.gohufont
        pkgs.maple-mono.NL-NF
        pkgs.udev-gothic-nf
        pkgs.sf-pro-nerd
        pkgs.sf-compact
      ];

      # Throwaway user with throwaway password for the VM.
      users.users.audit = {
        isNormalUser = true;
        initialPassword = "audit";
        extraGroups = [
          "wheel"
          "video"
          "audio"
          "input"
          "seat"
          "networkmanager"
        ];
      };

      # Autologin straight into Hyprland without dragging in SDDM/theme modules.
      services.greetd = {
        enable = true;
        settings = {
          default_session = {
            command = "${self'.packages.hyprland}/bin/Hyprland";
            user = "audit";
          };
          initial_session = {
            command = "${self'.packages.hyprland}/bin/Hyprland";
            user = "audit";
          };
        };
      };

      programs.xwayland.enable = true;

      services.dbus.enable = true;
      programs.dconf.enable = true;
      security.pam.services.quickshell = {};

      services.pipewire = {
        enable = true;
        alsa.enable = true;
        pulse.enable = true;
        wireplumber.enable = true;
      };

      environment.systemPackages = with pkgs; [
        # Required by task.md
        inputs'.quickshell.packages.default
        grim
        wtype
        wf-recorder
        ffmpeg
        imagemagick
        ripgrep
        jq
        nodejs
        python3
        git
        kdePackages.qtdeclarative

        # Quickshell runtime dependencies (matched to main host where supplied)
        awww
        cava
        gpu-screen-recorder
        slurp
        satty
        wl-clipboard
        cliphist
        wlsunset
        libnotify
        pulseaudio
        playerctl
        pamixer
        mpc
        ddcutil
        galaxy-buds-client
        bluez
        alacritty
        xdg-utils
        xdg-user-dirs
        iproute2
      ];

      virtualisation.vmVariant.virtualisation = {
        memorySize = 8192;
        cores = 4;
        diskSize = 16384;
        qemu.options = [
          "-device virtio-vga-gl,xres=1920,yres=1080"
          "-display gtk,gl=on"
        ];
        sharedDirectories.audit = {
          source = "/home/waltz/Projects/audit-share";
          target = "/home/audit/Projects";
        };
      };

      nix.settings.experimental-features = [
        "nix-command"
        "flakes"
      ];

      system.stateVersion = "26.05";
    }
  );

  flake.nixosConfigurations.audit-vm = inputs.nixpkgs.lib.nixosSystem {
    modules = [
      self.nixosModules.auditVm
    ];
  };
}
