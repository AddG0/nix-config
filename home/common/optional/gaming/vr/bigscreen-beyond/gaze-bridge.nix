# Gives SteamVR games the Beyond 2e's gaze through the beyond_gaze driver, which reads Baballonia's DFR output.
{customPkgs, ...}: let
  inherit ((import ./_eye-tracking.nix).driver) name;
in {
  programs.steamvr.drivers.${name} = "${customPkgs.beyond-gaze-bridge}/share/steamvr/drivers/${name}";
}
