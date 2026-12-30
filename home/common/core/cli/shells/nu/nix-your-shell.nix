# nix-your-shell: keeps nushell as the shell inside `nix shell` and `nix develop`, which would otherwise start bash.
{
  programs.nix-your-shell = {
    enable = true;
    enableNushellIntegration = true;
  };
}
