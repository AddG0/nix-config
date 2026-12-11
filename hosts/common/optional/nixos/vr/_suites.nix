{
  optional,
  suites,
  ...
}:
with optional.hosts.nixos.vr; {
  # SteamVR runs through Steam.
  vr.nixos = suites.gaming.nixos ++ [core];
  bigscreen-beyond.nixos = suites.vr.nixos ++ [bigscreen-beyond];
}
