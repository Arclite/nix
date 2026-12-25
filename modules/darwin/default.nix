# Shared configuration imported by every host.
{
  imports = [
    ./common.nix
    ./packages.nix
    ./apps.nix
    ./macos-defaults.nix
    ./fonts.nix
    ../ci/vm-host.nix # off unless a host enables it
  ];
}
