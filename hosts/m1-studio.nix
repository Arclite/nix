# Mac Studio (M1 Max). Used only for CI right now; will move to personal setup later.
{ ... }:
{
  system.primaryUser = "pado";
  users.users.pado.home = "/Users/pado";
  system.stateVersion = 7;

  services.ci-vms = {
    enable = true;
    autoStart = true;
    vms = {
      m1-studio-ci-1 = { cpu = 4; memory = 12288; };
      m1-studio-ci-2 = { cpu = 4; memory = 12288; };
    };
  };

  power.sleep.computer = "never";
}
