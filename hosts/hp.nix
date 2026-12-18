# Host identity and hardware quirks specific to this machine (HP laptop).
{...}: {
  imports = [../hardware/hp.nix];

  networking.hostName = "hp";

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

  services.udev.extraRules = ''
    # XP-Pen Artist 10 (2nd Gen) pen display (28bd:094d): its pen interface
    # reports as a generic absolute "mouse" (no BTN_STYLUS/BTN_TOOL_PEN), so
    # udev/libinput never classify it as a tablet or touchscreen, and Mutter
    # has no per-output mapping to apply - its coordinate range gets stretched
    # across the whole virtual desktop (eDP-1 0,0 1920x1080 + HDMI-1 1920,0
    # 1920x1080 = 3840x1080), landing touches on the laptop screen instead of
    # its own. Pin it to the right half (HDMI-1) via a calibration matrix.
    # NOTE: hardcoded to the current monitor arrangement - if the physical
    # layout or which output the tablet is plugged into changes, recompute
    # this matrix (see xrandr output positions).
    SUBSYSTEM=="input", ATTRS{idVendor}=="28bd", ATTRS{idProduct}=="094d", ENV{LIBINPUT_CALIBRATION_MATRIX}="0.5 0 0.5 0 1 0"
  '';
}
