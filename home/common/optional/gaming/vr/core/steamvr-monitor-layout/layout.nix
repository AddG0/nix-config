# steamvr-monitor-layout for one compositor: `backend` is ./hyprland.sh or ./niri.sh, `compositor` the package with its CLI, `held` the shell path of the file recording that the VR layout is applied. Tests pass stand-ins.
{
  writeShellApplication,
  backend,
  compositor,
  held,
  jq,
  procps,
}:
writeShellApplication {
  name = "steamvr-monitor-layout";
  runtimeInputs = [compositor jq procps];
  text = ''
    held="${held}"
    ${builtins.readFile backend}
    ${builtins.readFile ./layout.sh}
  '';
}
