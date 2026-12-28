{
  harness,
  pkgs,
  lib,
  ...
}:
harness.bats "hass-agent-mqtt-preferences-test" [./mqtt-preferences.bats] {
  mqttPreferences = lib.getExe (pkgs.callPackage ../mqtt-preferences.nix {});
  toml2json = lib.getExe' pkgs.remarshal "toml2json";
  remarshal = lib.getExe' pkgs.remarshal "remarshal";
  jq = lib.getExe pkgs.jq;
}
