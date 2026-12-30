# steamvr-monitor-layout for one compositor: `backend` is ./hyprland.sh or ./niri.sh, `compositor` the package with its CLI.
# `held` is the shell path of the file recording that the VR layout is applied.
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
