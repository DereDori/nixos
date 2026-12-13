# home-manager wired in as a NixOS module (single rebuild manages both).
{username, ...}: {
  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    extraSpecialArgs = {inherit username;};

    users.${username} = {pkgs, ...}: let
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
    in {
      imports = [./obsidian-plugins.nix];

      home.stateVersion = "26.05";

      home.packages = with pkgs; [imv zathura celluloid];

      home.sessionVariables = {
        EDITOR = "nvim";
        VISUAL = "nvim";
      };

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
          ];
        };
      };
    };
  };
}
