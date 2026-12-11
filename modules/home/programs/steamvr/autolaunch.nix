# Apps SteamVR starts with it, as dashboard overlays, registered from fixed-path manifests and dropped again once undeclared.
{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.programs.steamvr.autolaunch;
  # Every manifest is named <app key>.vrmanifest here, which is how a stale registration finds its auto-launch setting.
  manifestDir = "steamvr-autolaunch";

  manifestOf = appKey: app:
    (pkgs.formats.json {}).generate "${appKey}.vrmanifest" {
      source = "builtin";
      applications = [
        {
          app_key = appKey;
          launch_type = "binary";
          binary_path_linux = lib.getExe app.launcher;
          # SteamVR only auto-launches dashboard overlays.
          is_dashboard_overlay = true;
          strings.en_us = {inherit (app) name description;};
        }
      ];
    };

  register = pkgs.writeShellApplication {
    name = "steamvr-register-autolaunch";
    runtimeInputs = [pkgs.jq];
    text = builtins.readFile ./register-autolaunch.sh;
  };
in {
  options.programs.steamvr.autolaunch = lib.mkOption {
    type = lib.types.attrsOf (lib.types.submodule {
      options = {
        name = lib.mkOption {
          type = lib.types.str;
          description = "Name SteamVR shows for the app.";
        };
        description = lib.mkOption {
          type = lib.types.str;
          default = "";
        };
        launcher = lib.mkOption {
          type = lib.types.package;
          description = ''
            Program SteamVR runs, with its mainProgram set. SteamVR passes it
            one empty argument, hands it the Steam runtime's library path, and
            starts it again whenever it exits.
          '';
        };
      };
    });
    default = {};
    example = lib.literalExpression ''{"wlx-team.wayvr" = {name = "WayVR"; launcher = wayvrLauncher;};}'';
    description = ''
      Apps SteamVR starts with it, by app key. Using the app's own key makes
      its in-app install update this entry rather than add a second one. An
      app removed from here is unregistered, auto-launch setting included.
      Nothing is registered until SteamVR has run once.
    '';
  };

  config = {
    # A fixed path, so SteamVR's appconfig.json never points at a garbage-collected store path.
    xdg.dataFile = lib.mapAttrs' (appKey: app: lib.nameValuePair "${manifestDir}/${appKey}.vrmanifest" {source = manifestOf appKey app;}) cfg;

    # After the links are in place, so a dropped app's missing manifest marks its registration stale; runs with none declared to drop the last.
    home.activation.steamvrAutolaunch = lib.hm.dag.entryAfter ["linkGeneration"] ''
      run ${lib.getExe register} "${config.xdg.dataHome}/Steam/config" "${config.xdg.dataHome}/${manifestDir}" \
        ${lib.escapeShellArgs (map (appKey: "${config.xdg.dataHome}/${manifestDir}/${appKey}.vrmanifest") (lib.attrNames cfg))} \
        || warnEcho "steamvr-autolaunch: apps not registered with SteamVR"
    '';
  };
}
