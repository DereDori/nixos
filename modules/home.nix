# home-manager wired in as a NixOS module (single rebuild manages both).
{username, ...}: {
  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    extraSpecialArgs = {inherit username;};

    users.${username} = {
      pkgs,
      lib,
      config,
      ...
    }: let
      # Claude Code skills, pinned. To pick up new/updated skills: bump the
      # commit in the url and refetch the hash with
      # `nix-prefetch-url --unpack <url>`.
      superpowersSkills = builtins.fetchTarball {
        url = "https://github.com/obra/superpowers/archive/522986dabe61efd8bee711a6ffe30df679cf6195.tar.gz";
        sha256 = "08sx49im3bbz5hb0i9fpji7y8b1rrmpsml2m9zr65f9d2jbx035q";
      };
      impeccableSkill = builtins.fetchTarball {
        url = "https://github.com/pbakaus/impeccable/archive/6a5c946804d4429fbc04662917b5f1d1cd276be9.tar.gz";
        sha256 = "1j95b428l1lrs9c4b3dgvgcv1hkxdsra12ymn2id970vxcl9a050";
      };

      # --- yabridge (Windows VST2/VST3/CLAP in REAPER via Wine) ---
      homeDir = config.home.homeDirectory;

      # useUserPackages = true means home.packages lands under
      # /etc/profiles/per-user/<user>, NOT ~/.nix-profile. Search both
      # (plus the system profile) so native Linux plugins are found no
      # matter how they were installed.
      userProfile = "/etc/profiles/per-user/${username}";
      systemProfile = "/run/current-system/sw";
      nixProfile = "${homeDir}/.nix-profile";
      profilePluginPath = dir:
        lib.concatStringsSep ":" [
          "${userProfile}/lib/${dir}"
          "${systemProfile}/lib/${dir}"
          "${nixProfile}/lib/${dir}"
        ];

      # Where yabridge writes its Linux-side shim plugins after
      # `yabridgectl sync`.
      yabridgeVst2 = "${homeDir}/.vst/yabridge";
      yabridgeVst3 = "${homeDir}/.vst3/yabridge";
      yabridgeClap = "${homeDir}/.clap/yabridge";

      # Default yabridgectl config: point it at the standard install
      # locations Windows VST/VST3/CLAP installers use inside the Wine
      # prefix created by `winecfg` (~/.wine). yabridgectl rewrites this
      # file itself on `add`/`set`/`sync`, so this is only a seed (see
      # home.activation.yabridgectlConfig below), not the live source of
      # truth.
      yabridgectlConfigSeed = pkgs.writeText "yabridgectl-config.toml" ''
        plugin_dirs = [
          "${homeDir}/.wine/drive_c/Program Files/Common Files/VST3",
          "${homeDir}/.wine/drive_c/Program Files/Steinberg/VstPlugins",
          "${homeDir}/.wine/drive_c/Program Files/Common Files/CLAP",
        ]
        vst2_location = "centralized"
        no_verify = false
        blacklist = []
      '';
    in {
      imports = [./obsidian-plugins.nix];

      home.stateVersion = "26.05";

      home.packages = with pkgs; [
        imv
        zathura
        celluloid

        # yabridge: run Windows VST2/VST3/CLAP plugins in REAPER via Wine.
        yabridge
        yabridgectl
        # The exact Wine build yabridge is patched against and tests with
        # (its binaries hard-code this path) -- using a different Wine
        # risks host/bridge version mismatches.
        wineWow64Packages.yabridge
      ];

      home.sessionVariables = {
        EDITOR = "nvim";
        VISUAL = "nvim";
      };

      # Plugin search paths for audio hosts (REAPER has its own plugin-path
      # setting in Preferences and ignores these, but other hosts/tools
      # respect them). systemd.user.sessionVariables (rather than
      # home.sessionVariables) so GUI-launched apps pick them up too --
      # takes a logout/login or reboot to apply.
      systemd.user.sessionVariables = {
        LV2_PATH = profilePluginPath "lv2";
        LADSPA_PATH = profilePluginPath "ladspa";
        VST_PATH = "${yabridgeVst2}:${profilePluginPath "vst"}:${homeDir}/Music/.vst";
        LXVST_PATH = "${yabridgeVst2}:${profilePluginPath "vst"}:${homeDir}/Music/.vst";
        VST3_PATH = "${yabridgeVst3}:${profilePluginPath "vst3"}:${homeDir}/Music/.vst3";
        CLAP_PATH = "${yabridgeClap}:${profilePluginPath "clap"}:${homeDir}/.clap";
      };

      # Seed yabridgectl's config.toml once. It can't be a normal
      # home.file (-> read-only Nix store symlink): yabridgectl rewrites
      # the whole file on `add`/`set`/`sync`, which would fail against a
      # read-only symlink. Writing it only when absent means yabridgectl
      # fully owns the file from then on; rebuilds never touch it again.
      home.activation.yabridgectlConfig = lib.hm.dag.entryAfter ["writeBoundary"] ''
        configFile="${homeDir}/.config/yabridgectl/config.toml"
        if [[ ! -e "$configFile" ]]; then
          run mkdir -p "$(dirname "$configFile")"
          run cp ${yabridgectlConfigSeed} "$configFile"
          run chmod u+w "$configFile"
        fi
      '';

      # Dotfiles. Paths are relative to THIS file (modules/), hence ../dotfiles.
      home.file = {
        ".config/tmux/tmux.conf".source = ../dotfiles/tmux.conf;
        ".config/ghostty/config".source = ../dotfiles/ghostty;
        ".bashrc".source = ../dotfiles/bashrc;
        ".bash_profile".source = ../dotfiles/bash_profile;
        ".config/gdb/gdbinit".source = ../dotfiles/gdbinit;
        ".config/nvim" = {
          source = ../dotfiles/nvim;
          recursive = true;
        };

        # Selected Claude Code skills.
        ".claude/skills/brainstorming".source = "${superpowersSkills}/skills/brainstorming";
        ".claude/skills/diagnosing-superpowers".source = "${superpowersSkills}/skills/diagnosing-superpowers";
        ".claude/skills/dispatching-parallel-agents".source = "${superpowersSkills}/skills/dispatching-parallel-agents";
        ".claude/skills/executing-plans".source = "${superpowersSkills}/skills/executing-plans";
        ".claude/skills/finishing-a-development-branch".source = "${superpowersSkills}/skills/finishing-a-development-branch";
        ".claude/skills/receiving-code-review".source = "${superpowersSkills}/skills/receiving-code-review";
        ".claude/skills/requesting-code-review".source = "${superpowersSkills}/skills/requesting-code-review";
        ".claude/skills/subagent-driven-development".source = "${superpowersSkills}/skills/subagent-driven-development";
        ".claude/skills/systematic-debugging".source = "${superpowersSkills}/skills/systematic-debugging";
        ".claude/skills/test-driven-development".source = "${superpowersSkills}/skills/test-driven-development";
        ".claude/skills/using-git-worktrees".source = "${superpowersSkills}/skills/using-git-worktrees";
        ".claude/skills/using-superpowers".source = "${superpowersSkills}/skills/using-superpowers";
        ".claude/skills/verification-before-completion".source = "${superpowersSkills}/skills/verification-before-completion";
        ".claude/skills/writing-plans".source = "${superpowersSkills}/skills/writing-plans";
        ".claude/skills/writing-skills".source = "${superpowersSkills}/skills/writing-skills";
        ".claude/skills/frontend-design".source = "${impeccableSkill}/plugin/skills/impeccable";
      };

      # direnv + nix-direnv: entering a project folder with an .envrc
      # (`use flake`) auto-loads its devshell. The shell hook itself is added
      # in dotfiles/bashrc (since .bashrc is a managed static file).
      programs.direnv = {
        enable = true;
        nix-direnv.enable = true;
      };

      # Open files/folders with nvim instead of yazi's nano fallback.
      programs.yazi = {
        enable = true;
        settings = {
          opener = {
            edit = [
              {run = ''nvim "$@"''; block = true; for = "unix";}
            ];
            image = [
              {run = ''imv "$@"''; orphan = true; for = "unix";}
            ];
            pdf = [
              {run = ''zathura "$@"''; orphan = true; for = "unix";}
            ];
            video = [
              {run = ''celluloid "$@"''; orphan = true; for = "unix";}
            ];
          };
          open.rules = [
            {url = "*/"; use = "edit";}
            {mime = "text/*"; use = "edit";}
            {mime = "application/json"; use = "edit";}
            {mime = "application/x-shellscript"; use = "edit";}
            {mime = "image/*"; use = "image";}
            {mime = "application/pdf"; use = "pdf";}
            {mime = "video/*"; use = "video";}
            {mime = "audio/*"; use = "video";}
          ];
        };
      };
    };
  };
}
