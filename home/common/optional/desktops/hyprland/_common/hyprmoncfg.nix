# hyprmoncfg: monitor layout editor with profiles keyed by make/model/serial, for laptops that dock.
{
  config,
  lib,
  pkgs,
  ...
}:
lib.mkIf (config.hostSpec.hostType == "laptop") {
  home.packages = [pkgs.hyprmoncfg];

  # hyprmoncfg would add this line to hyprland.lua itself, which is read-only here, so it must match its own spelling; last so its layout wins.
  wayland.windowManager.hyprland.extraConfig = ''
    do local path = (os.getenv("XDG_CONFIG_HOME") or os.getenv("HOME") .. "/.config") .. "/hypr/hyprmoncfg-monitors.lua"; local file = io.open(path, "r"); if file then file:close(); dofile(path) end end
  '';
}
