# recolor.js against stub stylesheets: ./recolor.bats through ./recolor-harness.mjs.
{
  harness,
  pkgs,
  ...
}:
harness.bats "comms-recolor-tests" [./recolor.bats] {
  nativeBuildInputs = [pkgs.nodejs];
  recolorJs = ../recolor.js;
  recolorHarness = ./recolor-harness.mjs;
}
