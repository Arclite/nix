# The Mac mini: runs one job at a time, directly on the machine.
{ pkgs, ... }:
{
  ci.enable = true;
  ci.user = "develop";
  # Lets pipeline steps ask for this machine with `agents: { deploy: "true" }`.
  ci.tags = [ "deploy=true" ];

  system.stateVersion = 6;

  environment.systemPackages = with pkgs; [
    claude-code
    tailscale-gui
    xcodes
  ];

  power.sleep.computer = "never";
  power.sleep.display = "never";
  power.restartAfterPowerFailure = true;
}
