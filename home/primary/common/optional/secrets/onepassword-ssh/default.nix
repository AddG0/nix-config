# Keys from the 1Password agent; needs its GUI with Settings → Developer → "Use the SSH Agent" on.
# Only for workstations holding the vault; elsewhere the same keys arrive over a forwarded agent.
{
  config,
  lib,
  pkgs,
  ...
}: let
  agentPath =
    if pkgs.stdenv.hostPlatform.isDarwin
    then "${config.home.homeDirectory}/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock"
    else "${config.home.homeDirectory}/.1password/agent.sock";
in {
  programs.ssh = {
    includes = ["~/.ssh/1Password/config"];

    # tmux drops SSH_TTY, so also check the persistent link's value or IdentityAgent overrides a forwarded agent.
    settings."1password-agent" = {
      # The attr name only orders it; the header carries the condition.
      header = ''Match host * exec "test -z $SSH_TTY && test x$SSH_AUTH_SOCK != x$HOME/.ssh/ssh_auth_sock"'';
      IdentityAgent = ''"${agentPath}"'';
    };

    enableTraditionalAgent = false;
  };

  # A forwarded agent wins over this one; inside tmux, ssh.nix owns SSH_AUTH_SOCK.
  programs.zsh.initContent = lib.mkBefore ''
    if [[ -z "$TMUX" && ( -z "$SSH_CONNECTION" || -z "$SSH_AUTH_SOCK" ) ]]; then
      export SSH_AUTH_SOCK="${agentPath}"
    fi
  '';
}
