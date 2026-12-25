# Hyprland desktop, display server, audio, and the full home-manager
# desktop config (Waybar, rofi, swaync, hyprlock/hypridle, hyprpaper).
{
  pkgs,
  username,
  ...
}: {
  programs.hyprland.enable = true;
  environment.sessionVariables.NIXOS_OZONE_WL = "1";

  services.displayManager.gdm.enable = true;
  services.displayManager.defaultSession = "hyprland";

  # Duplicated verbatim from modules/desktop.nix: hyprland.nix and
  # desktop.nix are sibling desktop modules (never both imported at once),
  # so this is the only way Hyprland hosts get audio.
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  security.pam.services.hyprlock = {};

  hardware.bluetooth.enable = true;
  hardware.bluetooth.powerOnBoot = true;
  services.blueman.enable = true;

  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    jack.enable = true;
  };

  home-manager.users.${username} = {
    pkgs,
    lib,
    config,
    ...
  }: {
    wayland.windowManager.hyprland = {
      enable = true;
      systemd.enable = true;
      configType = "lua";
      settings = {};
      extraConfig = ''
        -- Hyprland desktop config for ${username}.

        hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })

        hl.config({
          general = {
            gaps_in = 3,
            gaps_out = 6,
            border_size = 1,
            col = {
              active_border = "rgba(5c8a90ee)",
              inactive_border = "rgba(12191aee)",
            },
            layout = "dwindle",
          },
          decoration = {
            rounding = 4,
            rounding_power = 2,
          },
          input = {
            kb_layout = "us",
            kb_options = "caps:escape",
            touchpad = { natural_scroll = false },
            touchdevice = { output = "desc:UGD CD100FH 0x20230914" },
          },
          dwindle = { preserve_split = true },
        })

        local mainMod = "SUPER"

        hl.bind(mainMod .. " + Q", hl.dsp.window.close())
        hl.bind(mainMod .. " + F", hl.dsp.window.fullscreen())
        hl.bind(mainMod .. " + Space", hl.dsp.exec_cmd("rofi -show drun"))
        hl.bind(mainMod .. " + W", hl.dsp.exec_cmd("flatpak run app.zen_browser.zen"))
        hl.bind(mainMod .. " + T", hl.dsp.exec_cmd("ghostty"))
        hl.bind(mainMod .. " + SHIFT + T", hl.dsp.exec_cmd(
          "ghostty --fullscreen=true --command=\"tmux new-session \\; split-window -hbd -l 25%\""
        ))
        hl.bind(mainMod .. " + R", hl.dsp.exec_cmd("flatpak run md.obsidian.Obsidian"))
        hl.bind(mainMod .. " + Y", hl.dsp.exec_cmd("flatpak run com.discordapp.Discord"))
        hl.bind(mainMod .. " + E", hl.dsp.exec_cmd("ghostty -e yazi"))
        hl.bind(mainMod .. " + SHIFT + E", hl.dsp.exec_cmd("ghostty --fullscreen=true -e yazi"))
        hl.bind(mainMod .. " + S", hl.dsp.exec_cmd("grimblast --notify copysave area"))
        hl.bind(mainMod .. " + SHIFT + S", hl.dsp.exec_cmd(
          "pidof wf-recorder && pkill -INT wf-recorder || (mkdir -p ~/Videos && wf-recorder -f ~/Videos/recording-$(date +%Y-%m-%d_%H-%M-%S).mp4)"
        ))
        hl.bind(mainMod .. " + B", hl.dsp.window.float({ action = "toggle" }))
        hl.bind(mainMod .. " + I", hl.dsp.workspace.toggle_special("magic"))
        hl.bind(mainMod .. " + SHIFT + I", hl.dsp.window.move({ workspace = "special:magic" }))
        hl.bind(mainMod .. " + P", hl.dsp.window.pseudo())
        hl.bind(mainMod .. " + J", hl.dsp.layout("togglesplit"))

        for i = 1, 5 do
          hl.bind(mainMod .. " + " .. i, hl.dsp.focus({ workspace = i }))
          hl.bind(mainMod .. " + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
        end

        hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
        hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

        hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
        hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), { locked = true, repeating = true })
        hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true, repeating = true })
        hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"), { locked = true, repeating = true })
        hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"), { locked = true, repeating = true })

        hl.on("hyprland.start", function()
          hl.exec_cmd("nm-applet")
          hl.exec_cmd("blueman-applet")
        end)
      '';
    };

    home.packages = with pkgs; [grimblast wf-recorder networkmanagerapplet brightnessctl];

    services.hyprpaper = {
      enable = true;
      settings = {
        ipc = "off";
        splash = false;
        preload = ["${../dotfiles/wallpaper.jpg}"];
        wallpaper = [
          {
            monitor = "";
            path = "${../dotfiles/wallpaper.jpg}";
          }
        ];
      };
    };

    programs.hyprlock = {
      enable = true;
      settings = {
        general = {
          hide_cursor = true;
          ignore_empty_input = true;
        };
        background = [
          {
            path = "${../dotfiles/wallpaper.jpg}";
            blur_passes = 2;
            blur_size = 6;
          }
        ];
        input-field = [
          {
            size = "250, 50";
            position = "0, -40";
            monitor = "";
            outer_color = "rgb(3f484a)";
            inner_color = "rgb(12191a)";
            font_color = "rgb(dee4e4)";
            placeholder_text = "Password...";
          }
        ];
      };
    };

    services.hypridle = {
      enable = true;
      settings = {
        general = {
          lock_cmd = "pidof hyprlock || hyprlock";
          before_sleep_cmd = "loginctl lock-session";
          after_sleep_cmd = "hyprctl dispatch dpms on";
        };
        listener = [
          {
            timeout = 300;
            on-timeout = "loginctl lock-session";
          }
          {
            timeout = 600;
            on-timeout = "hyprctl dispatch dpms off";
            on-resume = "hyprctl dispatch dpms on";
          }
        ];
      };
    };

    programs.waybar = {
      enable = true;
      systemd.enable = true;
      settings.mainBar = {
        layer = "overlay";
        exclusive = false;
        position = "left";
        width = 44;
        modules-left = ["clock" "hyprland/workspaces"];
        modules-center = [];
        modules-right = ["battery" "network" "bluetooth" "custom/btop"];
        clock = {
          format = "{:%H\n%M}";
          tooltip-format = "{:%A, %d %B %Y}";
        };
        bluetooth = {
          format = "{status}";
          format-disabled = "off";
          format-connected = "{num_connections}";
          tooltip-format = "{controller_alias}\n{controller_address}";
          tooltip-format-connected = "{controller_alias}\n{num_connections} connected\n{device_enumerate}";
          tooltip-format-enumerate-connected = "{device_alias}";
          on-click = "blueman-manager";
        };
        "custom/btop" = {
          format = "btop";
          tooltip = true;
          tooltip-format = "Open btop";
          on-click = "ghostty -e btop";
        };
      };
      style = ''
        * {
          font-family: "Roboto", sans-serif;
          font-size: 12px;
          border: none;
          box-shadow: none;
          outline: none;
        }
        window#waybar { background: transparent; border: none; }

        /* Top card: clock + workspaces fused into one angular black/red block,
           floating over the wallpaper. The two share a border seam instead of
           each having their own, so they read as a single panel. */
        #clock {
          background-image: linear-gradient(135deg, #1a0000, #060607);
          color: #e0d9d9;
          font-weight: bold;
          font-size: 13px;
          padding: 10px 4px 8px 4px;
          margin: 8px 4px 0 4px;
          border: 2px solid #b3261e;
          border-bottom: none;
          border-radius: 2px 16px 0 0;
        }
        #workspaces {
          background-image: linear-gradient(135deg, #1a0000, #060607);
          margin: 0 4px 8px 4px;
          border: 2px solid #b3261e;
          border-top: none;
          border-radius: 0 0 16px 2px;
          padding: 2px 0;
        }
        #workspaces button {
          color: #c98a85;
          padding: 2px 0;
          margin: 1px 4px;
          border: none;
        }
        #workspaces button.active { color: #e0d9d9; }
        #workspaces button:hover { color: #ff6b5e; }

        /* Bottom cluster: plain icons floating on the wallpaper, no card. */
        #battery, #network, #bluetooth, #custom-btop {
          color: #5c8a90;
          padding: 4px 0;
          border: none;
        }
        #battery.warning:not(.charging) { color: #f09b00; }
        #battery.critical:not(.charging) { color: #ff0000; }
      '';
    };

    programs.rofi = {
      enable = true;
      terminal = "${pkgs.ghostty}/bin/ghostty";
      extraConfig = {
        modi = "drun";
        show-icons = true;
      };
      theme = let
        inherit (config.lib.formats.rasi) mkLiteral;
      in {
        "*" = {
          background-color = mkLiteral "#0a0f10";
          text-color = mkLiteral "#5c8a90";
          border-color = mkLiteral "#3f484a";
        };
      };
    };

    services.swaync = {
      enable = true;
      settings = {
        positionX = "left";
        control-center-margin-top = 6;
      };
      style = ''
        .notification, .control-center { background: #0a0f10; color: #5c8a90; }
        .notification-background { border: 1px solid #3f484a; }
      '';
    };
  };
}
