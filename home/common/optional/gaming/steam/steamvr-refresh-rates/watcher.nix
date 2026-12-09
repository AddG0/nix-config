# The watcher behind ./default.nix for one compositor: `backend` is ./hyprland.sh or ./niri.sh, `compositor` the package with its CLI. Tests pass stand-ins.
{
  writeShellApplication,
  backend,
  compositor,
  inotify-tools,
  jq,
  procps,
}:
writeShellApplication {
  name = "steamvr-refresh-rates";
  runtimeInputs = [compositor inotify-tools jq procps];
  text = ''
    held="${import ./vr-rates-held.nix}"
    ${builtins.readFile backend}
    ${builtins.readFile ./watcher.sh}
  '';
}
