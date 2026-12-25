# Configuration for CI Macs. They get none of modules/darwin, so no personal
# apps or settings.
{
  imports = [
    ./agent.nix
    ./vm-host.nix
  ];

  nixpkgs.hostPlatform = "aarch64-darwin";
  nixpkgs.config.allowUnfree = true;

  # Nix is installed and managed by Determinate, not nix-darwin.
  nix.enable = false;
}
