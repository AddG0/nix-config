# Beat Saber's game version, mods and maps stay with BSManager: mods only load on the version they were built for.
{
  config,
  lib,
  pkgs,
  ...
}: let
  jq = lib.getExe pkgs.jq;
  settings = "${config.xdg.configHome}/bs-manager/config.json";
  # BSManager's setup asks for both unless <data home>/BSManager exists and proton-folder holds proton plus wine.
  installFolder = "${config.xdg.dataHome}/BSManager";
  protonFolder = "${config.home.homeDirectory}/${config.xdg.dataFile."Steam/compatibilitytools.d/GE-Proton".target}";
in {
  home.packages = [pkgs.bs-manager];

  home.activation.beatSaberModManagerSetup = lib.hm.dag.entryAfter ["writeBoundary"] ''
    run mkdir -p ${lib.escapeShellArg installFolder} "$(dirname ${lib.escapeShellArg settings})"
    current=
    if [ -s ${lib.escapeShellArg settings} ]; then
      current=$(${jq} -r '."proton-folder" // empty' ${lib.escapeShellArg settings})
    fi
    if [ "$current" != ${lib.escapeShellArg protonFolder} ]; then
      if [ -s ${lib.escapeShellArg settings} ]; then
        updated=$(${jq} --arg p ${lib.escapeShellArg protonFolder} '."proton-folder" = $p' ${lib.escapeShellArg settings})
      else
        updated=$(${jq} -n --arg p ${lib.escapeShellArg protonFolder} '{"proton-folder": $p}')
      fi
      tmp=$(mktemp)
      printf '%s\n' "$updated" >"$tmp"
      run mv "$tmp" ${lib.escapeShellArg settings}
      rm -f "$tmp"
    fi
  '';
}
