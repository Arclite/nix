# GUI apps: nixpkgs first, Homebrew casks where the nixpkgs version doesn't
# fit (self-updaters, browsers, apps with helpers/drivers), Mac App Store last.
#
# Homebrew itself is installed and pinned by nix-homebrew; don't run `brew`
# by hand. Anything not listed here is uninstalled on the next rebuild.
{ config, inputs, pkgs, ... }:
{
  # --- nixpkgs GUI apps (copied into /Applications/Nix Apps) -------------
  environment.systemPackages = with pkgs; [
    emacs-macport # also provides the `emacs` / `emacsclient` CLIs
    ghostty-bin # signed upstream build; nixpkgs `ghostty` is Linux-only
  ];

  # --- Homebrew installation (nix-homebrew) ------------------------------
  nix-homebrew = {
    enable = true;
    user = config.system.primaryUser;
    # Taps are flake inputs, so their versions come from flake.lock.
    taps = {
      "homebrew/homebrew-core" = inputs.homebrew-core;
      "homebrew/homebrew-cask" = inputs.homebrew-cask;
    };
    # No `brew tap` by hand; taps only change via flake.nix.
    mutableTaps = false;
  };

  # --- What Homebrew installs (nix-darwin `homebrew.*`) -------------------
  homebrew = {
    enable = true;
    taps = builtins.attrNames config.nix-homebrew.taps;

    onActivation = {
      # Remove any formula/cask not declared here. "uninstall" leaves app
      # data in place; "zap" would delete it too (e.g. Steam libraries).
      cleanup = "uninstall";
      # Taps are pinned by flake.lock, so there's nothing to auto-update.
      autoUpdate = false;
      # After `nix flake update`, a rebuild upgrades casks to the newly
      # pinned versions. Apps that update themselves are left to do so
      # (greedyCasks is off).
      upgrade = true;
    };

    # Manual `brew` commands shouldn't update Homebrew behind the flake's back.
    global.autoUpdate = false;

    casks = [
      # Security & system
      "1password"
      "airbuddy"
      "daisydisk"
      "loopback"
      "raycast"
      "tailscale-app"
      "the-unarchiver"

      # Browsers & communication
      "thebrowsercompany-dia"
      "discord"
      "slack"

      # Productivity & writing
      "copilot-money"
      "craft"
      "calibre"

      # Development
      "claude"
      "dash"
      "grok-bot"
      "hex-fiend"
      "proxyman"
      "rex-app"
      "sidequest"
      "sf-symbols"
      "wwdc"
      "zed"

      # Design & media
      "acorn"
      "rocket"
      "sketch"
      "vlc"

      # Fonts
      "font-new-york"
    ];

    # Keep this list tiny: apps removed from it are NOT uninstalled.
    # Requires being signed in to the App Store.
    masApps = {
      "Developer" = 640199958;
      "Fantastical" = 975937182;
      "TestFlight" = 899247664;
    };
  };
}
