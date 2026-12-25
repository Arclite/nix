# MacBook Pro (M5 Pro). Only things specific to this machine belong here;
# shared settings live in modules/darwin/.
{ ... }:
{
  nixpkgs.hostPlatform = "aarch64-darwin";

  # The name shown in Finder / AirDrop / Sharing settings.
  networking.computerName = "Geoff’s M5 MacBook Pro";

  # The user that runs `darwin-rebuild` and owns Homebrew.
  system.primaryUser = "pado";
  users.users.pado.home = "/Users/pado";

  # Set once when this Mac was first set up. Don't change it later without
  # reading `darwin-rebuild changelog`.
  system.stateVersion = 7;

  # Buildkite VMs, started by hand with `ci-vms start`. See CI-README.md.
  services.ci-vms = {
    enable = true;
    vms = {
      m5-pro-ci-1 = { };
      m5-pro-ci-2 = { };
    };
  };

  # Host-only extras go here, e.g.:
  # homebrew.casks = [ "some-app-only-on-this-mac" ];
}
