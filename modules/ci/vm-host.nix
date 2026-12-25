# Runs CI VMs with Tart on an Apple silicon Mac. Every Mac in this repo has these
# options, but nothing happens until a host sets `services.ci-vms.enable`.
# See CI-README.md.
{ config, lib, pkgs, ... }:
let
  cfg = config.services.ci-vms;
  user = config.system.primaryUser;
  # Hosts don't have to declare the account, so fall back to the usual place.
  home = config.users.users.${user}.home or "/Users/${user}";
  state = "${home}/.local/state/ci-vms";
  names = lib.attrNames cfg.vms;
  tart = lib.getExe cfg.package;

  runVM = name: vm: ''
    set -euo pipefail
    if ! ${tart} list --source local --quiet | grep -xF "${name}" >/dev/null; then
      ${tart} clone "${cfg.image}" "${name}"
    fi
    ${tart} set "${name}" --cpu ${toString vm.cpu} --memory ${toString vm.memory}
    mkdir -p "${state}/${name}"
    # Agent names are visible in Buildkite, so this uses only the VM's own name.
    echo "${name}" > "${state}/${name}/name"
    # Keeps the Mac awake while the VM runs, on AC power only.
    exec /usr/bin/caffeinate -s ${tart} run --no-graphics \
      --dir="secrets:${cfg.secretsDir}:ro" \
      --dir="identity:${state}/${name}:ro" \
      "${name}"
  '';

  control = pkgs.writeShellScriptBin "ci-vms" ''
    set -euo pipefail
    names=(${lib.escapeShellArgs names})

    running() {
      ${tart} list --source local | grep -E "[[:space:]]$1[[:space:]].*running" >/dev/null
    }

    # `tart stop` is like pulling the plug and can lose recent writes, so shut
    # down from inside first, and only pull the plug after a minute.
    stop_vm() {
      running "$1" || return 0
      ${tart} exec "$1" sudo /sbin/shutdown -h now || true
      local deadline=$((SECONDS + 60))
      while running "$1"; do
        if ((SECONDS > deadline)); then
          echo "$1 didn't shut down in time; forcing it." >&2
          ${tart} stop "$1"
          return
        fi
        sleep 1
      done
    }

    case "''${1:-}" in
      start)
        for name in "''${names[@]}"; do
          launchctl kickstart "gui/$(id -u)/${config.launchd.labelPrefix}.ci-vm-$name"
        done ;;
      stop) # Ends any job that is still running.
        for name in "''${names[@]}"; do stop_vm "$name" & done
        wait ;;
      reset) # Deletes the VMs; the next start clones them from the image again.
        "$0" stop
        for name in "''${names[@]}"; do ${tart} delete "$name" || true; done ;;
      status)
        ${tart} list --source local ;;
      *)
        echo "usage: ci-vms start|stop|reset|status" >&2
        exit 64 ;;
    esac
  '';
in {
  options.services.ci-vms = {
    enable = lib.mkEnableOption "CI virtual machines";
    package = lib.mkPackageOption pkgs "tart" { };
    image = lib.mkOption {
      type = lib.types.str;
      default = "cocoatype-ci";
      description = "Local Tart image to clone, made by scripts/build-ci-image.sh.";
    };
    secretsDir = lib.mkOption {
      type = lib.types.str;
      default = "${home}/.ci-vm-secrets";
      defaultText = "~/.ci-vm-secrets";
      description = "Host folder holding `token` and `highlighter-deploy`.";
    };
    autoStart = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Start at login and keep running. Otherwise, use `ci-vms start`.";
    };
    vms = lib.mkOption {
      default = { };
      description = "The VMs to run, by name.";
      type = lib.types.attrsOf (lib.types.submodule {
        options = {
          cpu = lib.mkOption { type = lib.types.ints.positive; default = 6; };
          memory = lib.mkOption {
            type = lib.types.ints.positive;
            default = 12288;
            description = "Memory in MB.";
          };
        };
      });
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [{
      assertion = lib.length names <= 2;
      message = "macOS allows at most two running macOS VMs per Mac.";
    }];

    environment.systemPackages = [ cfg.package control ];

    launchd.user.agents = lib.mapAttrs' (name: vm: lib.nameValuePair "ci-vm-${name}" {
      script = runVM name vm;
      serviceConfig = {
        RunAtLoad = cfg.autoStart;
        KeepAlive = cfg.autoStart;
        StandardOutPath = "${home}/Library/Logs/ci-vm-${name}.log";
        StandardErrorPath = "${home}/Library/Logs/ci-vm-${name}.log";
      };
    }) cfg.vms;
  };
}
