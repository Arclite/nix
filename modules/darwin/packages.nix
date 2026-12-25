# Command-line tools, all from nixpkgs (plus a few local packages).
# Installed system-wide into /run/current-system/sw/bin.
# Language toolchains (Swift, Node, Rust, …) are NOT here: mise manages them per project.
{ pkgs, ... }:
{
  environment.systemPackages = with pkgs; [
    # Dotfiles, toolchains, editor
    chezmoi
    mise

    # Search & files
    fzf
    ripgrep
    tree
    rsync

    # Network & downloads
    aria2
    httpie
    websocat
    yt-dlp

    # Media & documents
    ffmpeg
    pandoc
    vips

    # Apple / iOS development
    ipatool
    libimobiledevice
    watchman
    xcbeautify
    (callPackage ../../pkgs/xcode-build-server.nix { })
    (callPackage ../../pkgs/flowdeck.nix { })

    # Other development
    claude-code
    duckdb
    gh
    git-lfs
    git-xet

    # Misc
    powershell
    starship
    wabt
  ];

  # direnv with the zsh hook (in /etc/zshrc) and nix-direnv for `use flake`.
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  # 1Password CLI. Installed to /usr/local/bin/op, which the 1Password app
  # requires for its CLI integration.
  programs._1password.enable = true;
}
