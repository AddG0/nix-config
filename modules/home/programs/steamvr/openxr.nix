# Makes SteamVR the OpenXR runtime, which SteamVR itself only does from its settings' button.
{
  config,
  lib,
  ...
}: {
  options.programs.steamvr.openxr.enable = lib.mkEnableOption "SteamVR as the OpenXR runtime, so OpenXR games such as Beat Saber find it";

  config.xdg.configFile."openxr/1/active_runtime.json" = lib.mkIf config.programs.steamvr.openxr.enable {
    source = config.lib.file.mkOutOfStoreSymlink "${config.xdg.dataHome}/Steam/steamapps/common/SteamVR/steamxr_linux64.json";
    # SteamVR's "Set as OpenXR runtime" writes a plain file here.
    force = true;
  };
}
