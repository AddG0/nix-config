# Atuin: shell history in a searchable SQLite database, with optional encrypted sync between machines.
{
  programs.atuin = {
    enable = true;
    enableBashIntegration = true;
    enableZshIntegration = true;
    enableNushellIntegration = true;
  };
}
