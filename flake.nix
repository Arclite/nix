{
  description = "nix-darwin configuration for my Macs";

  inputs = {
    # Unstable nixpkgs + nix-darwin master, pinned by flake.lock.
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    nix-darwin = {
      url = "github:nix-darwin/nix-darwin/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Makes nix-darwin cooperate with Determinate Nix (disables nix-darwin's own
    # Nix management). Determinate recommends *not* setting nixpkgs.follows here.
    determinate.url = "https://flakehub.com/f/DeterminateSystems/determinate/3";

    # Installs and pins Homebrew itself; nix-darwin's `homebrew.*` options
    # then declare what Homebrew installs.
    nix-homebrew.url = "github:zhaofengli/nix-homebrew";

    # Homebrew taps, pinned by flake.lock instead of `brew update`.
    homebrew-core = {
      url = "github:homebrew/homebrew-core";
      flake = false;
    };
    homebrew-cask = {
      url = "github:homebrew/homebrew-cask";
      flake = false;
    };
  };

  outputs =
    inputs@{ self, nix-darwin, ... }:
    let
      # Every personal Mac gets the shared modules plus its own hosts/<hostname>.nix.
      mkHost =
        hostname:
        nix-darwin.lib.darwinSystem {
          specialArgs = { inherit inputs; };
          modules = [
            inputs.determinate.darwinModules.default
            inputs.nix-homebrew.darwinModules.nix-homebrew
            ./modules/darwin
            ./hosts/${hostname}.nix
            {
              networking.hostName = hostname;
              networking.localHostName = hostname;
              # Shown by `darwin-version`.
              system.configurationRevision = self.rev or self.dirtyRev or null;
            }
          ];
        };

      # CI Macs and VMs get only modules/ci and their own hosts/<name>.nix.
      # See CI-README.md.
      mkCi =
        name:
        nix-darwin.lib.darwinSystem {
          modules = [
            ./modules/ci
            ./hosts/${name}.nix
          ];
        };
    in
    {
      # To add a Mac: create hosts/<hostname>.nix and add a line here.
      darwinConfigurations = {
        m5-pro = mkHost "m5-pro";

        ci = mkCi "ci"; # the CI Mac mini
        ci-vm = mkCi "ci-vm"; # inside every CI VM
        m1-studio = mkCi "m1-studio";
      };
    };
}
