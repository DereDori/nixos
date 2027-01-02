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

  # powerOnBoot only tells bluetoothd to power the adapter on - it can't
  # override a soft rfkill block. systemd-rfkill restores a saved
  # blocked/unblocked state before bluetooth.service starts, so once the
  # radio gets soft-blocked (e.g. a stray Fn-key toggle) it silently stays
  # off on every subsequent boot even with powerOnBoot set. Force-unblock it
  # before bluetoothd starts so this can't get stuck again.
  systemd.services.bluetooth.serviceConfig.ExecStartPre = "${pkgs.util-linux}/bin/rfkill unblock bluetooth";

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
  }: let
    # hl.workspace_rule's `default = true` only sets TABLET's preferred
    # workspace - it doesn't stop Hyprland from also grabbing the next free
    # workspace number for TABLET the instant the headless output is created
    # (observed stealing 2, then later 4, depending on what's already open on
    # eDP-1 at that moment), silently landing one of the SUPER+1..5 slots on
    # an output nothing displays. Read back whatever TABLET actually grabbed,
    # hand it back to eDP-1, then force TABLET onto workspace 6.
    tabletWorkspaceFixup = pkgs.writeShellScript "hypr-tablet-workspace-fixup" ''
      stolen=$(hyprctl monitors | awk '/^Monitor TABLET/{f=1} f&&/active workspace/{print $3; exit}')
      if [ -n "$stolen" ] && [ "$stolen" != "6" ]; then
        hyprctl dispatch "hl.dsp.workspace.move({ workspace = \"$stolen\", monitor = \"eDP-1\" })"
      fi
      hyprctl dispatch "hl.dsp.focus({ monitor = \"TABLET\" })"
      hyprctl dispatch "hl.dsp.focus({ workspace = 6 })"
      hyprctl dispatch "hl.dsp.focus({ monitor = \"eDP-1\" })"
    '';

    # hyprsunset's IPC only exposes temperature/gamma/identity - there's no
    # built-in toggle - so this tracks on/off state itself via a runtime
    # file and flips between a warm filter and identity (no filter).
    bluelightToggle = pkgs.writeShellScript "hypr-bluelight-toggle" ''
      state="''${XDG_RUNTIME_DIR:-/tmp}/hypr-bluelight-on"
      if [ -e "$state" ]; then
        hyprctl hyprsunset identity
        rm -f "$state"
      else
        hyprctl hyprsunset temperature 4000
        touch "$state"
      fi
    '';
  in {
    wayland.windowManager.hyprland = {
      enable = true;
      systemd.enable = true;
      configType = "lua";
      settings = {};
      extraConfig = ''
        -- Hyprland desktop config for ${username}.

        -- home.pointerCursor only exports XCURSOR_THEME/XCURSOR_SIZE (it
        -- doesn't know about this module's Lua configType), so hyprcursor
        -- needs its own env vars set explicitly here.
        hl.env("HYPRCURSOR_THEME", "Bibata-Modern-Classic")
        hl.env("HYPRCURSOR_SIZE", "24")

        hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1.0 })
        -- Headless output for the Samsung tablet second screen (see
        -- hyprland.start below, which creates it on every launch). Declared
        -- ahead of time so the rule applies as soon as it exists.
        hl.monitor({ output = "TABLET", mode = "1920x1080@60", position = "auto-right", scale = 1.0 })
        -- Without this, Hyprland auto-assigns TABLET the next free
        -- workspace number (2, by monitor-creation order) as its default -
        -- silently stealing one of the SUPER+1..5 slots below onto a
        -- headless output nothing displays, so that hotkey looks dead.
        -- Pin TABLET's default workspace outside that range instead.
        hl.workspace_rule({ workspace = "6", monitor = "TABLET", default = true })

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
        hl.bind(mainMod .. " + SHIFT + Y", hl.dsp.exec_cmd("flatpak run org.signal.Signal"))
        hl.bind(mainMod .. " + ALT + Y", hl.dsp.exec_cmd("flatpak run org.chromium.Chromium --app=https://www.instagram.com"))
        hl.bind(mainMod .. " + CTRL + Y", hl.dsp.exec_cmd("flatpak run org.chromium.Chromium --app=https://web.whatsapp.com"))
        hl.bind(mainMod .. " + E", hl.dsp.exec_cmd("ghostty -e yazi"))
        hl.bind(mainMod .. " + SHIFT + E", hl.dsp.exec_cmd("ghostty --fullscreen=true -e yazi"))
        hl.bind(mainMod .. " + S", hl.dsp.exec_cmd("grimblast --notify copysave area"))
        hl.bind(mainMod .. " + SHIFT + S", hl.dsp.exec_cmd(
          "pidof wf-recorder && pkill -INT wf-recorder || (mkdir -p ~/Videos && wf-recorder -f ~/Videos/recording-$(date +%Y-%m-%d_%H-%M-%S).mp4)"
        ))
        hl.bind(mainMod .. " + SHIFT + BackSpace", hl.dsp.exec_cmd("pkill -SIGUSR1 waybar"))
        hl.bind(mainMod .. " + B", hl.dsp.window.float({ action = "toggle" }))
        hl.bind(mainMod .. " + I", hl.dsp.workspace.toggle_special("magic"))
        hl.bind(mainMod .. " + SHIFT + I", hl.dsp.window.move({ workspace = "special:magic" }))
        hl.bind(mainMod .. " + P", hl.dsp.window.pseudo())
        hl.bind(mainMod .. " + J", hl.dsp.layout("togglesplit"))
        hl.bind(mainMod .. " + O", hl.dsp.layout("swapsplit"))
        hl.bind(mainMod .. " + U", hl.dsp.window.cycle_next())
        hl.bind(mainMod .. " + N", hl.dsp.exec_cmd("${bluelightToggle}"))

        hl.bind(mainMod .. " + left", hl.dsp.focus({ direction = "left" }))
        hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
        hl.bind(mainMod .. " + up", hl.dsp.focus({ direction = "up" }))
        hl.bind(mainMod .. " + down", hl.dsp.focus({ direction = "down" }))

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
          hl.exec_cmd("hyprctl output create headless TABLET")
          hl.exec_cmd("${tabletWorkspaceFixup}")
          hl.exec_cmd("nm-applet")
          hl.exec_cmd("blueman-applet")
          -- No compositor-independent polkit agent runs by default under
          -- Hyprland, so any action needing polkit authorization (fprintd
          -- self-enroll, GUI privilege escalation, etc.) is refused outright
          -- instead of prompting. Full path: the package only ships a
          -- libexec/ binary, not bin/, so it's never on $PATH.
          hl.exec_cmd("${pkgs.hyprpolkitagent}/libexec/hyprpolkitagent")
          -- wl-copy only serves a clipboard offer while its own process
          -- lives; grimblast's copy exits right after the screenshot, so
          -- without a persistent holder the clipboard goes empty almost
          -- immediately. This re-owns whatever was last copied and keeps
          -- serving it after the originating process is gone.
          hl.exec_cmd("wl-clip-persist --clipboard regular")
        end)
      '';
    };

    # wl-clipboard (wl-paste/wl-copy) isn't pulled in by grimblast or
    # wl-clip-persist on its own, but CLI tools that read pasted image data
    # off the Wayland clipboard (e.g. Claude Code) shell out to wl-paste -
    # without it they silently find nothing to paste, even though the
    # screenshot file itself saved fine.
    home.packages = with pkgs; [grimblast wf-recorder networkmanagerapplet brightnessctl wl-clip-persist wl-clipboard hyprpolkitagent];

    home.pointerCursor = {
      package = pkgs.bibata-cursors;
      name = "Bibata-Modern-Classic";
      size = 24;
      gtk.enable = true;
      x11.enable = true;
    };

    services.hyprsunset = {
      enable = true;
      extraArgs = ["--identity"];
    };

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
        # hyprlock won't even start a PAM attempt on an empty password field
        # (ignore_empty_input above), so fingerprint-only unlock needs its
        # own dedicated path instead of riding the password auth flow.
        auth = {
          fingerprint = {
            enabled = true;
            ready_message = "Scan fingerprint to unlock";
            present_message = "Scanning...";
            retry_delay = 250;
          };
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
        # Waybar's default inter-module gap (4px) isn't covered by any of our
        # module backgrounds, so each gap let the transparent window show
        # whatever was behind the bar - breaking the fused-card look and,
        # depending on what's behind, looking like a stray misaligned mark.
        spacing = 0;
        modules-left = ["clock" "hyprland/workspaces"];
        modules-center = [];
        modules-right = ["battery" "network" "bluetooth" "custom/btop"];
        clock = {
          format = "{:%H\n%M}";
          tooltip-format = "{:%A, %d %B %Y}";
        };
        battery = {
          format = "{icon}";
          format-charging = "";
          format-icons = ["" "" "" "" ""];
          tooltip-format = "{capacity}%";
        };
        network = {
          interface = "wlp1s0";
          format-wifi = "";
          format-disconnected = "";
          tooltip-format = "{signalStrength}% - {ifname}: {ipaddr}";
          tooltip-format-disconnected = "disconnected";
          on-click = "ghostty -e nmtui";
        };
        bluetooth = {
          format = "";
          format-disabled = "";
          format-connected = " {num_connections}";
          tooltip-format = "{controller_alias}\n{controller_address}";
          tooltip-format-connected = "{controller_alias}\n{num_connections} connected\n{device_enumerate}";
          tooltip-format-enumerate-connected = "{device_alias}";
          on-click = "ghostty -e bluetuith";
        };
        "custom/btop" = {
          format = "";
          tooltip = true;
          tooltip-format = "Open btop";
          on-click = "ghostty -e btop";
        };
      };
      style = ''
        @define-color beige_accent #c9b385;
        @define-color beige_bright #e4d4ab;
        @define-color beige_dim #9c8f74;
        @define-color card_bg_a rgba(28, 23, 18, 0.75);
        @define-color card_bg_b rgba(10, 8, 6, 0.75);

        * {
          font-family: "Roboto", "JetBrainsMono Nerd Font", sans-serif;
          font-size: 12px;
          border: none;
          box-shadow: none;
          outline: none;
        }
        window#waybar { background: transparent; border: none; }

        /* Top card: clock + workspaces fused into one block, pressed flush
           into the screen's top-left corner. No border on the top/left
           edges (they're already the screen edge) - only right and bottom,
           which is where the card actually meets open wallpaper. */
        #clock {
          background-image: linear-gradient(135deg, @card_bg_a, @card_bg_b);
          color: @beige_bright;
          font-weight: bold;
          font-size: 13px;
          padding: 10px 4px 8px 4px;
          margin: 0;
          border-right: 2px solid @beige_accent;
        }
        #workspaces {
          background-image: linear-gradient(135deg, @card_bg_a, @card_bg_b);
          margin: 0;
          border-right: 2px solid @beige_accent;
          border-bottom: 2px solid @beige_accent;
          border-bottom-right-radius: 14px;
          padding: 2px 0;
        }
        #workspaces button {
          color: @beige_dim;
          padding: 2px 0;
          margin: 1px 4px;
          border: none;
        }
        #workspaces button.active { color: @beige_bright; }
        #workspaces button:hover { color: @beige_accent; }

        /* Bottom card: battery/network/bluetooth/btop fused the same way,
           pressed flush into the screen's bottom-left corner. Border only
           on the right (and top, on the first module, since that's the
           free corner facing the empty middle of the bar). */
        #battery, #network, #bluetooth, #custom-btop {
          background-image: linear-gradient(135deg, @card_bg_a, @card_bg_b);
          color: @beige_bright;
          padding: 6px 4px;
          margin: 0;
          min-width: 20px;
          border-right: 2px solid @beige_accent;
        }
        /* Each Nerd Font glyph's ink sits at a different spot within its own
           advance box (measured from an actual screenshot, not guessed) -
           the bolt, wifi fan, and btop glyphs all draw right-of-centre by a
           different amount, while the bluetooth glyph (a symmetric circle)
           was already dead-centre. Padding is nudged left/right per glyph
           to compensate; the left+right sum is intentionally not fixed. */
        #battery {
          border-top: 2px solid @beige_accent;
          border-top-right-radius: 14px;
          padding-left: 2px;
          padding-right: 6px;
        }
        #network {
          padding-left: 1px;
          padding-right: 7px;
        }
        #custom-btop {
          padding-left: 3px;
          padding-right: 5px;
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
