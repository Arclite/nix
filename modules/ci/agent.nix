# The Buildkite agent and its tools, shared by the CI mini and the VMs.
{ config, lib, pkgs, ... }:
let
  cfg = config.ci;
  home = "/Users/${cfg.user}";
  secrets = "${home}/.buildkite-secrets";

  hooks = pkgs.writeTextFile {
    name = "buildkite-hooks";
    destination = "/environment";
    executable = true;
    text = ''
      #!/bin/bash
      set -euo pipefail
      export CI=true
      export LC_ALL=en_US.UTF-8
      export LANG=en_US.UTF-8
      export MISE_YES=1
    '';
  };

  # Git uses the longest matching prefix, so the Highlighter rule always beats
  # the general GitHub one.
  gitRewrites = [
    {
      key = "url.git@github-highlighter:cocoatype/Highlighter.insteadOf";
      value = "git@github.com:cocoatype/Highlighter";
    }
  ] ++ lib.optional cfg.publicReposOverHTTPS {
    key = "url.https://github.com/.insteadOf";
    value = "git@github.com:";
  };
in {
  options.ci = {
    enable = lib.mkEnableOption "the Buildkite agent";
    user = lib.mkOption {
      type = lib.types.str;
      description = "The account that runs the agent.";
    };
    agentName = lib.mkOption {
      type = lib.types.str;
      default = "%hostname-%spawn";
      description = "Agent name. Expanded by the shell, then by Buildkite.";
    };
    tags = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "Tags added to queue=default-queue and xcode=true.";
    };
    preStart = lib.mkOption {
      type = lib.types.lines;
      default = "";
      description = "Shell commands to run before the agent starts.";
    };
    environment = lib.mkOption {
      type = lib.types.attrsOf lib.types.str;
      default = { };
      description = "Extra environment variables for the agent and its jobs.";
    };
    publicReposOverHTTPS = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Fetch git@github.com: packages over HTTPS, so they need no SSH key.";
    };
  };

  config = lib.mkIf cfg.enable {
    system.primaryUser = cfg.user;

    environment.systemPackages = with pkgs; [
      buildkite-agent
      git
      git-lfs
      mise
      powershell
      xcbeautify
    ];

    # GitHub deploy keys are per-repo, so each repo gets a host alias
    # pointing at its own key.
    programs.ssh.extraConfig = ''
      Host github-highlighter
        HostName github.com
        User git
        IdentityFile ${secrets}/highlighter-deploy
        IdentitiesOnly yes
    '';

    launchd.user.agents.buildkite-agent = {
      path = [
        pkgs.buildkite-agent
        pkgs.mise
        pkgs.powershell
        pkgs.xcbeautify
        pkgs.git
        pkgs.git-lfs
        pkgs.bash
        pkgs.coreutils
        "/usr/bin"
        "/bin"
        "/usr/sbin"
        "/sbin"
      ];
      environment = {
        HOME = home;
        GIT_CONFIG_COUNT = toString (lib.length gitRewrites);
      } // lib.listToAttrs (lib.concatLists (lib.imap0 (i: rule: [
        (lib.nameValuePair "GIT_CONFIG_KEY_${toString i}" rule.key)
        (lib.nameValuePair "GIT_CONFIG_VALUE_${toString i}" rule.value)
      ]) gitRewrites)) // cfg.environment;
      script = ''
        ${cfg.preStart}
        export BUILDKITE_AGENT_TOKEN="$(cat ${secrets}/token)"
        exec buildkite-agent start \
          --name "${cfg.agentName}" \
          --tags "${lib.concatStringsSep "," ([ "queue=default-queue" "xcode=true" ] ++ cfg.tags)}" \
          --build-path "${home}/.buildkite-agent/builds" \
          --hooks-path "${hooks}"
      '';
      serviceConfig = {
        RunAtLoad = true;
        KeepAlive = true;
        StandardOutPath = "${home}/Library/Logs/buildkite-agent.log";
        StandardErrorPath = "${home}/Library/Logs/buildkite-agent.log";
      };
    };
  };
}
