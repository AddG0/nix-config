# SSH client transport defaults and agent socket plumbing into zsh and tmux.
{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.programs.ssh;
  agentLink = pkgs.callPackage ./agent-link.nix {};
  sshAuthSockLink = lib.getExe agentLink;
in {
  options.programs.ssh.enableTraditionalAgent = lib.mkOption {
    type = lib.types.bool;
    default = true;
    description = ''
      Whether to enable the traditional SSH agent via oh-my-zsh plugin.
      Set to false when using alternative SSH agents like 1Password.
    '';
  };

  config = {
    programs.ssh = {
      enable = true;
      enableDefaultConfig = false;

      extraConfig = ''
        AddKeysToAgent yes
      '';

      # Transport mechanics; which keys a host may use is each user's own policy.
      settings."*" = {
        ControlMaster = "auto";
        # %n, not %h: two aliases sharing a HostName get distinct mux sockets.
        ControlPath = "~/.ssh/sockets/S.%r@%n:%p";
        ControlPersist = "10m";
        ServerAliveInterval = 60;
        ServerAliveCountMax = 3;
        TCPKeepAlive = "yes";
        # Without a forwarded locale, remote tmux runs non-UTF-8 and mangles glyphs.
        SendEnv = ["LANG" "LC_*"];
        # Remote hosts lack the xterm-ghostty terminfo entry.
        SetEnv.TERM = "xterm-256color";
      };
    };

    programs.zsh.oh-my-zsh.plugins =
      lib.optional cfg.enableTraditionalAgent "ssh-agent"
      ++ ["ssh"];

    programs.zsh.oh-my-zsh.extraConfig = lib.mkIf cfg.enableTraditionalAgent ''
      zstyle :omz:plugins:ssh-agent agent-forwarding yes
    '';

    # update-environment refreshes the session env before client-attached fires.
    programs.tmux.extraConfig = import ./hooks.nix sshAuthSockLink;

    programs.zsh.initContent = lib.mkMerge [
      # Drop a dead inherited socket so the agent plugin below starts a local one.
      (lib.mkBefore ''
        if [[ -n "$TMUX" && -n "$SSH_AUTH_SOCK" && ! -S "$SSH_AUTH_SOCK" ]]; then
          unset SSH_AUTH_SOCK
        fi
      '')
      # mkAfter links a locally started agent; a refused link is left alone, as re-seeding would fall back.
      (lib.mkAfter ''
        if [[ -n "$TMUX" ]]; then
          if [[ ! -S "$HOME/.ssh/ssh_auth_sock" && -S "$SSH_AUTH_SOCK" &&
            "$(readlink "$HOME/.ssh/ssh_auth_sock")" != */.no-agent ]]; then
            ln -sfn "$SSH_AUTH_SOCK" "$HOME/.ssh/ssh_auth_sock"
          fi
          export SSH_AUTH_SOCK="$HOME/.ssh/ssh_auth_sock"
        fi
      '')
    ];

    # Ensures ~/.ssh/sockets/ exists before ssh tries to bind a ControlMaster socket there.
    home.file.".ssh/sockets/.keep".text = "# Managed by Home Manager";
  };
}
