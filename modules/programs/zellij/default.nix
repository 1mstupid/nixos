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
              format_right "{pipe_nvim_status} {command_git_branch} {datetime}"

              border_enabled "false"

              // Minimalist mode indicators (no backgrounds, just crisp icons + colored text)
              mode_normal   "#[fg=#89B4FA,bold]  NORMAL "
              mode_tmux     "#[fg=#fab387,bold]  TMUX "

              // Clean text-only tabs with subtle dot indicators
              tab_normal    "#[fg=#6c7086] ○ {name} "
              tab_active    "#[fg=#a6e3a1,bold] ● {name} "

              // Neovim Pipe status widget integration
              pipe_nvim_status_format "#[fg=#a6e3a1,bold]{output}"
              pipe_nvim_status_rendermode "dynamic"

              command_git_branch_command "git rev-parse --abbrev-ref HEAD"
              command_git_branch_format "#[fg=#89b4fa]  {stdout} "
              command_git_branch_interval "10"
              command_git_branch_rendermode "static"
              command_git_branch_cwd "{focused_pane_cwd}"
            }
          }

          children
        }
      }
    '';
    # Zellij configuration

    zellijConfig = pkgs.writeText "config.kdl" ''
      // general
      scrollback_editor "nvim"
      show_startup_tips false

      // dynamic external theme
      theme_dir "/home/waltz/.local/state/zellij/theme"
      pane_frame_style "full"
      theme "zellij"
      support_kitty_keyboard_protocol true
      // appearance
      ui {
          pane_frames {
              rounded_corners true
              hide_session_name true
              border_style "single"
              border_top "single"
              border_right "single"
              border_bottom "single"
              border_left "single"
              border_rounded_corners true
              floating_border_style "double"
              floating_border_top "double"
              floating_border_right "double"
              floating_border_bottom "double"
              floating_border_left "double"
              floating_border_rounded_corners true
          }
      }


      // zellij desktop terminal settings
      terminal {
          font "maple mono nl nf"
          font_size 12
          line_height 1.1
          padding 14
          opacity 0.97
          blur true
          cursor_style "bar"
      }

      pane_frames true
      mouse_mode false
      copy_on_select true
      scroll_buffer_size 10000
      default_mode "normal"

      default_layout "default"
      layout_dir "${layoutDir}/layouts"

      // Keybindings
      keybinds clear-defaults=true {

          // Global bindings
          shared_except "locked" {
              bind "Ctrl Space" {
                  SwitchToMode "tmux"
              }
          }
          shared_except "locked" {
              bind "Ctrl g" { SwitchToMode "locked"; }
              bind "Ctrl Space" { SwitchToMode "tmux"; }
          }
          locked {
              bind "Ctrl g" { SwitchToMode "normal"; }
          }

          // Vim navigation plugin
          // Exclude tmux mode to avoid conflicts with its resize bindings.
          shared_except "locked" "tmux" {
              bind "Ctrl h" {
                  MessagePlugin "https://github.com/hiasr/vim-zellij-navigator/releases/download/0.3.0/vim-zellij-navigator.wasm" {
                      name "move_focus_or_tab"
                      payload "left"
                      move_mod "ctrl"
                      use_arrow_keys "false"
                  }
              }

              bind "Ctrl j" {
                  MessagePlugin "https://github.com/hiasr/vim-zellij-navigator/releases/download/0.3.0/vim-zellij-navigator.wasm" {
                      name "move_focus"
                      payload "down"
                      move_mod "ctrl"
                      use_arrow_keys "false"
                  }
              }

              bind "Ctrl k" {
                  MessagePlugin "https://github.com/hiasr/vim-zellij-navigator/releases/download/0.3.0/vim-zellij-navigator.wasm" {
                      name "move_focus"
                      payload "up"
                      move_mod "ctrl"
                      use_arrow_keys "false"
                  }
              }

              bind "Ctrl l" {
                  MessagePlugin "https://github.com/hiasr/vim-zellij-navigator/releases/download/0.3.0/vim-zellij-navigator.wasm" {
                      name "move_focus_or_tab"
                      payload "right"
                      move_mod "ctrl"
                      use_arrow_keys "false"
                  }
              }

              // Pane resizing through vim-zellij-navigator
              bind "Alt h" {
                  MessagePlugin "https://github.com/hiasr/vim-zellij-navigator/releases/download/0.3.0/vim-zellij-navigator.wasm" {
                      name "resize"
                      payload "left"
                      resize_mod "alt"
                  }
              }

              bind "Alt j" {
                  MessagePlugin "https://github.com/hiasr/vim-zellij-navigator/releases/download/0.3.0/vim-zellij-navigator.wasm" {
                      name "resize"
                      payload "down"
                      resize_mod "alt"
                  }
              }

              bind "Alt k" {
                  MessagePlugin "https://github.com/hiasr/vim-zellij-navigator/releases/download/0.3.0/vim-zellij-navigator.wasm" {
                      name "resize"
                      payload "up"
                      resize_mod "alt"
                  }
              }

              bind "Alt l" {
                  MessagePlugin "https://github.com/hiasr/vim-zellij-navigator/releases/download/0.3.0/vim-zellij-navigator.wasm" {
                      name "resize"
                      payload "right"
                      resize_mod "alt"
                  }
              }
          }

          // Tmux-style mode
          tmux {
              bind "Esc" {
                  SwitchToMode "normal"
              }

              // Pane navigation
              bind "h" {
                  MoveFocus "Left"
                  SwitchToMode "normal"
              }
              bind "j" {
                  MoveFocus "Down"
                  SwitchToMode "normal"
              }
              bind "k" {
                  MoveFocus "Up"
                  SwitchToMode "normal"
              }
              bind "l" {
                  MoveFocus "Right"
                  SwitchToMode "normal"
              }

              // Cycle panes
              bind "o" {
                  SwitchFocus
                  SwitchToMode "normal"
              }

              // Pane splits
              bind "|" {
                  NewPane "Right"
                  SwitchToMode "normal"
              }
              bind "-" {
                  NewPane "Down"
                  SwitchToMode "normal"
              }

              // Pane resizing
              bind "Ctrl h" {
                  Resize "Left"
                  SwitchToMode "normal"
              }
              bind "Ctrl j" {
                  Resize "Down"
                  SwitchToMode "normal"
              }
              bind "Ctrl k" {
                  Resize "Up"
                  SwitchToMode "normal"
              }
              bind "Ctrl l" {
                  Resize "Right"
                  SwitchToMode "normal"
              }

              // Pane management
              bind "x" {
                  CloseFocus
                  SwitchToMode "normal"
              }
              bind "z" {
                  ToggleFocusFullscreen
                  SwitchToMode "normal"
              }

              // Swap panes
              bind "H" {
                  MovePane "Left"
                  SwitchToMode "normal"
              }
              bind "L" {
                  MovePane "Right"
                  SwitchToMode "normal"
              }

              // Tab navigation
              bind "n" {
                  GoToNextTab
                  SwitchToMode "normal"
              }
              bind "p" {
                  GoToPreviousTab
                  SwitchToMode "normal"
              }

              // Direct tab selection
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
              bind "c" {
                  NewTab
                  SwitchToMode "normal"
              }
              bind "," {
                  SwitchToMode "renametab"
              }

              // Session management
              bind "s" {
                  LaunchOrFocusPlugin "zellij:session-manager" {
                      floating true
                  }
                  SwitchToMode "normal"
              }

              bind "d" {
                  Detach
              }

              // Ghost
            bind "e" {
                LaunchOrFocusPlugin "file:${ghost}/share/zellij/plugins/ghost.wasm" {
                    floating true

                    // Ghost config 
                    shell "zsh"      // required ("bash", "fish", "zsh")
                    shell_flag "-ic" // required ("-ic",  "-c",    "-ic")

                    // optional config
                    // ghost_launcher "GhostLauncher" // name of the Ghost launcher pane (default GhostLauncher)
                    // debug false                    // display debug info, config, parse command etc
                    // embedded false                 // spawned command pane will be embedded instead of floating pane


                    // NOTE: using 'r#"' and '"#' rust like multi string delimeter
                    global_completion r#"
                      rebuild

          
                    "#
                }
            }

              // Harpoon
              bind "a" {
                  LaunchOrFocusPlugin "file:${harpoon}/share/zellij/plugins/harpoon.wasm" {
                      floating true
                      move_to_focused_tab true
                  }
                  SwitchToMode "normal"
              }
          }

          // Rename tab
          renametab {
              bind "Esc" {
                  UndoRenameTab
                  SwitchToMode "normal"
              }

              bind "Enter" {
                  SwitchToMode "normal"
              }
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
    packages.harpoon = harpoon;
  };
}
