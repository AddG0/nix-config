# Claude Code only: code-assistant-profiles is tool-agnostic and has no hooks.
{
  lib,
  pkgs,
  ...
}: {
  programs.claude-code-profiles.addons.code-standards.settings.hooks.PostToolUse = [
    {
      # Agents write most code through Bash, so matching Edit alone misses it.
      matcher = "Edit|Write|Bash";
      hooks = [
        {
          type = "command";
          command = lib.getExe (import ./hooks.nix {inherit pkgs;});
        }
      ];
    }
  ];
}
