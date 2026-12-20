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

@test "retints rules in a constructed stylesheet the page adopted" {
  run recolor '{"adopted": [[".badge-red", {"background-color": "#e5484d"}]]}'
  assert_success
  assert_output --partial ".badge-red { background-color: #f38ba8 !important; }"
  assert_output --partial ".badge-red { color: #1e1e2e !important; }"
}

@test "puts an adopted fill's paired text after a text-colour class declared later" {
  run recolor '{"adopted": [[".badge-red", {"background-color": "#e5484d"}], [".on-dark", {"color": "var(--on-dark)"}]]}'
  assert_success
  text_class=$(grep -n -F '.on-dark { color' <<<"$output" | tail -n 1 | cut -d: -f1)
  paired=$(grep -n -F '.badge-red { color: #1e1e2e' <<<"$output" | tail -n 1 | cut -d: -f1)
  assert [ -n "$paired" ] && assert [ "$paired" -gt "$text_class" ]
}

@test "keeps a page modifier's own text colour after its base fill" {
  run recolor '[[".btn", {"background-color": "#89b4fa"}], [".btn--secondary", {"background-color": "#ffffff", "color": "#89b4fa"}]]'
  assert_success
  paired=$(grep -n -F '.btn { background-color: #89b4fa !important; color: #1e1e2e' <<<"$output" | cut -d: -f1)
  modifier=$(grep -n -F '.btn--secondary {' <<<"$output" | cut -d: -f1)
  assert [ -n "$paired" ] && assert [ "$modifier" -gt "$paired" ]
}

@test "mirrors rules an adopted sheet gains after a page change, each once" {
  run recolor '{"adopted": [[".a", {"background-color": "#e5484d"}]], "later": [[".b", {"background-color": "#a6e3a1"}]]}'
  assert_success
  assert [ "$(grep -c -F '.a { background-color' <<<"$output")" -eq 1 ]
  assert [ "$(grep -c -F '.b { background-color' <<<"$output")" -eq 1 ]
}

@test "retints an inline fill the app sets on a chosen element and pairs readable text" {
  run recolor '{"inline": [{"backgroundColor": "#e040fb"}], "inlineFills": ".avatar"}'
  assert_success
  assert_output --partial 'inline {"backgroundColor":"rgb(203, 166, 247)","color":"rgb(30, 30, 46)","calls":2}'
}

@test "leaves inline fills alone when no element is chosen" {
  run recolor '{"inline": [{"backgroundColor": "#e040fb"}]}'
  assert_success
  assert_output --partial 'inline {"backgroundColor":"#e040fb","calls":0}'
}

@test "retints an inline fill again when the app rewrites it, without looping on its own write" {
  run recolor '{"inline": [{"backgroundColor": "rgb(224, 64, 251)"}], "inlineFills": ".avatar", "restyle": [{"backgroundColor": "rgb(250, 179, 135)"}]}'
  assert_success
  assert_output --partial 'inline {"backgroundColor":"rgb(250, 179, 135)","color":"rgb(30, 30, 46)","calls":4}'
}
