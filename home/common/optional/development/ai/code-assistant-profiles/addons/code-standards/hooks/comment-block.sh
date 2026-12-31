#!/usr/bin/env bash
set -euo pipefail

payload=$(cat)
tool=$(jq -r '.tool_name // ""' <<<"$payload")
old=""
case "$tool" in
Edit)
  target=$(jq -r '.tool_input.file_path // ""' <<<"$payload")
  new=$(jq -r '.tool_input.new_string // ""' <<<"$payload")
  old=$(jq -r '.tool_input.old_string // ""' <<<"$payload")
  ;;
Write)
  target=$(jq -r '.tool_input.file_path // ""' <<<"$payload")
  new=$(jq -r '.tool_input.content // ""' <<<"$payload")
  ;;
Bash)
  new=$(jq -r '.tool_input.command // ""' <<<"$payload")
  # Only a command that writes a code file; the text it writes is in the command itself.
  grep -qE 'write_text|\.write\(|cat *>|sed -i|tee ' <<<"$new" || exit 0
  grep -qE '\.(py|tsx?|kts?|java|nix|sh|m?js|go|rs|lua)\b' <<<"$new" || exit 0
  target="the code this command writes"
  ;;
*) exit 0 ;;
esac

# Prose is allowed to run long, and so is a throwaway probe; the rule governs code that stays.
case "$target" in
"" | /tmp/* | *.md | *.mdx | *.txt | *.rst | *.adoc) exit 0 ;;
esac

# Prints the longest run of comment lines, then the longest comment line.
# A shell command quotes old and new text on one line, so a line ends at a triple quote or a written-out \n.
# `#include` and shebangs are not comments, so `#` must be followed by space.
measure_comments() {
  awk '
    { line = $0; sub(/^[[:space:]]+/, "", line)
      sub(/(\047\047\047|"""|\\n).*/, "", line)
      if (line ~ /^(#[ \t]|\/\/|\/\*|\*[ \t\/]|--[ \t])/) {
        if (++run > longest_run) longest_run = run
        if (length(line) > widest) widest = length(line)
      } else run = 0 }
    END { print longest_run + 0, widest + 0 }
  '
}

read -r new_run new_width < <(measure_comments <<<"$new")
read -r old_run old_width < <(measure_comments <<<"$old")

# Comparing against the replaced text keeps an untouched comment the edit merely spanned from firing this.
if [[ $tool == Edit ]] && ((new_run >= 3 && new_run > old_run)); then
  problem="a $new_run-line comment block"
elif ((new_width > 160 && new_width > old_width)); then
  problem="a $new_width-character comment line"
else
  exit 0
fi

jq -n --arg problem "$problem" --arg target "$target" '{
  hookSpecificOutput: {
    hookEventName: "PostToolUse",
    additionalContext: ("Comments rule: that put \($problem) in \($target). A real why is one short line — cut it to the one fact the code cannot say, or delete it now, before moving on.")
  }
}'
