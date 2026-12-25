#!/bin/bash
# Builds the local `cocoatype-ci` image: Cirrus Labs' Xcode image, plus the iOS
# runtime the tests need and this flake's ci-vm configuration.
set -euo pipefail

base="${BASE_IMAGE:-ghcr.io/cirruslabs/macos-golden-gate-xcode:27.3}"
ios_version="${IOS_VERSION:-27.0}" # keep in step with Highlighter's scripts/test.ps1
image="cocoatype-ci"
work="$image-building"
repo="$(cd "$(dirname "$0")/.." && pwd)"

command -v tart >/dev/null || {
  echo "tart isn't installed. Enable services.ci-vms on this Mac first (see CI-README.md)." >&2
  exit 1
}

if tart list --source local --quiet | grep -xF "$work" >/dev/null; then
  echo "$work is left over from an earlier run. Look at it, then: tart delete $work" >&2
  exit 1
fi

# Share only files tracked by git, so nothing ignored or private ends up in the
# image. macOS clears old temporary folders by itself.
flake="$(mktemp -d)"
git -C "$repo" ls-files -z | tar -C "$repo" --null -T - -cf - | tar -C "$flake" -xf -

tart clone "$base" "$work"
tart set "$work" --cpu 6 --memory 12288
trap 'tart stop "$work" 2>/dev/null || true' EXIT

guest() { tart exec "$work" /bin/bash -lc "$1"; }
boot() {
  # No secrets are shared here, so the agent can't take jobs during the build.
  tart run --no-graphics --dir="flake:$flake:ro" "$work" &
  vm=$!
  until tart exec "$work" true 2>/dev/null; do
    kill -0 "$vm" 2>/dev/null || { echo "The VM stopped before it finished booting." >&2; exit 1; }
    sleep 2
  done
}
# `tart stop` is like pulling the plug and loses recent writes, so shut down from inside.
shut_down() {
  guest "sync && sudo shutdown -h now" || true
  wait "$vm" || true
}

boot
guest "xcrun simctl list runtimes"

guest "xcrun simctl list runtimes | grep -q 'iOS $ios_version ' || xcodebuild -downloadPlatform iOS -buildVersion $ios_version"
guest "curl -fsSL https://install.determinate.systems/nix | sh -s -- install --no-confirm"
guest "cp -R '/Volumes/My Shared Files/flake' ~/ci-flake"
guest ". /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh &&
  cd ~ && nix build path:\$HOME/ci-flake#darwinConfigurations.ci-vm.system &&
  sudo ./result/sw/bin/darwin-rebuild switch --flake path:\$HOME/ci-flake#ci-vm"

# Boot once more to check that the setup survives a restart.
shut_down
boot
guest "test -x /run/current-system/sw/bin/darwin-rebuild && test -e ~/Library/LaunchAgents/org.nixos.buildkite-agent.plist"
guest "xcrun simctl list runtimes"
shut_down
trap - EXIT

if tart list --source local --quiet | grep -xF "$image" >/dev/null; then
  tart delete "$image"
fi
tart rename "$work" "$image"
echo "Built $image. Run 'ci-vms reset' and 'ci-vms start' to use it."
