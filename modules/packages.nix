# System packages, unfree allowance, and nix-ld (so LazyVim/Mason binaries run).
{
  pkgs,
  inputs,
  username,
  ...
}: {
  nixpkgs.config.allowUnfree = true;

  # Nerd Font glyphs for Waybar's icon-based modules.
  fonts.packages = [pkgs.nerd-fonts.jetbrains-mono];

  # nix-ld provides a standard dynamic linker so prebuilt binaries (e.g. the
  # tools Mason downloads for Neovim) run on NixOS. This is what makes the
  # LazyVim setup "just work" here.
  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [
      stdenv.cc.cc
      zlib
      openssl
    ];
  };

  programs.steam.enable = true;
  services.tailscale.enable = true;
  virtualisation.virtualbox.host.enable = true;
  users.extraGroups.vboxusers.members = [username];

  # Lets the Samsung tablet act as a touch-capable second screen: Weylus
  # streams the display to a browser on the tablet and injects its
  # touch/pen input back as real input events via uinput.
  programs.weylus = {
    enable = true;
    openFirewall = true;
    users = [username];
  };
  hardware.uinput.enable = true;

  environment.systemPackages = with pkgs; [
    # Apps
    ghostty
    tmux
    git
    qbittorrent
    ffmpeg

    # Editor + CLI
    neovim
    fzf
    ripgrep
    xclip
    tree-sitter
    nil # nix language server
    busybox
    yazi
    libreoffice-fresh
    fd
    zoxide
    valgrind
    unzip
    btop
    bluetuith

    blender
    celluloid

    # C / systems programming
    man-pages
    clang
    clang-tools # clangd
    cargo
    gdb
    gcc
    gnumake
    claude-code
    python3

    bundletool

    # Entertainment
    cava
    reaper
    spice
    dragonfly-reverb
    helm
    lsp-plugins
    krita
    (ani-cli.overrideAttrs (old: {
      version = "master-a9d789f";
      src = fetchFromGitHub {
        owner = "pystardust";
        repo = "ani-cli";
        rev = "a9d789ffeabcecb3d0fe0e118ee20ec7cd33c398";
        hash = "sha256-5oEI4qUG0SlKmuRDezt3zLdSsHoMpjhtAacXHREIzpA=";
      };
    }))
  ];
}
