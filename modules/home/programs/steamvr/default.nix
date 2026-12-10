# SteamVR settings declared in Nix, merged into steamvr.vrsettings on activation because SteamVR rewrites that file.
{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.programs.steamvr;
  format = pkgs.formats.json {};

  merge = pkgs.writeShellApplication {
    name = "steamvr-merge-settings";
    runtimeInputs = [pkgs.jq pkgs.diffutils];
    text = builtins.readFile ./merge-settings.sh;
  };
in {
  options.programs.steamvr.settings = lib.mkOption {
    inherit (format) type;
    default = {};
    example = {dashboard.enableLTCReflections = false;};
    description = ''
      Settings written into SteamVR's `steamvr.vrsettings`, as
      `section.key = value` (the file's own layout; see SteamVR's
      `resources/settings/default.vrsettings` for the keys).

      Each activation merges them into the file, overwriting any change made
      in SteamVR's settings for those keys. A key later removed from here is
      deleted from the file, so SteamVR goes back to its default. Keys you
      never set here, including everything SteamVR's settings UI saves, are
      left alone. Nothing happens until SteamVR has run once and created the file.
    '';
  };

  # Runs with no settings too, so removing the last one still deletes it.
  config.home.activation.steamvrSettings = lib.hm.dag.entryAfter ["writeBoundary"] ''
    run ${lib.getExe merge} \
      "${config.xdg.dataHome}/Steam/config/steamvr.vrsettings" \
      ${format.generate "steamvr-settings.json" cfg.settings} \
      "${config.xdg.stateHome}/steamvr-settings/applied.json" \
      || warnEcho "steamvr-settings: SteamVR settings left unchanged"
  '';
}
