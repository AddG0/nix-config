# Carapace (multi-shell completion engine, carapace.sh) for nushell, bridging zsh/fish/bash completers plus our own specs.
{
  pkgs,
  lib,
  ...
}: let
  specFiles = builtins.attrNames (
    lib.filterAttrs (name: type: type == "regular" && lib.hasSuffix ".yaml" name)
    (builtins.readDir ./carapace/specs)
  );

  specFileAttrs = builtins.listToAttrs (
    map (file: {
      name =
        if pkgs.stdenv.hostPlatform.isDarwin
        then "Library/Application Support/carapace/specs/${file}"
        else ".config/carapace/specs/${file}";
      value = {source = ./carapace/specs/${file};};
    })
    specFiles
  );
in {
  programs.carapace = {
    enable = true;
    enableNushellIntegration = true;
  };

  # Specs complete commands Carapace has no built-in support for.
  home.file = specFileAttrs;

  programs.nushell.extraEnv = ''
    $env.CARAPACE_BRIDGES = 'zsh,fish,bash'
  '';
}
