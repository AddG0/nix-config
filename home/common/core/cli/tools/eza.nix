# eza, a modern ls.
{lib, ...}: {
  programs.eza = {
    enable = true;
    enableNushellIntegration = false; # its aliases would replace nushell's own ls, which returns a table
    enableZshIntegration = true;
    enableBashIntegration = true;
    git = true;
    icons = "auto";
    extraOptions = [
      "--color=always"
      "--long"
    ];
  };

  # Without a tty, eza with no path reads paths from stdin (empty output or a hang), and agent shells source .zshrc that way.
  programs.zsh.initContent = lib.mkAfter ''
    [[ -t 0 ]] || unalias ls ll la lt lla eza 2>/dev/null
  '';
}
