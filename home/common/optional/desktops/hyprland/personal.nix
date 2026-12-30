# Hyprland with the personal session kit (Noctalia, walker).
{
  imports = [./_common ../common/wayland-wm/personal];

  # PiP placement for the personal theme; the mechanics live in _common/pip.nix.
  modules.hyprland.pip = {
    # Matches the desktop's tighter spacing (gaps_out = 8).
    margin = 16;
    # Predictable size and position; non-16:9 video letterboxes inside.
    respectSourceSize = false;
    # forceOpaque stays on by default — video looks wrong translucent.
  };
}
