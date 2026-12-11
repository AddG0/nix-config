# WayVR's Index controller bindings with its playspace actions unbound; the play area is set in SteamVR's room setup only.
{pkgs, ...}: let
  knuckles = pkgs.runCommand "wayvr-actions-binding-knuckles.json" {nativeBuildInputs = [pkgs.jq];} ''
    jq '.bindings[].sources |= map(
          .inputs |= with_entries(select(.value.output | test("^/actions/default/in/space"; "i") | not))
          | select(.inputs != {}))' \
      ${pkgs.wayvr.src}/wayvr/src/res/actions_binding_knuckles.json >$out
  '';
in {
  # WayVR only writes its default bindings when this file is missing.
  xdg.configFile."wayvr/actions_binding_knuckles.json" = {
    source = knuckles;
    force = true;
  };
}
