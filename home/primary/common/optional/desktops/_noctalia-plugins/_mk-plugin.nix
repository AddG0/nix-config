# A Noctalia plugin dir as xdg.dataFile entries; `templates` get absolute binaries baked in, since runAsync's PATH is noctalia's.
{
  pkgs,
  lib,
}: {
  dir,
  name ? baseNameOf dir,
  files ? ["${name}.luau"],
  templates ? {},
}: let
  base = "noctalia/plugins/${name}";
  translations = dir + "/translations/en.json";
in
  {"${base}/plugin.toml".source = dir + "/plugin.toml";}
  // builtins.listToAttrs (map (file:
      lib.nameValuePair "${base}/${file}" {
        source =
          if templates ? ${file}
          then pkgs.replaceVars (dir + "/${file}") templates.${file}
          else dir + "/${file}";
      })
    files)
  // lib.optionalAttrs (builtins.pathExists translations) {
    "${base}/translations/en.json".source = translations;
  }
