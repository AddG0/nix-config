# Hook that enforces the comments rule, which still gets broken when only loaded as context; Claude Code only.
{pkgs, ...}: let
  commentBlockHook = pkgs.writeShellApplication {
    name = "comment-block";
    runtimeInputs = [pkgs.jq pkgs.gawk];
    text = builtins.readFile ./hooks/comment-block.sh;
  };
in {
  programs.claude-code-profiles.addons.code-standards = {
    # Edit only: new-file headers are the noisiest false positive.
    settings.hooks.PostToolUse = [
      {
        matcher = "Edit";
        hooks = [
          {
            type = "command";
            command = "${commentBlockHook}/bin/comment-block";
          }
        ];
      }
    ];
  };
}
