# Host identity and hardware quirks specific to this machine (HP laptop).
{...}: {
  imports = [../hardware/hp.nix];

  networking.hostName = "hp";

  # Fingerprint reader (06cb:00df, Synaptics FS7604) - natively supported by
  # libfprint's built-in Synaptics driver. GDM and sudo pick up fprintAuth
  # automatically once this is enabled (both default to services.fprintd.enable);
  # same for hyprlock's PAM stub in modules/hyprland.nix.
  services.fprintd.enable = true;

  boot.extraModprobeConfig = ''
    options snd-hda-intel model=17aa:2288
  '';

  # Fix Elan touchpad/TrackPoint interval lag introduced by a BIOS/EC firmware
  # update (applied via Fedora's fwupd; persists in hardware, so it lags on any
  # OS). Both internal pointers share I2C client 0-0015 on the shared i801
  # SMBus that the EC also polls; the firmware change made that path stutter.
  # This forces the touchpad to stay in PS/2 mode instead of upgrading to SMBus,
  # bypassing the contended bus. A Bluetooth mouse is unaffected (separate USB
  # radio). Trade-off: PS/2 mode drops some high-res multitouch gestures.
  boot.kernelParams = ["psmouse.elantech_smbus=0"];

  # XP-Pen Artist 10 (2nd Gen) pen display: its touch digitizer (28bd:094d)
  # enumerates as a plain libinput touchscreen with no output assigned, so
  # Mutter defaulted to mapping it across the whole combined virtual desktop
  # (eDP-1 + HDMI-1), landing touches on the laptop screen instead of the
  # tablet's own. GNOME's per-device touchscreen-to-output mapping fixes this
  # properly (unlike a udev LIBINPUT_CALIBRATION_MATRIX, which only shrinks
  # the device's own coordinate range and still needs Mutter's own output
  # mapping on top - stacking both double-shrinks the usable area). "UGD" /
  # "CD100FH" / "0x20230914" are the XP-Pen panel's EDID vendor/product/serial
  # for the monitor it's currently plugged into as HDMI-1 (via `xrandr`).
  programs.dconf.profiles.user.databases = [
    {
      settings."org/gnome/desktop/peripherals/touchscreens/28bd:094d" = {
        output = ["UGD" "CD100FH" "0x20230914"];
      };
    }
  ];
}
