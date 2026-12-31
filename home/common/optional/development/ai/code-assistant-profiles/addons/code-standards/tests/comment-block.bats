# The REAL comment-block hook over the payloads Claude Code sends after a write.

setup() {
  bats_load_library bats-support
  bats_load_library bats-assert
  long="# $(printf 'word %.0s' {1..40})"
  block=$'# one\n# two\n# three'
}

edit() {
  jq -n --arg f "$1" --arg old "$2" --arg new "$3" \
    '{tool_name: "Edit", tool_input: {file_path: $f, old_string: $old, new_string: $new}}' >"$BATS_TEST_TMPDIR/payload"
  run "$hook" <"$BATS_TEST_TMPDIR/payload"
  assert_success
}

written() {
  jq -n --arg f "$1" --arg text "$2" '{tool_name: "Write", tool_input: {file_path: $f, content: $text}}' \
    >"$BATS_TEST_TMPDIR/payload"
  run "$hook" <"$BATS_TEST_TMPDIR/payload"
  assert_success
}

shell() {
  jq -n --arg c "$1" '{tool_name: "Bash", tool_input: {command: $c}}' >"$BATS_TEST_TMPDIR/payload"
  run "$hook" <"$BATS_TEST_TMPDIR/payload"
  assert_success
}

@test "an edit that adds a comment block is told to compress it" {
  edit app.py "x = 1" "$block"$'\nx = 1'
  assert_output --partial "3-line comment block in app.py"
}

@test "an edit that adds one very long comment line is told to cut it" {
  edit app.py "x = 1" "$long"
  assert_output --partial "character comment line in app.py"
}

@test "an edit around an existing long comment stays silent" {
  edit app.py "$long"$'\nx = 1' "$long"$'\nx = 2'
  assert_output ""
}

@test "a new file with a long comment line is told to cut it" {
  written app.ts "// ${long#\# }"
  assert_output --partial "character comment line in app.ts"
}

@test "a new file may open with a header block" {
  written app.py "$block"
  assert_output ""
}

@test "code written through the shell is checked for long comment lines" {
  shell "cat > lib/app.py <<'EOF'"$'\n'"$long"$'\nEOF'
  assert_output --partial "character comment line in the code this command writes"
}

@test "a shell command that writes no code file stays silent" {
  shell "$long"$'\nls app.py'
  assert_output ""
}

@test "prose may run long" {
  written notes.md "$long"
  assert_output ""
}

@test "a shell replacement is not measured as old and new text joined" {
  half="# $(printf 'word %.0s' {1..20})"
  shell "python3 -c \"p.write_text(s.replace('''$half''','''$half'''))\" app.py"
  assert_output ""
  shell "python3 - <<'EOF'"$'\n'"$half''','''$half"$'\np.write_text(s)  # app.py\nEOF'
  assert_output ""
}

@test "a throwaway file in /tmp may be untidy" {
  written /tmp/probe.py "$long"
  assert_output ""
}
