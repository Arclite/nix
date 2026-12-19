# Settings every Mac shares that don't fit a more specific module.
{ ... }:
{
  # Determinate Nix owns the Nix install, nix.conf and garbage collection.
  # This also forces `nix.enable = false` (nix-darwin stops managing Nix).
  # Do not add `nix.gc` or any other GC job.
  determinateNix.enable = true;

  # Some packages (e.g. the 1Password CLI) are unfree.
  nixpkgs.config.allowUnfree = true;

  # zsh stays the login shell. This writes /etc/zshrc (adds Nix to PATH etc.);
  # ~/.zshrc is still owned by chezmoi.
  programs.zsh.enable = true;
}
