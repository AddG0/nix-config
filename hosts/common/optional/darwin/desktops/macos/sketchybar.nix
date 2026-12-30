{lib, ...}: {
  # sketchybar, a scriptable status bar, replaces the menu bar; on macOS 15+ this applies only after logout or reboot.
  system.defaults.NSGlobalDomain._HIHideMenuBar = lib.mkForce true;
}
