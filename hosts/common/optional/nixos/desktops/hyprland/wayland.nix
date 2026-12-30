{pkgs, ...}: {
  environment.systemPackages = [
    pkgs.waypaper # GUI wallpaper picker
    pkgs.awww # backend wallpaper daemon required by waypaper
    pkgs.wl-clipboard # wl-copy and wl-paste
  ];
}
