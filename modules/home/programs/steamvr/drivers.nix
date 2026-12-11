# Extra SteamVR drivers, linked at fixed paths and registered in openvrpaths.vrpath, and unregistered again once undeclared.
{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.programs.steamvr.drivers;
  driverDir = "steamvr-drivers";

  register = pkgs.writeShellApplication {
    name = "steamvr-register-driver";
    runtimeInputs = [pkgs.jq];
    text = builtins.readFile ./register-driver.sh;
  };
in {
  options.programs.steamvr.drivers = lib.mkOption {
    type = lib.types.attrsOf lib.types.path;
    default = {};
    example = lib.literalExpression ''{beyond_gaze = "''${pkgs.beyond-gaze-bridge}/share/steamvr/drivers/beyond_gaze";}'';
    description = ''
      SteamVR driver folders (each holding driver.vrdrivermanifest), by
      driver name. A driver removed from here is unregistered. Nothing is
      registered until SteamVR has run once.
    '';
  };

  config = {
    # A fixed path, so the registry never points at a garbage-collected store path.
    xdg.dataFile = lib.mapAttrs' (name: path: lib.nameValuePair "${driverDir}/${name}" {source = path;}) cfg;

    # After the links are in place, so a dropped driver's missing link marks its registration stale; runs with none declared to drop the last.
    home.activation.steamvrDrivers = lib.hm.dag.entryAfter ["linkGeneration"] ''
      run ${lib.getExe register} "${config.xdg.configHome}/openvr/openvrpaths.vrpath" "${config.xdg.dataHome}/${driverDir}" \
        ${lib.escapeShellArgs (map (name: "${config.xdg.dataHome}/${driverDir}/${name}") (lib.attrNames cfg))} \
        || warnEcho "steamvr-driver: drivers not registered with SteamVR"
    '';
  };
}
