# recolor.js's !important rule copies, run against stub stylesheets by ./recolor-harness.mjs.

setup() {
  bats_load_library bats-support
  bats_load_library bats-assert
}

recolor() {
  node "$recolorHarness" "$recolorJs" "$@"
}

@test "leaves a reset rule's currentcolor border to the app instead of forcing it" {
  run recolor '[["html, body, div", {"border-top-color": "currentcolor"}]]'
  assert_success
  refute_output --partial "currentcolor"
}

@test "still retints a literal border colour onto the palette" {
  run recolor '[[".pane", {"border-top-color": "#ffffff"}]]'
  assert_success
  assert_output --partial ".pane { border-top-color: color-mix(in oklab, #cdd6f4"
}

@test "keeps a var() value so later rules keep their order" {
  run recolor '[[".pane", {"border-top-color": "var(--cu-border-default)"}]]'
  assert_success
  assert_output --partial ".pane { border-top-color: var(--cu-border-default) !important; }"
}

@test "gives a solid accent fill the palette text that reads on it" {
  run recolor '[[".pill", {"background-color": "#89b4fa", "color": "#ffffff"}]]'
  assert_success
  assert_output --partial ".pill { background-color: #89b4fa !important; color: #1e1e2e !important; }"
}

@test "picks text for a var() fill by the dark tint it paints, not the accent it is nearest" {
  run recolor '[[".chip", {"background-color": "var(--tint)", "color": "var(--on-primary)"}]]' '{"var(--tint)": "#3e4b6b"}'
  assert_success
  assert_output --partial ".chip { background-color: var(--tint) !important; color: #cdd6f4 !important; }"
}

@test "keeps a var() background shorthand whose longhands the CSSOM reports empty" {
  run recolor '[[".pill", {"background-color": "", "background-image": "", "background": "linear-gradient(var(--fill), var(--fill))"}]]'
  assert_success
  assert_output --partial ".pill { background: linear-gradient(var(--fill), var(--fill)) !important; }"
}

@test "still copies an inherit reset so it keeps beating less specific colours" {
  run recolor '[["a", {"color": "#89b4fa"}], [".nav-link", {"color": "inherit"}]]'
  assert_success
  assert_output --partial ".nav-link { color: inherit !important; }"
}

@test "copies another rule's background position so a shorthand copy cannot override it" {
  run recolor '[[".btn", {"background-color": "", "background": "linear-gradient(var(--a), var(--b))"}], [".btn:hover", {"background-position-x": "right"}]]'
  assert_success
  assert_output --partial ".btn:hover { background-position-x: right !important; }"
}
