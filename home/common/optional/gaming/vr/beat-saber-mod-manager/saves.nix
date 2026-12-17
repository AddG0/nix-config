# One Beat Saber save for Steam and BSManager launches: both run app 620980's wrapper, whose preHook links each prefix's save folder here.
{
  config,
  lib,
  pkgs,
  ...
}: let
  shareSaves = lib.getExe (pkgs.callPackage ./share-saves.nix {});
  logger = lib.getExe' pkgs.util-linux "logger";
  sharedSaves = "${config.xdg.dataHome}/beat-saber/save-data";
  # BSManager's first, so its settings win: it is where the modded game runs.
  prefixes = [
    "${config.xdg.dataHome}/BSManager/SharedContent/compatdata/pfx"
    "${config.xdg.dataHome}/Steam/steamapps/compatdata/620980/pfx"
  ];
in {
  programs.steam.config.apps."620980".preHook = ''
    ${shareSaves} ${lib.escapeShellArgs ([sharedSaves] ++ prefixes)} \
      || ${logger} -t beat-saber-share-saves "could not link Beat Saber's saves to ${sharedSaves}; this launch saves in its own prefix"
  '';
}
