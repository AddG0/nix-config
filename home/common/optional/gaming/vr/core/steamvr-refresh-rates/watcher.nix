# The watcher behind ./default.nix for one compositor: `backend` is ./hyprland.sh or ./niri.sh, `compositor` the package with its CLI, `held` the shell path of the file recording that the VR layout are applied. Tests pass stand-ins.
{
  writeShellApplication,
  backend,
  compositor,
  held,
  inotify-tools,
  jq,
  procps,
}:
writeShellApplication {
  name = "steamvr-refresh-rates";
  runtimeInputs = [compositor inotify-tools jq procps];
  text = ''
    held="${held}"
    ${builtins.readFile backend}
    ${builtins.readFile ./watcher.sh}
  '';
}
