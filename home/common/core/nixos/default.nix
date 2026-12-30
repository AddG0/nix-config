# Home core for Linux hosts: every module in this folder, plus bluetui.
{
  lib,
  pkgs,
  ...
}: {
  imports = lib.flatten [
    (lib.custom.scanPaths ./.)
  ];

  home.packages = with pkgs; [
    bluetui # Bluetooth TUI
  ];
}
