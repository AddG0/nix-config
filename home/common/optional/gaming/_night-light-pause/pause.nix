# The pause/resume script behind ./default.nix, built from its tools so tests can pass a stand-in systemctl.
{
  writeShellApplication,
  coreutils,
  systemd,
}:
writeShellApplication {
  name = "night-light-pause";
  runtimeInputs = [coreutils systemd];
  text = builtins.readFile ./pause.sh;
}
