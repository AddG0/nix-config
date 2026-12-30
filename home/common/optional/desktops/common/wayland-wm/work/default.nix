# The work Wayland session kit: waybar (bar), wofi (launcher) and mako (notifications).
{
  imports = [
    ./waybar.nix
    ./wofi.nix
    ./mako.nix
    ./_hyprland.nix
  ];
}
