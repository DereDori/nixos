# Hyprland desktop, display server, audio, and the full home-manager
# desktop config (Waybar, rofi, swaync, hyprlock/hypridle, hyprpaper).
{pkgs, username, ...}: {
  programs.hyprland.enable = true;
  environment.sessionVariables.NIXOS_OZONE_WL = "1";

  services.displayManager.gdm.enable = true;
  services.displayManager.defaultSession = "hyprland";

  # Duplicated verbatim from modules/desktop.nix: hyprland.nix and
  # desktop.nix are sibling desktop modules (never both imported at once),
  # so this is the only way Hyprland hosts get audio.
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    jack.enable = true;
  };

  home-manager.users.${username} = {pkgs, lib, ...}: {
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
      '';
    };
  };
}
