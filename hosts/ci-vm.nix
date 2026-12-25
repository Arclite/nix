# A Tart VM made from Cirrus Labs' macOS image, which comes with Xcode and logs
# in to the `admin` account automatically.
{ pkgs, ... }:
{
  ci.enable = true;
  ci.user = "admin";
  ci.tags = [ "vm=true" ];
  ci.publicReposOverHTTPS = true;

  # VMs have no Apple Development certificate, which Catalyst tests would
  # otherwise need, so sign Debug builds ad hoc. xcodebuild applies this file on
  # top of every project's settings. Release builds keep their normal signing.
  ci.environment.XCODE_XCCONFIG_FILE = toString (pkgs.writeText "ci-vm.xcconfig" ''
    CODE_SIGN_STYLE[config=Debug] = Manual
    CODE_SIGN_IDENTITY[config=Debug] = -
    CODE_SIGN_IDENTITY[config=Debug][sdk=macosx*] = -
  '');

  # The base image has a Homebrew Buildkite agent, whose config file would
  # otherwise be picked up too.
  ci.environment.BUILDKITE_AGENT_CONFIG = toString (pkgs.writeText "buildkite-agent.cfg" "");

  # VMs encode HEIC in software, which hangs if parallel tests are using every
  # thread. Run at most two Swift Testing tests at once per process.
  # (xcodebuild passes TEST_RUNNER_ variables to the tests without the prefix.)
  ci.environment.TEST_RUNNER_SWT_EXPERIMENTAL_MAXIMUM_PARALLELIZATION_WIDTH = "2";

  # The host shares these folders when it starts the VM (see vm-host.nix), so
  # the image holds no secrets. Until they appear, the agent waits.
  ci.preStart = ''
    shared="/Volumes/My Shared Files"
    until [ -r "$shared/secrets/token" ] && [ -r "$shared/identity/name" ]; do
      sleep 2
    done
    # ssh rejects keys that other users could read, so copy them with tight permissions.
    install -d -m 700 "$HOME/.buildkite-secrets"
    install -m 600 "$shared/secrets/token" "$shared/secrets/highlighter-deploy" "$HOME/.buildkite-secrets/"
    vm_name="$(cat "$shared/identity/name")"
  '';
  ci.agentName = "$vm_name-%spawn";

  system.stateVersion = 6;
}
