# VS Code fragment: Claude Code extension pointed at the default profile.
{
  config,
  lib,
  pkgs,
  ...
}: let
  profiles = config.programs.claude-code-profiles;
  # Hosts that skip development/ai get the options but no profiles.
  activeProfileDir = profiles.profiles.${profiles.defaultProfile}.profileDir;
in {
  extensions = [
    pkgs.vscode-marketplace.anthropic.claude-code
  ];
  userSettings =
    {
      "claudeCode.preferredLocation" = "sidebar";

      # Not ~/.claude/rules: that stays empty under profiles.
      "chat.instructionsFilesLocations" =
        {
          ".claude/rules" = true;
        }
        // lib.optionalAttrs profiles.enable {
          "${config.home.homeDirectory}/${activeProfileDir}/rules" = true;
        };
    }
    // lib.optionalAttrs profiles.enable {
      # The bundled binary won't run on NixOS; the wrapper brings the profile's config, MCP servers and plugins.
      "claudeCode.claudeProcessWrapper" = lib.getExe' profiles.wrapperPackage "claude";
    };
  keybindings = [
    {
      key = "shift+enter";
      command = "workbench.action.terminal.sendSequence";
      args.text = builtins.fromJSON ''"\u001b\r"'';
      when = "terminalFocus";
    }
  ];
}
