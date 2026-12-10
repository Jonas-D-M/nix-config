# hosts/darwin/homebrew.nix
# Homebrew: the casks/brews/taps installed via the nix-darwin homebrew module.
{
  config,
  lib,
  userName,
  ...
}:
let
  cfg = config.custom.darwin.homebrew;
in
{
  options.custom.darwin.homebrew = {
    microsoft-office.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to install Microsoft Office bloat via Homebrew casks.";
    };
  };

  config = {
    # nix-homebrew installs and owns the Homebrew prefix declaratively, so a
    # fresh Mac needs no manual `brew` install. autoMigrate adopts an existing
    # /opt/homebrew on the first switch instead of failing.
    nix-homebrew = {
      enable = true;
      user = userName;
      autoMigrate = true;
    };

    homebrew = {
      enable = true;
      taps = [
        {
          # Homebrew 6.0 enables HOMEBREW_REQUIRE_TAP_TRUST by default, which
          # refuses to load formulae from non-official taps during activation.
          # Trusting the tap lets its formulae (krr) install without prompting.
          name = "robusta-dev/homebrew-krr";
          trusted = true;
        }
      ];
      brews = [
        "krr"
      ];
      casks = [
        "wezterm"
        "visual-studio-code"
        "spotify"
        "google-chrome"
        "dbeaver-community"
        {
          name = "microsoft-teams";
          greedy = true;
        }
        "clockify"
        "slack"
        {
          name = "microsoft-outlook";
          greedy = true;
        }
        "font-jetbrains-mono-nerd-font"
        "figma"
        "windows-app"
        "obsidian"
        "chatgpt"
        "claude"
        "bitwarden"
        "copilot-cli"
        "codex-app"
        "teamviewer"
      ]
      ++ lib.optionals cfg.microsoft-office.enable [
        {
          name = "microsoft-excel";
          greedy = true;
        }
        {
          name = "microsoft-word";
          greedy = true;
        }
        {
          name = "microsoft-powerpoint";
          greedy = true;
        }
      ];
      # On every `drb`: refresh definitions (autoUpdate), upgrade outdated
      # casks/brews (upgrade), and remove anything no longer listed (cleanup).
      # Casks marked auto_updates / version :latest are skipped by brew upgrade,
      # so this won't fight apps that update themselves. The Microsoft casks are
      # the exception: they rely on Microsoft AutoUpdate, which isn't installed,
      # so they're marked greedy to let brew upgrade them instead.
      onActivation = {
        autoUpdate = true;
        upgrade = true;
        cleanup = "zap";
      };
    };

    # nix-homebrew relocates the Homebrew repository into the Nix store, so the
    # standard /opt/homebrew/completions/ tree is never populated. That leaves
    # the `_brew` completion in share/zsh/site-functions a dangling symlink
    # (target /opt/homebrew/completions/zsh/_brew is missing), and since that
    # dir is on zsh's fpath, compinit prints "no such file or directory" on
    # every shell start. Prune any broken symlinks from the dir after Homebrew
    # activation; the completion is already non-functional, so nothing is lost.
    system.activationScripts.pruneBrewCompletions.text = ''
      siteFns=/opt/homebrew/share/zsh/site-functions
      if [ -d "$siteFns" ]; then
        find "$siteFns" -maxdepth 1 -type l ! -exec test -e {} \; -print -delete || true
      fi
    '';
  };
}
