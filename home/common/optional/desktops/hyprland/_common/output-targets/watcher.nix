# The watcher behind ./default.nix, built from its tools so tests can pass stand-ins.
{
  writeShellApplication,
  gnugrep,
  hyprland,
  jq,
  socat,
  systemd,
}:
writeShellApplication {
  name = "hyprland-output-targets";
  runtimeInputs = [gnugrep hyprland jq socat systemd];
  text = builtins.readFile ./watcher.sh;
}
