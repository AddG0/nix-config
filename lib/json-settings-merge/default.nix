# The activation command merging declared settings into a JSON file an app rewrites; run it even with none declared, so dropping the last one deletes it.
{lib}: {
  pkgs,
  # Prefix for its messages, and the state file's folder under stateHome.
  name,
  file,
  settings,
  stateHome,
}: let
  merge = pkgs.writeShellApplication {
    name = "merge-json-settings";
    runtimeInputs = [pkgs.jq];
    text = builtins.readFile ./merge-settings.sh;
  };
in ''
  run ${lib.getExe merge} \
    ${lib.escapeShellArg file} \
    ${(pkgs.formats.json {}).generate "${name}.json" settings} \
    ${lib.escapeShellArg "${stateHome}/${name}/applied.json"} \
    ${lib.escapeShellArg name} \
    || warnEcho "${name}: settings left unchanged"
''
