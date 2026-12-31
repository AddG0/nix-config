# The comments rule loads every session and still gets broken; a hook fires whatever survived in context.
{pkgs}:
pkgs.writeShellApplication {
  name = "comment-block";
  runtimeInputs = with pkgs; [gawk gnugrep jq];
  text = builtins.readFile ./hooks/comment-block.sh;
}
