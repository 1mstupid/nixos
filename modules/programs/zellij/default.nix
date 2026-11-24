{
  inputs,
  moduleWithSystem,
  ...
}: {
  flake.nixosModules.zellij = moduleWithSystem (
    {self'}: {
      environment.systemPackages = with self'.packages; [
        zellij
      ];
    }
  );

  perSystem = {
    pkgs,
    self',
    ...
  }: let
    # WASM cross-compilation package set
    wasmPkgs = pkgs.pkgsCross.wasm32-wasip1;

    # Generic Zellij WASM plugin builder
    mkWasmPlugin = {
      pname,
      src,
      wasmName,
    }:
      wasmPkgs.callPackage
      (
        {
          rustPlatform,
          lld,
          ...
        }:
          rustPlatform.buildRustPackage {
            inherit pname src;

            version = "git";

            cargoLock.lockFile = "${src}/Cargo.lock";

            # WASM linker
            env.RUSTFLAGS = "-C linker=wasm-ld";

            nativeBuildInputs = [
              lld
            ];

            doCheck = false;

            installPhase = ''
              runHook preInstall

              mkdir -p $out/share/zellij/plugins

              cp target/wasm32-wasip1/release/${wasmName}.wasm \
                $out/share/zellij/plugins/${wasmName}.wasm

              runHook postInstall
            '';
          }
      )
      {};

    # Ghost plugin
    ghost = mkWasmPlugin {
      pname = "ghost";
      src = inputs.ghost;
      wasmName = "ghost";
    };

    # Monocle plugin
    monocle = mkWasmPlugin {
      pname = "monocle";
      src = inputs.monocle;
      wasmName = "monocle";
    };

    # Harpoon plugin
    harpoon = mkWasmPlugin {
      pname = "harpoon";
      src = inputs.harpoon;
      wasmName = "harpoon";
    };

    # zjstatus plugin
    zjstatus = inputs.zjstatus.packages.${pkgs.stdenv.hostPlatform.system}.default;

    # Layout
    layoutDir = pkgs.writeTextDir "layouts/default.kdl" ''
      layout {
        default_tab_template {
          pane size=1 borderless=true {
            plugin location="file:${zjstatus}/bin/zjstatus.wasm" {
              format_left "{mode} #[fg=#89B4FA,bold]{session}"
              format_center "{tabs}"
              format_right "{command_git_branch} {datetime}"

              border_enabled "false"

              mode_normal "#[bg=#89B4FA,fg=#1e1e2e,bold] NORMAL "
              mode_tmux "#[bg=#fab387,fg=#1e1e2e,bold] TMUX "

              tab_normal "#[fg=#6c7086] {name} "
              tab_active "#[fg=#a6e3a1,bold] {name} "

              command_git_branch_command "git rev-parse --abbrev-ref HEAD"
              command_git_branch_format "#[fg=#89b4fa] {stdout} "
              command_git_branch_interval "10"
              command_git_branch_rendermode "static"
              command_git_branch_cwd "{focused_pane_cwd}"

              datetime "#[fg=#6c7086] {format}"
              datetime_format "%d/%m/%Y %H:%M"
            }
          }

          children
        }
      }
    '';
    # Zellij configuration
    zellijConfig = pkgs.writeText "config.kdl" ''
      // General
      scrollback_editor "nvim"
      terminal {
          font "Maple Mono NL NF";
          font_size 12;
          line_height 1.1;
          padding 8;
          opacity 0.95;
          blur true;
          cursor_style "bar";
          theme {
            background "#010101";
          }
        }
      pane_frames true
      mouse_mode false
      copy_on_select false
      scroll_buffer_size 10000
      default_mode "normal"

      default_layout "default"
      layout_dir "${layoutDir}/layouts"

      // Keybindings
      keybinds clear-defaults=true {

        shared_except "locked" {
          bind "Ctrl Space" {
            SwitchToMode "tmux";
          }
        }

        // One-shot: each action runs, then returns to normal
        tmux {
          bind "Esc" { SwitchToMode "normal"; }

          // Pane navigation
          bind "h" { MoveFocus "Left"; SwitchToMode "normal"; }
          bind "j" { MoveFocus "Down"; SwitchToMode "normal"; }
          bind "k" { MoveFocus "Up"; SwitchToMode "normal"; }
          bind "l" { MoveFocus "Right"; SwitchToMode "normal"; }

          // Cycle panes
          bind "o" { SwitchFocus; SwitchToMode "normal"; }

          // Pane splits
          bind "|" { NewPane "Right"; SwitchToMode "normal"; }
          bind "-" { NewPane "Down"; SwitchToMode "normal"; }

          // Pane resizing
          bind "Ctrl h" { Resize "Left"; SwitchToMode "normal"; }
          bind "Ctrl j" { Resize "Down"; SwitchToMode "normal"; }
          bind "Ctrl k" { Resize "Up"; SwitchToMode "normal"; }
          bind "Ctrl l" { Resize "Right"; SwitchToMode "normal"; }

          // Pane management
          bind "x" { CloseFocus; SwitchToMode "normal"; }
          bind "z" { ToggleFocusFullscreen; SwitchToMode "normal"; }

          // Swap panes
          bind "H" { MovePane "Left"; SwitchToMode "normal"; }
          bind "L" { MovePane "Right"; SwitchToMode "normal"; }

          // Window / tab navigation
          bind "n" { GoToNextTab; SwitchToMode "normal"; }
          bind "p" { GoToPreviousTab; SwitchToMode "normal"; }

          bind "1" { GoToTab 1; SwitchToMode "normal"; }
          bind "2" { GoToTab 2; SwitchToMode "normal"; }
          bind "3" { GoToTab 3; SwitchToMode "normal"; }
          bind "4" { GoToTab 4; SwitchToMode "normal"; }
          bind "5" { GoToTab 5; SwitchToMode "normal"; }
          bind "6" { GoToTab 6; SwitchToMode "normal"; }
          bind "7" { GoToTab 7; SwitchToMode "normal"; }
          bind "8" { GoToTab 8; SwitchToMode "normal"; }
          bind "9" { GoToTab 9; SwitchToMode "normal"; }

          // Tab management
          bind "c" { NewTab; SwitchToMode "normal"; }
          bind "," { SwitchToMode "renametab"; }

          // Session management
          bind "s" {
            LaunchOrFocusPlugin "zellij:session-manager" {
              floating true;
            }
            SwitchToMode "normal";
          }

          bind "d" { Detach; }
          bind "F1" {
              LaunchOrFocusPlugin "file:${monocle}/share/zellij/plugins/monocle.wasm" {
                  floating true
              };
              SwitchToMode "Normal"
          }
          // bind "Alt m" to open monocle on top of the current pane and open any results on top of itself
          bind "Alt m" {
              LaunchPlugin "file:${monocle}/share/zellij/plugins/monocle.wasm" {
                  in_place true
                  kiosk true
              };
              SwitchToMode "Normal"
          }

          // Ghost
          bind "e" {
            LaunchOrFocusPlugin "file:${ghost}/share/zellij/plugins/ghost.wasm" {
              floating true;
              move_to_focused_tab true;

              shell "zsh";
              shell_flag "-ic";
            }
            SwitchToMode "normal";
          }

          // Harpoon
          bind "a" {
            LaunchOrFocusPlugin "file:${harpoon}/share/zellij/plugins/harpoon.wasm" {
              floating true;
              move_to_focused_tab true;
            }
            SwitchToMode "normal";
          }
        }

        // Rename tab
        renametab {
          bind "Esc" { SwitchToMode "normal"; }
          bind "Enter" { SwitchToMode "normal"; }
        }
      }

      // Clipboard
      copy_command "wl-copy"
    '';
  in {
    # Zellij executable with automatic config
    packages.zellij = pkgs.symlinkJoin {
      name = "zellij";

      paths = [
        pkgs.zellij
      ];

      nativeBuildInputs = [
        pkgs.makeWrapper
      ];

      postBuild = ''
        wrapProgram $out/bin/zellij \
          --set EDITOR "${self'.packages.nvim}/bin/nvim" \
          --set VISUAL "${self'.packages.nvim}/bin/nvim" \
          --add-flags "--config ${zellijConfig}"    
      '';
    };

    # Individual plugin packages
    packages.ghost = ghost;
    packages.monocle = monocle;
    packages.harpoon = harpoon;
  };
}
