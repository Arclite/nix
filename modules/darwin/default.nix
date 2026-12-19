# Shared configuration imported by every host.
{
  imports = [
    ./common.nix
    ./packages.nix
    ./apps.nix
    ./macos-defaults.nix
    ./fonts.nix
  ];
}
